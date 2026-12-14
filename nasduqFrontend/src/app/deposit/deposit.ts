import { CurrencyPipe, DecimalPipe } from '@angular/common';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../auth/auth.service';

interface AccountBalances {
  balances: Record<string, number> | null;
  buyingPowers: Record<string, number> | null;
}

@Component({
  imports: [CurrencyPipe, DecimalPipe, FormsModule],
  selector: 'app-deposit',
  styleUrl: '../profile/profile.css',
  templateUrl: './deposit.html',
})
export class Deposit {
  private readonly auth = inject(AuthService);
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private balanceRequestId = 0;
  private rateRequestId = 0;

  readonly currencies = ['USD', 'GBP', 'INR'];
  balances: Record<string, number> | null = null;
  // Excludes funds reserved by pending buy orders
  available: Record<string, number> | null = null;
  balanceState: 'loading' | 'ready' | 'error' = 'loading';
  currency = 'USD';

  amount: number | null = null;
  depositCurrency = 'USD';
  confirming = false;
  deposited: { amount: number; currency: string } | null = null;
  depositing = false;
  errorMessage = '';

  convertFrom = 'USD';
  convertTo = 'GBP';
  convertAmount: number | null = null;
  rate: number | null = null;
  rateState: 'idle' | 'loading' | 'ready' | 'error' = 'idle';
  confirmingConversion = false;
  converting = false;
  converted: { from: string; amount: number; to: string; credited: number } | null = null;
  conversionError = '';

  constructor() {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.currency = settings.defaultCurrency || 'USD';
        this.depositCurrency = this.currency;
        this.convertFrom = this.currency;
        this.convertTo = this.currencies.find((code) => code !== this.currency) ?? 'GBP';
        this.loadRate();
        this.cdr.markForCheck();
      },
      error: () => undefined,
    });
    effect(() => this.loadBalance(this.auth.selectedAccountId()));
  }

  get selectedAccount() {
    return this.auth.accounts().find((a) => a.accountId === this.auth.selectedAccountId());
  }

  get validAmount(): boolean {
    return this.isMoney(this.amount);
  }

  get validConversion(): boolean {
    return (
      this.isMoney(this.convertAmount) &&
      this.convertFrom !== this.convertTo &&
      this.rateState === 'ready' &&
      this.convertAmount! <= (this.available?.[this.convertFrom] ?? 0)
    );
  }

  get estimatedCredit(): number | null {
    return this.rate !== null && this.convertAmount ? this.convertAmount * this.rate : null;
  }

  get conversionHint(): string {
    if (this.convertFrom === this.convertTo) {
      return 'Choose two different currencies.';
    }
    if (this.isMoney(this.convertAmount) && this.convertAmount! > (this.available?.[this.convertFrom] ?? 0)) {
      return `You can convert up to ${(this.available?.[this.convertFrom] ?? 0).toFixed(2)} ${this.convertFrom}; funds reserved by pending orders are excluded.`;
    }
    return '';
  }

  private isMoney(value: number | null): boolean {
    return value !== null && value > 0 && Math.round(value * 100) / 100 === value;
  }

  private applyBalances(res: AccountBalances): void {
    this.balances = res.balances ?? {};
    this.available = res.buyingPowers ?? this.balances;
    this.balanceState = 'ready';
  }

  private loadBalance(accountId: string | null): void {
    const requestId = ++this.balanceRequestId;
    this.balances = null;
    this.available = null;
    this.balanceState = 'loading';
    if (!accountId) {
      return;
    }
    this.http.get<AccountBalances>(`/accounts/${encodeURIComponent(accountId)}`).subscribe({
      next: (res) => {
        if (requestId === this.balanceRequestId) {
          this.applyBalances(res);
          this.cdr.markForCheck();
        }
      },
      error: () => {
        if (requestId === this.balanceRequestId) {
          this.balanceState = 'error';
          this.cdr.markForCheck();
        }
      },
    });
  }

  requestDeposit(): void {
    this.deposited = null;
    this.errorMessage = '';
    if (this.validAmount) {
      this.confirming = true;
    }
  }

  confirm(): void {
    const account = this.selectedAccount;
    if (!account || !this.validAmount || this.depositing) {
      return;
    }
    const deposit = { amount: this.amount!, currency: this.depositCurrency };
    this.depositing = true;
    this.errorMessage = '';
    this.http
      .post<AccountBalances>(`/accounts/${encodeURIComponent(account.accountId)}/deposits`, deposit)
      .subscribe({
        next: (res) => {
          this.deposited = deposit;
          this.amount = null;
          this.confirming = false;
          this.depositing = false;
          if (account.accountId === this.auth.selectedAccountId()) {
            this.applyBalances(res);
          }
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse) => {
          this.errorMessage = error.status === 409
            ? 'This account is not active, so it cannot receive deposits.'
            : 'The deposit could not be completed. Please try again.';
          this.confirming = false;
          this.depositing = false;
          this.cdr.markForCheck();
        },
      });
  }

  cancel(): void {
    this.confirming = false;
  }

  // Rate is units of `convertTo` per unit of `convertFrom`
  loadRate(): void {
    this.confirmingConversion = false;
    this.rate = null;
    if (this.convertFrom === this.convertTo) {
      this.rateState = 'idle';
      return;
    }
    const requestId = ++this.rateRequestId;
    const from = this.convertFrom;
    this.rateState = 'loading';
    this.http.get<Record<string, number>>('/fx/rates', { params: { to: this.convertTo } }).subscribe({
      next: (rates) => {
        if (requestId === this.rateRequestId) {
          this.rate = rates[from] ?? null;
          this.rateState = this.rate === null ? 'error' : 'ready';
          this.cdr.markForCheck();
        }
      },
      error: () => {
        if (requestId === this.rateRequestId) {
          this.rateState = 'error';
          this.cdr.markForCheck();
        }
      },
    });
  }

  requestConversion(): void {
    this.converted = null;
    this.conversionError = '';
    if (this.validConversion) {
      this.confirmingConversion = true;
    }
  }

  confirmConversion(): void {
    const account = this.selectedAccount;
    if (!account || !this.validConversion || this.converting) {
      return;
    }
    const request = { from: this.convertFrom, to: this.convertTo, amount: this.convertAmount! };
    const credited = this.estimatedCredit ?? 0;
    this.converting = true;
    this.conversionError = '';
    this.http
      .post<AccountBalances>(`/accounts/${encodeURIComponent(account.accountId)}/conversions`, request)
      .subscribe({
        next: (res) => {
          this.converted = { from: request.from, amount: request.amount, to: request.to, credited };
          this.convertAmount = null;
          this.confirmingConversion = false;
          this.converting = false;
          if (account.accountId === this.auth.selectedAccountId()) {
            this.applyBalances(res);
          }
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse) => {
          this.conversionError = error.status === 400
            ? 'The conversion was rejected, most likely because the balance is too low. Please review the amount.'
            : error.status === 503
              ? 'The exchange rate is unavailable right now. Please try again shortly.'
              : 'The conversion could not be completed. Please try again.';
          this.confirmingConversion = false;
          this.converting = false;
          this.cdr.markForCheck();
        },
      });
  }

  cancelConversion(): void {
    this.confirmingConversion = false;
  }
}
