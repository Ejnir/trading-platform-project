import { CanActivate, ExecutionContext, Injectable, UnauthorizedException } from '@nestjs/common';
import type { Request } from 'express';
import { verify, type JwtPayload } from 'jsonwebtoken';
import { getJwtSecret } from './jwt-secret';

export type AuthenticatedRequest = Request & { username?: string };

@Injectable()
export class JwtAuthGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const authorization = request.header('authorization');
    const match = authorization?.match(/^Bearer\s+(.+)$/i);

    if (!match) {
      throw new UnauthorizedException('A bearer token is required.');
    }

    try {
      const payload = verify(match[1], getJwtSecret(), { algorithms: ['HS256'] }) as JwtPayload;
      if (typeof payload.sub !== 'string') {
        throw new UnauthorizedException('Invalid access token.');
      }

      request.username = payload.sub;
      return true;
    } catch {
      throw new UnauthorizedException('Invalid or expired access token.');
    }
  }
}