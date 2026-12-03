import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRouteSnapshot, Router, RouterStateSnapshot, UrlTree, provideRouter } from '@angular/router';
import { authGuard } from './auth.guard';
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
