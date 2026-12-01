import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { forkJoin, map, of, switchMap, timeout } from 'rxjs';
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

@Component({
  imports: [CurrencyPipe, DatePipe, DecimalPipe, FormsModule, RouterLink, Footer],
  selector: 'app-holdings',
  styleUrl: './holdings.css',
  templateUrl: './holdings.html',
})
export class Holdings implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);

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
    this.loading = true;
    this.loaded = false;
    this.errorMessage = '';
    this.searchTerm = '';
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
