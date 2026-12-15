import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { Insights, bucketSeries, busiestDayCaption, busiestHourCaption, newCustomerCaption } from './insights';

describe('Insights', () => {
  let component: Insights;
  let fixture: ComponentFixture<Insights>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Insights],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();

    TestBed.inject(AuthService).selectedAccountId.set('analyst-1');
    fixture = TestBed.createComponent(Insights);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('shows the empty state when no data is returned', () => {
    const http = TestBed.inject(HttpTestingController);
    http.expectOne((r) => r.url === '/insights/daily-volume').flush({ labels: [], orderCount: [], amountsByCurrency: {} });
    expect(component.state).toBe('empty');
  });

  it('requests a single stock when one is selected and all stocks otherwise', () => {
    const http = TestBed.inject(HttpTestingController);
    const body = {
      labels: ['2026-01-01'],
      orderCount: [2],
      amountsByCurrency: { GBP: [7], USD: [5] },
      symbols: ['AAPL', 'MSFT'],
    };
    http.expectOne((r) => r.url === '/insights/daily-volume').flush(body);
    expect(component.symbols).toEqual(['AAPL', 'MSFT']);
    expect(component.volumeCurrencies).toEqual(['USD', 'GBP', 'INR']);
    expect(component.shownCurrencies).toEqual(['USD', 'GBP', 'INR']);
    expect(component.volumeRows).toEqual([
      { dateRange: '2026-01-01', amountsByCurrency: { USD: 5, GBP: 7, INR: 0 }, orders: 2 },
    ]);
    expect(component.chartData.datasets.map((dataset) => dataset.label)).toEqual(['Amount (USD)', 'Amount (GBP)', 'Amount (INR)', 'Orders']);
    expect(component.visibleVolumeCurrencies).toEqual(['USD', 'GBP', 'INR']);

    component.setCurrencyVisible('INR', false);
    expect(component.visibleVolumeCurrencies).toEqual(['USD', 'GBP']);
    expect(component.chartData.datasets[2].hidden).toBe(true);

    component.setSymbol('AAPL');
    http.expectOne((r) => r.url === '/insights/daily-volume' && r.params.get('symbol') === 'AAPL').flush(body);

    component.setSymbol('');
    http.expectOne((r) => r.url === '/insights/daily-volume' && !r.params.has('symbol')).flush(body);
  });

  it('loads buyer types for the selected stock independently of the volume chart', () => {
    const http = TestBed.inject(HttpTestingController);
    http.expectOne((r) => r.url === '/insights/daily-volume').flush({ labels: [], orderCount: [], amountsByCurrency: {}, symbols: [] });
    http
      .expectOne((r) => r.url === '/insights/buyer-types')
      .flush({ labels: ['2026-01-01'], newCustomers: [1], returningCustomers: [2], symbols: ['AAPL'] });
    expect(component.buyerState).toBe('ready');
    expect(component.buyerSymbols).toEqual(['AAPL']);
    expect(component.buyerRows).toEqual([{ dateRange: '2026-01-01', newCustomers: 1, returningCustomers: 2 }]);

    component.setBuyerSymbol('AAPL');
    http.expectOne((r) => r.url === '/insights/buyer-types' && r.params.get('symbol') === 'AAPL').flush({
      labels: [],
      newCustomers: [],
      returningCustomers: [],
      symbols: [],
    });
    expect(component.buyerState).toBe('empty');
    http.expectNone((r) => r.url === '/insights/daily-volume');
  });

  it('requests trading hours for the selected market only', () => {
    const http = TestBed.inject(HttpTestingController);
    const body = { labels: ['09:00'], orderCount: [3], markets: ['US', 'UK'] };
    http.expectOne((r) => r.url === '/insights/trading-hours' && !r.params.has('market')).flush(body);
    expect(component.hoursState).toBe('ready');
    expect(component.hoursMarkets).toEqual(['US', 'UK']);
    expect(component.hoursRows).toEqual([{ hour: '09:00', orders: 3 }]);

    component.setHoursMarket('UK');
    http.expectOne((r) => r.url === '/insights/trading-hours' && r.params.get('market') === 'UK').flush(body);
  });

  it('identifies the selected account on every insights request', () => {
    const http = TestBed.inject(HttpTestingController);
    for (const path of ['daily-volume', 'buyer-types', 'trading-hours']) {
      http.expectOne((r) => r.url === `/insights/${path}` && r.params.get('accountId') === 'analyst-1').flush({
        labels: [],
        orderCount: [],
        amountsByCurrency: {},
        newCustomers: [],
        returningCustomers: [],
        symbols: [],
        markets: [],
      });
    }
    http.expectOne((r) => r.url === '/insights/freshness' && r.params.get('accountId') === 'analyst-1').flush({
      lastSuccessfulSync: '2026-12-14T12:00:00+00:00',
      rowCounts: { order_events: 10 },
    });
    expect(component.freshnessMessage).toContain('Analyst data last refreshed');
  });
});

