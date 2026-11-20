import {
  ConflictException,
  HttpException,
  Inject,
  Injectable,
  Logger,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { compare, hash, hashSync } from 'bcryptjs';
import { eq, or } from 'drizzle-orm';
import { sign } from 'jsonwebtoken';
import { DRIZZLE, type Database } from '../db/db.module';
import { users, accounts } from '../db/schema';
import { getJwtSecret } from './jwt-secret';
import type { RegisterDto } from './register.dto';

export const TOKEN_TTL_SECONDS = 3600;

type TokenResponse = { accessToken: string; tokenType: 'Bearer'; expiresIn: number; username: string };

@Injectable()
export class LoginService {
  private readonly logger = new Logger(LoginService.name);
  // Compared when the user is unknown so response time doesn't reveal whether an account exists.
  private readonly dummyHash = hashSync('not-a-real-password', 10);

  constructor(@Inject(DRIZZLE) private readonly db: Database) {}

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

  async createInvestorAccount(username: string, accountName: string) {
    try {
      const [user] = await this.db.select({ userId: users.userId }).from(users).where(eq(users.username, username));
      if (!user) {
        throw new UnauthorizedException('Invalid or expired access token.');
      }
      const account = {
        accountId: randomUUID(),
        userId: user.userId,
        accountName: accountName.trim(),
        role: 'INVESTOR',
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

  async login(username: string, password: string): Promise<TokenResponse> {
    let user: { username: string; passwordHash: string } | undefined;
    try {
      [user] = await this.db
        .select({ username: users.username, passwordHash: users.passwordHash })
        .from(users)
        .where(or(eq(users.username, username), eq(users.email, username)));
    } catch (err) {
      throw this.translateError(err);
    }

    const valid = await compare(password, user?.passwordHash ?? this.dummyHash);
    if (!user || !valid) {
      throw new UnauthorizedException('Invalid username or password.');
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
    this.logger.error('Database error', err instanceof Error ? err.stack : String(err));
    return new ServiceUnavailableException('The service is temporarily unavailable. Please try again later.');
  }

  private issueToken(username: string): TokenResponse {
    return {
      accessToken: sign({ sub: username }, getJwtSecret(), {
        algorithm: 'HS256',
        expiresIn: TOKEN_TTL_SECONDS,
      }),
      tokenType: 'Bearer',
      expiresIn: TOKEN_TTL_SECONDS,
      username,
    };
  }
}
