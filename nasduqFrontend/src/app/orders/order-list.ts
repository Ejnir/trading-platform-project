import { DatePipe, DecimalPipe, formatDate } from '@angular/common';
import { HttpClient, HttpContext, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, LOCALE_ID, OnDestroy, effect, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { forkJoin, of, TimeoutError, timeout } from 'rxjs';
import { BACKGROUND_REQUEST } from '../auth/auth.interceptor';
import { AuthService, UserAccount } from '../auth/auth.service';
import { Footer } from '../footer/footer';
import { OrderNotificationService } from '../order-notification.service';
import {
  StatusChange,
  isCancellable,
  statusDetailLabel,
  statusKind,
  statusLabel,
} from './order-status';

export const ORDER_REFRESH_INTERVAL_MS = 5000;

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
  statusHistory?: StatusChange[];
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
  statusHistory?: StatusChange[] | null;
  accountName?: string | null;
}

@Component({
  imports: [RouterLink, DatePipe, DecimalPipe, Footer],
  selector: 'app-order-list',
  styleUrl: './orders.css',
  templateUrl: './order-list.html',
})
export class OrderList implements OnDestroy {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);
  private readonly notifications = inject(OrderNotificationService);
  private readonly locale = inject(LOCALE_ID);
  private refreshTimer: ReturnType<typeof setInterval> | null = null;
  private refreshing = false;
  private readonly uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  get selectedAccount(): UserAccount | undefined {
    return this.auth.accounts().find((account) => account.accountId === this.auth.selectedAccountId());
  }

  // Trading head accounts see every account's order history instead of placing and cancelling their own orders.
  get isTradingHead(): boolean {
    return this.selectedAccount?.role === 'TRADING_HEAD';
  }

  orders: OrderRow[] = [];
  events: OrderEventRow[] = [];
  loaded = false;
  loading = false;
  errorMessage = '';
  updateError = '';
  cancelMessage = '';
  cancelError = '';
  readonly cancelling = new Set<string>();

  readonly statusLabel = statusLabel;
  readonly statusKind = statusKind;
  readonly isCancellable = isCancellable;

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
        this.updateError = '';
      }
    });
    this.refreshTimer = setInterval(() => this.refreshStatuses(), ORDER_REFRESH_INTERVAL_MS);
  }

  ngOnDestroy(): void {
    if (this.refreshTimer) {
      clearInterval(this.refreshTimer);
    }
  }

  // Falls back to the trade date for orders recorded before status history existed.
  placedAt(order: OrderRow): string {
    return order.statusHistory?.find((change) => change.status === 'SUBMITTED')?.changedAt ?? order.tradeDate;
  }

  // Hover text listing every status the order has been through, with timestamps.
  orderTooltip(order: OrderRow): string {
    const history = order.statusHistory?.length
      ? order.statusHistory
      : [{ status: order.status, changedAt: order.tradeDate }];
    return this.formatHistory(history);
  }

  eventTooltip(event: OrderEventRow): string {
    if (event.statusHistory?.length) {
      return this.formatHistory(event.statusHistory);
    }
    // Events recorded before status history existed only know their trade and final dates.
    return this.formatHistory([
      { status: 'SUBMITTED', changedAt: event.tradeDate },
      { status: event.status, changedAt: event.settlementDate ?? event.tradeDate },
    ]);
  }

  cancelOrder(order: OrderRow): void {
    const accountId = this.selectedAccount?.accountId;
    if (!accountId || this.cancelling.has(order.orderId)) {
      return;
    }
    this.cancelling.add(order.orderId);
    this.cancelMessage = '';
    this.cancelError = '';
    this.http
      .delete<{ eventId: string }>(`/accounts/${accountId}/orders/${order.orderId}`)
      .pipe(timeout({ first: 15000 }))
      .subscribe({
        next: (event) => {
          this.cancelling.delete(order.orderId);
          this.notifications.markSeen(event.eventId);
          this.cancelMessage = `Order to ${order.side.toLowerCase()} ${order.quantity} ${order.instrumentSymbol} was cancelled.`;
          this.loadOrders(accountId, true);
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse | TimeoutError) => {
          this.cancelling.delete(order.orderId);
          this.cancelError =
            error instanceof TimeoutError
              ? 'The cancellation request timed out. Check the order status before trying again.'
              : error.status === 0
                ? 'Unable to connect to the backend, so the order was not cancelled.'
                : error.status === 404 || error.status === 409
                  ? 'This order can no longer be cancelled because it has already been executed or cancelled.'
                  : 'The order could not be cancelled. Please try again.';
          // Statuses may have changed under us, so show the current state.
          this.loadOrders(accountId, true);
          this.cdr.markForCheck();
        },
      });
  }

  private formatHistory(history: StatusChange[]): string {
    return history
      .map((change) => `${statusDetailLabel(change.status)}: ${formatDate(change.changedAt, 'medium', this.locale)}`)
      .join('\n');
  }

  private refreshStatuses(): void {
    const accountId = this.selectedAccount?.accountId;
    if (accountId && !this.loading && !this.refreshing) {
      this.loadOrders(accountId, this.loaded);
    }
  }

  private loadOrders(accountId: string, silent = false): void {
    const id = accountId.trim();
    if (!silent) {
      this.errorMessage = '';
    }
    if (!this.uuidPattern.test(id)) {
      this.errorMessage = 'The selected account ID is invalid.';
      return;
    }

    if (silent) {
      this.refreshing = true;
    } else {
      this.loading = true;
      this.loaded = false;
    }
    const context = new HttpContext().set(BACKGROUND_REQUEST, silent);
    forkJoin({
      orders: this.isTradingHead ? of<OrderRow[]>([]) : this.http.get<OrderRow[]>(`/accounts/${id}/orders`, { context }),
      events: this.http.get<OrderEventRow[]>('/order-events', { params: { accountId: id }, context }),
    })
      .pipe(timeout({ first: 30000 }))
      .subscribe({
        next: ({ orders, events }) => {
          this.refreshing = false;
          if (this.auth.selectedAccountId() !== id) {
            return;
          }
          this.orders = orders;
          this.events = events;
          this.loaded = true;
          this.loading = false;
          this.updateError = '';
          this.errorMessage = '';
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse | TimeoutError) => {
          this.refreshing = false;
          if (this.auth.selectedAccountId() !== id) {
            return;
          }
          if (silent) {
            this.updateError =
              'Unable to retrieve the latest order status updates. Showing the last known statuses; retrying automatically.';
            this.cdr.markForCheck();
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
