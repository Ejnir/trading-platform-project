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
});
