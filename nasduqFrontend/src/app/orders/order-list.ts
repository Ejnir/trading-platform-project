import { DatePipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { forkJoin, timeout } from 'rxjs';

interface OrderRow {
  orderId: string;
  accountId: string;
  instrumentId: string;
  side: 'BUY' | 'SELL';
  quantity: number;
  status: string;
  tradeDate: string;
}

interface OrderEventRow {
  eventId: string;
  tradeDate: string;
  settlementDate: string | null;
  status: string;
  amount: number;
  side: 'BUY' | 'SELL';
  quantity: number;
}

@Component({
  imports: [RouterLink, DatePipe, FormsModule],
  selector: 'app-order-list',
  styleUrl: './orders.css',
  templateUrl: './order-list.html',
})
export class OrderList {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  accountId = '';
  orders: OrderRow[] = [];
  events: OrderEventRow[] = [];
  loaded = false;
  loading = false;
  errorMessage = '';

  loadOrders(): void {
    const id = this.accountId.trim();
    this.errorMessage = '';
    if (!this.uuidPattern.test(id)) {
      this.errorMessage = 'Enter a valid account ID.';
      return;
    }

    this.loading = true;
    forkJoin({
      orders: this.http.get<OrderRow[]>(`/accounts/${id}/orders`),
      events: this.http.get<OrderEventRow[]>('/order-events', { params: { accountId: id } }),
    })
      .pipe(timeout({ first: 30000 }))
      .subscribe({
        next: ({ orders, events }) => {
          this.orders = orders;
          this.events = events;
          this.loaded = true;
          this.loading = false;
          this.cdr.markForCheck();
        },
        error: () => {
          this.errorMessage = 'Could not load orders for that account. Check the ID and that the backend is running.';
          this.loaded = false;
          this.loading = false;
          this.cdr.markForCheck();
        },
      });
  }
}
