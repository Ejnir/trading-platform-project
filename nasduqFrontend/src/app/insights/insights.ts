import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { ChartConfiguration } from 'chart.js';
import { BaseChartDirective, provideCharts, withDefaultRegisterables } from 'ng2-charts';
import { Footer } from '../footer/footer';
import { AuthService } from '../auth/auth.service';

interface DailyVolume {
  labels: string[];
  orderCount: number[];
  totalAmount: number[];
  symbols: string[];
}

interface BuyerTypes {
  labels: string[];
  newCustomers: number[];
  returningCustomers: number[];
  symbols: string[];
}

interface TradingHours {
  labels: string[];
  orderCount: number[];
  markets: string[];
}

// Same palette as the dashboard's portfolio chart: success green, plus the theme's secondary gold.
const GREEN = '#198754';
const GREEN_FILL = 'rgba(25,135,84,.15)';
const GOLD = '#dbca72';

// Rendering the canvas at least 2x keeps the small axis text sharp on standard-density screens and when scaled.
const SHARP_PIXEL_RATIO = Math.max(2, window.devicePixelRatio || 1);

// Grid and label colours follow the Bootstrap theme variables, as the dashboard chart does.
function themeColors(): { grid: string; text: string } {
  const style = getComputedStyle(document.documentElement);
  const read = (name: string, fallback: string) => style.getPropertyValue(name).trim() || fallback;
  return { grid: read('--bs-border-color', '#dee2e6'), text: read('--bs-secondary-color', '#6c757d') };
}

export const BUCKET_COUNT = 10;

export interface BucketedSeries {
  labels: string[];
  ranges: string[];
  series: number[][];
}

// Sums daily points into at most BUCKET_COUNT buckets (30 days -> 3 days each, 90 days -> 9) so the x axis stays
// readable. Buckets end today; the oldest leftover days beyond the window are dropped. 7 days stays daily.
export function bucketSeries(labels: string[], series: number[][], days: number): BucketedSeries {
  const size = Math.max(1, Math.floor(days / BUCKET_COUNT));
  if (size === 1) {
    return { labels, ranges: labels, series };
  }
  const start = Math.max(0, labels.length - size * BUCKET_COUNT);
  const labelOut: string[] = [];
  const ranges: string[] = [];
  const seriesOut: number[][] = series.map(() => []);
  for (let i = start; i < labels.length; i += size) {
    const end = Math.min(i + size, labels.length) - 1;
    labelOut.push(labels[i]);
    ranges.push(end > i ? `${labels[i]} – ${labels[end]}` : labels[i]);
    series.forEach((values, index) => {
      seriesOut[index].push(Math.round(values.slice(i, end + 1).reduce((a, b) => a + b, 0) * 100) / 100);
    });
  }
  return { labels: labelOut, ranges, series: seriesOut };
}

function axis(title: string, colors: { grid: string; text: string }) {
  return {
    grid: { color: colors.grid },
    border: { color: colors.text },
    ticks: { color: colors.text, font: { size: 10 } },
    title: { display: true, text: title, color: colors.text, font: { size: 10 } },
  };
}

