import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { AuthService } from './auth.service';

describe('AuthService account preference', () => {
  let httpTesting: HttpTestingController;
  const firstAccountId = 'c0a80123-4567-489a-8abc-1234567890ab';
  const preferredAccountId = 'd0a80123-4567-489a-8abc-1234567890ab';
  const preferenceKey = 'nasduq.selectedAccount.demo';
  const accounts = [
    { accountId: firstAccountId, accountName: 'First', role: 'INVESTOR', status: 'ACTIVE' },
    { accountId: preferredAccountId, accountName: 'Preferred', role: 'INVESTOR', status: 'ACTIVE' },
  ];

  beforeEach(() => {
    sessionStorage.clear();
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    httpTesting = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpTesting.verify();
    sessionStorage.clear();
    localStorage.clear();
  });

  it('restores the last selected account after logout and a later login', () => {
    localStorage.setItem(preferenceKey, preferredAccountId);
    const auth = TestBed.inject(AuthService);

    auth.login({ username: 'demo', password: 'password' }).subscribe();
    httpTesting.expectOne('/auth/login').flush({ accessToken: 'token-one', expiresIn: 30, username: 'demo' });
    httpTesting.expectOne('/auth/accounts').flush(accounts);
    expect(auth.selectedAccountId()).toBe(preferredAccountId);
    expect(sessionStorage.getItem('nasduq.session')).toContain('token-one');

    auth.selectAccount(firstAccountId);
    auth.logout();
    expect(localStorage.getItem(preferenceKey)).toBe(firstAccountId);

    auth.login({ username: 'demo', password: 'password' }).subscribe();
    httpTesting.expectOne('/auth/login').flush({ accessToken: 'token-two', expiresIn: 30, username: 'demo' });
    httpTesting.expectOne('/auth/accounts').flush(accounts);
    expect(auth.selectedAccountId()).toBe(firstAccountId);
  });

  it('falls back to the first account if the remembered account is no longer available', () => {
    localStorage.setItem(preferenceKey, 'removed-account-id');
    const auth = TestBed.inject(AuthService);

    auth.login({ username: 'demo', password: 'password' }).subscribe();
    httpTesting.expectOne('/auth/login').flush({ accessToken: 'token', expiresIn: 30, username: 'demo' });
    httpTesting.expectOne('/auth/accounts').flush(accounts.slice(0, 1));

    expect(auth.selectedAccountId()).toBe(firstAccountId);
    expect(localStorage.getItem(preferenceKey)).toBe(firstAccountId);
  });

  it('does not carry an admin account into a different user session', () => {
    const auth = TestBed.inject(AuthService);

    auth.login({ username: 'admin', password: 'password' }).subscribe();
    httpTesting.expectOne('/auth/login').flush({ accessToken: 'admin-token', expiresIn: 30, username: 'admin' });
    httpTesting.expectOne('/auth/accounts').flush([
      { accountId: 'admin-account', accountName: 'Admin', role: 'ADMIN', status: 'ACTIVE' },
    ]);
    expect(auth.selectedRole()).toBe('ADMIN');

    auth.logout();
    auth.login({ username: 'investor', password: 'password' }).subscribe();
    httpTesting.expectOne('/auth/login').flush({ accessToken: 'investor-token', expiresIn: 30, username: 'investor' });

    expect(auth.accounts()).toEqual([]);
    expect(auth.selectedRole()).toBeNull();
    httpTesting.expectOne('/auth/accounts').flush([
      { accountId: 'investor-account', accountName: 'Investor', role: 'INVESTOR', status: 'ACTIVE' },
    ]);

    expect(auth.selectedRole()).toBe('INVESTOR');
    expect(auth.landingPath()).toBe('/dashboard');
  });

  it('creates a Trading Head account with the requested role', () => {
    const auth = TestBed.inject(AuthService);

    auth.createAccount('Trading Desk', 'TRADING_HEAD').subscribe();
    const request = httpTesting.expectOne('/auth/accounts');
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ accountName: 'Trading Desk', role: 'TRADING_HEAD' });
    request.flush({ accountId: 'trading-head-id', accountName: 'Trading Desk', role: 'TRADING_HEAD', status: 'ACTIVE' });

    expect(auth.accounts()).toContainEqual({
      accountId: 'trading-head-id',
      accountName: 'Trading Desk',
      role: 'TRADING_HEAD',
      status: 'ACTIVE',
    });
  });
});
