import { HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, switchMap, throwError } from 'rxjs';
import { AuthService } from './auth.service';

const isPublic = (url: string) => url.startsWith('/auth/login') || url.startsWith('/auth/register');

export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const auth = inject(AuthService);
  const send = (r: typeof req) => {
    const token = auth.token;
    return token && !isPublic(r.url)
      ? next(r.clone({ setHeaders: { Authorization: `Bearer ${token}` } }))
      : next(r);
  };

  if (isPublic(req.url) || req.url.startsWith('/auth/refresh') || !auth.needsRefresh()) {
    return send(req);
  }
  // Rotate the token before sending so activity keeps the session alive.
  return auth.refreshToken().pipe(
    switchMap(() => send(req)),
    catchError((error: unknown) => {
      auth.expireSession();
      return throwError(() => error);
    }),
  );
};
