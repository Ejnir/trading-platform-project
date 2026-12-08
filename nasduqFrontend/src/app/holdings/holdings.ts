import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { catchError, forkJoin, map, of, switchMap, timeout } from 'rxjs';
import { AuthService, UserAccount } from '../auth/auth.service';
import { Footer } from '../footer/footer';
import { ChartSeries, PriceHistoryChart } from '../price-history-chart/price-history-chart';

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

interface OrderEventRow {
  instrumentId: string;
  tradeDate: string;
  status: string;
  amount: number;
  side: 'BUY' | 'SELL';
  quantity: number;
}

const SERIES_COLORS = ['#368727', '#c9a227'];
const MAX_SELECTED = 2;

@Component({
  imports: [CurrencyPipe, DatePipe, DecimalPipe, FormsModule, RouterLink, Footer, PriceHistoryChart],
  selector: 'app-holdings',
  styleUrl: './holdings.css',
  templateUrl: './holdings.html',
})
export class Holdings implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);
  private requestSeq = 0;

  fills: OrderEventRow[] = [];
  buys: OrderEventRow[] = [];
  selectedIds: string[] = [];
  chartSeries: ChartSeries[] = [];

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

  get selectedRows(): HoldingRow[] {
    return this.selectedIds
      .map((id) => this.rows.find((r) => r.instrumentId === id))
      .filter((r): r is HoldingRow => !!r);
  }

  label(row: HoldingRow): string {
    return `${row.instrumentSymbol} (${row.exchangeName})`;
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
    this.updateChartSeries();
    this.cdr.markForCheck();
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
        this.fills = [];
        this.buys = [];
        this.chartSeries = [];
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
        this.fills = events.filter((e) => e.status === 'FILLED');
        this.buys = this.fills
          .filter((e) => e.side === 'BUY')
          .sort((a, b) => b.tradeDate.localeCompare(a.tradeDate));
        const latest = this.buys.find((e) => this.rows.some((r) => r.instrumentId === e.instrumentId));
        if (latest && this.selectedIds.length === 1 && this.selectedIds[0] !== latest.instrumentId) {
          this.selectedIds = [latest.instrumentId];
        }
        this.updateChartSeries();
        this.cdr.markForCheck();
      });
  }

  // The chart input must keep a stable reference between changes.
  private updateChartSeries(): void {
    this.chartSeries = this.selectedRows.map((row) => ({
      instrumentId: row.instrumentId,
      marketId: row.marketId,
      label: this.label(row),
      currency: row.currency,
      quantity: row.quantity,
      latestPrice: row.price,
      trades: this.fills.filter((e) => e.instrumentId === row.instrumentId),
    }));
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
    this.fills = [];
    this.buys = [];
    this.chartSeries = [];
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
          this.updateChartSeries();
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
