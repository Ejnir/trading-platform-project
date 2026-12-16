import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  NotFoundException,
  Inject,
  Injectable,
  Logger,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { compare, hash, hashSync } from 'bcryptjs';
import { and, eq, ne, or, sql } from 'drizzle-orm';
import { sign } from 'jsonwebtoken';
import { DRIZZLE, type Database } from '../db/db.module';
import { users, accounts, userSettings } from '../db/schema';
import { getJwtSecret } from './jwt-secret';
import type { ChangePasswordDto, UpdateProfileDto, UpdateSettingsDto } from './profile.dto';
import type { CreateUserDto } from './create-user.dto';
import { LoginAttemptsService } from './login-attempts.service';
import type { RegisterDto } from './register.dto';

export const TOKEN_TTL_SECONDS = 30;

type TokenResponse = { accessToken: string; tokenType: 'Bearer'; expiresIn: number; username: string };

@Injectable()
export class LoginService {
  private readonly logger = new Logger(LoginService.name);
  // Compared when the user is unknown so response time doesn't reveal whether an account exists.
  private readonly dummyHash = hashSync('not-a-real-password', 10);

  constructor(
    @Inject(DRIZZLE) private readonly db: Database,
    private readonly attempts: LoginAttemptsService,
  ) {}

  async register({ username, email, password }: RegisterDto): Promise<TokenResponse> {
    const passwordHash = await hash(password, 10);
    try {
      const existing = await this.db
        .select({ userId: users.userId })
        .from(users)
        .where(or(eq(users.username, username), eq(users.email, email)));
      if (existing.length > 0) {
        throw new ConflictException('An account with that username or email already exists.');
      }

      await this.db.insert(users).values({ userId: randomUUID(), username, email, passwordHash });
    } catch (err) {
      throw this.translateError(err);
    }
    return this.issueToken(username);
  }

  // Pass the token's activity time to refresh without counting as user activity.
  async refresh(username: string, activityAt?: number): Promise<TokenResponse> {
    try {
      await this.userIdFor(username);
    } catch (err) {
      throw this.translateError(err);
    }
    return this.issueToken(username, activityAt);
  }

  async getProfile(username: string) {
    try {
      await this.assertNotAdmin(username);
      const [user] = await this.db
        .select({ username: users.username, email: users.email })
        .from(users)
        .where(eq(users.username, username));
      if (!user) {
        throw new UnauthorizedException('Invalid or expired access token.');
      }
      return user;
    } catch (err) {
      throw this.translateError(err);
    }
  }

  async updateProfile(currentUsername: string, { username, email, currentPassword }: UpdateProfileDto) {
    try {
      await this.assertNotAdmin(currentUsername);
      const [user] = await this.db
        .select({ userId: users.userId, passwordHash: users.passwordHash })
        .from(users)
        .where(eq(users.username, currentUsername));
      if (!user) {
        throw new UnauthorizedException('Invalid or expired access token.');
      }
      if (!(await compare(currentPassword, user.passwordHash))) {
        throw new ForbiddenException('Current password is incorrect.');
      }
      const clash = await this.db
        .select({ userId: users.userId })
        .from(users)
        .where(and(ne(users.userId, user.userId), or(eq(users.username, username), eq(users.email, email))));
      if (clash.length > 0) {
        throw new ConflictException('An account with that username or email already exists.');
      }
      await this.db.update(users).set({ username, email }).where(eq(users.userId, user.userId));
    } catch (err) {
      throw this.translateError(err);
    }
    // The token subject is the username, so a rename needs a fresh token.
    return { ...(await this.issueToken(username)), email };
  }

  async changePassword(username: string, currentPassword: string, newPassword: string): Promise<TokenResponse> {
    try {
      const [user] = await this.db
        .select({ userId: users.userId, passwordHash: users.passwordHash })
        .from(users)
        .where(eq(users.username, username));
      if (!user) {
        throw new UnauthorizedException('Invalid or expired access token.');
      }
      if (!(await compare(currentPassword, user.passwordHash))) {
        throw new ForbiddenException('Current password is incorrect.');
      }
      if (currentPassword === newPassword) {
        throw new BadRequestException('New password must be different from the current password.');
      }
      const passwordHash = await hash(newPassword, 10);
      await this.db.update(users)
        .set({ passwordHash, sessionVersion: sql`${users.sessionVersion} + 1` })
        .where(eq(users.userId, user.userId));
    } catch (err) {
      throw this.translateError(err);
    }
    return this.issueToken(username);
  }

