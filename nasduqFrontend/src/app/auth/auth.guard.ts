import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { catchError, map, of } from 'rxjs';
import { PAGE_ROLES, canAccess } from './access';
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

// Restricts a page to the selected account's role; other roles are sent to their own landing page.
export const roleGuard =
  (allowed: readonly string[]): CanActivateFn =>
  () => {
    const auth = inject(AuthService);
    return canAccess(auth.selectedRole(), allowed) ? true : inject(Router).createUrlTree([auth.landingPath()]);
  };

export const investorGuard = roleGuard(PAGE_ROLES.holdings);
