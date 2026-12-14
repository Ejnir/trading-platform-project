import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { Footer } from './footer';

describe('Footer', () => {
  it('renders fetched headlines in the ticker, duplicated for a seamless loop', async () => {
    await TestBed.configureTestingModule({
      imports: [Footer],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();
    const http = TestBed.inject(HttpTestingController);
    const fixture = TestBed.createComponent(Footer);

    http.expectOne('/markets/news').flush([
      { id: 1, headline: 'One', summary: '', source: 'A', url: 'https://example.com/1', imageUrl: null, publishedAt: 1 },
      { id: 2, headline: 'Two', summary: '', source: 'B', url: 'https://example.com/2', imageUrl: null, publishedAt: 2 },
    ]);
    await fixture.whenStable();
    fixture.detectChanges();

    const links: HTMLAnchorElement[] = Array.from(fixture.nativeElement.querySelectorAll('a.story'));
    expect(links.length).toBe(4);
    expect(links[0].getAttribute('href')).toBe('https://example.com/1');
  });

  it.each([
    ['INVESTOR', true],
    ['ANALYST', false],
    ['TRADING_HEAD', false],
  ])('links the NEWS label to the news page only for investors (%s: %s)', async (role, linked) => {
    await TestBed.configureTestingModule({
      imports: [Footer],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([{ accountId: 'a1', accountName: 'Acct', role, status: 'ACTIVE' }]);
    auth.selectedAccountId.set('a1');
    const fixture = TestBed.createComponent(Footer);
    TestBed.inject(HttpTestingController).expectOne('/markets/news').flush([]);
    await fixture.whenStable();
    fixture.detectChanges();

    const label = fixture.nativeElement.querySelector('.label') as HTMLElement;
    expect(label.textContent?.trim()).toBe('NEWS');
    expect(label.tagName === 'A').toBe(linked);
  });
});
