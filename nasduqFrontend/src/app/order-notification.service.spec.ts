import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { AuthService } from './auth/auth.service';
import { ORDER_POLL_INTERVAL_MS, OrderNotificationService } from './order-notification.service';

describe('OrderNotificationService', () => {
  let service: OrderNotificationService;
  let httpTesting: HttpTestingController;

  const event = (eventId: string, status: string) => ({
    eventId,
    status,
    side: 'BUY',
    quantity: 5,
    instrumentSymbol: 'AAPL',
  });

  const flushPoll = (events: unknown[]) => httpTesting.expectOne('/order-events').flush(events);

  beforeEach(() => {
    sessionStorage.clear();
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    httpTesting = TestBed.inject(HttpTestingController);
    service = TestBed.inject(OrderNotificationService);
    TestBed.inject(AuthService).currentUser.set('trader');
    TestBed.tick();
  });

  afterEach(() => {
    TestBed.inject(AuthService).currentUser.set(null);
    TestBed.tick();
    httpTesting.verify();
    sessionStorage.clear();
    vi.useRealTimers();
  });

  it('does not replay existing history on the first poll', () => {
    flushPoll([event('e1', 'FILLED')]);

    expect(service.notifications()).toEqual([]);
  });

  it('notifies once when an order is filled, cancelled or rejected', () => {
    flushPoll([]);

    service.poll();
    flushPoll([event('e1', 'FILLED'), event('e2', 'REJECTED'), event('e3', 'USER_CANCELLED')]);
    service.poll();
    flushPoll([event('e1', 'FILLED'), event('e2', 'REJECTED'), event('e3', 'USER_CANCELLED')]);

    const messages = service.notifications().map((n) => n.message);
    expect(messages).toEqual([
      'Order filled: Buy 5 AAPL',
      'Order rejected: Buy 5 AAPL',
      'Order cancelled: Buy 5 AAPL',
    ]);
    expect(service.notifications().map((n) => n.kind)).toEqual(['success', 'danger', 'warning']);
  });

  it('ignores non-final events', () => {
    flushPoll([]);

    service.poll();
    flushPoll([event('e1', 'SUBMITTED')]);

    expect(service.notifications()).toEqual([]);
  });

  it('does not notify for events the page already announced', () => {
    flushPoll([]);

    service.markSeen('e1');
    service.poll();
    flushPoll([event('e1', 'USER_CANCELLED')]);

    expect(service.notifications()).toEqual([]);
  });

  it('can be dismissed', () => {
    flushPoll([]);
    service.poll();
    flushPoll([event('e1', 'FILLED')]);

    service.dismiss('e1');

    expect(service.notifications()).toEqual([]);
  });

  it('reports an error when updates cannot be retrieved and clears it on recovery', () => {
    httpTesting.expectOne('/order-events').error(new ProgressEvent('error'));
    expect(service.pollError()).toContain('Unable to retrieve order status updates');

    service.poll();
    flushPoll([]);
    expect(service.pollError()).toBe('');
  });

  it('keeps polling on an interval', () => {
    vi.useFakeTimers();
    flushPoll([]);
    TestBed.inject(AuthService).currentUser.set(null);
    TestBed.tick();
    TestBed.inject(AuthService).currentUser.set('trader');
    TestBed.tick();
    flushPoll([]);

    vi.advanceTimersByTime(ORDER_POLL_INTERVAL_MS);

    flushPoll([]);
  });

  it('stops polling and clears notices on logout', () => {
    flushPoll([]);
    service.poll();
    flushPoll([event('e1', 'FILLED')]);

    TestBed.inject(AuthService).currentUser.set(null);
    TestBed.tick();

    expect(service.notifications()).toEqual([]);
    httpTesting.expectNone('/order-events');
  });
});
