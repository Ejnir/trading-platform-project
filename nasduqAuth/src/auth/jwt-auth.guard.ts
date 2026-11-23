import { CanActivate, ExecutionContext, Injectable, UnauthorizedException } from '@nestjs/common';
import type { Request } from 'express';
import { verify, type JwtPayload } from 'jsonwebtoken';
import { getJwtSecret } from './jwt-secret';

export type AuthenticatedRequest = Request & { username?: string };

// Seconds since issuance after which a refresh is refused (idle log-out).
export const IDLE_TIMEOUT_SECONDS = 300;

@Injectable()
export class JwtAuthGuard implements CanActivate {
  protected readonly allowExpired: boolean = false;

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const authorization = request.header('authorization');
    const match = authorization?.match(/^Bearer\s+(.+)$/i);

    if (!match) {
      throw new UnauthorizedException('A bearer token is required.');
    }

    try {
      const payload = verify(match[1], getJwtSecret(), {
        algorithms: ['HS256'],
        ignoreExpiration: this.allowExpired,
      }) as JwtPayload;
      if (typeof payload.sub !== 'string') {
        throw new UnauthorizedException('Invalid access token.');
      }
      if (this.allowExpired && (typeof payload.iat !== 'number' || payload.iat + IDLE_TIMEOUT_SECONDS < Date.now() / 1000)) {
        throw new UnauthorizedException('Session expired.');
      }

      request.username = payload.sub;
      return true;
    } catch {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
  }
}

// Accepts expired tokens within the idle window, so refresh doubles as the idle check.
@Injectable()
export class JwtRefreshGuard extends JwtAuthGuard {
  protected override readonly allowExpired = true;
}