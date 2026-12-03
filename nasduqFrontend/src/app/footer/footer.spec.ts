import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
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
});
