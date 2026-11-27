import { CurrencyPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, effect, inject } from '@angular/core';
import { forkJoin, map, of, switchMap, timeout } from 'rxjs';
import { AuthService, UserAccount } from '../auth/auth.service';

interface HoldingDto {
  holdingId: string;
  instrumentId: string;
  instrumentSymbol: string;
  companyName: string | null;
  assetClass: string | null;
  quantity: number;
}

interface PriceDto {
  price: number;
  currency: string;
}

interface HoldingRow extends HoldingDto {
  price: number;
  currency: string;
  marketValue: number;
}

@Component({
  imports: [CurrencyPipe],
  selector: 'app-holdings',
  styleUrl: './holdings.css',
  templateUrl: './holdings.html',
})
export class Holdings {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);

  rows: HoldingRow[] = [];
  loaded = false;
  loading = false;
  errorMessage = '';

  get selectedAccount(): UserAccount | undefined {
    return this.auth.accounts().find((account) => account.accountId === this.auth.selectedAccountId());
  }

  constructor() {
    effect(() => {
      const accountId = this.selectedAccount?.accountId;
      if (accountId) {
        this.load(accountId);
      } else {
        this.rows = [];
        this.loaded = false;
        this.loading = false;
        this.errorMessage = '';
      }
    });
  }

  private load(accountId: string): void {
    this.loading = true;
    this.loaded = false;
    this.errorMessage = '';
    this.http
      .get<HoldingDto[]>(`/accounts/${accountId}/holdings`)
      .pipe(
        switchMap((holdings) => {
          if (holdings.length === 0) {
            return of<HoldingRow[]>([]);
          }
          const ids = [...new Set(holdings.map((h) => h.instrumentId))];
          return forkJoin(ids.map((id) => this.http.get<PriceDto>(`/instruments/${id}/price`))).pipe(
            map((prices) => {
              const byId = new Map(ids.map((id, i) => [id, prices[i]]));
              return holdings.map((h) => {
                const p = byId.get(h.instrumentId)!;
                return { ...h, price: p.price, currency: p.currency, marketValue: p.price * h.quantity };
              });
            }),
          );
        }),
        timeout({ first: 30000 }),
      )
      .subscribe({
        next: (rows) => {
          if (this.auth.selectedAccountId() !== accountId) {
            return;
          }
          this.rows = rows;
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
