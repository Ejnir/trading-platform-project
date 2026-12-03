import { HttpClient, HttpContext, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { BACKGROUND_REQUEST, authInterceptor } from './auth.interceptor';

describe('authInterceptor', () => {
  let http: HttpClient;
  let httpTesting: HttpTestingController;

  beforeEach(() => {
    sessionStorage.clear();
    // Token with 5s left, so a normal request would trigger a refresh.
    sessionStorage.setItem(
      'nasduq.session',
      JSON.stringify({ token: 't', username: 'u', expiresAt: Date.now() + 5000 }),
    );
    TestBed.configureTestingModule({
      providers: [provideHttpClient(withInterceptors([authInterceptor])), provideHttpClientTesting()],
    });
    http = TestBed.inject(HttpClient);
    httpTesting = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    // AuthService loads accounts on startup when a session exists.
    httpTesting.match((req) => req.url.startsWith('/auth/'));
    httpTesting.verify();
    sessionStorage.clear();
  });

  it('refreshes a nearly expired token before a normal request', () => {
    http.get('/data').subscribe();

    httpTesting.expectOne('/auth/refresh').flush({ accessToken: 'n', expiresIn: 30, username: 'u' });
    httpTesting.expectOne('/data');
  });

  it('does not refresh the token for background polling, so it cannot keep the session alive', () => {
    http.get('/data', { context: new HttpContext().set(BACKGROUND_REQUEST, true) }).subscribe();

    httpTesting.expectNone('/auth/refresh');
    expect(httpTesting.expectOne('/data').request.headers.get('Authorization')).toBe('Bearer t');
  });
});
