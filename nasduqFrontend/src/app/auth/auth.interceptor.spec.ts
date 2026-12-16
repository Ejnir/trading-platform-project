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

  it('refreshes for background polling without counting it as activity', () => {
    http.get('/data', { context: new HttpContext().set(BACKGROUND_REQUEST, true) }).subscribe();

    const refresh = httpTesting.expectOne('/auth/refresh');
    expect(refresh.request.body).toEqual({ background: true });
    refresh.flush({ accessToken: 'n', expiresIn: 30, username: 'u' });
    httpTesting.expectOne('/data');
    const session = JSON.parse(sessionStorage.getItem('nasduq.session')!);
    expect(session.activityAt).toBeLessThan(Date.now() - 20000);
  });

  it('counts a normal refresh as activity', () => {
    http.get('/data').subscribe();

    const refresh = httpTesting.expectOne('/auth/refresh');
    expect(refresh.request.body).toEqual({ background: false });
    refresh.flush({ accessToken: 'n', expiresIn: 30, username: 'u' });
    httpTesting.expectOne('/data');
    const session = JSON.parse(sessionStorage.getItem('nasduq.session')!);
    expect(Date.now() - session.activityAt).toBeLessThan(2000);
  });

  it('keeps the session when a refreshed request fails with a server error', () => {
    http.get('/data').subscribe({ error: () => undefined });

    httpTesting.expectOne('/auth/refresh').flush({ accessToken: 'n', expiresIn: 30, username: 'u' });
    httpTesting.expectOne('/data').flush('Temporary outage', { status: 503, statusText: 'Service Unavailable' });

    expect(sessionStorage.getItem('nasduq.session')).not.toBeNull();
  });

  it('expires the session when token refresh is unauthorized', () => {
    http.get('/data').subscribe({ error: () => undefined });

    httpTesting.expectOne('/auth/refresh').flush('Unauthorized', { status: 401, statusText: 'Unauthorized' });

    expect(sessionStorage.getItem('nasduq.session')).toBeNull();
  });
});
