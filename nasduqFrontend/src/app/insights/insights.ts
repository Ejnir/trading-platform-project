import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { Chart, ChartConfiguration } from 'chart.js';
import { firstValueFrom } from 'rxjs';
import { BaseChartDirective, provideCharts, withDefaultRegisterables } from 'ng2-charts';
import { Footer } from '../footer/footer';
import { AuthService } from '../auth/auth.service';
import { StockSelect } from './stock-select';

interface DailyVolume {
  labels: string[];
  orderCount: number[];
  amountsByCurrency: Record<string, number[]>;
  symbols: string[];
}

interface BuyerTypes {
  labels: string[];
  newCustomers: number[];
  returningCustomers: number[];
  symbols: string[];
  buyers: number;
  newBuyers: number;
}

interface TradingHours {
  labels: string[];
  orderCount: number[];
  markets: string[];
}

interface MirrorFreshness {
  lastSuccessfulSync: string | null;
  rowCounts: Record<string, number>;
}

// Same palette as the dashboard's portfolio chart: success green, plus the theme's secondary gold.
const GREEN = '#198754';
const GOLD = '#dbca72';
const CURRENCY_COLORS = [GREEN, '#0d6efd', '#6f42c1', '#dc3545', '#20c997', '#fd7e14'];
const SUPPORTED_CURRENCIES = ['USD', 'GBP', 'INR'];

// Rendering the canvas at least 2x keeps the small axis text sharp on standard-density screens and when scaled.
const SHARP_PIXEL_RATIO = Math.max(2, window.devicePixelRatio || 1);

// Grid and label colours follow the Bootstrap theme variables, as the dashboard chart does.
function themeColors(): { grid: string; text: string } {
  const style = getComputedStyle(document.documentElement);
  const read = (name: string, fallback: string) => style.getPropertyValue(name).trim() || fallback;
  return { grid: read('--bs-border-color', '#dee2e6'), text: read('--bs-secondary-color', '#6c757d') };
}

const REPORT_CHART_WIDTH = 760;
const REPORT_CHART_HEIGHT = 320;

export const BUCKET_COUNT = 10;

// Index of the highest value (earliest on a tie) and how many other entries share it; null when nothing is above 0.
function peak(counts: number[]): { index: number; ties: number } | null {
  const max = Math.max(0, ...counts);
  if (max === 0) {
    return null;
  }
  return { index: counts.indexOf(max), ties: counts.filter((c) => c === max).length - 1 };
}

const plural = (n: number, word: string) => `${n} ${word}${n === 1 ? '' : 's'}`;
const tieNote = (ties: number, unit: string) => (ties ? ` (tied with ${plural(ties, `other ${unit}`)})` : '');

const ALL_STOCKS = 'All stocks';
const stockName = (stock: string) => (stock === ALL_STOCKS ? 'all stocks' : stock);

export function busiestDayCaption(labels: string[], counts: number[], stock: string, days: number): string {
  const top = peak(counts);
  return top
    ? `Most active order day for ${stockName(stock)} in the last ${days} days: ${labels[top.index]}, with ${plural(counts[top.index], 'order')}${tieNote(top.ties, 'day')}.`
    : `No orders for ${stockName(stock)} in the last ${days} days.`;
}

export function newCustomerCaption(newBuyers: number, buyers: number, stock: string, days: number): string {
  if (!buyers) {
    return `No buy orders for ${stockName(stock)} in the last ${days} days.`;
  }
  const percent = Math.round((newBuyers / buyers) * 1000) / 10;
  const allStocks = stock === ALL_STOCKS;
  const detail =
    allStocks
      ? `${newBuyers} of ${buyers} buyer and stock pairs were a first-ever purchase of that stock`
      : `${newBuyers} of ${plural(buyers, 'buyer')} made their first-ever purchase of ${stock} in this period`;
  const who = allStocks ? 'buyers' : `customers who bought ${stock}`;
  return `${percent}% of ${who} in the last ${days} days were new (${detail}).`;
}

