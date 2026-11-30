import { CanActivate, ExecutionContext, Injectable, UnauthorizedException } from '@nestjs/common';
import type { Request } from 'express';
import { verify, type JwtPayload } from 'jsonwebtoken';
import { getJwtSecret } from './jwt-secret';
import { LoginService } from './login.service';

export type AuthenticatedRequest = Request & { username?: string };

// Seconds since issuance after which a refresh is refused (idle log-out).
export const IDLE_TIMEOUT_SECONDS = 300;

@Injectable()
export class JwtAuthGuard implements CanActivate {
  protected readonly allowExpired: boolean = false;

  constructor(private readonly loginService: LoginService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const authorization = request.header('authorization');
    const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];

    if (!token) {
      throw new UnauthorizedException('A bearer token is required.');
    }

    let payload: JwtPayload;
    try {
      payload = verify(token, getJwtSecret(), {
        algorithms: ['HS256'],
        ignoreExpiration: this.allowExpired,
      }) as JwtPayload;
      if (typeof payload.sub !== 'string') {
        throw new UnauthorizedException('Invalid access token.');
      }
      if (this.allowExpired && (typeof payload.iat !== 'number' || payload.iat + IDLE_TIMEOUT_SECONDS < Date.now() / 1000)) {
        throw new UnauthorizedException('Session expired.');
      }

    } catch {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
    if (typeof payload.sub !== 'string' || !(await this.loginService.isSessionCurrent(payload.sub, payload.ver))) {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
    request.username = payload.sub;
    return true;
  }
}

// Accepts expired tokens within the idle window, so refresh doubles as the idle check.
@Injectable()
export class JwtRefreshGuard extends JwtAuthGuard {
  protected override readonly allowExpired = true;
}