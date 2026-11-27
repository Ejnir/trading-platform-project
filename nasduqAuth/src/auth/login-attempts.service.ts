import { HttpException, HttpStatus, Injectable } from '@nestjs/common';

const MAX_FAILURES = 10;
const WARN_AT = 5;
const LOCK_MINUTES = [1, 5, 15, 60, 240];
const FORGET_AFTER_MS = 24 * 60 * 60 * 1000;

interface Entry {
  failures: number;
  lockLevel: number;
  lockedUntil: number;
  lastSeen: number;
}

// Attempts are tracked per (client IP, username) so an attacker can't lock a victim out from elsewhere.
@Injectable()
export class LoginAttemptsService {
  private readonly entries = new Map<string, Entry>();

  private key(ip: string, username: string): string {
    return `${ip}|${username.trim().toLowerCase()}`;
  }

  private prune(now: number): void {
    for (const [k, e] of this.entries) {
      if (e.lockedUntil < now && now - e.lastSeen > FORGET_AFTER_MS) {
        this.entries.delete(k);
      }
    }
  }

  /** Throws 429 if this client is currently locked out for this username. */
  assertNotLocked(ip: string, username: string): void {
    const now = Date.now();
    const entry = this.entries.get(this.key(ip, username));
    if (entry && entry.lockedUntil > now) {
      throw this.lockedException(Math.ceil((entry.lockedUntil - now) / 1000));
    }
  }

  /** Records a failure; returns the lock duration if this failure triggered a lock. */
  recordFailure(ip: string, username: string): { lockedForSeconds?: number; remaining: number } {
    const now = Date.now();
    this.prune(now);
    const k = this.key(ip, username);
    const entry = this.entries.get(k) ?? { failures: 0, lockLevel: 0, lockedUntil: 0, lastSeen: now };
    entry.lastSeen = now;
    entry.failures += 1;

    if (entry.failures >= MAX_FAILURES) {
      const minutes = LOCK_MINUTES[Math.min(entry.lockLevel, LOCK_MINUTES.length - 1)];
      entry.lockLevel += 1;
      entry.failures = 0;
      entry.lockedUntil = now + minutes * 60_000;
      this.entries.set(k, entry);
      return { lockedForSeconds: minutes * 60, remaining: 0 };
    }
    this.entries.set(k, entry);
    return { remaining: MAX_FAILURES - entry.failures };
  }

  recordSuccess(ip: string, username: string): void {
    this.entries.delete(this.key(ip, username));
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
