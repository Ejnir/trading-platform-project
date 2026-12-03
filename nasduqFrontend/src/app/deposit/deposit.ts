import { CurrencyPipe } from '@angular/common';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../auth/auth.service';

@Component({
  imports: [CurrencyPipe, FormsModule],
  selector: 'app-deposit',
  styleUrl: '../profile/profile.css',
  templateUrl: './deposit.html',
})
export class Deposit {
  private readonly auth = inject(AuthService);
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private balanceRequestId = 0;

  balance: number | null = null;
  balanceState: 'loading' | 'ready' | 'error' = 'loading';
  currency = 'USD';

  amount: number | null = null;
  confirming = false;
  deposited: number | null = null;
  depositing = false;
  errorMessage = '';

  constructor() {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.currency = settings.defaultCurrency || 'USD';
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
    return this.amount !== null && this.amount > 0 && Math.round(this.amount * 100) / 100 === this.amount;
  }

  private loadBalance(accountId: string | null): void {
    const requestId = ++this.balanceRequestId;
    this.balance = null;
    this.balanceState = 'loading';
    if (!accountId) {
      return;
    }
    this.http.get<{ cashBalance: number | null }>(`/accounts/${encodeURIComponent(accountId)}`).subscribe({
      next: (res) => {
        if (requestId === this.balanceRequestId) {
          this.balance = res.cashBalance ?? 0;
          this.balanceState = 'ready';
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
    const amount = this.amount!;
    this.depositing = true;
    this.errorMessage = '';
    this.http
      .post<{ cashBalance: number | null }>(`/accounts/${encodeURIComponent(account.accountId)}/deposits`, { amount })
      .subscribe({
        next: (res) => {
          this.deposited = amount;
          this.amount = null;
          this.confirming = false;
          this.depositing = false;
          if (account.accountId === this.auth.selectedAccountId()) {
            this.balance = res.cashBalance ?? 0;
            this.balanceState = 'ready';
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
}
