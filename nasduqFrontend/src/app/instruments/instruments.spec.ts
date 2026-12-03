import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { Instruments } from './instruments';

describe('Instruments', () => {
  let fixture: ComponentFixture<Instruments>;
  let httpTesting: HttpTestingController;
  const marketId = 'a0a80123-4567-489a-8abc-1234567890ab';
  const otherMarketId = 'b0a80123-4567-489a-8abc-1234567890ab';
  const markets = [
    { marketId: otherMarketId, marketSymbol: 'UK' },
    { marketId, marketSymbol: 'US' },
  ];

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Instruments],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Instruments);
    fixture.detectChanges();
  });

  afterEach(() => {
    httpTesting.match('/markets/news');
    httpTesting.verify();
  });

  it('waits for settings before showing the instrument picker', () => {
    expect(fixture.nativeElement.querySelector('app-instrument-picker')).toBeNull();

    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    fixture.detectChanges();

    expect(fixture.nativeElement.querySelector('app-instrument-picker')).not.toBeNull();
    httpTesting.expectOne('/markets').flush(markets);
  });

  it('preselects the default market and loads its instruments', async () => {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush(markets);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush([]);
    await fixture.whenStable();

    expect(fixture.componentInstance.defaultMarketId).toBe(marketId);
  });

  it('does not preselect a market when no default is set', () => {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush(markets);

    httpTesting.expectNone(`/markets/${marketId}/instruments`);
    httpTesting.expectNone(`/markets/${otherMarketId}/instruments`);
  });

  it('still shows the picker when settings fail to load', () => {
    httpTesting.expectOne('/auth/settings').flush('error', { status: 500, statusText: 'Server Error' });
    fixture.detectChanges();

    expect(fixture.nativeElement.querySelector('app-instrument-picker')).not.toBeNull();
    httpTesting.expectOne('/markets').flush(markets);
    httpTesting.expectNone(`/markets/${marketId}/instruments`);
  });
});
