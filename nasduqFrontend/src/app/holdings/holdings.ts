import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, ElementRef, OnDestroy, OnInit, ViewChild, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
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
import { catchError, forkJoin, map, of, switchMap, timeout } from 'rxjs';
import { AuthService, UserAccount } from '../auth/auth.service';
import { Footer } from '../footer/footer';

interface HoldingDto {
  holdingId: string;
  instrumentId: string;
  marketId: string;
  instrumentSymbol: string;
  exchangeName: string | null;
  companyName: string | null;
  assetClass: string | null;
  quantity: number;
  averageCost: number;
}

interface PriceDto {
  price: number;
  currency: string;
  asOf: string | null;
}

interface HoldingRow extends HoldingDto {
  price: number;
  currency: string;
  marketValue: number;
  gainLoss: number;
  gainLossPercent: number | null;
}

interface CurrencyTotal {
  currency: string;
  marketValue: number;
  gainLoss: number;
}

interface HoldingsResult {
  rows: HoldingRow[];
  lastUpdated: Date;
}

Chart.register(LineController, LineElement, PointElement, LinearScale, CategoryScale, Filler, Tooltip, Legend);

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
  imports: [CurrencyPipe, DatePipe, DecimalPipe, FormsModule, RouterLink, Footer],
  selector: 'app-holdings',
  styleUrl: './holdings.css',
  templateUrl: './holdings.html',
})
export class Holdings implements OnInit, OnDestroy {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);
  private readonly candleCache = new Map<string, CandlePoint[]>();
  private chart: Chart | null = null;
  private canvas?: ElementRef<HTMLCanvasElement>;
  private requestSeq = 0;

  readonly ranges: RangeKey[] = ['1W', '1M', '3M', '1Y'];
  buys: OrderEventRow[] = [];
  selectedIds: string[] = [];
  range: RangeKey = '3M';
  mode: ChartMode = 'value';
  chartLoading = false;
  chartError = false;

  rows: HoldingRow[] = [];
  totals: CurrencyTotal[] = [];
  lastUpdated: Date | null = null;
  searchTerm = '';
  defaultCurrency = 'USD';
  cashBalance: number | null = null;
  cashLoading = false;
  loaded = false;
  loading = false;
  errorMessage = '';

  get selectedAccount(): UserAccount | undefined {
    return this.auth.accounts().find((account) => account.accountId === this.auth.selectedAccountId());
  }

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

  get selectedRows(): HoldingRow[] {
    return this.selectedIds
      .map((id) => this.rows.find((r) => r.instrumentId === id))
      .filter((r): r is HoldingRow => !!r);
  }

  // Holdings priced in different currencies can only be compared as percent change.
  get mixedCurrencies(): boolean {
    return new Set(this.selectedRows.map((r) => r.currency)).size > 1;
  }

  get effectiveMode(): ChartMode {
    return this.mixedCurrencies ? 'percent' : this.mode;
  }

  label(row: HoldingRow): string {
    return `${row.instrumentSymbol} (${row.exchangeName})`;
  }

  setMode(mode: ChartMode): void {
    this.mode = mode;
    this.renderChart();
  }

  setRange(range: RangeKey): void {
    this.range = range;
    this.renderChart();
  }

  isSelected(row: HoldingRow): boolean {
    return this.selectedIds.includes(row.instrumentId);
  }

  colorFor(row: HoldingRow): string | null {
    const index = this.selectedIds.indexOf(row.instrumentId);
    return index >= 0 ? SERIES_COLORS[index] : null;
  }

  toggle(row: HoldingRow): void {
    const id = row.instrumentId;
    if (this.selectedIds.includes(id)) {
      this.selectedIds = this.selectedIds.filter((x) => x !== id);
    } else {
      // A third pick replaces the oldest one.
      this.selectedIds = [...this.selectedIds, id].slice(-MAX_SELECTED);
    }
    this.loadSelectedCandles();
    this.cdr.markForCheck();
  }

  ngOnDestroy(): void {
    this.chart?.destroy();
  }

  get filteredRows(): HoldingRow[] {
    const query = this.searchTerm.trim().toLocaleLowerCase();
    if (!query) {
      return this.rows;
    }
    return this.rows.filter((row) =>
      `${row.instrumentSymbol} ${row.companyName ?? ''}`.toLocaleLowerCase().includes(query),
    );
  }

  constructor() {
    effect(() => {
      const accountId = this.selectedAccount?.accountId;
      if (accountId) {
        this.load(accountId);
        this.loadCash(accountId, this.selectedAccount?.role);
      } else {
        this.requestSeq++;
        this.selectedIds = [];
        this.buys = [];
        this.rows = [];
        this.totals = [];
        this.lastUpdated = null;
        this.searchTerm = '';
        this.cashBalance = null;
        this.cashLoading = false;
        this.loaded = false;
        this.loading = false;
        this.errorMessage = '';
      }
    });
  }

  ngOnInit(): void {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.defaultCurrency = settings.defaultCurrency || 'USD';
        this.cdr.markForCheck();
      },
      error: () => undefined,
    });
  }

  private loadCash(accountId: string, role: string | undefined): void {
    this.cashBalance = null;
    this.cashLoading = false;
    if (role !== 'INVESTOR') {
      return;
    }
    this.cashLoading = true;
    this.http
      .get<{ cashBalance: number | null }>(`/accounts/${accountId}`)
      .pipe(timeout({ first: 30000 }))
      .subscribe({
        next: (account) => {
          if (this.auth.selectedAccountId() !== accountId) {
            return;
          }
          this.cashBalance = account.cashBalance;
          this.cashLoading = false;
          this.cdr.markForCheck();
        },
        error: () => {
          if (this.auth.selectedAccountId() !== accountId) {
            return;
          }
          this.cashLoading = false;
          this.cdr.markForCheck();
        },
      });
  }

  // Purchase history only adds markers and the default pick, so failure is non-fatal.
  private loadBuys(accountId: string, seq: number): void {
    this.http
      .get<OrderEventRow[]>('/order-events', { params: { accountId } })
      .pipe(catchError(() => of<OrderEventRow[]>([])))
      .subscribe((events) => {
        if (seq !== this.requestSeq) {
          return;
        }
        this.buys = events
          .filter((e) => e.side === 'BUY' && e.status === 'FILLED')
          .sort((a, b) => b.tradeDate.localeCompare(a.tradeDate));
        const latest = this.buys.find((e) => this.rows.some((r) => r.instrumentId === e.instrumentId));
        if (latest && this.selectedIds.length === 1 && this.selectedIds[0] !== latest.instrumentId) {
          this.selectedIds = [latest.instrumentId];
          this.loadSelectedCandles();
        } else {
          this.renderChart();
        }
        this.cdr.markForCheck();
      });
  }

  private loadSelectedCandles(): void {
    const seq = this.requestSeq;
    const missing = this.selectedRows.filter((r) => !this.candleCache.has(r.instrumentId));
    this.chartError = false;
    if (missing.length === 0) {
      this.chartLoading = false;
      this.renderChart();
      return;
    }
    this.chartLoading = true;
    forkJoin(
      missing.map((r) => this.http.get<CandlePoint[]>(this.candlesUrl(r)).pipe(catchError(() => of(null)))),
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

  private candlesUrl(row: HoldingRow): string {
    return `/markets/${encodeURIComponent(row.marketId)}/instruments/${encodeURIComponent(row.instrumentId)}/candles`;
  }

  // Position value per day: close price times quantity held, ending at the live price.
  private seriesFor(row: HoldingRow): Map<string, number> {
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - RANGE_DAYS[this.range]);
    const cutoffKey = cutoff.toISOString().slice(0, 10);
    const points = new Map<string, number>();
    for (const candle of this.candleCache.get(row.instrumentId) ?? []) {
      const day = candle.date.slice(0, 10);
      if (day >= cutoffKey && candle.adjclose != null) {
        points.set(day, candle.adjclose * row.quantity);
      }
    }
    if (points.size > 0) {
      points.set(new Date().toISOString().slice(0, 10), row.price * row.quantity);
    }
    return points;
  }

  private renderChart(): void {
    const canvas = this.canvas?.nativeElement;
    if (!canvas) {
      return;
    }
    const selected = this.selectedRows.filter((r) => this.candleCache.has(r.instrumentId));
    const percent = this.effectiveMode === 'percent';
    const series = selected.map((r) => {
      const points = this.seriesFor(r);
      if (!percent) {
        return points;
      }
      const base = [...points.entries()].sort(([a], [b]) => a.localeCompare(b))[0]?.[1];
      return new Map([...points].map(([day, v]) => [day, base ? (v / base - 1) * 100 : 0]));
    });
    const labels = [...new Set(series.flatMap((s) => [...s.keys()]))].sort();
    const markers = selected.map((r) => this.purchaseMarkers(r, labels));

    const dark = document.documentElement.getAttribute('data-bs-theme') === 'dark';
    const text = dark ? '#adb5bd' : '#566259';
    const grid = dark ? 'rgba(255, 255, 255, 0.07)' : 'rgba(30, 55, 32, 0.07)';
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency: selected[0]?.currency ?? 'USD' });
    const format = percent
      ? (v: number) => `${v >= 0 ? '+' : ''}${v.toFixed(2)}%`
      : (v: number) => money.format(v);
    const yTitle = percent ? 'Change since start of range' : 'Position value';

    const datasets = selected.map((row, i) => {
      const color = this.colorFor(row) ?? SERIES_COLORS[i];
      return {
        label: this.label(row),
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

  // Maps chart label index to a purchase note; buys snap to the first plotted day on or after the trade.
  private purchaseMarkers(row: HoldingRow, labels: string[]): Map<number, string[]> {
    const markers = new Map<number, string[]>();
    if (labels.length === 0) {
      return markers;
    }
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency: row.currency });
    for (const buy of this.buys.filter((b) => b.instrumentId === row.instrumentId)) {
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

  private summarize(rows: HoldingRow[]): CurrencyTotal[] {
    const byCurrency = new Map<string, CurrencyTotal>();
    for (const row of rows) {
      const total = byCurrency.get(row.currency) ?? { currency: row.currency, marketValue: 0, gainLoss: 0 };
      total.marketValue += row.marketValue;
      total.gainLoss += row.gainLoss;
      byCurrency.set(row.currency, total);
    }
    return [...byCurrency.values()];
  }

  private load(accountId: string): void {
    const seq = ++this.requestSeq;
    this.loading = true;
    this.loaded = false;
    this.errorMessage = '';
    this.searchTerm = '';
    this.selectedIds = [];
    this.buys = [];
    this.http
      .get<HoldingDto[]>(`/accounts/${accountId}/holdings`)
      .pipe(
        switchMap((holdings) => {
          if (holdings.length === 0) {
            return of<HoldingsResult>({ rows: [], lastUpdated: new Date() });
          }
          const ids = [...new Set(holdings.map((h) => h.instrumentId))];
          const marketById = new Map(holdings.map((h) => [h.instrumentId, h.marketId]));
          return forkJoin(
            ids.map((id) =>
              this.http.get<PriceDto>(
                `/markets/${encodeURIComponent(marketById.get(id)!)}/instruments/${encodeURIComponent(id)}/price`,
              ),
            ),
          ).pipe(
            map((prices): HoldingsResult => {
              const byId = new Map(ids.map((id, i) => [id, prices[i]]));
              const rows = holdings.map((h) => {
                const p = byId.get(h.instrumentId)!;
                const marketValue = p.price * h.quantity;
                const costBasis = h.averageCost * h.quantity;
                const gainLoss = marketValue - costBasis;
                return {
                  ...h,
                  price: p.price,
                  currency: p.currency,
                  marketValue,
                  gainLoss,
                  gainLossPercent: costBasis > 0 ? (gainLoss / costBasis) * 100 : null,
                };
              });
              const times = prices.map((p) => (p.asOf ? Date.parse(p.asOf) : NaN)).filter((t) => !isNaN(t));
              return { rows, lastUpdated: times.length ? new Date(Math.max(...times)) : new Date() };
            }),
          );
        }),
        timeout({ first: 30000 }),
      )
      .subscribe({
        next: ({ rows, lastUpdated }) => {
          if (this.auth.selectedAccountId() !== accountId) {
            return;
          }
          this.rows = rows;
          this.totals = this.summarize(rows);
          this.lastUpdated = lastUpdated;
          this.loaded = true;
          this.loading = false;
          this.selectedIds = rows.length ? [rows[0].instrumentId] : [];
          this.loadSelectedCandles();
          if (rows.length) {
            this.loadBuys(accountId, seq);
          }
          this.cdr.markForCheck();
        },
        error: () => {
          if (this.auth.selectedAccountId() !== accountId) {
            return;
          }
          this.errorMessage = 'Unable to load holdings for the selected account. Please try again.';
          this.loading = false;
          this.cdr.markForCheck();
        },
      });
  }
}
