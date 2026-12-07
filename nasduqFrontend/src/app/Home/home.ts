import { ChangeDetectorRef, Component, computed, effect, inject, signal } from '@angular/core';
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
import { catchError, forkJoin, map, of, timeout } from 'rxjs';
import { AuthService } from '../auth/auth.service';
import { Breakdown } from '../breakdown/breakdown';
import { Footer } from '../footer/footer';

type Range = 'week' | 'month' | 'year';

interface HoldingDto {
  instrumentId: string;
  marketId: string;
  instrumentSymbol: string;
  quantity: number;
  averageCost: number;
  currency: string;
}

interface HoldingRow {
  symbol: string;
  quantity: number;
  marketValue: number;
  currency: string;
}

interface OrderDto {
  orderId: string;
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

interface NewsItem {
  newsId: string;
  headline: string;
  source: string;
  publishedAt: string;
}

interface PerformancePoint {
  date: string;
  value: number;
}

interface Tick {
  pos: number;
  label: string;
}

const W = 600;
const H = 210;
const LEFT = 52;
const RIGHT = 12;
const TOP = 12;
const BOTTOM = 26;

@Component({
  imports: [Breakdown, CurrencyPipe, DatePipe, DecimalPipe, NgClass, NgIcon, RouterLink, Footer],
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
export class Home {
  private readonly http = inject(HttpClient);
  private readonly auth = inject(AuthService);
  private readonly cdr = inject(ChangeDetectorRef);

  readonly chartW = W;
  readonly chartH = H;
  readonly plotLeft = LEFT;
  readonly plotRight = W - RIGHT;
  readonly plotBottom = H - BOTTOM;

  readonly ranges: { key: Range; label: string }[] = [
    { key: 'week', label: 'Week' },
    { key: 'month', label: 'Month' },
    { key: 'year', label: 'Year' },
  ];

  readonly holdings = signal<HoldingRow[]>([]);
  readonly orders = signal<OrderDto[]>([]);
  readonly market = signal<MarketQuote[]>([]);
  readonly news = signal<NewsItem[]>([]);
  readonly balances = signal<Record<string, number>>({});
  readonly defaultCurrency = signal('USD');
  readonly settingsLoaded = signal(false);
  // Units of the default currency per unit of each currency
  readonly rates = signal<Record<string, number> | null>(null);
  readonly series = signal<PerformancePoint[]>([]);
  readonly selectedRange = signal<Range>('week');

  // Converted into the default currency; the default currency itself needs no rate
  private toDefault(amount: number, currency: string): number {
    const rate = currency === this.defaultCurrency() ? 1 : (this.rates()?.[currency] ?? 0);
    return amount * rate;
  }

  readonly cash = computed(() =>
    Object.entries(this.balances()).reduce((s, [currency, amount]) => s + this.toDefault(amount, currency), 0),
  );
  readonly holdingsValue = computed(() =>
    this.holdings().reduce((s, h) => s + this.toDefault(h.marketValue, h.currency), 0),
  );
  private readonly holdingsByCurrency = computed(() => {
    const totals: Record<string, number> = {};
    for (const h of this.holdings()) {
      totals[h.currency] = (totals[h.currency] ?? 0) + h.marketValue;
    }
    return totals;
  });

  // One line per non-zero amount, for the hover text on each total
  readonly cashLines = computed(() => this.lines(this.balances()));
  readonly holdingsLines = computed(() => this.lines(this.holdingsByCurrency()));
  readonly totalLines = computed(() => {
    const combined: Record<string, number> = { ...this.balances() };
    for (const [currency, amount] of Object.entries(this.holdingsByCurrency())) {
      combined[currency] = (combined[currency] ?? 0) + amount;
    }
    return this.lines(combined);
  });

  private lines(amounts: Record<string, number>): string[] {
    return Object.entries(amounts)
      .filter(([, amount]) => amount > 0)
      .map(([currency, amount]) => new Intl.NumberFormat(undefined, { style: 'currency', currency }).format(amount));
  }

  readonly totalValue = computed(() => this.cash() + this.holdingsValue());

  private readonly bounds = computed(() => {
    const values = this.series().map((p) => p.value);
    if (!values.length) {
      return { min: 0, max: 1 };
    }
    const min = Math.min(...values);
    const max = Math.max(...values);
    const pad = (max - min || max * 0.02 || 1) * 0.1;
    return { min: min - pad, max: max + pad };
  });

  private readonly coords = computed(() => {
    const p = this.series();
    const { min, max } = this.bounds();
    const innerW = W - LEFT - RIGHT;
    const innerH = H - TOP - BOTTOM;
    return p.map((pt, i) => ({
      x: LEFT + (p.length > 1 ? i / (p.length - 1) : 0.5) * innerW,
      y: TOP + (1 - (pt.value - min) / (max - min)) * innerH,
    }));
  });

  readonly linePath = computed(() => this.coords().map((c, i) => `${i ? 'L' : 'M'}${c.x},${c.y}`).join(' '));
  readonly areaPath = computed(() => {
    const c = this.coords();
    return c.length
      ? `${this.linePath()} L${c[c.length - 1].x},${H - BOTTOM} L${c[0].x},${H - BOTTOM} Z`
      : '';
  });

  readonly change = computed(() => {
    const p = this.series();
    return p.length > 1 && p[0].value ? ((p[p.length - 1].value - p[0].value) / p[0].value) * 100 : 0;
  });

  readonly yTicks = computed<Tick[]>(() => {
    const { min, max } = this.bounds();
    const steps = 4;
    return Array.from({ length: steps + 1 }, (_, i) => {
      const value = min + ((max - min) * i) / steps;
      return { pos: TOP + (1 - i / steps) * (H - TOP - BOTTOM), label: this.compact(value) };
    });
  });

  readonly xTicks = computed<Tick[]>(() => {
    const p = this.series();
    const c = this.coords();
    if (!p.length) {
      return [];
    }
    const wanted = Math.min(this.selectedRange() === 'year' ? 12 : 6, p.length);
    const indexes = new Set<number>();
    const labels: Tick[] = [];
    const seenMonths = new Set<string>();
    for (let i = 0; i < wanted; i++) {
      const idx = wanted === 1 ? 0 : Math.round((i * (p.length - 1)) / (wanted - 1));
      if (indexes.has(idx)) {
        continue;
      }
      indexes.add(idx);
      const label = this.dateLabel(p[idx].date, this.selectedRange() === 'year');
      if (this.selectedRange() === 'year' && seenMonths.has(label)) {
        continue;
      }
      seenMonths.add(label);
      labels.push({ pos: c[idx].x, label });
    }
    return labels;
  });

  constructor() {
    this.auth.getSettings().subscribe({
      next: (settings) => this.useDefaultCurrency(settings.defaultCurrency || 'USD'),
      error: () => this.useDefaultCurrency('USD'),
    });

    effect(() => {
      const accountId = this.auth.selectedAccountId();
      const range = this.selectedRange();
      if (!this.settingsLoaded()) {
        return;
      }
      const currency = this.defaultCurrency();
      if (accountId) {
        this.loadPerformance(accountId, range, currency);
      } else {
        this.series.set([]);
      }
    });

    effect(() => {
      const accountId = this.auth.selectedAccountId();
      if (accountId) {
        this.loadAccountData(accountId);
      } else {
        this.balances.set({});
        this.holdings.set([]);
        this.orders.set([]);
      }
    });

    this.http.get<MarketQuote[]>('/markets/snapshot').pipe(catchError(() => of([]))).subscribe((q) => {
      this.market.set(q);
      this.cdr.markForCheck();
    });
    this.http.get<NewsItem[]>('/markets/headlines', { params: { limit: 5 } }).pipe(catchError(() => of([]))).subscribe((n) => {
      this.news.set(n);
      this.cdr.markForCheck();
    });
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
    return status.replace('_', ' ').toLowerCase().replace(/^\w/, (c) => c.toUpperCase());
  }

  timeAgo(iso: string): string {
    const minutes = Math.max(0, Math.round((Date.now() - Date.parse(iso)) / 60000));
    if (minutes < 60) {
      return `${minutes}m ago`;
    }
    const hours = Math.round(minutes / 60);
    return hours < 24 ? `${hours}h ago` : `${Math.round(hours / 24)}d ago`;
  }

  private compact(value: number): string {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: this.defaultCurrency(),
      notation: 'compact',
      maximumFractionDigits: 1,
    }).format(value);
  }

  private dateLabel(date: string, monthOnly: boolean): string {
    return new Date(`${date}T00:00:00Z`).toLocaleDateString('en-US', {
      month: 'short',
      ...(monthOnly ? {} : { day: 'numeric' }),
      timeZone: 'UTC',
    });
  }

  private useDefaultCurrency(currency: string) {
    this.defaultCurrency.set(currency);
    this.settingsLoaded.set(true);
    this.http
      .get<Record<string, number>>('/fx/rates', { params: { to: currency } })
      .pipe(catchError(() => of(null)))
      .subscribe((rates) => {
        this.rates.set(rates);
        this.cdr.markForCheck();
      });
  }

  private loadPerformance(accountId: string, range: Range, currency: string) {
    this.http
      .get<PerformancePoint[]>(`/accounts/${accountId}/performance`, { params: { range, currency } })
      .pipe(catchError(() => of([] as PerformancePoint[])))
      .subscribe((points) => {
        if (this.auth.selectedAccountId() === accountId && this.selectedRange() === range) {
          this.series.set(points.map((p) => ({ date: p.date, value: Number(p.value) })));
          this.cdr.markForCheck();
        }
      });
  }

  private loadAccountData(accountId: string) {
    this.http
      .get<{ balances: Record<string, number> | null }>(`/accounts/${accountId}`)
      .pipe(catchError(() => of({ balances: {} as Record<string, number> })))
      .subscribe((a) => {
        if (this.auth.selectedAccountId() === accountId) {
          this.balances.set(a.balances ?? {});
          this.cdr.markForCheck();
        }
      });

    this.http
      .get<OrderDto[]>(`/accounts/${accountId}/orders`)
      .pipe(catchError(() => of([] as OrderDto[])))
      .subscribe((orders) => {
        if (this.auth.selectedAccountId() === accountId) {
          this.orders.set(
            [...orders].sort((a, b) => Date.parse(b.tradeDate) - Date.parse(a.tradeDate)).slice(0, 5),
          );
          this.cdr.markForCheck();
        }
      });

    this.http
      .get<HoldingDto[]>(`/accounts/${accountId}/holdings`)
      .pipe(
        map((holdings) => holdings),
        catchError(() => of([] as HoldingDto[])),
      )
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
                symbol: h.instrumentSymbol,
                quantity: h.quantity,
                marketValue: prices[i] * h.quantity,
                currency: h.currency,
              })),
            );
            this.cdr.markForCheck();
          }
        });
      });
  }
}