  async getSettings(username: string) {
    try {
      const userId = await this.userIdFor(username);
      const [row] = await this.db
        .select({
          defaultCurrency: userSettings.defaultCurrency,
          defaultMarketId: userSettings.defaultMarketId,
          jumpscares: userSettings.jumpscares,
          jumpscareMinDelaySeconds: userSettings.jumpscareMinDelaySeconds,
          jumpscareMaxDelaySeconds: userSettings.jumpscareMaxDelaySeconds,
          volume: userSettings.volume,
          muted: userSettings.muted,
        })
        .from(userSettings)
        .where(eq(userSettings.userId, userId));
      return row ?? {
        defaultCurrency: 'USD',
        defaultMarketId: null,
        jumpscares: false,
        jumpscareMinDelaySeconds: 180,
        jumpscareMaxDelaySeconds: 600,
        volume: 80,
        muted: false,
      };
    } catch (err) {
      throw this.translateError(err);
    }
  }

  async updateSettings(username: string, dto: UpdateSettingsDto) {
    try {
      const userId = await this.userIdFor(username);
      const { defaultCurrency, defaultMarketId, jumpscares, jumpscareMinDelaySeconds, jumpscareMaxDelaySeconds, volume, muted } = dto;
      // Omitted optional fields leave the stored values untouched.
      const values = {
        defaultCurrency,
        defaultMarketId: defaultMarketId ?? null,
        ...(jumpscares === undefined ? {} : { jumpscares }),
        ...(jumpscareMinDelaySeconds === undefined ? {} : { jumpscareMinDelaySeconds }),
        ...(jumpscareMaxDelaySeconds === undefined ? {} : { jumpscareMaxDelaySeconds }),
        ...(volume === undefined ? {} : { volume }),
        ...(muted === undefined ? {} : { muted }),
      };
      await this.db
        .insert(userSettings)
        .values({ userId, ...values })
        .onConflictDoUpdate({ target: userSettings.userId, set: values });
      return await this.getSettings(username);
    } catch (err) {
      throw this.translateError(err);
    }
  }

