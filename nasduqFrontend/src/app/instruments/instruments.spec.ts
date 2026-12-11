import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter, Router } from '@angular/router';
import { Instruments } from './instruments';

// Chart.js needs real layout, which the test DOM lacks.
vi.mock('chart.js', () => ({
  Chart: class {
    static register = vi.fn();
    data = {};
    options = {};
    update = vi.fn();
    destroy = vi.fn();
  },
  CategoryScale: {},
  Filler: {},
  Legend: {},
  LineController: {},
  LineElement: {},
  LinearScale: {},
  PointElement: {},
  Tooltip: {},
}));

describe('Instruments', () => {
  let fixture: ComponentFixture<Instruments>;
  let httpTesting: HttpTestingController;
  const marketId = 'a0a80123-4567-489a-8abc-1234567890ab';
  const otherMarketId = 'b0a80123-4567-489a-8abc-1234567890ab';
  const fxMarketId = 'f0a80123-4567-489a-8abc-1234567890ab';
  const markets = [
    { marketId: otherMarketId, marketSymbol: 'UK' },
    { marketId, marketSymbol: 'US' },
    { marketId: fxMarketId, marketSymbol: 'FX' },
  ];
  const instruments = [
    { instrumentId: 'i1', symbol: 'AAA', exchangeName: 'NasDuq', companyName: 'Alpha', assetClass: 'EQUITY', currency: 'USD', latestPrice: 10 },
    { instrumentId: 'i2', symbol: 'BBB', exchangeName: 'NasDuq', companyName: 'Beta', assetClass: 'EQUITY', currency: 'USD', latestPrice: 20 },
  ];
  const el = () => fixture.nativeElement as HTMLElement;
  const rows = () => Array.from(el().querySelectorAll<HTMLElement>('.instrument-row'));
  const click = (node: Element | null | undefined) => {
    (node as HTMLElement).click();
    fixture.detectChanges();
  };

  async function openDefaultMarket(): Promise<void> {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    await fixture.whenStable();
    httpTesting.expectOne('/markets').flush(markets);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush(instruments);
    const priceRequest = httpTesting.expectOne((request) => request.url.endsWith('/instruments/prices'));
    expect(priceRequest.request.params.getAll('instrumentIds')).toEqual(['i1', 'i2']);
    priceRequest.flush({ i1: 11, i2: 21 });
    await fixture.whenStable();
    fixture.detectChanges();
  }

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

  it('waits for settings before showing the market list', () => {
    expect(el().querySelector('#market-select')).toBeNull();

    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    fixture.detectChanges();

    expect(el().querySelector('#market-select')).not.toBeNull();
    httpTesting.expectOne('/markets').flush(markets);
  });

  it('does not preselect a market when no default is set', () => {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    httpTesting.expectOne('/markets').flush(markets);

    httpTesting.expectNone(`/markets/${marketId}/instruments`);
    httpTesting.expectNone(`/markets/${otherMarketId}/instruments`);
  });

  it('hides FX from the market dropdown but retains the full markets response', async () => {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    await fixture.whenStable();
    httpTesting.expectOne('/markets').flush(markets);
    fixture.detectChanges();
    const options = Array.from(el().querySelectorAll('#market-select option')) as HTMLOptionElement[];

    expect(fixture.componentInstance.markets.some((market) => market.marketSymbol === 'FX')).toBe(true);
    expect(fixture.componentInstance.selectableMarkets.map((market) => market.marketSymbol)).toEqual(['UK', 'US']);
    expect(options.map((option) => option.textContent?.trim())).toEqual(['Choose a market', 'UK', 'US']);
  });

  it('still shows the page when settings fail to load', () => {
    httpTesting.expectOne('/auth/settings').flush('error', { status: 500, statusText: 'Server Error' });
    fixture.detectChanges();

    expect(el().querySelector('#market-select')).not.toBeNull();
    httpTesting.expectOne('/markets').flush(markets);
  });

  it('lists the default market instruments on the page and highlights the selected one', async () => {
    await openDefaultMarket();

    expect(rows()).toHaveLength(2);
    expect(rows()[0].querySelector('.result-price')?.textContent).toContain('11.00');
    click(rows()[1].querySelector('.row-main'));

    expect(rows()).toHaveLength(2);
    expect(rows()[1].classList).toContain('selected');
    expect(rows()[0].classList).not.toContain('selected');
    expect(el().querySelector('.selected-bar')?.textContent).toContain('BBB');
  });

  it('displays Indian exchange suffixes as labels while retaining the original ticker', async () => {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    await fixture.whenStable();
    httpTesting.expectOne('/markets').flush(markets);
    const indianInstruments = [
      { ...instruments[0], symbol: 'RELIANCE.NS' },
      { ...instruments[1], symbol: 'TCS.BO' },
    ];
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush(indianInstruments);
    const priceRequest = httpTesting.expectOne((request) => request.url.endsWith('/instruments/prices'));
    priceRequest.flush({ i1: 11, i2: 21 });
    await fixture.whenStable();
    fixture.detectChanges();

    expect(rows()[0].querySelector('.result-symbol')?.textContent?.trim()).toBe('RELIANCE (NSE)');
    expect(rows()[1].querySelector('.result-symbol')?.textContent?.trim()).toBe('TCS (BSE)');
    expect(fixture.componentInstance.instruments[0].symbol).toBe('RELIANCE.NS');
    expect(fixture.componentInstance.displaySymbol('TCS.BO')).toBe('TCS (BSE)');
  });

  it('loads live prices one page at a time', async () => {
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    await fixture.whenStable();
    httpTesting.expectOne('/markets').flush(markets);
    const manyInstruments = Array.from({ length: 30 }, (_, index) => ({
      ...instruments[0],
      instrumentId: `instrument-${index}`,
      symbol: `SYM${index}`,
    }));
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush(manyInstruments);
    const firstPagePrices = httpTesting.expectOne((request) => request.url.endsWith('/instruments/prices'));
    expect(firstPagePrices.request.params.getAll('instrumentIds')).toHaveLength(25);
    firstPagePrices.flush({});
    fixture.detectChanges();

    expect(rows()).toHaveLength(25);
    click(el().querySelector('[aria-label="Instrument pages"] button:last-child'));
    const secondPagePrices = httpTesting.expectOne((request) => request.url.endsWith('/instruments/prices'));
    expect(secondPagePrices.request.params.getAll('instrumentIds')).toHaveLength(5);
    secondPagePrices.flush({});
    fixture.detectChanges();
    expect(rows()).toHaveLength(5);
  });

  it('creates an order for the first charted instrument by default, or the chosen one', async () => {
    await openDefaultMarket();
    const router = TestBed.inject(Router);
    const navigate = vi.spyOn(router, 'navigate').mockResolvedValue(true);

    click(rows()[1].querySelector('.chart-toggle'));
    httpTesting.expectOne(`/markets/${marketId}/instruments/i2/candles`).flush([]);
    click(rows()[0].querySelector('.chart-toggle'));
    httpTesting.expectOne(`/markets/${marketId}/instruments/i1/candles`).flush([]);

    click(el().querySelector('.selected-bar button'));
    expect(navigate).toHaveBeenLastCalledWith(['/orders/new'], { queryParams: { instrumentId: 'i2', marketId } });

    fixture.componentInstance.orderTargetId = 'i1';
    click(el().querySelector('.selected-bar button'));
    expect(navigate).toHaveBeenLastCalledWith(['/orders/new'], { queryParams: { instrumentId: 'i1', marketId } });
  });

  it('adds, removes and resets charted instruments', async () => {
    await openDefaultMarket();
    expect(el().textContent).toContain('Add instruments to the chart to see their price history.');

    click(rows()[0].querySelector('.chart-toggle'));
    httpTesting.expectOne('/markets/' + marketId + '/instruments/i1/candles').flush([]);
    click(rows()[1].querySelector('.chart-toggle'));
    httpTesting.expectOne('/markets/' + marketId + '/instruments/i2/candles').flush([]);
    expect(el().querySelectorAll('.stock-chip')).toHaveLength(2);

    click(el().querySelector('.chip-remove'));
    expect(el().querySelectorAll('.stock-chip')).toHaveLength(1);
    expect(rows()[0].querySelector('.chart-toggle')?.textContent?.trim()).toBe('Add to chart');

    click(el().querySelector('.reset-chart'));
    expect(el().querySelectorAll('.stock-chip')).toHaveLength(0);
    expect(el().textContent).toContain('Add instruments to the chart to see their price history.');
  });
});
