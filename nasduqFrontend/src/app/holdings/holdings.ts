import { CurrencyPipe, DecimalPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import {
  ChangeDetectorRef,
  Component,
  ElementRef,
  OnDestroy,
  ViewChild,
  effect,
  inject,
} from '@angular/core';
import {
  CategoryScale,
  Chart,
  Filler,
  Legend,
  LineController,
  LineElement,
  LinearScale,
  PointElement,
  Tooltip,
} from 'chart.js';
import { catchError, forkJoin, of } from 'rxjs';
import { AuthService } from '../auth/auth.service';
import { Footer } from '../footer/footer';

Chart.register(LineController, LineElement, PointElement, LinearScale, CategoryScale, Filler, Tooltip, Legend);

interface HoldingRow {
  holdingId: string;
  instrumentId: string;
  marketId: string;
  instrumentSymbol: string;
  exchangeName: string;
  quantity: number;
  averageCost: number;
}

interface PriceRow {
  price: number;
  currency: string;
}

interface CandlePoint {
  date: string;
  adjclose: number;
}

type RangeKey = '1W' | '1M' | '3M' | '1Y';
type ChartMode = 'value' | 'percent';

interface OrderEventRow {
  instrumentId: string;
  tradeDate: string;
  status: string;
  amount: number;
  side: 'BUY' | 'SELL';
  quantity: number;
}

const RANGE_DAYS: Record<RangeKey, number> = { '1W': 7, '1M': 30, '3M': 91, '1Y': 366 };
const SERIES_COLORS = ['#368727', '#c9a227'];
const MAX_SELECTED = 2;

@Component({
  imports: [CurrencyPipe, DecimalPipe, Footer],
  selector: 'app-holdings',
  styleUrl: './holdings.css',
  templateUrl: './holdings.html',
})
export class Holdings implements OnDestroy {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);
  private readonly candleCache = new Map<string, CandlePoint[]>();
  private chart: Chart | null = null;
  private canvas?: ElementRef<HTMLCanvasElement>;
  private requestSeq = 0;

  readonly ranges: RangeKey[] = ['1W', '1M', '3M', '1Y'];

  isInvestor = false;
  loading = true;
  loadError = false;
  chartLoading = false;
  chartError = false;
  holdings: HoldingRow[] = [];
  buys: OrderEventRow[] = [];
  prices: Record<string, PriceRow> = {};
  selectedIds: string[] = [];
  range: RangeKey = '3M';
  mode: ChartMode = 'value';

  @ViewChild('chartCanvas')
  set chartCanvas(ref: ElementRef<HTMLCanvasElement> | undefined) {
    if (ref === this.canvas) {
      return;
    }
    this.canvas = ref;
    this.chart?.destroy();
    this.chart = null;
    if (ref) {
      this.renderChart();
    }
  }

  constructor() {
    effect(() => {
      const accountId = this.auth.selectedAccountId();
      const accounts = this.auth.accounts();
      const account = accounts.find((a) => a.accountId === accountId);
      this.isInvestor = account?.role === 'INVESTOR';
      if (accountId && this.isInvestor) {
        this.load(accountId);
      } else {
        this.requestSeq++;
        this.holdings = [];
        this.selectedIds = [];
        this.loading = accounts.length === 0 && this.auth.currentUser() !== null;
        this.cdr.markForCheck();
      }
    });
  }

  ngOnDestroy(): void {
    this.chart?.destroy();
  }

  get selectedHoldings(): HoldingRow[] {
    return this.selectedIds
      .map((id) => this.holdings.find((h) => h.instrumentId === id))
      .filter((h): h is HoldingRow => !!h);
  }

  label(holding: HoldingRow): string {
    return `${holding.instrumentSymbol} (${holding.exchangeName})`;
  }

  // Selected holdings priced in different currencies can only be compared as percent change.
  get mixedCurrencies(): boolean {
    const currencies = new Set(
      this.selectedHoldings.map((h) => this.prices[h.instrumentId]?.currency).filter((c): c is string => !!c),
    );
    return currencies.size > 1;
  }

  get effectiveMode(): ChartMode {
    return this.mixedCurrencies ? 'percent' : this.mode;
  }

  setMode(mode: ChartMode): void {
    this.mode = mode;
    this.renderChart();
  }

  isSelected(holding: HoldingRow): boolean {
    return this.selectedIds.includes(holding.instrumentId);
  }

  colorFor(holding: HoldingRow): string | null {
    const index = this.selectedIds.indexOf(holding.instrumentId);
    return index >= 0 ? SERIES_COLORS[index] : null;
  }

  toggle(holding: HoldingRow): void {
    const id = holding.instrumentId;
    if (this.selectedIds.includes(id)) {
      this.selectedIds = this.selectedIds.filter((x) => x !== id);
    } else {
      // A third pick replaces the oldest one.
      this.selectedIds = [...this.selectedIds, id].slice(-MAX_SELECTED);
    }
    this.loadSelectedCandles();
    this.cdr.markForCheck();
  }

  setRange(range: RangeKey): void {
    this.range = range;
    this.renderChart();
  }

  marketValue(holding: HoldingRow): number | null {
    const price = this.prices[holding.instrumentId];
    return price ? price.price * holding.quantity : null;
  }

  gainPercent(holding: HoldingRow): number | null {
    const price = this.prices[holding.instrumentId];
    return price && holding.averageCost > 0 ? (price.price / holding.averageCost - 1) * 100 : null;
  }

  private load(accountId: string): void {
    const seq = ++this.requestSeq;
    this.loading = true;
    this.loadError = false;
    this.holdings = [];
    this.buys = [];
    this.prices = {};
    this.selectedIds = [];
    this.cdr.markForCheck();

    forkJoin({
      holdings: this.http.get<HoldingRow[]>(`/accounts/${encodeURIComponent(accountId)}/holdings`),
      // Purchase history only adds markers and the default pick, so its failure is non-fatal.
      events: this.http
        .get<OrderEventRow[]>('/order-events', { params: { accountId } })
        .pipe(catchError(() => of<OrderEventRow[]>([]))),
    }).subscribe({
      next: ({ holdings, events }) => {
        if (seq !== this.requestSeq) {
          return;
        }
        this.holdings = holdings;
        this.buys = events
          .filter((e) => e.side === 'BUY' && e.status === 'FILLED')
          .sort((a, b) => b.tradeDate.localeCompare(a.tradeDate));
        this.loading = false;
        const latest = this.buys.find((e) => holdings.some((h) => h.instrumentId === e.instrumentId));
        this.selectedIds = [latest?.instrumentId ?? holdings[0]?.instrumentId].filter((id): id is string => !!id);
        this.loadPrices(seq);
        this.loadSelectedCandles();
        this.cdr.markForCheck();
      },
      error: () => {
        if (seq !== this.requestSeq) {
          return;
        }
        this.loading = false;
        this.loadError = true;
        this.cdr.markForCheck();
      },
    });
  }

  private loadPrices(seq: number): void {
    for (const holding of this.holdings) {
      this.http.get<PriceRow>(this.instrumentUrl(holding, 'price')).subscribe({
        next: (price) => {
          if (seq !== this.requestSeq) {
            return;
          }
          this.prices = { ...this.prices, [holding.instrumentId]: price };
          this.renderChart();
          this.cdr.markForCheck();
        },
        error: () => undefined,
      });
    }
  }

  private loadSelectedCandles(): void {
    const seq = this.requestSeq;
    const missing = this.selectedHoldings.filter((h) => !this.candleCache.has(h.instrumentId));
    this.chartError = false;
    if (missing.length === 0) {
      this.chartLoading = false;
      this.renderChart();
      return;
    }
    this.chartLoading = true;
    forkJoin(
      missing.map((h) =>
        this.http.get<CandlePoint[]>(this.instrumentUrl(h, 'candles')).pipe(catchError(() => of(null))),
      ),
    ).subscribe((results) => {
      results.forEach((candles, i) => {
        if (candles) {
          this.candleCache.set(missing[i].instrumentId, candles);
        } else if (seq === this.requestSeq) {
          this.chartError = true;
        }
      });
      if (seq !== this.requestSeq) {
        return;
      }
      this.chartLoading = false;
      this.renderChart();
      this.cdr.markForCheck();
    });
  }

  private instrumentUrl(holding: HoldingRow, suffix: 'price' | 'candles'): string {
    return `/markets/${encodeURIComponent(holding.marketId)}/instruments/${encodeURIComponent(holding.instrumentId)}/${suffix}`;
  }

  // Position value per day: close price times quantity held, ending at the live price.
  private seriesFor(holding: HoldingRow): Map<string, number> {
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - RANGE_DAYS[this.range]);
    const cutoffKey = cutoff.toISOString().slice(0, 10);
    const points = new Map<string, number>();
    for (const candle of this.candleCache.get(holding.instrumentId) ?? []) {
      const day = candle.date.slice(0, 10);
      if (day >= cutoffKey && candle.adjclose != null) {
        points.set(day, candle.adjclose * holding.quantity);
      }
    }
    const live = this.prices[holding.instrumentId];
    if (live && points.size > 0) {
      points.set(new Date().toISOString().slice(0, 10), live.price * holding.quantity);
    }
    return points;
  }

  private renderChart(): void {
    const canvas = this.canvas?.nativeElement;
    if (!canvas) {
      return;
    }
    const selected = this.selectedHoldings.filter((h) => this.candleCache.has(h.instrumentId));
    const percent = this.effectiveMode === 'percent';
    const series = selected.map((h) => {
      const points = this.seriesFor(h);
      if (!percent) {
        return points;
      }
      const base = [...points.entries()].sort(([a], [b]) => a.localeCompare(b))[0]?.[1];
      return new Map([...points].map(([day, v]) => [day, base ? (v / base - 1) * 100 : 0]));
    });
    const labels = [...new Set(series.flatMap((s) => [...s.keys()]))].sort();
    const markers = selected.map((h) => this.purchaseMarkers(h, labels));

    const dark = document.documentElement.getAttribute('data-bs-theme') === 'dark';
    const text = dark ? '#adb5bd' : '#566259';
    const grid = dark ? 'rgba(255, 255, 255, 0.07)' : 'rgba(30, 55, 32, 0.07)';
    const currency = this.prices[selected[0]?.instrumentId]?.currency ?? 'USD';
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency });
    const format = percent
      ? (v: number) => `${v >= 0 ? '+' : ''}${v.toFixed(2)}%`
      : (v: number) => money.format(v);
    const yTitle = percent ? 'Change since start of range' : 'Position value';

    const datasets = selected.map((holding, i) => {
      const color = this.colorFor(holding) ?? SERIES_COLORS[i];
      return {
        label: this.label(holding),
        data: labels.map((day) => series[i].get(day) ?? null),
        borderColor: color,
        backgroundColor: (ctx: { chart: Chart }) => {
          const { ctx: c, chartArea } = ctx.chart;
          if (!chartArea) {
            return 'transparent';
          }
          const gradient = c.createLinearGradient(0, chartArea.top, 0, chartArea.bottom);
          gradient.addColorStop(0, `${color}33`);
          gradient.addColorStop(1, `${color}00`);
          return gradient;
        },
        borderWidth: 2.5,
        fill: true,
        tension: 0.3,
        spanGaps: true,
        pointRadius: labels.map((_, idx) => (markers[i].has(idx) ? 7 : 0)),
        pointStyle: 'rectRot' as const,
        pointBackgroundColor: dark ? '#212529' : '#fff',
        pointBorderColor: color,
        pointBorderWidth: 3,
        pointHoverRadius: 6,
        pointHoverBackgroundColor: color,
        pointHoverBorderColor: dark ? '#212529' : '#fff',
        pointHoverBorderWidth: 2,
      };
    });

    if (!this.chart) {
      this.chart = new Chart(canvas, {
        type: 'line',
        data: { labels, datasets },
        options: this.options(text, grid, format, yTitle, markers),
      });
      return;
    }
    this.chart.data = { labels, datasets };
    this.chart.options = this.options(text, grid, format, yTitle, markers);
    this.chart.update();
  }

  // Maps chart label index to a purchase note; buys are snapped to the first plotted day on or after the trade.
  private purchaseMarkers(holding: HoldingRow, labels: string[]): Map<number, string[]> {
    const markers = new Map<number, string[]>();
    if (labels.length === 0) {
      return markers;
    }
    const currency = this.prices[holding.instrumentId]?.currency ?? 'USD';
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency });
    for (const buy of this.buys.filter((b) => b.instrumentId === holding.instrumentId)) {
      const day = buy.tradeDate.slice(0, 10);
      if (day < labels[0] || day > labels[labels.length - 1]) {
        continue;
      }
      const idx = labels.findIndex((l) => l >= day);
      const note = `Bought ${buy.quantity} @ ${money.format(buy.amount / buy.quantity)}`;
      markers.set(idx, [...(markers.get(idx) ?? []), note]);
    }
    return markers;
  }

  private options(
    text: string,
    grid: string,
    format: (v: number) => string,
    yTitle: string,
    markers: Map<number, string[]>[],
  ) {
    return {
      responsive: true,
      maintainAspectRatio: false,
      interaction: { mode: 'index' as const, intersect: false },
      plugins: {
        legend: {
          position: 'top' as const,
          align: 'end' as const,
          labels: {
            color: text,
            usePointStyle: true,
            boxWidth: 12,
            font: { weight: 600 as const },
            generateLabels: (chart: Chart) =>
              Chart.defaults.plugins.legend.labels.generateLabels(chart).map((item) => ({
                ...item,
                text: `\u00A0${item.text}`,
              })),
          },
        },
        tooltip: {
          padding: 12,
          cornerRadius: 10,
          backgroundColor: 'rgba(23, 36, 26, 0.94)',
          titleColor: '#d4f1cd',
          bodyColor: '#fff',
          callbacks: {
            afterLabel: (item: { datasetIndex: number; dataIndex: number }) =>
              markers[item.datasetIndex]?.get(item.dataIndex) ?? [],
            label: (item: { dataset: { label?: string }; parsed: { y: number | null } }) =>
              ` ${item.dataset.label}: ${format(item.parsed.y ?? 0)}`,
          },
        },
      },
      scales: {
        x: {
          grid: { display: false },
          border: { display: false },
          ticks: { color: text, maxTicksLimit: 8, maxRotation: 0 },
          title: { display: true, text: 'Day', color: text },
        },
        y: {
          grid: { color: grid },
          border: { display: false },
          ticks: { color: text, callback: (value: string | number) => format(Number(value)) },
          title: { display: true, text: yTitle, color: text },
        },
      },
    };
  }
}
