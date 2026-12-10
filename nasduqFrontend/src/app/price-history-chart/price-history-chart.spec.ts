import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ChartSeries, PriceHistoryChart } from './price-history-chart';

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

@Component({
  imports: [PriceHistoryChart],
  template: '<app-price-history-chart [series]="series()" />',
})
class Host {
  readonly series = signal<ChartSeries[]>([]);
}

describe('PriceHistoryChart', () => {
  let fixture: ComponentFixture<Host>;
  let httpTesting: HttpTestingController;
  const today = new Date().toISOString().slice(0, 10);
  const series: ChartSeries = {
    instrumentId: 'i1',
    marketId: 'm1',
    label: 'ABC (EX)',
    currency: 'USD',
    latestPrice: 12,
    trades: [{ tradeDate: today, side: 'SELL', quantity: 1, amount: 12 }],
  };
  const url = '/markets/m1/instruments/i1/candles';
  const text = () => (fixture.nativeElement as HTMLElement).textContent ?? '';

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Host],
      providers: [provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();
    httpTesting = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Host);
    fixture.detectChanges();
  });

  afterEach(() => httpTesting.verify());

  it('prompts for a selection when there is no series', () => {
    expect(text()).toContain('Select an instrument to see its chart.');
  });

  it('loads candles for the series and shows the trade legend', async () => {
    fixture.componentInstance.series.set([series]);
    fixture.detectChanges();
    await fixture.whenStable();
    httpTesting.expectOne(url).flush([{ date: `${today}T00:00:00Z`, adjclose: 10 }]);
    await fixture.whenStable();
    fixture.detectChanges();

    expect(text()).not.toContain('No price history');
    expect(text()).toContain('◇ marks buys, △ marks sells.');
    expect((fixture.nativeElement as HTMLElement).querySelector('.card-hint [aria-hidden="true"]')?.textContent).toContain('marks buys, △ marks sells.');
    expect((fixture.nativeElement as HTMLElement).querySelector('canvas')?.getAttribute('aria-describedby')).toBe('price-history-chart-description');
    expect((fixture.nativeElement as HTMLElement).querySelector('details table')?.textContent).toContain('Sold 1 @ $12.00');
    expect((fixture.nativeElement as HTMLElement).querySelector('details table')?.textContent).toContain(today);
  });

  it('shows a message when there are no candles', async () => {
    fixture.componentInstance.series.set([series]);
    fixture.detectChanges();
    await fixture.whenStable();
    httpTesting.expectOne(url).flush([]);
    await fixture.whenStable();
    fixture.detectChanges();

    expect(text()).toContain('No price history is available for this range.');
  });

  it('shows a message when candles fail to load', async () => {
    fixture.componentInstance.series.set([series]);
    fixture.detectChanges();
    await fixture.whenStable();
    httpTesting.expectOne(url).flush('error', { status: 500, statusText: 'Server Error' });
    await fixture.whenStable();
    fixture.detectChanges();

    expect(text()).toContain('Could not load price history.');
  });
});