  private async userIdFor(username: string): Promise<string> {
    const [user] = await this.db.select({ userId: users.userId }).from(users).where(eq(users.username, username));
    if (!user) {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
    return user.userId;
  }

  // Admins don't create accounts themselves; one is made for them the first time they log in.
  private async ensureAdminAccount(username: string): Promise<void> {
    try {
      const [user] = await this.db.select({ userId: users.userId }).from(users).where(eq(users.username, username));
      if (!user) {
        return;
      }
      const existing = await this.db
        .select({ accountId: accounts.accountId })
        .from(accounts)
        .where(and(eq(accounts.userId, user.userId), eq(accounts.role, 'ADMIN')));
      if (existing.length === 0) {
        await this.db.insert(accounts).values({
          accountId: randomUUID(),
          userId: user.userId,
          accountName: 'Admin',
          role: 'ADMIN',
          status: 'ACTIVE',
          cashBalance: '0',
        });
      }
    } catch (err) {
      throw this.translateError(err);
    }
  }

  private async assertAdmin(username: string): Promise<{ userId: string }> {
    const [user] = await this.db
      .select({ userId: users.userId, role: users.role })
      .from(users)
      .where(eq(users.username, username));
    if (!user) {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
    if (user.role !== 'ADMIN') {
      throw new ForbiddenException('Admin access is required.');
    }
    return user;
  }

  async listUsers(adminUsername: string) {
    try {
      await this.assertAdmin(adminUsername);
      const rows = await this.db
        .select({
          userId: users.userId,
          username: users.username,
          email: users.email,
          role: users.role,
          accountRole: accounts.role,
          accountStatus: accounts.status,
        })
        .from(users)
        .leftJoin(accounts, eq(accounts.userId, users.userId))
        .orderBy(users.username);
      const byUser = new Map<string, {
        userId: string; username: string; email: string; role: string;
        accountCount: number; accountTypes: string[]; hasActiveAccount: boolean;
      }>();
      for (const row of rows) {
        const entry = byUser.get(row.userId) ?? {
          userId: row.userId, username: row.username, email: row.email, role: row.role,
          accountCount: 0, accountTypes: [], hasActiveAccount: false,
        };
        if (row.accountRole) {
          entry.accountCount += 1;
          if (!entry.accountTypes.includes(row.accountRole)) {
            entry.accountTypes.push(row.accountRole);
          }
          entry.hasActiveAccount ||= row.accountStatus === 'ACTIVE';
        }
        byUser.set(row.userId, entry);
      }
      return [...byUser.values()];
    } catch (err) {
      throw this.translateError(err);
    }
  }

  async createUser(adminUsername: string, { username, email, password }: CreateUserDto) {
    try {
      await this.assertAdmin(adminUsername);
      const userId = randomUUID();
      const passwordHash = await hash(password, 10);
      await this.db.insert(users).values({
        userId,
        username,
        email,
        passwordHash,
        role: 'USER',
      });
      return {
        userId,
        username,
        email,
        role: 'USER',
        accountCount: 0,
        accountTypes: [],
        hasActiveAccount: false,
      };
    } catch (err) {
      throw this.translateError(err);
    }
  }

  // Removes the user and everything hanging off their accounts; admins can't be deleted, including by themselves.
  async deleteUser(adminUsername: string, userId: string): Promise<void> {
    try {
      await this.assertAdmin(adminUsername);
      const [target] = await this.db
        .select({ userId: users.userId, role: users.role })
        .from(users)
        .where(eq(users.userId, userId));
      if (!target) {
        throw new NotFoundException('User not found.');
      }
      if (target.role === 'ADMIN') {
        throw new ForbiddenException('Admin users cannot be deleted.');
      }
      await this.db.transaction(async (tx) => {
        const owned = sql`(SELECT account_id FROM accounts WHERE user_id = ${userId})`;
        await tx.execute(sql`DELETE FROM order_status_history WHERE order_id IN
          (SELECT order_id FROM orders WHERE account_id IN ${owned}
           UNION SELECT order_id FROM order_events WHERE account_id IN ${owned} AND order_id IS NOT NULL)`);
        await tx.execute(sql`DELETE FROM cash_movements WHERE account_id IN ${owned}`);
        await tx.execute(sql`DELETE FROM orders WHERE account_id IN ${owned}`);
        await tx.execute(sql`DELETE FROM order_events WHERE account_id IN ${owned}`);
        await tx.execute(sql`DELETE FROM holdings WHERE account_id IN ${owned}`);
        await tx.execute(sql`DELETE FROM account_balances WHERE account_id IN ${owned}`);
        await tx.execute(sql`DELETE FROM accounts WHERE user_id = ${userId}`);
        await tx.execute(sql`DELETE FROM user_settings WHERE user_id = ${userId}`);
        await tx.execute(sql`DELETE FROM users WHERE user_id = ${userId}`);
      });
      this.logger.log(`User deleted by admin ${this.safe(adminUsername)} userId=${this.safe(userId)}`);
    } catch (err) {
      throw this.translateError(err);
    }
  }

  private async assertNotAdmin(username: string): Promise<void> {
    const [user] = await this.db.select({ role: users.role }).from(users).where(eq(users.username, username));
    if (user?.role === 'ADMIN') {
      throw new ForbiddenException('Admin users cannot use this feature.');
    }
  }

  async createAccount(
    username: string,
    accountName: string,
    role: 'INVESTOR' | 'ANALYST' | 'TRADING_HEAD' = 'INVESTOR',
  ) {
    try {
      await this.assertNotAdmin(username);
      const [user] = await this.db.select({ userId: users.userId }).from(users).where(eq(users.username, username));
      if (!user) {
        throw new UnauthorizedException('Invalid or expired access token.');
      }
      const account = {
        accountId: randomUUID(),
        userId: user.userId,
        accountName: accountName.trim(),
        role,
        status: 'ACTIVE',
        cashBalance: '0',
      };
      await this.db.insert(accounts).values(account);
      return { accountId: account.accountId, accountName: account.accountName, role: account.role, status: account.status };
    } catch (err) {
      throw this.translateError(err);
    }
  }

  async listAccounts(username: string) {
    try {
      return await this.db
        .select({
          accountId: accounts.accountId,
          accountName: accounts.accountName,
          role: accounts.role,
          status: accounts.status,
        })
        .from(accounts)
        .innerJoin(users, eq(accounts.userId, users.userId))
        .where(eq(users.username, username));
    } catch (err) {
      throw this.translateError(err);
    }
  }

  // Strips control characters and truncates so user input can't forge log lines.
  private safe(value: string): string {
    return JSON.stringify(value.replace(/[\x00-\x1f\x7f]/g, '').slice(0, 64));
  }

  async login(username: string, password: string, ip: string): Promise<TokenResponse> {
    const who = `username=${this.safe(username)} ip=${this.safe(ip)}`;
    try {
      await this.attempts.assertNotLocked(ip, username);
    } catch (err) {
      this.logger.warn(`Login blocked (locked out) ${who}`);
      throw err;
    }

    let user: { username: string; passwordHash: string; role: string } | undefined;
    try {
      [user] = await this.db
        .select({ username: users.username, passwordHash: users.passwordHash, sessionVersion: users.sessionVersion, role: users.role })
        .from(users)
        .where(or(eq(users.username, username), eq(users.email, username)));
    } catch (err) {
      throw this.translateError(err);
    }

    const valid = await compare(password, user?.passwordHash ?? this.dummyHash);
    if (!user || !valid) {
      const result = await this.attempts.recordFailure(ip, username);
      const reason = user ? 'bad password' : 'unknown user';
      this.logger.warn(`Login failed (${reason}) ${who}`);
      if (result.lockedForSeconds) {
        this.logger.warn(`Login lock started for ${result.lockedForSeconds}s ${who}`);
        throw this.attempts.lockedException(result.lockedForSeconds);
      }
      if (this.attempts.shouldWarn(result.remaining)) {
        throw new UnauthorizedException(
          `Invalid username or password. Warning: ${result.remaining} attempt${result.remaining === 1 ? '' : 's'} remaining before login is temporarily locked.`,
        );
      }
      throw new UnauthorizedException('Invalid username or password.');
    }

    await this.attempts.recordSuccess(ip, username);
    this.logger.log(`Login succeeded ${who}`);
    if (user.role === 'ADMIN') {
      await this.ensureAdminAccount(user.username);
    }
    return this.issueToken(user.username);
  }

  private translateError(err: unknown): Error {
    if (err instanceof HttpException) {
      return err;
    }
    const code = (err as { code?: string; cause?: { code?: string } })?.code ??
      (err as { cause?: { code?: string } })?.cause?.code;
    if (code === '23505') {
      return new ConflictException('An account with that username or email already exists.');
    }
    // Driver errors embed the failed query and its parameters, so the message and stack are not logged.
    const dbCode = code ?? 'unknown';
    this.logger.error(`Database error (${err instanceof Error ? err.constructor.name : typeof err}, code=${dbCode})`);
    return new ServiceUnavailableException('The service is temporarily unavailable. Please try again later.');
  }

  async isSessionCurrent(username: string, version: unknown): Promise<boolean> {
    if (typeof version !== 'number' || !Number.isInteger(version)) {
      return false;
    }
    try {
      const [user] = await this.db
        .select({ sessionVersion: users.sessionVersion })
        .from(users)
        .where(eq(users.username, username));
      return !!user && Number(user.sessionVersion) === version;
    } catch (err) {
      throw this.translateError(err);
    }
  }

  private async issueToken(
    username: string,
    activityAt = Math.floor(Date.now() / 1000),
  ): Promise<TokenResponse> {
    const [user] = await this.db
      .select({ sessionVersion: users.sessionVersion })
      .from(users)
      .where(eq(users.username, username));
    if (!user) {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
    return {
      accessToken: sign(
        { sub: username, ver: Number(user.sessionVersion), act: activityAt, jti: randomUUID() },
        getJwtSecret(),
        {
          algorithm: 'HS256',
          expiresIn: TOKEN_TTL_SECONDS,
        },
      ),
      tokenType: 'Bearer',
      expiresIn: TOKEN_TTL_SECONDS,
      username,
    };
  }
}
