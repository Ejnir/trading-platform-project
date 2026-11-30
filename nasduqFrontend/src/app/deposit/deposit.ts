import { CurrencyPipe } from '@angular/common';
import { Component, inject } from '@angular/core';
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

  amount: number | null = null;
  confirming = false;
  deposited: number | null = null;

  get selectedAccount() {
    return this.auth.accounts().find((a) => a.accountId === this.auth.selectedAccountId());
  }

  get validAmount(): boolean {
    return this.amount !== null && this.amount > 0 && Math.round(this.amount * 100) / 100 === this.amount;
  }

  requestDeposit(): void {
    this.deposited = null;
    if (this.validAmount) {
      this.confirming = true;
    }
  }

  confirm(): void {
    this.deposited = this.amount;
    this.amount = null;
    this.confirming = false;
  }

  cancel(): void {
    this.confirming = false;
  }
}
