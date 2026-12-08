import { CurrencyPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Breakdown } from '../breakdown/breakdown';
import { catchError, forkJoin, map, of, switchMap } from 'rxjs';
import { AuthService, UserAccount } from '../auth/auth.service';

interface HoldingRow {
  instrumentId: string;
  marketId: string;
  quantity: number;
}

interface PriceRow {
  price: number;
  currency: string;
}

interface CurrencyTotal {
  currency: string;
  total: number;
}

interface AccountBalance {
  state: 'loading' | 'ready' | 'error';
  amounts: Record<string, number> | null;
}

interface AccountValue {
  state: 'loading' | 'ready' | 'error';
  totals: CurrencyTotal[];
}

@Component({
  imports: [Breakdown, CurrencyPipe, RouterLink],
  selector: 'app-accounts',
  styleUrl: './accounts.css',
  templateUrl: './accounts.html',
})
export class Accounts implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  readonly auth = inject(AuthService);

  loading = true;
  loadError = false;
  values: Record<string, AccountValue> = {};
  balances: Record<string, AccountBalance> = {};
  currency = 'USD';
  readonly currencies = ['USD', 'GBP', 'INR'];
  // Units of the default currency per unit of each currency
  rates: Record<string, number> | null = null;

  ngOnInit(): void {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.currency = settings.defaultCurrency || 'USD';
        this.loadRates();
        this.cdr.markForCheck();
      },
      error: () => this.loadRates(),
    });
    this.auth.fetchAccounts().subscribe({
      next: (accounts) => {
        this.loading = false;
        accounts.filter((a) => a.role === 'INVESTOR').forEach((a) => {
          this.loadBalance(a);
          this.loadValue(a);
        });
        this.cdr.markForCheck();
      },
      error: () => {
        this.loading = false;
        this.loadError = true;
        this.cdr.markForCheck();
      },
    });
  }

  select(account: UserAccount): void {
    this.auth.selectAccount(account.accountId);
  }

  totalCash(accountId: string): number | null {
    const amounts = this.balances[accountId]?.amounts;
    if (!amounts || !this.rates) {
      return null;
    }
    return this.currencies.reduce((sum, code) => sum + (amounts[code] ?? 0) * (this.rates?.[code] ?? 0), 0);
  }

  // One line per non-zero balance, for the hover text on the total
  cashBreakdown(accountId: string): string[] {
    const amounts = this.balances[accountId]?.amounts ?? {};
    return this.breakdown(this.currencies.map((code) => [code, amounts[code] ?? 0]));
  }

  holdingsBreakdown(accountId: string): string[] {
    return this.breakdown((this.values[accountId]?.totals ?? []).map((t) => [t.currency, t.total]));
  }

  private breakdown(entries: (string | number)[][]): string[] {
    return entries
      .filter(([, amount]) => (amount as number) > 0)
      .map(([code, amount]) => new Intl.NumberFormat(undefined, { style: 'currency', currency: code as string }).format(amount as number));
  }

  totalHoldings(accountId: string): number | null {
    const value = this.values[accountId];
    if (value?.state !== 'ready' || !this.rates) {
      return null;
    }
    return value.totals.reduce((sum, t) => sum + t.total * (this.rates?.[t.currency] ?? 0), 0);
  }

  private loadRates(): void {
    this.http.get<Record<string, number>>('/fx/rates', { params: { to: this.currency } }).subscribe({
      next: (rates) => {
        this.rates = rates;
        this.cdr.markForCheck();
      },
      error: () => undefined,
    });
  }

  private loadBalance(account: UserAccount): void {
    this.balances[account.accountId] = { state: 'loading', amounts: null };
    this.http.get<{ balances: Record<string, number> | null }>(`/accounts/${encodeURIComponent(account.accountId)}`).subscribe({
      next: (res) => {
        this.balances[account.accountId] = { state: 'ready', amounts: res.balances ?? {} };
        this.cdr.markForCheck();
      },
      error: () => {
        this.balances[account.accountId] = { state: 'error', amounts: null };
        this.cdr.markForCheck();
      },
    });
  }

  private loadValue(account: UserAccount): void {
    this.values[account.accountId] = { state: 'loading', totals: [] };
    this.http
      .get<HoldingRow[]>(`/accounts/${account.accountId}/holdings`)
      .pipe(
        switchMap((holdings) => {
          if (holdings.length === 0) {
            return of<CurrencyTotal[]>([]);
          }
          return forkJoin(holdings.map((holding) => this.http.get<PriceRow>(
            `/markets/${encodeURIComponent(holding.marketId)}/instruments/${encodeURIComponent(holding.instrumentId)}/price`,
          ))).pipe(
            map((prices) => {
              const byId = new Map(holdings.map((holding, i) => [holding.instrumentId, prices[i]]));
              const totals = new Map<string, number>();
              for (const h of holdings) {
                const p = byId.get(h.instrumentId)!;
                totals.set(p.currency, (totals.get(p.currency) ?? 0) + p.price * h.quantity);
              }
              return [...totals].map(([currency, total]) => ({ currency, total }));
            }),
          );
        }),
        catchError(() => of(null)),
      )
      .subscribe((totals) => {
        this.values[account.accountId] = totals ? { state: 'ready', totals } : { state: 'error', totals: [] };
        this.cdr.markForCheck();
      });
  }
}
