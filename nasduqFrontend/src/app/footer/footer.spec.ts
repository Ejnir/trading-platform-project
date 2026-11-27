import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { Footer } from './footer';

describe('Footer', () => {
  it('renders four stories that link to the news page', async () => {
    await TestBed.configureTestingModule({ imports: [Footer], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(Footer);
    await fixture.whenStable();

    const links: HTMLAnchorElement[] = Array.from(fixture.nativeElement.querySelectorAll('article a'));
    expect(links.length).toBe(4);
    expect(links.every((a) => a.getAttribute('href') === '/news')).toBe(true);
  });
});
