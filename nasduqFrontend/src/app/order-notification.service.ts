import { HttpClient, HttpContext, HttpErrorResponse } from '@angular/common/http';
import { Injectable, OnDestroy, effect, inject, signal } from '@angular/core';
import { AuthService } from './auth/auth.service';
import { BACKGROUND_REQUEST } from './auth/auth.interceptor';
import { NOTIFIABLE, statusKind, statusLabel } from './orders/order-status';

export interface OrderNotification {
  id: string;
  kind: 'success' | 'warning' | 'danger';
  message: string;
}

interface OrderEventSummary {
  eventId: string;
  status: string;
  side: string;
  quantity: number;
  instrumentSymbol: string;
}

export const ORDER_POLL_INTERVAL_MS = 5000;
export const NOTIFICATION_LIFETIME_MS = 10000;
const SEEN_KEY_PREFIX = 'nasduq.seenOrderEvents.';
const MAX_SEEN = 500;

// Polls the user's order events on every page so final order outcomes are announced site-wide.
@Injectable({ providedIn: 'root' })
export class OrderNotificationService implements OnDestroy {
  private readonly http = inject(HttpClient);
  private readonly auth = inject(AuthService);
  private timer: ReturnType<typeof setInterval> | null = null;
  private seen: Set<string> | null = null;
  private user: string | null = null;
  private needsBaseline = false;

  readonly notifications = signal<OrderNotification[]>([]);
  readonly pollError = signal('');

  constructor() {
    effect(() => {
      const user = this.auth.currentUser();
      this.stop();
      if (user) {
        this.start(user);
      }
    });
  }

  ngOnDestroy(): void {
    this.stop();
  }

  dismiss(id: string): void {
    this.notifications.update((list) => list.filter((n) => n.id !== id));
  }

  // Lets the page that triggered an event announce it itself without a duplicate toast.
  markSeen(eventId: string): void {
    this.seen?.add(eventId);
    this.persistSeen();
  }

  poll(): void {
    this.http
      .get<OrderEventSummary[]>('/order-events', { context: new HttpContext().set(BACKGROUND_REQUEST, true) })
      .subscribe({
      next: (events) => {
        this.pollError.set('');
        this.handleEvents(events);
      },
      error: (error: HttpErrorResponse) => {
        // An expired session is handled by the app shell, which sends the user to login.
        if (error.status !== 401) {
          this.pollError.set('Unable to retrieve order status updates. Retrying automatically.');
        }
      },
    });
  }

  private start(user: string): void {
    this.user = user;
    this.needsBaseline = sessionStorage.getItem(this.storageKey()) === null;
    this.seen = this.loadSeen();
    this.poll();
    this.timer = setInterval(() => this.poll(), ORDER_POLL_INTERVAL_MS);
  }

  private stop(): void {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
    this.seen = null;
    this.user = null;
    this.notifications.set([]);
    this.pollError.set('');
  }

  private handleEvents(events: OrderEventSummary[]): void {
    if (!this.seen) {
      return;
    }
    // First ever poll for this session only records history; it must not replay old outcomes.
    const firstPoll = this.needsBaseline;
    this.needsBaseline = false;
    for (const event of events) {
      if (this.seen.has(event.eventId)) {
        continue;
      }
      this.seen.add(event.eventId);
      if (!firstPoll && NOTIFIABLE.has(event.status)) {
        this.push(event);
      }
    }
    this.persistSeen();
  }

  private push(event: OrderEventSummary): void {
    const kind = statusKind(event.status);
    const id = event.eventId;
    const action = `${event.side === 'BUY' ? 'Buy' : 'Sell'} ${event.quantity} ${event.instrumentSymbol}`;
    this.notifications.update((list) => [
      ...list,
      {
        id,
        kind: kind === 'filled' ? 'success' : kind === 'rejected' ? 'danger' : 'warning',
        message: `Order ${statusLabel(event.status).replace(/^User /, '').toLowerCase()}: ${action}`,
      },
    ]);
    setTimeout(() => this.dismiss(id), NOTIFICATION_LIFETIME_MS);
  }

  private storageKey(): string {
    return SEEN_KEY_PREFIX + (this.user ?? '');
  }

  private loadSeen(): Set<string> {
    try {
      const raw = sessionStorage.getItem(this.storageKey());
      return new Set(raw ? (JSON.parse(raw) as string[]) : []);
    } catch {
      return new Set();
    }
  }

  private persistSeen(): void {
    if (this.seen) {
      sessionStorage.setItem(this.storageKey(), JSON.stringify([...this.seen].slice(-MAX_SEEN)));
    }
  }
}
