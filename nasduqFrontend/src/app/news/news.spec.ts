import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { News } from './news';

const article = (id: number) => ({
  id,
  headline: `Headline ${id}`,
  summary: 'Summary',
  source: 'Wire',
  url: `https://example.com/${id}`,
  imageUrl: null,
  publishedAt: 1700000000,
});

describe('News', () => {
  it('renders a featured story and cards from the market feed', async () => {
    await TestBed.configureTestingModule({
      imports: [News],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();
    const http = TestBed.inject(HttpTestingController);
    const fixture = TestBed.createComponent(News);
    await fixture.whenStable();

    http.match('/markets/news').forEach((req) => req.flush([article(1), article(2), article(3)]));
    await fixture.whenStable();
    fixture.detectChanges();

    const el: HTMLElement = fixture.nativeElement;
    expect(el.querySelectorAll('.featured').length).toBe(1);
    expect(el.querySelectorAll('.article').length).toBe(2);
  });
});
