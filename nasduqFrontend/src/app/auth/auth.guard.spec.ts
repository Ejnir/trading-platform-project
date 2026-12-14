import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRouteSnapshot, Router, RouterStateSnapshot, UrlTree, provideRouter } from '@angular/router';
import { adminRestrictGuard, authGuard, nonAdminGuard, roleGuard } from './auth.guard';
import { AuthService } from './auth.service';

describe('authGuard', () => {
  const run = () =>
    TestBed.runInInjectionContext(() =>
      authGuard({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot),
    ) as UrlTree | boolean;

  beforeEach(() => {
    sessionStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()],
    });
  });

  afterEach(() => sessionStorage.clear());

  it('sends a logged-out visitor to the welcome page', () => {
    const result = run() as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe('/');
  });

  it('sends a user whose session timed out to the login page', () => {
    const auth = TestBed.inject(AuthService);
    sessionStorage.setItem(
      'nasduq.session',
      JSON.stringify({ token: 't', username: 'u', expiresAt: Date.now() - 10 * 60 * 1000 }),
    );
    auth.currentUser.set('u');

    const result = run() as UrlTree;

    expect(auth.sessionExpired()).toBe(true);
    expect(TestBed.inject(Router).serializeUrl(result)).toBe('/login');
  });
});

describe('roleGuard', () => {
  const account = (role: string) => ({ accountId: 'a1', accountName: 'Acct', role, status: 'ACTIVE' });

  const run = (allowed: readonly string[]) =>
    TestBed.runInInjectionContext(() =>
      roleGuard(allowed)({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot),
    ) as UrlTree | boolean;

  const selectRole = (role: string | null) => {
    const auth = TestBed.inject(AuthService);
    if (role) {
      auth.accounts.set([account(role)]);
      auth.selectedAccountId.set('a1');
    }
  };

  beforeEach(() => {
    sessionStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()],
    });
  });

  afterEach(() => sessionStorage.clear());

  it('lets an allowed role through', () => {
    selectRole('ANALYST');

    expect(run(['ANALYST'])).toBe(true);
  });

  it.each([
    ['INVESTOR', '/dashboard'],
    ['ANALYST', '/insights'],
    ['TRADING_HEAD', '/orders'],
    ['ADMIN', '/users'],
  ])('sends a blocked %s account to %s', (role, landing) => {
    selectRole(role);
    const blockedFor = role === 'INVESTOR' ? ['ANALYST'] : ['INVESTOR'];

    const result = run(blockedFor) as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe(landing);
  });

  it('sends users without a known role to the accounts page rather than looping', () => {
    selectRole(null);

    const result = run(['INVESTOR']) as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe('/accounts');
  });
});

describe('admin restrictions', () => {
  const account = (role: string) => ({ accountId: 'a1', accountName: 'Acct', role, status: 'ACTIVE' });

  const asRole = (role: string) => {
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([account(role)]);
    auth.selectedAccountId.set('a1');
  };

  const restrict = (url: string) =>
    TestBed.runInInjectionContext(() =>
      adminRestrictGuard({} as ActivatedRouteSnapshot, { url } as RouterStateSnapshot),
    ) as UrlTree | boolean;

  beforeEach(() => {
    sessionStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()],
    });
  });

  afterEach(() => sessionStorage.clear());

  it.each(['/users', '/settings'])('lets an admin open %s', (url) => {
    asRole('ADMIN');

    expect(restrict(url)).toBe(true);
  });

  it.each(['/accounts', '/profile', '/dashboard', '/markets'])('sends an admin from %s to /users', (url) => {
    asRole('ADMIN');

    expect(TestBed.inject(Router).serializeUrl(restrict(url) as UrlTree)).toBe('/users');
  });

  it('does not restrict other roles', () => {
    asRole('INVESTOR');

    expect(restrict('/accounts')).toBe(true);
  });

  it('keeps admins off the create-account page but not new users without an account', () => {
    const run = () =>
      TestBed.runInInjectionContext(() => nonAdminGuard({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot));
    expect(run()).toBe(true);
    asRole('ADMIN');
    expect(TestBed.inject(Router).serializeUrl(run() as UrlTree)).toBe('/users');
  });
});
