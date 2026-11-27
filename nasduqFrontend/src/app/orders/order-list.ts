import { DatePipe } from '@angular/common';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, effect, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { forkJoin, TimeoutError, timeout } from 'rxjs';
import { AuthService, UserAccount } from '../auth/auth.service';
import { Footer } from '../footer/footer';

interface OrderRow {
  orderId: string;
  accountId: string;
  instrumentId: string;
  instrumentSymbol: string;
  side: 'BUY' | 'SELL';
  quantity: number;
  status: string;
  tradeDate: string;
  price: number | null;
}

interface OrderEventRow {
  eventId: string;
  instrumentSymbol: string;
  tradeDate: string;
  settlementDate: string | null;
  status: string;
  amount: number;
  side: 'BUY' | 'SELL';
  quantity: number;
}

@Component({
  imports: [RouterLink, DatePipe, Footer],
  selector: 'app-order-list',
  styleUrl: './orders.css',
  templateUrl: './order-list.html',
})
export class OrderList {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);
  private readonly uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  get selectedAccount(): UserAccount | undefined {
    return this.auth.accounts().find((account) => account.accountId === this.auth.selectedAccountId());
  }

  orders: OrderRow[] = [];
  events: OrderEventRow[] = [];
  loaded = false;
  loading = false;
  errorMessage = '';

  constructor() {
    effect(() => {
      const accountId = this.selectedAccount?.accountId;
      if (accountId) {
        this.loadOrders(accountId);
      } else {
        this.orders = [];
        this.events = [];
        this.loaded = false;
        this.loading = false;
        this.errorMessage = '';
      }
    });
  }

  private loadOrders(accountId: string): void {
    const id = accountId.trim();
    this.errorMessage = '';
    if (!this.uuidPattern.test(id)) {
      this.errorMessage = 'The selected account ID is invalid.';
      return;
    }

    this.loading = true;
    this.loaded = false;
    forkJoin({
      orders: this.http.get<OrderRow[]>(`/accounts/${id}/orders`),
      events: this.http.get<OrderEventRow[]>('/order-events', { params: { accountId: id } }),
    })
      .pipe(timeout({ first: 30000 }))
      .subscribe({
        next: ({ orders, events }) => {
          if (this.auth.selectedAccountId() !== id) {
            return;
          }
          this.orders = orders;
          this.events = events;
          this.loaded = true;
          this.loading = false;
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse | TimeoutError) => {
          if (this.auth.selectedAccountId() !== id) {
            return;
          }
          this.errorMessage =
            error instanceof TimeoutError
              ? 'The backend did not respond in time. Please try again.'
              : error.status === 0
                ? 'Unable to connect to the backend. Please check your connection and try again.'
                : 'Unable to load orders for the selected account. Please try again.';
          this.loaded = false;
          this.loading = false;
          this.cdr.markForCheck();
        },
      });
  }
}
