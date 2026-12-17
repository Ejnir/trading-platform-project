import { DatePipe, DecimalPipe, formatNumber } from '@angular/common';
import { HttpClient, HttpContext, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, ElementRef, LOCALE_ID, OnDestroy, ViewChild, effect, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { NgIcon, provideIcons } from '@ng-icons/core';
import { bootstrapInfoCircle } from '@ng-icons/bootstrap-icons';
import { forkJoin, TimeoutError, timeout } from 'rxjs';
import { BACKGROUND_REQUEST } from '../auth/auth.interceptor';
import { AuthService, UserAccount } from '../auth/auth.service';
import { Footer } from '../footer/footer';
import { OrderNotificationService } from '../order-notification.service';
import {
  StatusChange,
  isCancellable,
  statusDetailLabel as formatStatusDetailLabel,
  statusKind,
  statusLabel,
} from './order-status';

export const ORDER_REFRESH_INTERVAL_MS = 5000;

interface OrderRow {
  orderId: string;
  accountId: string;
  accountName?: string | null;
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
  accountId?: string | null;
  instrumentId: string;
  instrumentSymbol: string;
  tradeDate: string;
  settlementDate: string | null;
  status: string;
  amount: number;
  currency?: string | null;
  side: 'BUY' | 'SELL';
  quantity: number;
  statusHistory?: StatusChange[] | null;
  accountName?: string | null;
  username?: string | null;
}

interface ClientActivityPoint {
  date: Date;
  activeClients: number;
}

@Component({
  imports: [RouterLink, DatePipe, DecimalPipe, Footer, NgIcon],
  providers: [provideIcons({ bootstrapInfoCircle })],
  selector: 'app-order-list',
  styleUrl: './orders.css',
  templateUrl: './order-list.html',
})
export class OrderList implements OnDestroy {
  @ViewChild('lifecycleDialog') private lifecycleDialog?: ElementRef<HTMLDialogElement>;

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

  get tradingVolume(): number {
    return this.events
      .filter((event) => event.status === 'FILLED' || event.status === 'PARTIALLY_FILLED')
      .reduce((total, event) => total + event.quantity, 0);
  }

  get activeInstruments(): number {
    return this.activeInstrumentSymbols.length;
  }

  get activeInstrumentSymbols(): string[] {
    return [...new Set(
      [...this.orders.map((order) => order.instrumentSymbol), ...this.events.map((event) => event.instrumentSymbol)]
        .filter(Boolean)
        .map((symbol) => symbol.toUpperCase()),
    )].sort();
  }

  get clientActivityTrend(): ClientActivityPoint[] {
    const today = new Date();
    const endOfToday = Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), today.getUTCDate());
    const activityByDate = new Map<string, Set<string>>();

    for (const activity of [...this.orders, ...this.events]) {
      if (!activity.accountId) {
        continue;
      }
      const timestamp = Date.parse(activity.tradeDate);
      if (!Number.isFinite(timestamp)) {
        continue;
      }
      const date = new Date(timestamp).toISOString().slice(0, 10);
      const clients = activityByDate.get(date) ?? new Set<string>();
      clients.add(activity.accountId);
      activityByDate.set(date, clients);
    }

    return Array.from({ length: 7 }, (_, index) => {
      const date = new Date(endOfToday - (6 - index) * 24 * 60 * 60 * 1000);
      const key = date.toISOString().slice(0, 10);
      return { date, activeClients: activityByDate.get(key)?.size ?? 0 };
    });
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
  lifecycleTitle = '';
  lifecycleChanges: StatusChange[] = [];

  readonly statusLabel = statusLabel;
  statusDetailLabel(status: string): string {
    return formatStatusDetailLabel(status, !this.isTradingHead);
  }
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

  orderLifecycle(order: OrderRow): StatusChange[] {
    return order.statusHistory?.length
      ? order.statusHistory
      : [{ status: order.status, changedAt: order.tradeDate }];
  }

  eventLifecycle(event: OrderEventRow): StatusChange[] {
    return event.statusHistory?.length
      ? event.statusHistory
      : [
          { status: 'SUBMITTED', changedAt: event.tradeDate },
          { status: event.status, changedAt: event.settlementDate ?? event.tradeDate },
        ];
  }

  showOrderLifecycle(order: OrderRow): void {
    this.lifecycleTitle = `Order ${order.orderId} status history`;
    this.lifecycleChanges = this.orderLifecycle(order);
    this.lifecycleDialog?.nativeElement.showModal();
  }

  showEventLifecycle(event: OrderEventRow): void {
    this.lifecycleTitle = `Order event ${event.eventId} status history`;
    this.lifecycleChanges = this.eventLifecycle(event);
    this.lifecycleDialog?.nativeElement.showModal();
  }

  clearLifecycle(): void {
    this.lifecycleChanges = [];
  }

  closeLifecycleOnBackdrop(event: MouseEvent): void {
    if (event.target === event.currentTarget) {
      this.lifecycleDialog?.nativeElement.close();
    }
  }

  isTerminalStatus(status: string): boolean {
    return status === 'FILLED' || status === 'REJECTED' || status === 'USER_CANCELLED' || status === 'SYSTEM_CANCELLED';
  }

  eventUnitPrice(event: OrderEventRow): number | null {
    return event.amount > 0 && event.quantity > 0 ? event.amount / event.quantity : null;
  }

  orderTotalPrice(order: OrderRow): number | null {
    return order.price === null ? null : order.price * order.quantity;
  }

  orderPriceTooltip(order: OrderRow): string {
    const total = this.orderTotalPrice(order);
    const unitPrice = order.price === null ? 'unavailable' : this.formatPrice(order.price);
    const totalPrice = total === null ? 'unavailable' : this.formatPrice(total);
    return `Unit price: ${unitPrice}; Quantity: ${order.quantity}; Estimated Total: ${totalPrice}`;
  }

  eventPriceTooltip(event: OrderEventRow): string {
    const unitPrice = this.eventUnitPrice(event);
    const currency = event.currency ? ` ${event.currency}` : '';
    const formattedUnitPrice = unitPrice === null ? 'unavailable' : `${this.formatPrice(unitPrice)}${currency}`;
    if (this.isCancelledEvent(event)) {
      const estimatedTotal = event.amount > 0 ? `; Estimated Total: ${this.formatPrice(event.amount)}${currency}` : '';
      return `Unit price: ${formattedUnitPrice}; Quantity: ${event.quantity}${estimatedTotal}`;
    }
    if (this.isUnfilledEvent(event)) {
      return `Unit price: ${formattedUnitPrice}; Quantity: ${event.quantity}`;
    }
    return `Unit price: ${formattedUnitPrice}; Quantity: ${event.quantity}; Recorded Total: ${this.formatPrice(event.amount)}${currency}`;
  }

  isCancelledEvent(event: OrderEventRow): boolean {
    return event.status === 'USER_CANCELLED' || event.status === 'SYSTEM_CANCELLED';
  }

  isUnfilledEvent(event: OrderEventRow): boolean {
    return event.status !== 'FILLED' && event.status !== 'PARTIALLY_FILLED';
  }

  eventShowsTotal(event: OrderEventRow): boolean {
    return !this.isUnfilledEvent(event) || this.isCancelledEvent(event);
  }

  activityBarHeight(activeClients: number): number {
    const maxClients = Math.max(1, ...this.clientActivityTrend.map((point) => point.activeClients));
    return activeClients === 0 ? 4 : Math.max(12, (activeClients / maxClients) * 100);
  }

  cancelOrder(order: OrderRow): void {
    if (this.isTradingHead) {
      return;
    }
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

  private formatPrice(value: number): string {
    return formatNumber(value, this.locale, '1.2-4');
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
      orders: this.http.get<OrderRow[]>(`/accounts/${id}/orders`, { context }),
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