export function busiestHourCaption(labels: string[], counts: number[], days: number): string {
  const top = peak(counts);
  if (!top) {
    return `No orders in the last ${days} days.`;
  }
  const start = labels[top.index];
  const end = `${String((top.index + 1) % 24).padStart(2, '0')}:00`;
  return `Most active trading time across all markets in the last ${days} days: ${start}–${end} UTC, with ${plural(counts[top.index], 'order')}${tieNote(top.ties, 'hour')}.`;
}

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
  imports: [BaseChartDirective, Footer, StockSelect],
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
  volumeCurrencies = [...SUPPORTED_CURRENCIES];
  shownCurrencies = [...SUPPORTED_CURRENCIES];
  volumeRows: { dateRange: string; amountsByCurrency: Record<string, number>; orders: number }[] = [];
  private readonly colors = themeColors();

  private volumeRanges: string[] = [];
  private buyerRanges: string[] = [];

  get visibleVolumeCurrencies(): string[] {
    return this.volumeCurrencies.filter((currency) => this.shownCurrencies.includes(currency));
  }

  setCurrencyVisible(currency: string, visible: boolean): void {
    this.shownCurrencies = visible
      ? [...new Set([...this.shownCurrencies, currency])]
      : this.shownCurrencies.filter((shown) => shown !== currency);
    this.chartData = {
      ...this.chartData,
      datasets: this.chartData.datasets.map((dataset) =>
        typeof dataset.label === 'string' && dataset.label.startsWith('Amount (')
          ? { ...dataset, hidden: !this.shownCurrencies.includes(dataset.label.slice(8, -1)) }
          : dataset,
      ),
    };
  }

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
      amount: { type: 'linear', position: 'left', ...axis('Order amount (by currency)', this.colors) },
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
  buyerRows: { dateRange: string; newCustomers: number; returningCustomers: number }[] = [];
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
  hoursRows: { hour: string; orders: number }[] = [];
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

  reportDays = 30;
  reportSymbol = '';
  reportBusy = false;
  reportError = false;
  freshnessMessage = 'Checking analyst data freshness…';

  async generateReport(): Promise<void> {
    if (this.reportBusy) {
      return;
    }
    this.reportBusy = true;
    this.reportError = false;
    try {
      const base: Record<string, string | number> = { accountId: this.accountId, days: this.reportDays };
      const stockParams = this.reportSymbol ? { ...base, symbol: this.reportSymbol } : base;
      const [volume, buyers, hours] = await Promise.all([
        firstValueFrom(this.http.get<DailyVolume>('/insights/daily-volume', { params: stockParams })),
        firstValueFrom(this.http.get<BuyerTypes>('/insights/buyer-types', { params: stockParams })),
        firstValueFrom(this.http.get<TradingHours>('/insights/trading-hours', { params: base })),
      ]);

      const volumeCurrencies = this.visibleVolumeCurrencies;
      const volumeSeries = volumeCurrencies.map(
        (currency) => volume.amountsByCurrency?.[currency] ?? Array(volume.labels.length).fill(0),
      );
      const volumeBuckets = bucketSeries(volume.labels, [...volumeSeries, volume.orderCount], this.reportDays);
      const orderSeriesIndex = volumeCurrencies.length;
      const buyerBuckets = bucketSeries(buyers.labels, [buyers.newCustomers, buyers.returningCustomers], this.reportDays);
      const text = '#333333';
      const grid = '#dee2e6';
      const scale = (title: string, extra: object = {}) => ({
        grid: { color: grid },
        ticks: { color: text, font: { size: 10 } },
        title: { display: true, text: title, color: text, font: { size: 10 } },
        ...extra,
      });
      const common = { responsive: false, animation: false as const, devicePixelRatio: 2, plugins: { legend: { labels: { color: text } } } };

      const volumeImage = this.renderChart({
        type: 'line',
        data: {
          labels: volumeBuckets.labels,
          datasets: [
            ...volumeCurrencies.map((currency, index) => ({
              label: `Amount (${currency})`,
              data: volumeBuckets.series[index],
              yAxisID: 'amount' as const,
              borderColor: CURRENCY_COLORS[SUPPORTED_CURRENCIES.indexOf(currency) % CURRENCY_COLORS.length],
              backgroundColor: CURRENCY_COLORS[SUPPORTED_CURRENCIES.indexOf(currency) % CURRENCY_COLORS.length],
              borderWidth: 2,
              pointRadius: 0,
            })),
            { label: 'Orders', data: volumeBuckets.series[orderSeriesIndex], yAxisID: 'count', borderColor: GOLD, backgroundColor: GOLD, borderWidth: 2, pointRadius: 0 },
          ],
        },
        options: {
          ...common,
          scales: {
            x: scale('Date', { type: 'category' }),
            amount: scale('Order amount (by currency)', { type: 'linear', position: 'left' }),
            count: scale('Orders', { type: 'linear', position: 'right', grid: { drawOnChartArea: false } }),
          },
        },
      });
      const buyersImage = this.renderChart({
        type: 'bar',
        data: {
          labels: buyerBuckets.labels,
          datasets: [
            { label: 'New customers', data: buyerBuckets.series[0], backgroundColor: GREEN },
            { label: 'Returning customers', data: buyerBuckets.series[1], backgroundColor: GOLD },
          ],
        },
        options: { ...common, scales: { x: scale('Date', { type: 'category' }), y: scale('Buyers', { type: 'linear', beginAtZero: true }) } },
      });
      const hoursImage = this.renderChart({
        type: 'bar',
        data: { labels: hours.labels, datasets: [{ label: 'Orders', data: hours.orderCount, backgroundColor: GREEN }] },
        options: { ...common, scales: { x: scale('Hour of day (UTC)', { type: 'category' }), y: scale('Orders', { type: 'linear', beginAtZero: true }) } },
      });

      const { jsPDF } = await import('jspdf');
      const pdf = new jsPDF({ unit: 'pt', format: 'a4' });
      const width = pdf.internal.pageSize.getWidth();
      const margin = 40;
      const chartWidth = width - margin * 2;
      const chartHeight = chartWidth * (REPORT_CHART_HEIGHT / REPORT_CHART_WIDTH);
      const stock = this.reportSymbol || 'All stocks';

      pdf.setFontSize(20);
      pdf.text('Insights report', margin, 50);
      pdf.setFontSize(10);
      pdf.text(`Generated ${new Date().toLocaleString()}`, margin, 68);
      pdf.text(`Period: last ${this.reportDays} days  |  Stock: ${stock}`, margin, 82);

      // Draws a heading, the chart (or an empty message) and a one-line description below it; returns the next y.
      const section = (title: string, y: number, image: string | null, empty: string, caption: string) => {
        pdf.setFontSize(13);
        pdf.text(title, margin, y);
        if (!image) {
          pdf.setFontSize(10);
          pdf.text(empty, margin, y + 24);
          return y + 24 + 30;
        }
        pdf.addImage(image, 'PNG', margin, y + 10, chartWidth, chartHeight);
        pdf.setFontSize(10);
        const lines = pdf.splitTextToSize(caption, chartWidth) as string[];
        pdf.text(lines, margin, y + 10 + chartHeight + 16);
        return y + 10 + chartHeight + 16 + lines.length * 12 + 24;
      };
      const buyersY = section(
        `Daily order volume (${stock})`,
        115,
        volume.labels.length ? volumeImage : null,
        'No orders in this period.',
        busiestDayCaption(volume.labels, volume.orderCount, stock, this.reportDays),
      );
      section(
        `New vs returning buyers (${stock})`,
        buyersY,
        buyers.labels.length ? buyersImage : null,
        'No buy orders in this period.',
        newCustomerCaption(buyers.newBuyers, buyers.buyers, stock, this.reportDays),
      );
      pdf.addPage();
      section(
        'Most active trading times (all markets)',
        50,
        hours.labels.length ? hoursImage : null,
        'No orders in this period.',
        busiestHourCaption(hours.labels, hours.orderCount, this.reportDays),
      );

      pdf.save(`insights-report-${stock.replace(/\s+/g, '-').toLowerCase()}-${this.reportDays}d.pdf`);
    } catch {
      this.reportError = true;
    } finally {
      this.reportBusy = false;
      this.cdr.markForCheck();
    }
  }

  // Draws a chart on a detached canvas with a white background and returns it as a PNG data URL.
  private renderChart(config: ChartConfiguration): string {
    const canvas = document.createElement('canvas');
    canvas.width = REPORT_CHART_WIDTH;
    canvas.height = REPORT_CHART_HEIGHT;
    const background = {
      id: 'reportBackground',
      beforeDraw: (chart: Chart) => {
        const ctx = chart.ctx;
        ctx.save();
        ctx.fillStyle = '#ffffff';
        ctx.fillRect(0, 0, chart.width, chart.height);
        ctx.restore();
      },
    };
    const chart = new Chart(canvas, { ...config, plugins: [background] });
    const image = canvas.toDataURL('image/png');
    chart.destroy();
    return image;
  }

  ngOnInit(): void {
    this.loadFreshness();
    this.load();
    this.loadBuyers();
    this.loadHours();
  }

  private loadFreshness(): void {
    this.http.get<MirrorFreshness>('/insights/freshness', { params: { accountId: this.accountId } }).subscribe({
      next: (data) => {
        this.freshnessMessage = data.lastSuccessfulSync
          ? `Analyst data last refreshed ${new Intl.DateTimeFormat(undefined, {
              dateStyle: 'medium',
              timeStyle: 'short',
              timeZone: 'UTC',
            }).format(new Date(data.lastSuccessfulSync))} UTC.`
          : 'The analyst data mirror has not completed its first refresh yet.';
        this.cdr.markForCheck();
      },
      error: () => {
        this.freshnessMessage = 'Analyst data refresh status is unavailable.';
        this.cdr.markForCheck();
      },
    });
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
        this.hoursRows = data.labels.map((hour, i) => ({ hour, orders: data.orderCount[i] ?? 0 }));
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
        this.buyerRows = buckets.ranges.map((dateRange, i) => ({
          dateRange,
          newCustomers: buckets.series[0][i] ?? 0,
          returningCustomers: buckets.series[1][i] ?? 0,
        }));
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
        this.volumeCurrencies = [...SUPPORTED_CURRENCIES];
        const amountSeries = this.volumeCurrencies.map(
          (currency) => data.amountsByCurrency?.[currency] ?? Array(data.labels.length).fill(0),
        );
        const buckets = bucketSeries(data.labels, [...amountSeries, data.orderCount], this.days);
        this.volumeRanges = buckets.ranges;
        this.volumeRows = buckets.ranges.map((dateRange, i) => ({
          dateRange,
          amountsByCurrency: Object.fromEntries(
            this.volumeCurrencies.map((currency, index) => [currency, buckets.series[index][i] ?? 0]),
          ),
          orders: buckets.series[this.volumeCurrencies.length]?.[i] ?? 0,
        }));
        this.chartData = {
          labels: buckets.labels,
          datasets: [
            ...this.volumeCurrencies.map((currency, index) => ({
              label: `Amount (${currency})`,
              data: buckets.series[index],
              yAxisID: 'amount' as const,
              borderColor: CURRENCY_COLORS[index % CURRENCY_COLORS.length],
              backgroundColor: CURRENCY_COLORS[index % CURRENCY_COLORS.length],
              hidden: !this.shownCurrencies.includes(currency),
              borderWidth: 2,
              pointRadius: 0,
              pointHitRadius: 8,
            })),
            {
              label: 'Orders',
              data: buckets.series[this.volumeCurrencies.length],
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
