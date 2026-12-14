import { CurrencyPipe } from '@angular/common';
import { HttpClient, HttpParams } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { catchError, of, timeout } from 'rxjs';
import { AuthService } from '../auth/auth.service';
import { Footer } from '../footer/footer';
import { TradableInstrument } from '../instrument-picker/instrument-picker';
import { ChartSeries, ChartTrade, PriceHistoryChart, SERIES_COLORS } from '../price-history-chart/price-history-chart';

interface MarketOption {
  marketId: string;
  marketSymbol: string;
}

interface ChartedInstrument {
  marketId: string;
  instrument: TradableInstrument;
}

interface OrderEventRow extends ChartTrade {
  instrumentId: string;
  status: string;
}

const MAX_CHARTED = SERIES_COLORS.length;
const REQUEST_TIMEOUT_MS = 8000;

@Component({
  imports: [CurrencyPipe, Footer, FormsModule, PriceHistoryChart],
  selector: 'app-instruments',
  styleUrl: './instruments.css',
  templateUrl: './instruments.html',
})
export class Instruments implements OnInit {
  private readonly auth = inject(AuthService);
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly router = inject(Router);
  private fills: OrderEventRow[] = [];
  private fillsRequestSeq = 0;
  private instrumentsRequestSeq = 0;
  private pricesRequestSeq = 0;
  private defaultMarketId = '';

  readonly maxCharted = MAX_CHARTED;
  settingsLoaded = false;
  markets: MarketOption[] = [];
  marketsLoading = true;
  marketsUnavailable = false;
  selectedMarketId = '';
  instruments: TradableInstrument[] = [];
  instrumentsLoading = false;
  instrumentsUnavailable = false;
  livePricesLoading = false;
  currentPage = 0;
  readonly pageSize = 25;
  searchTerm = '';
  selectedInstrument: TradableInstrument | null = null;
  charted: ChartedInstrument[] = [];
  chartSeries: ChartSeries[] = [];
  orderTargetId = '';

  get selectableMarkets(): MarketOption[] {
    return this.markets.filter((market) => market.marketSymbol.toUpperCase() !== 'FX');
  }

  constructor() {
    effect(() => {
      const accountId = this.auth.selectedAccountId();
      const seq = ++this.fillsRequestSeq;
      this.fills = [];
      this.updateChartSeries();
      if (!accountId) {
        return;
      }
      // Trade markers are optional, so a failed lookup just hides them.
      this.http
        .get<OrderEventRow[]>('/order-events', { params: { accountId } })
        .pipe(catchError(() => of<OrderEventRow[]>([])))
        .subscribe((events) => {
          if (seq !== this.fillsRequestSeq) {
            return;
          }
          this.fills = events.filter((e) => e.status === 'FILLED');
          this.updateChartSeries();
          this.cdr.markForCheck();
        });
    });
  }

  get filteredInstruments(): TradableInstrument[] {
    const query = this.searchTerm.trim().toLocaleLowerCase();
    if (!query) {
      return this.instruments;
    }
    return this.instruments.filter((i) =>
      `${i.symbol} ${i.companyName ?? ''} ${i.exchangeName} ${i.assetClass}`.toLocaleLowerCase().includes(query),
    );
  }

  get displayedInstruments(): TradableInstrument[] {
    const start = this.currentPage * this.pageSize;
    return this.filteredInstruments.slice(start, start + this.pageSize);
  }

  get pageCount(): number {
    return Math.max(1, Math.ceil(this.filteredInstruments.length / this.pageSize));
  }

  displaySymbol(symbol: string): string {
    return symbol.replace(/\.NS$/i, ' (NSE)').replace(/\.BO$/i, ' (BSE)');
  }

  // Charted instruments first, then the highlighted row if it isn't already charted.
  get orderCandidates(): ChartedInstrument[] {
    const sel = this.selectedInstrument;
    return sel && !this.isCharted(sel.instrumentId)
      ? [...this.charted, { marketId: this.selectedMarketId, instrument: sel }]
      : this.charted;
  }

  get orderTarget(): ChartedInstrument | null {
    const all = this.orderCandidates;
    return all.find((c) => c.instrument.instrumentId === this.orderTargetId) ?? all[0] ?? null;
  }

  createOrder(): void {
    const target = this.orderTarget;
    if (target) {
      void this.router.navigate(['/orders/new'], {
        queryParams: { instrumentId: target.instrument.instrumentId, marketId: target.marketId },
      });
    }
  }

