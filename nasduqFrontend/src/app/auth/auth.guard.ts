import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { catchError, map, of } from 'rxjs';
import { AuthService } from './auth.service';

export const authGuard: CanActivateFn = () => {
  const auth = inject(AuthService);
  // isLoggedIn() detects an expired session, so sessionExpired must be read after it.
  return auth.isLoggedIn() ? true : inject(Router).createUrlTree([auth.sessionExpired() ? '/login' : '/']);
};

export const guestGuard: CanActivateFn = () => {
  const auth = inject(AuthService);
  return auth.isLoggedIn() ? inject(Router).createUrlTree(['/dashboard']) : true;
};

// Users must have an account before using the app; otherwise they're asked to create one.
export const hasAccountGuard: CanActivateFn = () => {
  const auth = inject(AuthService);
  const router = inject(Router);
  if (auth.accounts().length) {
    return true;
  }
  return auth.fetchAccounts().pipe(
    map((accounts) => (accounts.length ? true : router.createUrlTree(['/create-account']))),
    catchError(() => of(true)),
  );
};

// Orders and holdings only apply to investor accounts.
export const investorGuard: CanActivateFn = () => {
  const auth = inject(AuthService);
  return auth.isInvestor() ? true : inject(Router).createUrlTree(['/dashboard']);
};