describe('bucketSeries', () => {
  const dates = (n: number) =>
    Array.from({ length: n }, (_, i) => new Date(Date.UTC(2026, 0, 1 + i)).toISOString().slice(0, 10));

  it('keeps 7 days daily', () => {
    const labels = dates(8);
    const result = bucketSeries(labels, [labels.map(() => 1)], 7);
    expect(result.labels).toEqual(labels);
    expect(result.series[0]).toEqual(labels.map(() => 1));
  });

  it('groups 30 days into 10 three-day buckets ending on the last day', () => {
    const labels = dates(31);
    const values = labels.map((_, i) => i);
    const result = bucketSeries(labels, [values], 30);
    expect(result.labels.length).toBe(10);
    // The oldest leftover day is dropped, so buckets start on day index 1 and end on index 30.
    expect(result.labels[0]).toBe(labels[1]);
    expect(result.ranges[0]).toBe(`${labels[1]} – ${labels[3]}`);
    expect(result.ranges[9]).toBe(`${labels[28]} – ${labels[30]}`);
    expect(result.series[0][0]).toBe(1 + 2 + 3);
    expect(result.series[0][9]).toBe(28 + 29 + 30);
  });

  it('groups 90 days into 10 nine-day buckets and sums every series', () => {
    const labels = dates(91);
    const result = bucketSeries(labels, [labels.map(() => 2), labels.map(() => 0.5)], 90);
    expect(result.labels.length).toBe(10);
    expect(result.series[0]).toEqual(Array(10).fill(18));
    expect(result.series[1]).toEqual(Array(10).fill(4.5));
  });

  it('shows 10 points on the volume chart when 30 days are selected', () => {
    TestBed.configureTestingModule({
      imports: [Insights],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    });
    const http = TestBed.inject(HttpTestingController);
    const fixture = TestBed.createComponent(Insights);
    fixture.detectChanges();
    const component = fixture.componentInstance;
    const labels = dates(31);
    const body = { labels, orderCount: labels.map(() => 1), amountsByCurrency: { USD: labels.map(() => 10) }, symbols: [] };
    http.expectOne((r) => r.url === '/insights/daily-volume').flush(body);
    expect(component.chartData.labels?.length).toBe(10);
    expect(component.chartData.datasets[3].data).toEqual(Array(10).fill(3));
    http.match(() => true);
  });
});

describe('report captions', () => {
  it('names the busiest day with its order count and any ties', () => {
    const labels = ['2026-12-01', '2026-12-02', '2026-12-03'];
    expect(busiestDayCaption(labels, [1, 5, 2], 'AAPL', 30)).toBe(
      'Most active order day for AAPL in the last 30 days: 2026-12-02, with 5 orders.',
    );
    expect(busiestDayCaption(labels, [4, 1, 4], 'All stocks', 7)).toContain('for all stocks in the last 7 days: 2026-12-01, with 4 orders (tied with 1 other day)');
    expect(busiestDayCaption(labels, [0, 0, 0], 'AAPL', 7)).toBe('No orders for AAPL in the last 7 days.');
  });

  it('gives the share of new customers among distinct buyers', () => {
    expect(newCustomerCaption(1, 3, 'AAPL', 30)).toBe(
      '33.3% of customers who bought AAPL in the last 30 days were new (1 of 3 buyers made their first-ever purchase of AAPL in this period).',
    );
    expect(newCustomerCaption(2, 4, 'All stocks', 30)).toContain('50% of buyers in the last 30 days were new');
    expect(newCustomerCaption(0, 0, 'AAPL', 30)).toBe('No buy orders for AAPL in the last 30 days.');
  });

  it('gives the busiest hour as a UTC range, wrapping at midnight', () => {
    const labels = Array.from({ length: 24 }, (_, h) => `${String(h).padStart(2, '0')}:00`);
    const counts = labels.map((_, h) => (h === 23 ? 6 : 1));
    expect(busiestHourCaption(labels, counts, 30)).toBe(
      'Most active trading time across all markets in the last 30 days: 23:00–00:00 UTC, with 6 orders.',
    );
  });
});
