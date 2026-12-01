import { createHash } from 'node:crypto';
import { HttpException, HttpStatus, Inject, Injectable } from '@nestjs/common';
import { and, eq, lt, sql } from 'drizzle-orm';
import { DRIZZLE, type Database } from '../db/db.module';
import { loginAttempts } from '../db/schema';

const MAX_FAILURES = 10;
const WARN_AT = 5;
const LOCK_MINUTES = [1, 5, 15, 60, 240];
const FORGET_AFTER_MS = 24 * 60 * 60 * 1000;
const MAX_TRACKED_KEYS = 50_000;

interface Entry {
  failures: number;
  lockLevel: number;
  lockedUntil: number;
  lastSeen: number;
}

@Injectable()
export class LoginAttemptsService {
  constructor(@Inject(DRIZZLE) private readonly db: Database) {}

  private key(ip: string, username: string): string {
    return createHash('sha256')
      .update(`${ip.slice(0, 128)}|${username.trim().toLowerCase().slice(0, 128)}`)
      .digest('hex');
  }

  private async prune(now: number): Promise<void> {
    await this.db.delete(loginAttempts).where(and(
      lt(loginAttempts.lastSeen, now - FORGET_AFTER_MS),
      lt(loginAttempts.lockedUntil, now),
    ));
  }

  async assertNotLocked(ip: string, username: string): Promise<void> {
    const now = Date.now();
    await this.prune(now);
    const [entry] = await this.db.select({ lockedUntil: loginAttempts.lockedUntil })
      .from(loginAttempts).where(eq(loginAttempts.attemptKey, this.key(ip, username)));
    if (entry && entry.lockedUntil > now) {
      throw this.lockedException(Math.ceil((entry.lockedUntil - now) / 1000));
    }
  }

  async recordFailure(ip: string, username: string): Promise<{ lockedForSeconds?: number; remaining: number }> {
    const now = Date.now();
    const attemptKey = this.key(ip, username);
    await this.prune(now);

    return this.db.transaction(async (tx) => {
      await tx.execute(sql`SELECT pg_advisory_xact_lock(900001)`);
      const [existing] = await tx.select({ key: loginAttempts.attemptKey }).from(loginAttempts)
        .where(eq(loginAttempts.attemptKey, attemptKey));
      if (!existing) {
        const [count] = await tx.select({ count: sql<number>`count(*)::int` }).from(loginAttempts);
        if (count.count >= MAX_TRACKED_KEYS) {
          await tx.execute(sql`DELETE FROM login_attempts WHERE attempt_key = (
            SELECT attempt_key FROM login_attempts ORDER BY last_seen ASC LIMIT 1
          )`);
        }
      }
      await tx.insert(loginAttempts).values({ attemptKey, failures: 0, lockLevel: 0, lockedUntil: 0, lastSeen: now })
        .onConflictDoNothing();
      const [row] = await tx.select().from(loginAttempts)
        .where(eq(loginAttempts.attemptKey, attemptKey)).for('update');
      const entry: Entry = {
        failures: row.lockedUntil <= now ? row.failures + 1 : row.failures,
        lockLevel: row.lockLevel,
        lockedUntil: row.lockedUntil,
        lastSeen: now,
      };

      if (entry.failures >= MAX_FAILURES) {
        const minutes = LOCK_MINUTES[Math.min(entry.lockLevel, LOCK_MINUTES.length - 1)];
        entry.lockLevel += 1;
        entry.failures = 0;
        entry.lockedUntil = now + minutes * 60_000;
        await tx.update(loginAttempts).set(entry).where(eq(loginAttempts.attemptKey, attemptKey));
        return { lockedForSeconds: minutes * 60, remaining: 0 };
      }

      await tx.update(loginAttempts).set(entry).where(eq(loginAttempts.attemptKey, attemptKey));
      return { remaining: MAX_FAILURES - entry.failures };
    });
  }

  async recordSuccess(ip: string, username: string): Promise<void> {
    await this.db.delete(loginAttempts).where(eq(loginAttempts.attemptKey, this.key(ip, username)));
  }

  shouldWarn(remaining: number): boolean {
    return MAX_FAILURES - remaining >= WARN_AT;
  }

  lockedException(seconds: number): HttpException {
    const minutes = Math.ceil(seconds / 60);
    return new HttpException(
      {
        statusCode: HttpStatus.TOO_MANY_REQUESTS,
        message: `Too many failed login attempts. Login is locked for ${minutes} minute${minutes === 1 ? '' : 's'}.`,
        retryAfterSeconds: seconds,
      },
      HttpStatus.TOO_MANY_REQUESTS,
    );
  }
}
