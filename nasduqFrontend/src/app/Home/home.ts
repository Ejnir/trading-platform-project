import { ChangeDetectorRef, Component, ElementRef, OnDestroy, ViewChild, computed, effect, inject, signal } from '@angular/core';
import { CurrencyPipe, DatePipe, DecimalPipe, NgClass } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { NgIcon, provideIcons } from '@ng-icons/core';
import {
  bootstrapArrowRight,
  bootstrapBank,
  bootstrapCaretDownFill,
  bootstrapCaretUpFill,
  bootstrapCashStack,
  bootstrapClockHistory,
  bootstrapGraphUp,
  bootstrapListUl,
  bootstrapNewspaper,
  bootstrapPieChart,
  bootstrapPlusCircle,
  bootstrapWallet2,
} from '@ng-icons/bootstrap-icons';
import {
  CategoryScale,
  Chart,
  Filler,
  LineController,
  LineElement,
  LinearScale,
  PointElement,
  Tooltip,
} from 'chart.js';
import { catchError, forkJoin, map, of, timeout } from 'rxjs';
import { AuthService } from '../auth/auth.service';
import { Footer } from '../footer/footer';
import { NewsArticle, NewsService } from '../news/news.service';

Chart.register(LineController, LineElement, PointElement, LinearScale, CategoryScale, Filler, Tooltip);

type Range = 'week' | 'month' | 'year';

interface HoldingDto {
  instrumentId: string;
  marketId: string;
  instrumentSymbol: string;
  quantity: number;
  averageCost: number;
}

interface HoldingRow {
  instrumentId: string;
  marketId: string;
  symbol: string;
  quantity: number;
  marketValue: number;
}

interface OrderDto {
  orderId?: string;
  eventId?: string;
  instrumentSymbol: string;
  side: string;
  quantity: number;
  status: string;
  tradeDate: string;
}

interface RecentOrder {
  id: string;
  instrumentSymbol: string;
  side: string;
  quantity: number;
  status: string;
  tradeDate: string;
}

interface MarketQuote {
  symbol: string;
  price: number;
  currency: string;
  changePercent: number;
}

interface CandlePoint {
  date: string;
  adjclose: number;
}

const RANGE_DAYS: Record<Range, number> = { week: 7, month: 30, year: 366 };
const UP = '#368727';
const DOWN = '#b5524a';
const roundToCents = (value: number) => Math.round((value + Number.EPSILON) * 100) / 100;

@Component({
  imports: [CurrencyPipe, DatePipe, DecimalPipe, NgClass, NgIcon, RouterLink, Footer],
  standalone: true,
  selector: 'app-home',
  styleUrls: ['./home.css'],
  templateUrl: './home.html',
  providers: [
    provideIcons({
      bootstrapArrowRight,
      bootstrapBank,
      bootstrapCaretDownFill,
      bootstrapCaretUpFill,
      bootstrapCashStack,
      bootstrapClockHistory,
      bootstrapGraphUp,
      bootstrapListUl,
      bootstrapNewspaper,
      bootstrapPieChart,
      bootstrapPlusCircle,
      bootstrapWallet2,
    }),
  ],
})
export class Home implements OnDestroy {
  private readonly http = inject(HttpClient);
  private readonly auth = inject(AuthService);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly newsService = inject(NewsService);
  private readonly candleCache = new Map<string, CandlePoint[]>();
  private chart: Chart | null = null;
  private canvas?: ElementRef<HTMLCanvasElement>;
  private chartSeq = 0;

  readonly ranges: { key: Range; label: string }[] = [
    { key: 'week', label: 'Week' },
    { key: 'month', label: 'Month' },
    { key: 'year', label: 'Year' },
  ];

  readonly holdings = signal<HoldingRow[]>([]);
  readonly orders = signal<RecentOrder[]>([]);
  readonly market = signal<MarketQuote[]>([]);
  readonly news = this.newsService.articles;
  readonly cash = signal(0);
  readonly selectedRange = signal<Range>('week');
  readonly chartLoading = signal(false);
  readonly change = signal(0);
  readonly hasSeries = signal(false);

