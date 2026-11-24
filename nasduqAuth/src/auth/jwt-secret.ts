import { randomBytes } from 'node:crypto';

let ephemeralJwtSecret: string | undefined;

export function getJwtSecret(): string {
  if (process.env.JWT_SECRET) {
    return process.env.JWT_SECRET;
  }

  ephemeralJwtSecret ??= randomBytes(32).toString('hex');
  return ephemeralJwtSecret;
}