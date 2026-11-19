import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { TimeoutError, timeout } from 'rxjs';
import { InstrumentPicker } from '../instrument-picker/instrument-picker';

interface AccountOption {
  accountId: string;
  accountName: string;
  accountStatus: string;
  role: string;
}

type OrderSide = 'BUY' | 'SELL';

interface OrderResponse {
  orderId: string;
  accountId: string;
  instrumentId: string;
  side: OrderSide;
  quantity: number;
  status: string;
  tradeDate: string;
}

@Component({
  imports: [FormsModule, InstrumentPicker],
  selector: 'app-orders',
  styleUrl: './orders.css',
  templateUrl: './orders.html',
})
export class Orders implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly requestTimeoutMs = 30000;
  private readonly uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  accounts: AccountOption[] = [];
  accountsLoading = true;
  accountsUnavailable = false;
  accountId = '';
  instrumentId = '';
  side: OrderSide = 'BUY';
  quantity = 1;
  placingOrder = false;
  errorMessage = '';
  placedOrder: OrderResponse | null = null;

  ngOnInit(): void {
    this.http.get<AccountOption[]>('/accounts').pipe(timeout({ first: this.requestTimeoutMs })).subscribe({
      next: (accounts) => {
        this.accounts = accounts.filter(
          (account) => account.role === 'INVESTOR' && account.accountStatus === 'ACTIVE',
        );
        this.accountsLoading = false;
        if (!this.accountId && this.accounts.length > 0) {
          this.accountId = this.accounts[0].accountId;
        }
        this.cdr.markForCheck();
      },
      error: () => {
        this.accountsLoading = false;
        this.accountsUnavailable = true;
        this.cdr.markForCheck();
      },
    });
  }

  placeOrder(): void {
    this.errorMessage = '';
    this.placedOrder = null;

    if (!this.uuidPattern.test(this.accountId.trim())) {
      this.errorMessage = 'Enter a valid investor account ID.';
      return;
    }
    if (!this.uuidPattern.test(this.instrumentId.trim())) {
      this.errorMessage = 'Enter a valid instrument ID.';
      return;
    }
    if (!Number.isInteger(this.quantity) || this.quantity < 1) {
      this.errorMessage = 'Quantity must be a whole number greater than zero.';
      return;
    }

    this.placingOrder = true;
    this.http
      .post<OrderResponse>(`/accounts/${this.accountId.trim()}/orders`, {
        instrumentId: this.instrumentId.trim(),
        side: this.side,
        quantity: this.quantity,
      })
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (order) => {
          this.placedOrder = order;
          this.placingOrder = false;
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse | TimeoutError) => {
          this.errorMessage =
            error instanceof TimeoutError
              ? 'The trading service took too long to respond. Check your orders before trying again.'
              : this.getErrorMessage(error);
          this.placingOrder = false;
          this.cdr.markForCheck();
        },
      });
  }

  onInstrumentSelected(instrumentId: string): void {
    this.instrumentId = instrumentId;
  }

  private getErrorMessage(error: HttpErrorResponse): string {
    if (error.status === 0) {
      return 'Could not reach the trading service. Check that the backend is running on port 8081.';
    }

    const body = error.error as { message?: unknown; error?: unknown } | string | null;
    if (typeof body === 'string' && body.trim()) {
      return body;
    }
    if (body && typeof body === 'object') {
      if (typeof body.message === 'string' && body.message.trim()) {
        return body.message;
      }
      if (typeof body.error === 'string' && body.error.trim()) {
        return body.error;
      }
    }

    return `Order could not be placed (HTTP ${error.status}). Check the account, instrument, and available funds.`;
  }
}
