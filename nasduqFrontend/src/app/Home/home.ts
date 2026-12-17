import { ChangeDetectorRef, Component, DestroyRef, ElementRef, HostListener, OnDestroy, ViewChild, computed, effect, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { CurrencyPipe, DatePipe, DecimalPipe, NgClass } from '@angular/common';
import { CdkDrag, CdkDragDrop, CdkDropList, moveItemInArray } from '@angular/cdk/drag-drop';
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
import { Breakdown } from '../breakdown/breakdown';
import { DashboardLayoutService } from '../dashboard-layout.service';
import { Footer } from '../footer/footer';
import { NewsArticle, NewsService } from '../news/news.service';

Chart.register(LineController, LineElement, PointElement, LinearScale, CategoryScale, Filler, Tooltip);

type Range = 'week' | 'month' | 'year';
type DashboardWidget = 'accountSummary' | 'performance' | 'holdings' | 'orders' | 'market' | 'news';
type DashboardPreset = 'default' | 'performanceFirst' | 'marketAndOrdersFirst' | 'custom';

interface HoldingDto {
  instrumentId: string;
  marketId: string;
  instrumentSymbol: string;
  exchangeName?: string | null;
  quantity: number;
  averageCost: number;
  currency: string;
}

interface HoldingRow {
  instrumentId: string;
  marketId: string;
  symbol: string;
  exchangeName?: string | null;
  quantity: number;
  marketValue: number;
  currency?: string;
}

interface OrderDto {
  orderId?: string;
  eventId?: string;
  instrumentId?: string;
  marketId?: string;
  currency?: string;
  instrumentSymbol: string;
  side: string;
  quantity: number;
  amount?: number;
  status: string;
  tradeDate: string;
  settlementDate?: string | null;
}

interface CashMovementDto {
  movementId: string;
  movementType: string;
  amount: number;
  occurredAt: string | null;
  currency?: string;
  orderEventId: string | null;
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
const DEFAULT_WIDGET_ORDER: DashboardWidget[] = ['accountSummary', 'performance', 'holdings', 'orders', 'market', 'news'];
const DASHBOARD_PRESETS: Record<Exclude<DashboardPreset, 'custom'>, DashboardWidget[]> = {
  default: DEFAULT_WIDGET_ORDER,
  performanceFirst: ['performance', 'accountSummary', 'holdings', 'orders', 'market', 'news'],
  marketAndOrdersFirst: ['market', 'orders', 'accountSummary', 'performance', 'holdings', 'news'],
};
const DASHBOARD_LAYOUT_KEY_PREFIX = 'nasduq.dashboard.layout.';
const DASHBOARD_CUSTOM_KEY_PREFIX = 'nasduq.dashboard.custom.';
const UP = '#368727';
const DOWN = '#b5524a';
const roundToCents = (value: number) => Math.round((value + Number.EPSILON) * 100) / 100;

@Component({
  imports: [Breakdown, CdkDrag, CdkDropList, CurrencyPipe, DatePipe, DecimalPipe, NgClass, NgIcon, RouterLink, Footer],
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
  private readonly dashboardLayout = inject(DashboardLayoutService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly newsService = inject(NewsService);
  private readonly candleCache = new Map<string, CandlePoint[]>();
  private chart: Chart | null = null;
  private canvas?: ElementRef<HTMLCanvasElement>;
  private presetPicker?: ElementRef<HTMLDivElement>;
  private chartSeq = 0;

  readonly ranges: { key: Range; label: string }[] = [
    { key: 'week', label: 'Week' },
    { key: 'month', label: 'Month' },
    { key: 'year', label: 'Year' },
  ];

  readonly holdings = signal<HoldingRow[]>([]);
  readonly orders = signal<RecentOrder[]>([]);
  readonly tradeHistory = signal<OrderDto[]>([]);
  readonly cashMovements = signal<CashMovementDto[]>([]);
  readonly cashHistoryIncomplete = signal(false);
  readonly market = signal<MarketQuote[]>([]);
  readonly news = this.newsService.articles;
  readonly cash = signal(0);
  readonly balances = signal<Record<string, number>>({});
  readonly defaultCurrency = signal('USD');
  // Units of the default currency per unit of each currency
  readonly rates = signal<Record<string, number> | null>(null);
  readonly selectedRange = signal<Range>('week');
  readonly includeCashBalance = signal(false);
  readonly chartLoading = signal(false);
  readonly chartHistoryLoading = signal(false);
  readonly firstPurchaseDay = signal<string | null>(null);
  readonly change = signal(0);
  readonly hasSeries = signal(false);
  readonly chartPoints = signal<{ day: string; value: number }[]>([]);
  readonly chartValueLabel = computed(() => this.includeCashBalance() ? 'Account value' : 'Investment value');
  readonly chartValue = computed(() => roundToCents(
    this.holdingsValue() + (this.includeCashBalance() ? this.cash() : 0),
  ));
  readonly rearrangeMode = signal(false);
  readonly presetMenuOpen = signal(false);
  readonly hasCustomPreset = signal(false);
  readonly widgetOrder = signal<DashboardWidget[]>([...DEFAULT_WIDGET_ORDER]);
  private layoutAccountId: string | null | undefined;

  // The profile only stores a username, so that is the display name.
  readonly displayName = computed(() => this.auth.currentUser() ?? 'Investor');
  readonly hasSelectedAccount = computed(() => this.auth.selectedAccountId() !== null);
  private toDefault(amount: number, currency = this.defaultCurrency()): number {
    const rate = currency === this.defaultCurrency() ? 1 : (this.rates()?.[currency] ?? 0);
    return amount * rate;
  }
  readonly holdingsValue = computed(() => roundToCents(this.holdings().reduce(
    (sum, holding) => sum + this.toDefault(holding.marketValue, holding.currency), 0,
  )));
  private readonly holdingsByCurrency = computed(() => {
    const totals: Record<string, number> = {};
    for (const holding of this.holdings()) {
      const currency = holding.currency ?? this.defaultCurrency();
      totals[currency] = (totals[currency] ?? 0) + holding.marketValue;
    }
    return totals;
  });
  readonly cashLines = computed(() => this.lines(this.balances()));
  readonly holdingsLines = computed(() => this.lines(this.holdingsByCurrency()));
  readonly totalLines = computed(() => {
    const combined = { ...this.balances() };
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
  readonly totalValue = computed(() => roundToCents(this.cash() + this.holdingsValue()));

  @ViewChild('presetPicker')
  set presetPickerElement(ref: ElementRef<HTMLDivElement> | undefined) {
    this.presetPicker = ref;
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

  constructor() {
    this.dashboardLayout.finishEditing$
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe(() => {
        if (this.rearrangeMode()) {
          this.toggleRearrangeMode();
        }
      });

    this.auth.getSettings().subscribe({
      next: (settings) => this.useDefaultCurrency(settings.defaultCurrency || 'USD'),
      error: () => this.useDefaultCurrency('USD'),
    });

    effect(() => {
      const accountId = this.auth.selectedAccountId();
      this.syncDashboardLayout(accountId);
      if (accountId) {
        this.loadAccountData(accountId);
      } else {
        this.chartSeq++;
        this.chartHistoryLoading.set(false);
        this.firstPurchaseDay.set(null);
        this.tradeHistory.set([]);
        this.cashMovements.set([]);
        this.cashHistoryIncomplete.set(false);
        this.cash.set(0);
        this.balances.set({});
        this.holdings.set([]);
        this.orders.set([]);
      }
    });

    // Redraw whenever live values or the range change.
    effect(() => {
      this.holdings();
      this.cash();
      this.selectedRange();
      this.includeCashBalance();
      this.chartHistoryLoading();
      this.firstPurchaseDay();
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

  toggleRearrangeMode(): void {
    if (this.rearrangeMode()) {
      this.saveLayout(this.auth.selectedAccountId(), this.widgetOrder());
    }
    this.rearrangeMode.update((enabled) => !enabled);
    this.presetMenuOpen.set(false);
  }

  togglePresetMenu(): void {
    this.presetMenuOpen.update((open) => !open);
  }

  @HostListener('document:click', ['$event'])
  closePresetMenuOnOutsideClick(event: MouseEvent): void {
    const target = event.target;
    if (this.presetMenuOpen() && target instanceof Node && !this.presetPicker?.nativeElement.contains(target)) {
      this.presetMenuOpen.set(false);
    }
  }

  applyPreset(preset: DashboardPreset): void {
    const accountId = this.auth.selectedAccountId();
    if (preset === 'custom') {
      const customOrder = accountId ? this.readStoredOrder(this.customPresetKey(accountId)) : null;
      if (!customOrder) {
        return;
      }
      this.widgetOrder.set(customOrder);
    } else {
      this.widgetOrder.set([...DASHBOARD_PRESETS[preset]]);
    }
    this.presetMenuOpen.set(false);
  }

  saveCustomPreset(): void {
    const accountId = this.auth.selectedAccountId();
    if (!accountId) {
      return;
    }
    this.writeStoredOrder(this.customPresetKey(accountId), this.widgetOrder());
    this.hasCustomPreset.set(this.readStoredOrder(this.customPresetKey(accountId)) !== null);
    this.presetMenuOpen.set(false);
  }

  dropWidget(event: CdkDragDrop<DashboardWidget[]>): void {
    const order = [...this.widgetOrder()];
    moveItemInArray(order, event.previousIndex, event.currentIndex);
    this.widgetOrder.set(order);
  }

  isWidgetAlone(index: number): boolean {
    const order = this.widgetOrder();
    const widget = order[index];
    if (!widget || widget === 'performance') {
      return false;
    }

    let segmentStart = index;
    while (segmentStart > 0 && order[segmentStart - 1] !== 'performance') {
      segmentStart--;
    }
    let segmentEnd = index;
    while (segmentEnd + 1 < order.length && order[segmentEnd + 1] !== 'performance') {
      segmentEnd++;
    }

    return index === segmentEnd && (segmentEnd - segmentStart + 1) % 2 === 1;
  }

  private syncDashboardLayout(accountId: string | null): void {
    if (this.layoutAccountId === accountId) {
      return;
    }
    if (this.layoutAccountId && this.rearrangeMode()) {
      this.saveLayout(this.layoutAccountId, this.widgetOrder());
    }
    this.layoutAccountId = accountId;
    this.widgetOrder.set(accountId
      ? this.readStoredOrder(this.layoutKey(accountId)) ?? [...DEFAULT_WIDGET_ORDER]
      : [...DEFAULT_WIDGET_ORDER]);
    this.hasCustomPreset.set(accountId !== null && this.readStoredOrder(this.customPresetKey(accountId)) !== null);
    this.presetMenuOpen.set(false);
  }

  private saveLayout(accountId: string | null, order: DashboardWidget[]): void {
    if (accountId) {
      this.writeStoredOrder(this.layoutKey(accountId), order);
    }
  }

  private normalizeWidgetOrder(value: unknown): DashboardWidget[] | null {
    if (!Array.isArray(value)) {
      return null;
    }
    const valid = new Set<DashboardWidget>(DEFAULT_WIDGET_ORDER);
    const order = value.filter((item): item is DashboardWidget => valid.has(item));
    const unique = [...new Set(order)];
    return [...unique, ...DEFAULT_WIDGET_ORDER.filter((widget) => !unique.includes(widget))];
  }

  private readStoredOrder(key: string): DashboardWidget[] | null {
    try {
      const stored = globalThis.localStorage?.getItem(key);
      return stored === null || stored === undefined ? null : this.normalizeWidgetOrder(JSON.parse(stored));
    } catch {
      return null;
    }
  }

  private writeStoredOrder(key: string, order: DashboardWidget[]): void {
    try {
      globalThis.localStorage?.setItem(key, JSON.stringify(order));
    } catch {
      // The in-memory layout still works when browser storage is unavailable.
    }
  }

  private layoutKey(accountId: string): string {
    return `${DASHBOARD_LAYOUT_KEY_PREFIX}${encodeURIComponent(accountId)}`;
  }

  private customPresetKey(accountId: string): string {
    return `${DASHBOARD_CUSTOM_KEY_PREFIX}${encodeURIComponent(accountId)}`;
  }

  absChange(q: MarketQuote) {
    return Math.abs(q.changePercent);
  }

  statusClass(status: string) {
    switch (status) {
      case 'FILLED':
        return 'text-bg-success';
      case 'REJECTED':
        return 'text-bg-secondary';
      case 'USER_CANCELLED':
      case 'SYSTEM_CANCELLED':
        return 'badge-cancelled';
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

  private useDefaultCurrency(currency: string): void {
    this.defaultCurrency.set(currency);
    this.http
      .get<Record<string, number>>('/fx/rates', { params: { to: currency } })
      .pipe(catchError(() => of(null)))
      .subscribe((rates) => {
        this.rates.set(rates);
        const balances = this.balances();
        this.cash.set(roundToCents(Object.entries(balances).reduce(
          (sum, [code, amount]) => sum + this.toDefault(Number(amount), code), 0,
        )));
        this.cdr.markForCheck();
      });
  }

  private loadChartData() {
    if (this.chartHistoryLoading()) {
      this.chartSeq++;
      this.chartLoading.set(true);
      return;
    }
    const holdings = this.holdings();
    const instruments = new Map<string, { instrumentId: string; marketId: string }>();
    holdings.forEach((holding) => instruments.set(holding.instrumentId, holding));
    this.tradeHistory().forEach((trade) => {
      if (trade.instrumentId && trade.marketId && trade.status === 'FILLED') {
        instruments.set(trade.instrumentId, { instrumentId: trade.instrumentId, marketId: trade.marketId });
      }
    });
    const seq = ++this.chartSeq;
    const missing = [...instruments.values()].filter((h) => !this.candleCache.has(h.instrumentId));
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

  // Replay filled trades and dated cash flows against each day's latest available close.
  private buildSeries(): { day: string; value: number | null }[] {
    const todayDate = new Date();
    const today = todayDate.toISOString().slice(0, 10);
    const startDate = new Date(todayDate);
    startDate.setUTCDate(startDate.getUTCDate() - RANGE_DAYS[this.selectedRange()]);
    const startDay = startDate.toISOString().slice(0, 10);
    const trades = this.tradeHistory()
      .flatMap((trade) => {
        if (trade.status !== 'FILLED' || !trade.instrumentId || (trade.side !== 'BUY' && trade.side !== 'SELL')) {
          return [];
        }
        const day = this.chartDay(trade.settlementDate ?? trade.tradeDate);
        return day ? [{ ...trade, day, instrumentId: trade.instrumentId }] : [];
      })
      .sort((a, b) => a.day.localeCompare(b.day) || (a.settlementDate ?? a.tradeDate).localeCompare(b.settlementDate ?? b.tradeDate));
    const firstPurchaseDay = trades.find((trade) => trade.side === 'BUY')?.day ?? null;
    this.firstPurchaseDay.set(firstPurchaseDay);

    const tradeById = new Map(trades.map((trade) => [trade.eventId, trade]));
    const flows: { day: string; amount: number }[] = [];
    const movementsWithTrade = new Set<string>();
    let incompleteCashHistory = false;
    for (const movement of this.cashMovements()) {
      const relatedTrade = movement.orderEventId ? tradeById.get(movement.orderEventId) : undefined;
      const day = movement.occurredAt
        ? this.chartDay(movement.occurredAt)
        : relatedTrade?.day ?? null;
      if (movement.orderEventId && relatedTrade) {
        movementsWithTrade.add(movement.orderEventId);
      }
      if (day) {
        flows.push({ day, amount: this.toDefault(Number(movement.amount), movement.currency ?? this.defaultCurrency()) });
      } else {
        incompleteCashHistory = true;
      }
    }
    for (const trade of trades) {
      if (trade.eventId && movementsWithTrade.has(trade.eventId)) {
        continue;
      }
      const amount = Number(trade.amount ?? 0);
      flows.push({
        day: trade.day,
        amount: this.toDefault(trade.side === 'BUY' ? -amount : amount, trade.currency ?? this.defaultCurrency()),
      });
    }
    this.cashHistoryIncomplete.set(incompleteCashHistory);
    const totalKnownFlows = flows.reduce((total, flow) => total + flow.amount, 0);
    const openingCash = this.cash() - totalKnownFlows;

    const instruments = new Map<string, {
      quantity: number;
      currency: string;
      prices: { day: string; value: number }[];
      priceIndex: number;
      lastPrice?: number;
    }>();
    for (const trade of trades) {
      if (!instruments.has(trade.instrumentId)) {
        const prices = (this.candleCache.get(trade.instrumentId) ?? [])
          .filter((point) => point.adjclose != null)
          .map((point) => ({ day: this.chartDay(point.date), value: Number(point.adjclose) }))
          .filter((point): point is { day: string; value: number } => point.day !== null)
          .sort((a, b) => a.day.localeCompare(b.day));
        const currency = trade.currency
          ?? this.holdings().find((holding) => holding.instrumentId === trade.instrumentId)?.currency
          ?? this.defaultCurrency();
        instruments.set(trade.instrumentId, { quantity: 0, currency, prices, priceIndex: 0 });
      }
    }
    let tradeIndex = 0;
    let flowIndex = 0;
    let cash = openingCash;
    flows.sort((a, b) => a.day.localeCompare(b.day));
    const days: string[] = [];
    const cursor = new Date(`${startDay}T00:00:00Z`);
    const end = new Date(`${today}T00:00:00Z`);
    while (cursor <= end) {
      days.push(cursor.toISOString().slice(0, 10));
      cursor.setUTCDate(cursor.getUTCDate() + 1);
    }
    return days.map((day) => {
      if (firstPurchaseDay === null || day < firstPurchaseDay) {
        return { day, value: null };
      }
      while (tradeIndex < trades.length && trades[tradeIndex].day <= day) {
        const trade = trades[tradeIndex++];
        const position = instruments.get(trade.instrumentId)!;
        position.quantity += trade.side === 'BUY' ? trade.quantity : -trade.quantity;
      }
      while (flowIndex < flows.length && flows[flowIndex].day <= day) {
        cash += flows[flowIndex++].amount;
      }

      let total = this.includeCashBalance() ? cash : 0;
      let missingPrice = false;
      for (const position of instruments.values()) {
        while (position.priceIndex < position.prices.length && position.prices[position.priceIndex].day <= day) {
          position.lastPrice = position.prices[position.priceIndex++].value;
        }
        if (position.quantity > 0) {
          if (position.lastPrice == null) {
            missingPrice = true;
          } else {
            total += this.toDefault(position.quantity * position.lastPrice, position.currency);
          }
        }
      }
      if (missingPrice) {
        return { day, value: null };
      }
      return { day, value: total };
    });
  }

  private chartDay(value: string | null | undefined): string | null {
    if (!value) {
      return null;
    }
    const timestamp = Date.parse(value);
    return Number.isNaN(timestamp) ? null : new Date(timestamp).toISOString().slice(0, 10);
  }

  private renderChart() {
    const canvas = this.canvas?.nativeElement;
    const series = this.buildSeries();
    const populated = series.filter((point): point is { day: string; value: number } => point.value !== null);
    this.chartPoints.set(populated);
    this.hasSeries.set(populated.length > 0);
    const first = populated[0]?.value;
    const lastValue = populated[populated.length - 1]?.value;
    const change = populated.length > 1 && first ? ((lastValue - first) / first) * 100 : 0;
    this.change.set(change);
    if (!canvas) {
      return;
    }

    const color = change >= 0 ? UP : DOWN;
    const dark = document.documentElement.getAttribute('data-bs-theme') === 'dark';
    const text = dark ? '#adb5bd' : '#566259';
    const grid = dark ? 'rgba(255, 255, 255, 0.07)' : 'rgba(30, 55, 32, 0.07)';
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency: this.defaultCurrency() });
    const axisCurrency = new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: this.defaultCurrency(),
      maximumFractionDigits: 0,
    });
    const values = populated.map((point) => point.value);
    const valueLabel = this.chartValueLabel();
    const dataMin = values.length ? Math.min(...values) : 0;
    const dataMax = values.length ? Math.max(...values) : 0;
    const padding = Math.max((dataMax - dataMin) * 0.15, Math.abs(dataMax) * 0.001, 1);
    const yMin = Math.max(0, dataMin - padding);
    const yMax = dataMax + padding;
    const data = {
      labels: series.map((p) => this.formatChartDate(p.day)),
      datasets: [
        {
          label: valueLabel,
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
          pointRadius: populated.length === 1 ? 3 : 0,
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
            label: (item: { parsed: { y: number | null } }) => ` ${valueLabel}: ${money.format(item.parsed.y ?? 0)}`,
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
    this.chartSeq++;
    this.chartHistoryLoading.set(true);
    this.chartLoading.set(true);
    this.firstPurchaseDay.set(null);
    this.http
      .get<{ balances: Record<string, number> | null }>(`/accounts/${accountId}`)
      .pipe(catchError(() => of({ balances: {} as Record<string, number> })))
      .subscribe((a) => {
        if (this.auth.selectedAccountId() === accountId) {
          const balances = a.balances ?? {};
          this.balances.set(balances);
          this.cash.set(roundToCents(Object.entries(balances).reduce(
            (sum, [currency, amount]) => sum + this.toDefault(Number(amount), currency), 0,
          )));
          this.cdr.markForCheck();
        }
      });

    // Open orders and settled order events live in separate endpoints, so both feed the list.
    forkJoin({
      open: this.http.get<OrderDto[]>(`/accounts/${accountId}/orders`).pipe(catchError(() => of([] as OrderDto[]))),
      events: this.http
        .get<OrderDto[]>('/order-events', { params: { accountId } })
        .pipe(catchError(() => of([] as OrderDto[]))),
      cashMovements: this.http
        .get<CashMovementDto[]>(`/accounts/${accountId}/cash-movements`)
        .pipe(catchError(() => of([] as CashMovementDto[]))),
    }).subscribe(({ open, events, cashMovements }) => {
      if (this.auth.selectedAccountId() !== accountId) {
        return;
      }
      this.tradeHistory.set(events);
      this.cashMovements.set(cashMovements);
      const firstPurchase = events
        .filter((event) => event.status === 'FILLED' && event.side === 'BUY')
        .map((event) => event.settlementDate ?? event.tradeDate)
        .filter((date) => Boolean(date))
        .sort((a, b) => Date.parse(a) - Date.parse(b))[0];
      this.firstPurchaseDay.set(firstPurchase ? firstPurchase.slice(0, 10) : null);
      this.chartHistoryLoading.set(false);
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
                exchangeName: h.exchangeName,
                quantity: h.quantity,
                currency: h.currency,
                marketValue: roundToCents(prices[i] * h.quantity),
              })),
            );
            this.cdr.markForCheck();
          }
        });
      });
  }
}