@Component({
  imports: [BaseChartDirective, Footer],
  providers: [provideCharts(withDefaultRegisterables())],
  selector: 'app-insights',
  styleUrl: './insights.css',
  templateUrl: './insights.html',
})
export class Insights implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);

  // The backend only serves insights to analyst accounts, identified by the selected account.
  private get accountId(): string {
    return this.auth.selectedAccountId() ?? '';
  }

  readonly dayOptions = [7, 30, 90];
  days = 30;
  symbols: string[] = [];
  symbol = '';
  state: 'loading' | 'ready' | 'empty' | 'error' = 'loading';

  chartData: ChartConfiguration<'line'>['data'] = { labels: [], datasets: [] };
  private readonly colors = themeColors();

  private volumeRanges: string[] = [];
  private buyerRanges: string[] = [];

  readonly chartOptions: ChartConfiguration<'line'>['options'] = {
    responsive: true,
    maintainAspectRatio: false,
    devicePixelRatio: SHARP_PIXEL_RATIO,
    plugins: {
      legend: { labels: { color: this.colors.text, font: { size: 10 } } },
      tooltip: { callbacks: { title: (items) => this.volumeRanges[items[0].dataIndex] ?? '' } },
    },
    scales: {
      x: { type: 'category', ...axis('Date', this.colors), ticks: { color: this.colors.text, font: { size: 10 }, autoSkip: false, minRotation: 0, maxRotation: 45 } },
      amount: { type: 'linear', position: 'left', ...axis('Total amount', this.colors) },
      count: {
        type: 'linear',
        position: 'right',
        ...axis('Orders', this.colors),
        grid: { drawOnChartArea: false },
        ticks: { color: this.colors.text, font: { size: 10 }, precision: 0 },
      },
    },
  };

  buyerDays = 30;
  buyerSymbols: string[] = [];
  buyerSymbol = '';
  buyerState: 'loading' | 'ready' | 'empty' | 'error' = 'loading';

  buyerChartData: ChartConfiguration<'bar'>['data'] = { labels: [], datasets: [] };
  readonly buyerChartOptions: ChartConfiguration<'bar'>['options'] = {
    responsive: true,
    maintainAspectRatio: false,
    devicePixelRatio: SHARP_PIXEL_RATIO,
    plugins: {
      legend: { labels: { color: this.colors.text, font: { size: 10 } } },
      tooltip: { callbacks: { title: (items) => this.buyerRanges[items[0].dataIndex] ?? '' } },
    },
    scales: {
      x: { type: 'category', ...axis('Date', this.colors), ticks: { color: this.colors.text, font: { size: 10 }, autoSkip: false, minRotation: 0, maxRotation: 45 } },
      y: { type: 'linear', beginAtZero: true, ...axis('Buyers', this.colors), ticks: { color: this.colors.text, font: { size: 10 }, precision: 0 } },
    },
  };

  hoursDays = 30;
  hoursMarkets: string[] = [];
  hoursMarket = '';
  hoursState: 'loading' | 'ready' | 'empty' | 'error' = 'loading';

  hoursChartData: ChartConfiguration<'bar'>['data'] = { labels: [], datasets: [] };
  readonly hoursChartOptions: ChartConfiguration<'bar'>['options'] = {
    responsive: true,
    maintainAspectRatio: false,
    devicePixelRatio: SHARP_PIXEL_RATIO,
    plugins: { legend: { labels: { color: this.colors.text, font: { size: 10 } } } },
    scales: {
      x: { type: 'category', ...axis('Hour of day (UTC)', this.colors), ticks: { color: this.colors.text, font: { size: 10 }, autoSkip: false, minRotation: 45, maxRotation: 90 } },
      y: { type: 'linear', beginAtZero: true, ...axis('Orders', this.colors), ticks: { color: this.colors.text, font: { size: 10 }, precision: 0 } },
    },
  };

  ngOnInit(): void {
    this.load();
    this.loadBuyers();
    this.loadHours();
  }

  setHoursDays(days: number): void {
    this.hoursDays = days;
    this.loadHours();
  }

  setHoursMarket(market: string): void {
    this.hoursMarket = market;
    this.loadHours();
  }

  private loadHours(): void {
    this.hoursState = 'loading';
    const params: Record<string, string | number> = { accountId: this.accountId, days: this.hoursDays };
    if (this.hoursMarket) {
      params['market'] = this.hoursMarket;
    }
    this.http.get<TradingHours>('/insights/trading-hours', { params }).subscribe({
      next: (data) => {
        this.hoursMarkets = data.markets ?? [];
        this.hoursChartData = { labels: data.labels, datasets: [{ label: 'Orders', data: data.orderCount, backgroundColor: GREEN }] };
        this.hoursState = data.labels.length ? 'ready' : 'empty';
        this.cdr.markForCheck();
      },
      error: () => {
        this.hoursState = 'error';
        this.cdr.markForCheck();
      },
    });
  }

  setBuyerDays(days: number): void {
    this.buyerDays = days;
    this.loadBuyers();
  }

  setBuyerSymbol(symbol: string): void {
    this.buyerSymbol = symbol;
    this.loadBuyers();
  }

  private loadBuyers(): void {
    this.buyerState = 'loading';
    const params: Record<string, string | number> = { accountId: this.accountId, days: this.buyerDays };
    if (this.buyerSymbol) {
      params['symbol'] = this.buyerSymbol;
    }
    this.http.get<BuyerTypes>('/insights/buyer-types', { params }).subscribe({
      next: (data) => {
        this.buyerSymbols = data.symbols ?? [];
        const buckets = bucketSeries(data.labels, [data.newCustomers, data.returningCustomers], this.buyerDays);
        this.buyerRanges = buckets.ranges;
        this.buyerChartData = {
          labels: buckets.labels,
          datasets: [
            { label: 'New customers', data: buckets.series[0], backgroundColor: GREEN },
            { label: 'Returning customers', data: buckets.series[1], backgroundColor: GOLD },
          ],
        };
        this.buyerState = data.labels.length ? 'ready' : 'empty';
        this.cdr.markForCheck();
      },
      error: () => {
        this.buyerState = 'error';
        this.cdr.markForCheck();
      },
    });
  }

  setDays(days: number): void {
    this.days = days;
    this.load();
  }

  setSymbol(symbol: string): void {
    this.symbol = symbol;
    this.load();
  }

  private load(): void {
    this.state = 'loading';
    const params: Record<string, string | number> = { accountId: this.accountId, days: this.days };
    if (this.symbol) {
      params['symbol'] = this.symbol;
    }
    this.http.get<DailyVolume>('/insights/daily-volume', { params }).subscribe({
      next: (data) => {
        this.symbols = data.symbols ?? [];
        const buckets = bucketSeries(data.labels, [data.totalAmount, data.orderCount], this.days);
        this.volumeRanges = buckets.ranges;
        this.chartData = {
          labels: buckets.labels,
          datasets: [
            {
              label: 'Total amount',
              data: buckets.series[0],
              yAxisID: 'amount',
              borderColor: GREEN,
              backgroundColor: GREEN_FILL,
              fill: true,
              borderWidth: 2,
              pointRadius: 0,
              pointHitRadius: 8,
            },
            {
              label: 'Orders',
              data: buckets.series[1],
              yAxisID: 'count',
              borderColor: GOLD,
              backgroundColor: GOLD,
              borderWidth: 2,
              pointRadius: 0,
              pointHitRadius: 8,
            },
          ],
        };
        this.state = data.labels.length ? 'ready' : 'empty';
        this.cdr.markForCheck();
      },
      error: () => {
        this.state = 'error';
        this.cdr.markForCheck();
      },
    });
  }
}
