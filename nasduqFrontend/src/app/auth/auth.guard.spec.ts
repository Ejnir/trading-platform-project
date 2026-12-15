import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRouteSnapshot, Router, RouterStateSnapshot, UrlTree, provideRouter } from '@angular/router';
import { PAGE_ROLES } from './access';
import { adminRestrictGuard, authGuard, guestGuard, nonAdminGuard, roleGuard } from './auth.guard';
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

describe('guestGuard', () => {
  const run = () =>
    TestBed.runInInjectionContext(() =>
      guestGuard({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot),
    ) as UrlTree | boolean;

  beforeEach(() => {
    sessionStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()],
    });
  });

  afterEach(() => sessionStorage.clear());

  it.each([
    ['INVESTOR', '/dashboard'],
    ['ANALYST', '/insights'],
    ['TRADING_HEAD', '/orders'],
    ['ADMIN', '/users'],
  ])('redirects a logged-in %s user to %s', (role, landing) => {
    const auth = TestBed.inject(AuthService);
    sessionStorage.setItem(
      'nasduq.session',
      JSON.stringify({ token: 't', username: 'u', expiresAt: Date.now() + 60_000 }),
    );
    auth.accounts.set([{ accountId: 'a1', accountName: 'Acct', role, status: 'ACTIVE' }]);
    auth.selectedAccountId.set('a1');

    const result = run() as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe(landing);
  });

  it('allows logged-out visitors to open guest pages', () => {
    expect(run()).toBe(true);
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
    'INVESTOR',
    'ANALYST',
    'TRADING_HEAD',
    'ADMIN',
  ])('shows not found to a blocked %s account', (role) => {
    selectRole(role);
    const blockedFor = role === 'INVESTOR' ? ['ANALYST'] : ['INVESTOR'];

    const result = run(blockedFor) as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe('/not-found');
  });

  it('shows not found to users without a known role', () => {
    selectRole(null);

    const result = run(['INVESTOR']) as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe('/not-found');
  });

  it('blocks an investor from the admin users page and shows not found', () => {
    selectRole('INVESTOR');

    const result = TestBed.runInInjectionContext(() =>
      roleGuard(PAGE_ROLES.users)({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot),
    ) as UrlTree;

    expect(TestBed.inject(Router).serializeUrl(result)).toBe('/not-found');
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

  it.each(['/accounts', '/profile', '/dashboard', '/markets'])('shows not found to an admin opening %s', (url) => {
    asRole('ADMIN');

    expect(TestBed.inject(Router).serializeUrl(restrict(url) as UrlTree)).toBe('/not-found');
  });

  it('lets an admin open the generic not-found page', () => {
    asRole('ADMIN');

    expect(restrict('/not-found')).toBe(true);
  });

  it('does not restrict other roles', () => {
    asRole('INVESTOR');

    expect(restrict('/accounts')).toBe(true);
  });

  it('shows not found to admins but permits new users without an account', () => {
    const run = () =>
      TestBed.runInInjectionContext(() => nonAdminGuard({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot));
    expect(run()).toBe(true);
    asRole('ADMIN');
    expect(TestBed.inject(Router).serializeUrl(run() as UrlTree)).toBe('/not-found');
  });
});