  // The profile only stores a username, so that is the display name.
  readonly displayName = computed(() => this.auth.currentUser() ?? 'Investor');
  readonly holdingsValue = computed(() => roundToCents(this.holdings().reduce((s, h) => s + h.marketValue, 0)));
  readonly totalValue = computed(() => roundToCents(this.cash() + this.holdingsValue()));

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
      if (accountId) {
        this.loadAccountData(accountId);
      } else {
        this.cash.set(0);
        this.holdings.set([]);
        this.orders.set([]);
      }
    });

    // Redraw whenever live values or the range change.
    effect(() => {
      this.holdings();
      this.cash();
      this.selectedRange();
      this.loadChartData();
    });

    this.newsService.load();
    this.http.get<MarketQuote[]>('/markets/snapshot').pipe(catchError(() => of([]))).subscribe((q) => {
      this.market.set(q);
      this.cdr.markForCheck();
    });
  }

  ngOnDestroy(): void {
    this.chart?.destroy();
  }

  selectRange(r: Range) {
    this.selectedRange.set(r);
  }

  absChange(q: MarketQuote) {
    return Math.abs(q.changePercent);
  }

  statusClass(status: string) {
    switch (status) {
      case 'FILLED':
        return 'text-bg-success';
      case 'REJECTED':
      case 'USER_CANCELLED':
      case 'SYSTEM_CANCELLED':
        return 'text-bg-secondary';
      default:
        return 'text-bg-warning';
    }
  }

  statusLabel(status: string) {
    return status.replace(/_/g, ' ').toLowerCase().replace(/^\w/, (c) => c.toUpperCase());
  }

  timeAgo(article: NewsArticle): string {
    const minutes = Math.max(0, Math.round((Date.now() - article.publishedAt * 1000) / 60000));
    if (minutes < 60) {
      return `${minutes}m ago`;
    }
    const hours = Math.round(minutes / 60);
    return hours < 24 ? `${hours}h ago` : `${Math.round(hours / 24)}d ago`;
  }

  private loadChartData() {
    const holdings = this.holdings();
    const seq = ++this.chartSeq;
    const missing = holdings.filter((h) => !this.candleCache.has(h.instrumentId));
    if (!missing.length) {
      this.chartLoading.set(false);
      this.renderChart();
      return;
    }
    this.chartLoading.set(true);
    forkJoin(
      missing.map((h) =>
        this.http
          .get<CandlePoint[]>(
            `/markets/${encodeURIComponent(h.marketId)}/instruments/${encodeURIComponent(h.instrumentId)}/candles`,
          )
          .pipe(
            timeout({ first: 15000 }),
            catchError(() => of([] as CandlePoint[])),
          ),
      ),
    ).subscribe((results) => {
      results.forEach((candles, i) => this.candleCache.set(missing[i].instrumentId, candles));
      if (seq !== this.chartSeq) {
        return;
      }
      this.chartLoading.set(false);
      this.renderChart();
      this.cdr.markForCheck();
    });
  }

  // Daily account value: cash plus holdings at each close (carried over gaps), ending at live prices.
  private buildSeries(): { day: string; value: number }[] {
    const holdings = this.holdings();
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - RANGE_DAYS[this.selectedRange()]);
    const cutoffKey = cutoff.toISOString().slice(0, 10);
    const perHolding = holdings.map((h) => {
      const points = new Map<string, number>();
      for (const c of this.candleCache.get(h.instrumentId) ?? []) {
        const day = c.date.slice(0, 10);
        if (day >= cutoffKey && c.adjclose != null) {
          points.set(day, c.adjclose * h.quantity);
        }
      }
      return points;
    });
    const today = new Date().toISOString().slice(0, 10);
    const days = [...new Set(perHolding.flatMap((p) => [...p.keys()]).concat(holdings.length ? [today] : []))].sort();
    const last: (number | undefined)[] = perHolding.map(() => undefined);
    return days.map((day) => {
      let total = this.cash();
      perHolding.forEach((p, i) => {
        last[i] = day === today ? holdings[i].marketValue : (p.get(day) ?? last[i]);
        total += last[i] ?? 0;
      });
      return { day, value: total };
    });
  }

  private renderChart() {
    const canvas = this.canvas?.nativeElement;
    const series = this.buildSeries();
    this.hasSeries.set(series.length > 1);
    const first = series[0]?.value;
    const lastValue = series[series.length - 1]?.value;
    const change = series.length > 1 && first ? ((lastValue - first) / first) * 100 : 0;
    this.change.set(change);
    if (!canvas) {
      return;
    }

    const color = change >= 0 ? UP : DOWN;
    const dark = document.documentElement.getAttribute('data-bs-theme') === 'dark';
    const text = dark ? '#adb5bd' : '#566259';
    const grid = dark ? 'rgba(255, 255, 255, 0.07)' : 'rgba(30, 55, 32, 0.07)';
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency: 'USD' });
    const axisCurrency = new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD',
      maximumFractionDigits: 0,
    });
    const values = series.map((point) => point.value);
    const dataMin = values.length ? Math.min(...values) : 0;
    const dataMax = values.length ? Math.max(...values) : 0;
    const padding = Math.max((dataMax - dataMin) * 0.15, Math.abs(dataMax) * 0.001, 1);
    const yMin = Math.max(0, dataMin - padding);
    const yMax = dataMax + padding;
    const data = {
      labels: series.map((p) => this.formatChartDate(p.day)),
      datasets: [
        {
          label: 'Account value',
          data: series.map((p) => p.value),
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
          pointRadius: 0,
          pointHoverRadius: 6,
          pointHoverBackgroundColor: color,
        },
      ],
    };
    const options = {
      responsive: true,
      maintainAspectRatio: false,
      interaction: { mode: 'index' as const, intersect: false },
      plugins: {
        legend: { display: false },
        tooltip: {
          padding: 12,
          cornerRadius: 10,
          backgroundColor: 'rgba(23, 36, 26, 0.94)',
          titleColor: '#d4f1cd',
          bodyColor: '#fff',
          callbacks: {
            label: (item: { parsed: { y: number | null } }) => ` Account value: ${money.format(item.parsed.y ?? 0)}`,
          },
        },
      },
      scales: {
        x: {
          grid: { display: false },
          border: { display: false },
          ticks: { color: text, maxTicksLimit: 8, maxRotation: 0, autoSkip: true },
        },
        y: {
          min: yMin,
          max: yMax,
          grid: { color: grid },
          border: { display: false },
          ticks: {
            color: text,
            maxTicksLimit: 5,
            precision: 0,
            callback: (v: string | number) => axisCurrency.format(Number(v)),
          },
        },
      },
    };

    if (!this.chart) {
      this.chart = new Chart(canvas, { type: 'line', data, options });
      return;
    }
    this.chart.data = data;
    this.chart.options = options;
    this.chart.update();
  }

  private formatChartDate(day: string): string {
    const [year, month, date] = day.split('-').map(Number);
    const monthName = new Intl.DateTimeFormat('en-US', { month: 'short', timeZone: 'UTC' })
      .format(new Date(Date.UTC(year, month - 1, date)))
      .replace(/\.$/, '');
    const includeYear = year !== new Date().getFullYear();
    return `${monthName}. ${date}${includeYear ? `, ${year}` : ''}`;
  }

  private loadAccountData(accountId: string) {
    this.http
      .get<{ cashBalance: number | null }>(`/accounts/${accountId}`)
      .pipe(catchError(() => of({ cashBalance: 0 })))
      .subscribe((a) => {
        if (this.auth.selectedAccountId() === accountId) {
          this.cash.set(roundToCents(Number(a.cashBalance ?? 0)));
          this.cdr.markForCheck();
        }
      });

    // Open orders and settled order events live in separate endpoints, so both feed the list.
    forkJoin({
      open: this.http.get<OrderDto[]>(`/accounts/${accountId}/orders`).pipe(catchError(() => of([] as OrderDto[]))),
      events: this.http
        .get<OrderDto[]>('/order-events', { params: { accountId } })
        .pipe(catchError(() => of([] as OrderDto[]))),
    }).subscribe(({ open, events }) => {
      if (this.auth.selectedAccountId() !== accountId) {
        return;
      }
      const seen = new Set<string>();
      const merged: RecentOrder[] = [];
      for (const o of [...open, ...events]) {
        const key = `${o.instrumentSymbol}|${o.side}|${o.quantity}|${o.tradeDate}`;
        if (seen.has(key)) {
          continue;
        }
        seen.add(key);
        merged.push({
          id: o.orderId ?? o.eventId ?? key,
          instrumentSymbol: o.instrumentSymbol,
          side: o.side,
          quantity: o.quantity,
          status: o.status,
          tradeDate: o.tradeDate,
        });
      }
      this.orders.set(merged.sort((a, b) => Date.parse(b.tradeDate) - Date.parse(a.tradeDate)).slice(0, 5));
      this.cdr.markForCheck();
    });

    this.http
      .get<HoldingDto[]>(`/accounts/${accountId}/holdings`)
      .pipe(catchError(() => of([] as HoldingDto[])))
      .subscribe((holdings) => {
        if (!holdings.length) {
          this.holdings.set([]);
          this.cdr.markForCheck();
          return;
        }
        // Fall back to cost basis when a live price is unavailable
        forkJoin(
          holdings.map((h) =>
            this.http
              .get<{ price: number }>(
                `/markets/${encodeURIComponent(h.marketId)}/instruments/${encodeURIComponent(h.instrumentId)}/price`,
              )
              .pipe(
                timeout({ first: 15000 }),
                map((p) => Number(p.price)),
                catchError(() => of(Number(h.averageCost))),
              ),
          ),
        ).subscribe((prices) => {
          if (this.auth.selectedAccountId() === accountId) {
            this.holdings.set(
              holdings.map((h, i) => ({
                instrumentId: h.instrumentId,
                marketId: h.marketId,
                symbol: h.instrumentSymbol,
                quantity: h.quantity,
                marketValue: roundToCents(prices[i] * h.quantity),
              })),
            );
            this.cdr.markForCheck();
          }
        });
      });
  }
}
