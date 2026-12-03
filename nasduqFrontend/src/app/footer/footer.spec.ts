import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { Footer } from './footer';

describe('Footer', () => {
  it('renders four stories without links', async () => {
    await TestBed.configureTestingModule({ imports: [Footer], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(Footer);
    await fixture.whenStable();

    expect(fixture.nativeElement.querySelectorAll('article').length).toBe(4);
    expect(fixture.nativeElement.querySelectorAll('article a').length).toBe(0);
  });
});
