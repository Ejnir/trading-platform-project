import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { OrderList } from './order-list';

describe('OrderList', () => {
  let fixture: ComponentFixture<OrderList>;
  let httpTesting: HttpTestingController;
  const accountId = 'c0a80123-4567-489a-8abc-1234567890ab';
  const secondAccountId = 'd0a80123-4567-489a-8abc-1234567890ab';

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [OrderList],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([
      { accountId, accountName: 'Demo Investor', role: 'INVESTOR', status: 'ACTIVE' },
      { accountId: secondAccountId, accountName: 'Second Investor', role: 'INVESTOR', status: 'ACTIVE' },
    ]);
    auth.selectedAccountId.set(accountId);
    fixture = TestBed.createComponent(OrderList);
    fixture.detectChanges();
  });

  afterEach(() => {
    httpTesting.match('/markets/news');
    httpTesting.verify();
  });

  it('loads orders and history for the selected account', () => {
    const ordersRequest = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    const eventsRequest = httpTesting.expectOne(
      (request) => request.url === '/order-events' && request.params.get('accountId') === accountId,
    );
    expect(ordersRequest.request.method).toBe('GET');
    expect(eventsRequest.request.method).toBe('GET');

    ordersRequest.flush([]);
    eventsRequest.flush([]);
    fixture.detectChanges();

    expect(fixture.componentInstance.loaded).toBe(true);
    expect(fixture.nativeElement.textContent).toContain('Demo Investor');
    expect(fixture.nativeElement.textContent).toContain('There are no active orders for this account.');
    expect(fixture.nativeElement.textContent).not.toContain('Unable to connect to the backend.');
  });

  it('shows a connection error instead of the empty-orders message when the backend is unreachable', () => {
    httpTesting.expectOne(`/accounts/${accountId}/orders`).flush([]);
    httpTesting
      .expectOne(
        (request) => request.url === '/order-events' && request.params.get('accountId') === accountId,
      )
      .error(new ProgressEvent('error'));
    fixture.detectChanges();

    expect(fixture.componentInstance.loaded).toBe(false);
    expect(fixture.nativeElement.textContent).toContain('Unable to connect to the backend.');
    expect(fixture.nativeElement.textContent).not.toContain('There are no active orders for this account.');
  });

  it('reloads when the selected account changes', () => {
    const initialOrders = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    const initialEvents = httpTesting.expectOne(
      (request) => request.url === '/order-events' && request.params.get('accountId') === accountId,
    );
    initialOrders.flush([]);
    initialEvents.flush([]);
    fixture.detectChanges();

    TestBed.inject(AuthService).selectedAccountId.set(secondAccountId);
    fixture.detectChanges();

    httpTesting.expectOne(`/accounts/${secondAccountId}/orders`).flush([]);
    httpTesting
      .expectOne(
        (request) => request.url === '/order-events' && request.params.get('accountId') === secondAccountId,
      )
      .flush([]);
  });

  describe('with orders', () => {
    const pendingOrder = {
      orderId: 'o1',
      accountId,
      instrumentId: 'i1',
      instrumentSymbol: 'AAPL',
      side: 'BUY' as const,
      quantity: 5,
      status: 'SUBMITTED',
      tradeDate: '2026-01-01T00:00:00Z',
      price: 10,
      statusHistory: [{ status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' }],
    };
    const filledEvent = {
      eventId: 'e1',
      instrumentId: 'instrument-msft',
      instrumentSymbol: 'MSFT',
      tradeDate: '2026-01-01T00:00:00Z',
      settlementDate: '2026-01-01T00:00:30Z',
      status: 'FILLED',
      amount: 100,
      side: 'SELL',
      quantity: 2,
      statusHistory: [
        { status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' },
        { status: 'ACCEPTED', changedAt: '2026-01-01T00:00:30Z' },
        { status: 'FILLED', changedAt: '2026-01-01T00:00:30Z' },
      ],
    };
    const isEvents = (request: { url: string; params: { get(k: string): string | null } }) =>
      request.url === '/order-events' && request.params.get('accountId') === accountId;

    const load = (orders: unknown[], events: unknown[]) => {
      httpTesting.expectOne(`/accounts/${accountId}/orders`).flush(orders);
      httpTesting.expectOne(isEvents).flush(events);
      fixture.detectChanges();
    };
    const refresh = (orders: unknown[], events: unknown[]) => {
      (fixture.componentInstance as unknown as { refreshStatuses(): void }).refreshStatuses();
      load(orders, events);
    };
    const text = () => (fixture.nativeElement as HTMLElement).textContent ?? '';
    const cancelButton = () =>
      (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('.cancel-order-button');

    it('shows readable status labels for orders and order events', () => {
      load([pendingOrder], [filledEvent]);

      const badges = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.status-badge'));
      expect(badges.map((b) => b.textContent?.trim())).toEqual(['Pending', 'Filled']);
      expect(badges[0].classList).toContain('status-pending');
      expect(badges[1].classList).toContain('status-filled');
      expect(text()).not.toContain('SUBMITTED');
    });

    it('opens accessible status history with a timestamp for every change', () => {
      load([pendingOrder], [filledEvent]);

      const dialog = (fixture.nativeElement as HTMLElement).querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
      Object.defineProperty(dialog, 'showModal', { value: () => dialog.setAttribute('open', '') });
      (fixture.nativeElement as HTMLElement).querySelectorAll<HTMLButtonElement>('.status-trigger')[1].click();
      fixture.detectChanges();

      expect(dialog.getAttribute('aria-labelledby')).toBe('lifecycle-dialog-title');
      expect(dialog.querySelector('h2')?.textContent).toContain('Order event e1 status history');
      const changes = Array.from(dialog.querySelectorAll('li'));
      expect(changes.map((item) => item.querySelector('strong')?.textContent)).toEqual(['Submitted', 'Accepted', 'Filled']);
      expect(changes[0].querySelector('time')?.getAttribute('datetime')).toBe('2026-01-01T00:00:00Z');
    });

    it('closes the status dialog on backdrop clicks but not clicks inside it', () => {
      load([pendingOrder], []);
      const dialog = (fixture.nativeElement as HTMLElement).querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
      const close = vi.fn();
      Object.defineProperty(dialog, 'close', { value: close });

      dialog.querySelector('.lifecycle-dialog-header')!.dispatchEvent(new MouseEvent('click', { bubbles: true }));
      expect(close).not.toHaveBeenCalled();

      dialog.dispatchEvent(new MouseEvent('click', { bubbles: true }));
      expect(close).toHaveBeenCalledOnce();
    });

    it('keeps pending timeline connectors and colors terminal status markers', () => {
      const terminalStatuses = ['FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED'];
      load([pendingOrder], terminalStatuses.map((status, index) => ({
        ...filledEvent,
        eventId: `e${index}`,
        status,
        statusHistory: [{ status, changedAt: '2026-01-01T00:00:30Z' }],
      })));

      const orderDialog = (fixture.nativeElement as HTMLElement).querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
      Object.defineProperty(orderDialog, 'showModal', { value: () => orderDialog.setAttribute('open', '') });
      (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('.status-trigger')!.click();
      fixture.detectChanges();
      expect(orderDialog.querySelector('li')?.classList.contains('lifecycle-final')).toBe(false);
      expect(orderDialog.querySelector('.lifecycle-timeline-marker')?.classList).toContain('status-marker-pending');

      const eventTriggers = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll<HTMLButtonElement>('.status-trigger')).slice(1);
      const expectedMarkerKinds = ['filled', 'rejected', 'cancelled', 'cancelled'];
      eventTriggers.forEach((trigger, index) => {
        trigger.click();
        fixture.detectChanges();
        const finalEntry = orderDialog.querySelector('li');
        expect(finalEntry?.classList).toContain('lifecycle-final');
        expect(finalEntry?.querySelector('.lifecycle-timeline-marker')?.classList).toContain(`status-marker-${expectedMarkerKinds[index]}`);
      });
    });

    it('shows cancellation attribution in the status-history overlay', () => {
      load([], [{
        ...filledEvent,
        status: 'USER_CANCELLED',
        statusHistory: [
          { status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' },
          { status: 'USER_CANCELLED', changedAt: '2026-01-01T00:00:30Z' },
        ],
      }]);

      const dialog = (fixture.nativeElement as HTMLElement).querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
      Object.defineProperty(dialog, 'showModal', { value: () => dialog.setAttribute('open', '') });
      (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('.status-trigger')!.click();
      fixture.detectChanges();
      expect(dialog.textContent).toContain('Cancelled by you');
    });

    it('falls back to trade and settlement dates in the overlay when event history is absent', () => {
      load([], [{ ...filledEvent, statusHistory: null }]);

      const dialog = (fixture.nativeElement as HTMLElement).querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
      Object.defineProperty(dialog, 'showModal', { value: () => dialog.setAttribute('open', '') });
      (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>('.status-trigger')!.click();
      fixture.detectChanges();
      expect(Array.from(dialog.querySelectorAll('li strong')).map((item) => item.textContent)).toEqual(['Submitted', 'Filled']);
      expect(dialog.querySelectorAll('time')[1].getAttribute('datetime')).toBe('2026-01-01T00:00:30Z');
    });

    it('shows when each order was placed, using its submitted timestamp', () => {
      const placed = { ...pendingOrder, tradeDate: '2026-01-01T00:00:05Z' };
      load([placed], []);

      const cell = (fixture.nativeElement as HTMLElement).querySelector('td[data-label="Placed"]');
      expect(cell?.textContent).toContain('2026');
      expect(cell?.textContent).toContain('12:00:00');
    });

    it('falls back to the trade date for the placed time without history', () => {
      load([{ ...pendingOrder, statusHistory: [] }], []);

      expect(fixture.componentInstance.placedAt({ ...pendingOrder, statusHistory: [] })).toBe(pendingOrder.tradeDate);
    });

    it('keeps orders and order events columns in the same positions', () => {
      load([pendingOrder], [filledEvent]);

      const headers = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('table')).map((table) =>
        Array.from(table.querySelectorAll('th')).map((th) => th.textContent?.trim()),
      );
      expect(headers[0]).toEqual(['Date', 'Placed', 'Status', 'Order ID', 'Instrument', 'Side', 'Quantity', 'Estimated Total', 'Action']);
      expect(headers[1]).toEqual(['Date', 'Settled', 'Status', 'Order event ID', 'Instrument', 'Side', 'Quantity', 'Total', 'Action']);
      expect((fixture.nativeElement as HTMLElement).querySelector('td[data-label="Price"]')).toBeNull();
      expect((fixture.nativeElement as HTMLElement).querySelector('td[data-label="Total"]')).not.toBeNull();
    });

    it('shows pending and historical totals with unit-price and quantity tooltips', () => {
      load([pendingOrder], [{ ...filledEvent, amount: 20 }]);

      const prices = Array.from(
        (fixture.nativeElement as HTMLElement).querySelectorAll('td[data-label="Estimated Total"], td[data-label="Total"]'),
      );
      expect(prices.map((cell) => cell.textContent?.trim())).toEqual(['50.00', '20.00']);
      expect(prices[0].querySelector('span')?.getAttribute('title')).toBe(
        'Unit price: 10.00; Quantity: 5; Estimated Total: 50.00',
      );
      expect(prices[1].querySelector('span')?.getAttribute('title')).toBe(
        'Unit price: 10.00; Quantity: 2; Recorded Total: 20.00',
      );
    });

    it('does not present a rejected order estimate as a recorded total', () => {
      load([], [{ ...filledEvent, status: 'REJECTED', amount: 20 }]);

      const recordedTotal = (fixture.nativeElement as HTMLElement).querySelector('td[data-label="Total"]');
      expect(recordedTotal?.textContent?.trim()).toBe('—');
      expect(recordedTotal?.querySelector('span')?.getAttribute('title')).toBe('Unit price: 10.00; Quantity: 2');
    });

    it('links each order event to the holdings page', () => {
      load([], [filledEvent]);

      const link = (fixture.nativeElement as HTMLElement).querySelector<HTMLAnchorElement>('td[data-label="Action"] a');
      expect(link?.getAttribute('href')).toBe('/holdings?instrumentId=instrument-msft');
      expect(link?.textContent).toContain('Holdings');
    });

    it('color-codes each status kind', () => {
      const orders = ['SUBMITTED', 'PARTIALLY_FILLED', 'FILLED', 'USER_CANCELLED', 'REJECTED'].map((status, i) => ({
        ...pendingOrder,
        orderId: `o${i}`,
        status,
      }));
      load(orders, []);

      const classes = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.status-badge')).map((b) =>
        Array.from(b.classList).find((c) => c !== 'status-badge'),
      );
      expect(classes).toEqual(['status-pending', 'status-partial', 'status-filled', 'status-cancelled', 'status-rejected']);
    });

    it('offers cancel only for orders that have not been executed', () => {
      load([pendingOrder, { ...pendingOrder, orderId: 'o2', status: 'FILLED' }], []);

      expect((fixture.nativeElement as HTMLElement).querySelectorAll('.cancel-order-button').length).toBe(1);
    });

    it('cancels an order, confirms it and refreshes the lists', () => {
      load([pendingOrder], []);

      cancelButton()!.click();
      const request = httpTesting.expectOne(`/accounts/${accountId}/orders/o1`);
      expect(request.request.method).toBe('DELETE');
      fixture.detectChanges();
      expect(cancelButton()!.disabled).toBe(true);
      expect(cancelButton()!.textContent).toContain('Cancelling');

      request.flush({ eventId: 'e9', status: 'USER_CANCELLED' });
      load([], [{ ...filledEvent, eventId: 'e9', status: 'USER_CANCELLED', amount: 50 }]);

      expect(text()).toContain('was cancelled.');
      expect(text()).toContain('Cancelled');
      const recordedTotal = (fixture.nativeElement as HTMLElement).querySelector('td[data-label="Total"]');
      expect(recordedTotal?.textContent?.trim()).toBe('50.00');
      expect(recordedTotal?.querySelector('span')?.getAttribute('title')).toBe(
        'Unit price: 25.00; Quantity: 2; Estimated Total: 50.00',
      );
      expect(cancelButton()).toBeNull();
    });

    it('explains when an order can no longer be cancelled', () => {
      load([pendingOrder], []);

      cancelButton()!.click();
      httpTesting
        .expectOne(`/accounts/${accountId}/orders/o1`)
        .flush(null, { status: 409, statusText: 'Conflict' });
      load([], [filledEvent]);

      expect(text()).toContain('can no longer be cancelled');
    });

    it('shows a connection error when cancelling fails to reach the backend', () => {
      load([pendingOrder], []);

      cancelButton()!.click();
      httpTesting.expectOne(`/accounts/${accountId}/orders/o1`).error(new ProgressEvent('error'));
      load([pendingOrder], []);

      expect(text()).toContain('so the order was not cancelled');
    });

    it('updates statuses automatically without a page refresh', () => {
      load([pendingOrder], []);
      expect(text()).toContain('Pending');

      refresh([], [{ ...filledEvent, orderId: 'o1' }]);

      expect(text()).toContain('Filled');
      expect(text()).toContain('There are no active orders for this account.');
    });

    it('keeps the last known statuses and warns when a live update fails', () => {
      load([pendingOrder], []);

      (fixture.componentInstance as unknown as { refreshStatuses(): void }).refreshStatuses();
      httpTesting.expectOne(`/accounts/${accountId}/orders`).error(new ProgressEvent('error'));
      // forkJoin cancels the sibling request once one fails
      httpTesting.match(isEvents);
      fixture.detectChanges();

      expect(text()).toContain('Unable to retrieve the latest order status updates');
      expect(text()).toContain('Pending');

      refresh([pendingOrder], []);
      expect(text()).not.toContain('Unable to retrieve the latest order status updates');
    });
  });
});

describe('OrderList for a trading head', () => {
  let fixture: ComponentFixture<OrderList>;
  let httpTesting: HttpTestingController;
  const headId = 'c0a80123-4567-489a-8abc-1234567890ab';

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [OrderList],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([{ accountId: headId, accountName: 'Head Desk', role: 'TRADING_HEAD', status: 'ACTIVE' }]);
    auth.selectedAccountId.set(headId);
    fixture = TestBed.createComponent(OrderList);
    fixture.detectChanges();
  });

  afterEach(() => {
    httpTesting.match('/markets/news');
    httpTesting.verify();
  });

  const text = () => (fixture.nativeElement as HTMLElement).textContent ?? '';

  it("loads every client's pending orders and order events", () => {
    const ordersRequest = httpTesting.expectOne(`/accounts/${headId}/orders`);
    expect(ordersRequest.request.method).toBe('GET');
    ordersRequest.flush([
      {
        orderId: 'o1',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentId: 'i1',
        instrumentSymbol: 'AAPL',
        side: 'BUY',
        quantity: 3,
        status: 'SUBMITTED',
        tradeDate: '2026-01-01T00:00:00Z',
        price: 10,
        statusHistory: [{ status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' }],
      },
    ]);
    httpTesting
      .expectOne((r) => r.url === '/order-events' && r.params.get('accountId') === headId)
      .flush([
        {
          eventId: 'e1',
          accountId: 'a1',
          accountName: 'Alice Investments',
          instrumentSymbol: 'AAPL',
          tradeDate: '2026-01-01T00:00:00Z',
          settlementDate: null,
          status: 'FILLED',
          amount: 100,
          side: 'BUY',
          quantity: 2,
        },
        {
          eventId: 'e2',
          accountId: 'a2',
          accountName: 'Bob Trading',
          instrumentSymbol: 'HSBA',
          tradeDate: '2026-01-02T00:00:00Z',
          settlementDate: null,
          status: 'FILLED',
          amount: 50,
          side: 'SELL',
          quantity: 1,
        },
      ]);
    fixture.detectChanges();

    expect(text()).toContain('Pending orders across clients');
    expect(text()).toContain('Executed, rejected and other order events');
    expect(text()).toContain('Alice Investments');
    expect(text()).toContain('Bob Trading');
    expect(text()).toContain('Pending');
  });

  it('is read-only: no new-order prompt, cancel controls, or holdings buttons', () => {
    httpTesting.expectOne(`/accounts/${headId}/orders`).flush([
      {
        orderId: 'o1',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentId: 'i1',
        instrumentSymbol: 'AAPL',
        side: 'BUY',
        quantity: 2,
        status: 'SUBMITTED',
        tradeDate: '2026-01-01T00:00:00Z',
        price: 10,
      },
    ]);
    httpTesting
      .expectOne((r) => r.url === '/order-events')
      .flush([
        {
          eventId: 'e1',
          accountName: 'Alice Investments',
          instrumentSymbol: 'AAPL',
          tradeDate: '2026-01-01T00:00:00Z',
          settlementDate: null,
          status: 'FILLED',
          amount: 100,
          side: 'BUY',
          quantity: 2,
        },
      ]);
    fixture.detectChanges();

    const el = fixture.nativeElement as HTMLElement;
    expect(text()).not.toContain('Place a new order');
    expect(text()).toContain('Pending orders across clients');
    expect(el.querySelector('.cancel-order-button')).toBeNull();
    expect(el.querySelector('a[href="/holdings"]')).toBeNull();
  });

  it('says an order was cancelled by user in the trading-head status overlay', () => {
    httpTesting.expectOne(`/accounts/${headId}/orders`).flush([]);
    httpTesting
      .expectOne((r) => r.url === '/order-events')
      .flush([{
        eventId: 'e1',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentSymbol: 'AAPL',
        tradeDate: '2026-01-01T00:00:00Z',
        settlementDate: null,
        status: 'USER_CANCELLED',
        amount: 0,
        side: 'BUY',
        quantity: 2,
        statusHistory: [
          { status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' },
          { status: 'USER_CANCELLED', changedAt: '2026-01-01T00:00:30Z' },
        ],
      }]);
    fixture.detectChanges();

    const root = fixture.nativeElement as HTMLElement;
    const dialog = root.querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
    Object.defineProperty(dialog, 'showModal', { value: () => dialog.setAttribute('open', '') });
    root.querySelector<HTMLButtonElement>('.status-trigger')?.click();
    fixture.detectChanges();

    expect(dialog.textContent).toContain('Cancelled by user');
    expect(dialog.textContent).not.toContain('Cancelled by you');
  });

  it('summarizes filled units and active instruments and shows status history in the overlay', () => {
    httpTesting.expectOne(`/accounts/${headId}/orders`).flush([
      {
        orderId: 'o1',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentId: 'i1',
        instrumentSymbol: 'AAPL',
        side: 'BUY',
        quantity: 2,
        status: 'SUBMITTED',
        tradeDate: new Date().toISOString(),
        price: 10,
      },
    ]);
    httpTesting
      .expectOne((r) => r.url === '/order-events')
      .flush([
        {
          eventId: 'e1',
          accountId: 'a1',
          accountName: 'Alice Investments',
          instrumentSymbol: 'AAPL',
          tradeDate: new Date().toISOString(),
          settlementDate: '2026-01-01T00:00:30Z',
          status: 'FILLED',
          amount: 100,
          side: 'BUY',
          quantity: 2,
          statusHistory: [
            { status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' },
            { status: 'ACCEPTED', changedAt: '2026-01-01T00:00:15Z' },
            { status: 'FILLED', changedAt: '2026-01-01T00:00:30Z' },
          ],
        },
        {
          eventId: 'e2',
          accountId: 'a2',
          accountName: 'Bob Trading',
          instrumentSymbol: 'HSBA',
          tradeDate: '2026-01-02T00:00:00Z',
          settlementDate: null,
          status: 'REJECTED',
          amount: 25,
          side: 'SELL',
          quantity: 1,
        },
        {
          eventId: 'e3',
          accountId: 'a1',
          accountName: 'Alice Investments',
          instrumentSymbol: 'AAPL',
          tradeDate: new Date().toISOString(),
          settlementDate: null,
          status: 'PARTIALLY_FILLED',
          amount: 25,
          side: 'BUY',
          quantity: 1,
        },
      ]);
    fixture.detectChanges();

    const root = fixture.nativeElement as HTMLElement;
    const dialog = root.querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
    Object.defineProperty(dialog, 'showModal', { value: () => dialog.setAttribute('open', '') });
    root.querySelectorAll<HTMLButtonElement>('.status-trigger')[1].click();
    fixture.detectChanges();

    expect(fixture.componentInstance.tradingVolume).toBe(3);
    expect(fixture.componentInstance.activeInstruments).toBe(2);
    expect(fixture.componentInstance.clientActivityTrend[6].activeClients).toBe(1);
    expect(text()).toContain('50');
    expect(text()).toContain('Accepted');
    expect(text()).toContain('Filled');
    expect(dialog.open).toBe(true);
  });

  it('shows current-order unit prices, concise tables, and status history in overlays', () => {
    httpTesting.expectOne(`/accounts/${headId}/orders`).flush([
      {
        orderId: 'o1',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentId: 'i1',
        instrumentSymbol: 'AAPL',
        side: 'BUY',
        quantity: 3,
        status: 'SUBMITTED',
        tradeDate: '2026-01-01T00:00:00Z',
        price: 10,
        statusHistory: [{ status: 'SUBMITTED', changedAt: '2026-01-01T00:00:00Z' }],
      },
    ]);
    httpTesting.expectOne((r) => r.url === '/order-events').flush([
      {
        eventId: 'e1',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentId: 'i1',
        instrumentSymbol: 'AAPL',
        tradeDate: '2026-01-01T00:00:00Z',
        settlementDate: null,
        status: 'FILLED',
        amount: 100,
        currency: 'USD',
        side: 'BUY',
        quantity: 2,
        statusHistory: [{ status: 'FILLED', changedAt: '2026-01-01T00:00:30Z' }],
      },
      {
        eventId: 'e2',
        accountId: 'a1',
        accountName: 'Alice Investments',
        instrumentId: 'i1',
        instrumentSymbol: 'AAPL',
        tradeDate: '2026-01-01T00:00:00Z',
        settlementDate: null,
        status: 'REJECTED',
        amount: 25,
        currency: 'USD',
        side: 'SELL',
        quantity: 1,
      },
    ]);
    fixture.detectChanges();

    const tables = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.trading-audit-table'));
    expect(Array.from(tables[0].querySelectorAll('th')).map((th) => th.textContent?.trim())).toEqual([
      'Submitted', 'Status', 'Client & ID', 'Instrument', 'Side', 'Quantity', 'Unit price', 'Estimated Total',
    ]);
    expect(Array.from(tables[1].querySelectorAll('th')).map((th) => th.textContent?.trim())).toEqual([
      'Order date', 'Settled', 'Status', 'Client & ID', 'Instrument', 'Side', 'Quantity', 'Unit price', 'Total',
    ]);
    expect(tables[0].classList).toContain('mobile-stack-table');
    expect(tables[1].classList).toContain('mobile-stack-table');
    expect(tables[1].querySelector('tbody tr td[data-label*="Client"]')?.textContent).toContain('Alice Investments');

    const orderRow = tables[0].querySelector('tbody tr');
    expect(orderRow?.querySelectorAll('td').length).toBe(8);
    expect(orderRow?.querySelectorAll('td')[6].textContent?.trim()).toBe('10.00');
    expect(orderRow?.querySelector('.total-column span')?.textContent?.trim()).toBe('30.00');
    expect(orderRow?.querySelector('.total-column span')?.getAttribute('title')).toBe(
      'Unit price: 10.00; Quantity: 3; Estimated Total: 30.00',
    );

    const eventRows = Array.from(tables[1].querySelectorAll('tbody tr'));
    expect(eventRows[0].querySelectorAll('td').length).toBe(9);
    expect(eventRows[0].querySelectorAll('td')[7].textContent?.trim()).toBe('50.00 USD');
    expect(eventRows[0].querySelectorAll('td')[7].querySelector('span')?.getAttribute('title')).toBe(
      'Unit price: 50.00 USD; Quantity: 2; Recorded Total: 100.00 USD',
    );
    expect(eventRows[0].querySelectorAll('td')[8].textContent?.trim()).toBe('100.00 USD');
    expect(eventRows[1].querySelectorAll('td')[8].textContent?.trim()).toBe('—');
    expect(tables[0].querySelector('details')).toBeNull();
    expect(tables[1].querySelector('details')).toBeNull();

    const dialog = (fixture.nativeElement as HTMLElement).querySelector<HTMLDialogElement>('.lifecycle-dialog')!;
    Object.defineProperty(dialog, 'showModal', { value: () => dialog.setAttribute('open', '') });
    orderRow?.querySelector<HTMLButtonElement>('.status-trigger')?.click();
    fixture.detectChanges();
    expect(dialog.open).toBe(true);
    expect(dialog.querySelector('h2')?.textContent).toContain('Order o1 status history');
    expect(dialog.textContent).toContain('Submitted');
  });
});