  ngOnInit(): void {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.defaultMarketId = settings.defaultMarketId ?? '';
        this.settingsLoaded = true;
        this.loadMarkets();
        this.cdr.markForCheck();
      },
      error: () => {
        this.settingsLoaded = true;
        this.loadMarkets();
        this.cdr.markForCheck();
      },
    });
  }

  selectMarket(marketId: string): void {
    const seq = ++this.instrumentsRequestSeq;
    this.selectedMarketId = marketId;
    this.searchTerm = '';
    this.selectedInstrument = null;
    this.instruments = [];
    this.currentPage = 0;
    this.pricesRequestSeq++;
    this.livePricesLoading = false;
    this.instrumentsUnavailable = false;
    this.instrumentsLoading = false;
    if (!marketId) {
      return;
    }
    this.instrumentsLoading = true;
    this.http
      .get<TradableInstrument[]>(`/markets/${encodeURIComponent(marketId)}/instruments`)
      .pipe(timeout({ first: REQUEST_TIMEOUT_MS }))
      .subscribe({
        next: (instruments) => {
          if (seq !== this.instrumentsRequestSeq) {
            return;
          }
          this.instruments = instruments;
          this.instrumentsLoading = false;
          this.loadVisiblePrices();
          this.cdr.markForCheck();
        },
        error: () => {
          if (seq !== this.instrumentsRequestSeq) {
            return;
          }
          this.instrumentsLoading = false;
          this.instrumentsUnavailable = true;
          this.cdr.markForCheck();
        },
      });
  }

  searchChanged(): void {
    this.currentPage = 0;
    this.loadVisiblePrices();
  }

  changePage(page: number): void {
    this.currentPage = Math.max(0, Math.min(page, this.pageCount - 1));
    this.loadVisiblePrices();
  }

  private loadVisiblePrices(): void {
    const marketId = this.selectedMarketId;
    const instruments = this.displayedInstruments;
    const seq = ++this.pricesRequestSeq;
    if (!marketId || instruments.length === 0) {
      this.livePricesLoading = false;
      return;
    }
    let params = new HttpParams();
    for (const instrument of instruments) {
      params = params.append('instrumentIds', instrument.instrumentId);
    }
    this.livePricesLoading = true;
    this.http
      .get<Record<string, number>>(`/markets/${encodeURIComponent(marketId)}/instruments/prices`, { params })
      .pipe(timeout({ first: 30000 }))
      .subscribe({
        next: (prices) => {
          if (seq !== this.pricesRequestSeq || marketId !== this.selectedMarketId) {
            return;
          }
          this.instruments = this.instruments.map((instrument) => ({
            ...instrument,
            latestPrice: prices[instrument.instrumentId] ?? instrument.latestPrice,
          }));
          this.livePricesLoading = false;
          this.cdr.markForCheck();
        },
        error: () => {
          if (seq !== this.pricesRequestSeq) {
            return;
          }
          this.livePricesLoading = false;
          this.cdr.markForCheck();
        },
      });
  }

  select(instrument: TradableInstrument): void {
    this.selectedInstrument = instrument;
    this.cdr.markForCheck();
  }

  isCharted(instrumentId: string): boolean {
    return this.charted.some((c) => c.instrument.instrumentId === instrumentId);
  }

  get chartFull(): boolean {
    return this.charted.length >= MAX_CHARTED;
  }

  toggleChart(instrument: TradableInstrument): void {
    if (this.isCharted(instrument.instrumentId)) {
      this.removeFromChart(instrument.instrumentId);
    } else if (!this.chartFull) {
      this.charted = [...this.charted, { marketId: this.selectedMarketId, instrument }];
      this.updateChartSeries();
    }
  }

  removeFromChart(instrumentId: string): void {
    this.charted = this.charted.filter((c) => c.instrument.instrumentId !== instrumentId);
    this.updateChartSeries();
  }

  resetChart(): void {
    this.charted = [];
    this.updateChartSeries();
  }

  colorAt(index: number): string {
    return SERIES_COLORS[index % SERIES_COLORS.length];
  }

  private loadMarkets(): void {
    this.http.get<MarketOption[]>('/markets').pipe(timeout({ first: REQUEST_TIMEOUT_MS })).subscribe({
      next: (markets) => {
        this.markets = markets;
        this.marketsLoading = false;
        if (this.defaultMarketId && markets.some((m) => m.marketId === this.defaultMarketId)) {
          this.selectMarket(this.defaultMarketId);
        }
        this.cdr.markForCheck();
      },
      error: () => {
        this.marketsLoading = false;
        this.marketsUnavailable = true;
        this.cdr.markForCheck();
      },
    });
  }

  // The chart input must keep a stable reference between changes.
  private updateChartSeries(): void {
    this.chartSeries = this.charted.map(({ marketId, instrument }) => ({
      instrumentId: instrument.instrumentId,
      marketId,
      label: `${instrument.symbol} (${instrument.exchangeName})`,
      currency: instrument.currency,
      // The stored close is seeded demo data, so it must not replace the real candle history's last point.
      latestPrice: null,
      trades: this.fills.filter((e) => e.instrumentId === instrument.instrumentId),
    }));
  }
}
