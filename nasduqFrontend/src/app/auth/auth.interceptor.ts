import { HttpContextToken, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, switchMap, throwError } from 'rxjs';
import { AuthService } from './auth.service';

// Background polling must not count as user activity, or it would keep the session alive.
export const BACKGROUND_REQUEST = new HttpContextToken<boolean>(() => false);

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
  // Rotate the token before sending so activity keeps the session alive; polling rotates it without counting as activity.
  return auth.refreshToken(req.context.get(BACKGROUND_REQUEST)).pipe(
    catchError((error: unknown) => {
      // Only an auth rejection means the session is invalid. Network/server errors must not log users out.
      if (typeof error === 'object' && error !== null && 'status' in error && error.status === 401) {
        auth.expireSession('token refresh returned 401');
      }
      return throwError(() => error);
    }),
    switchMap(() => send(req)),
  );
};
