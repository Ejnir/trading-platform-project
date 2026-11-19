import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Orders } from './orders';

describe('Orders', () => {
  let component: Orders;
  let fixture: ComponentFixture<Orders>;
  let httpTesting: HttpTestingController;
  const accountId = 'c0a80123-4567-489a-8abc-1234567890ab';
  const instrumentId = 'd0a80123-4567-489a-8abc-1234567890ab';
  const marketId = 'a0a80123-4567-489a-8abc-1234567890ab';

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Orders],
      providers: [provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Orders);
    component = fixture.componentInstance;
    fixture.detectChanges();
    httpTesting.expectOne('/accounts').flush([
      { accountId, accountName: 'Demo Investor', accountStatus: 'ACTIVE', role: 'INVESTOR' },
      { accountId: instrumentId, accountName: 'Analyst', accountStatus: 'ACTIVE', role: 'ANALYST' },
    ]);
    httpTesting.expectOne('/markets').flush([{ marketId, marketSymbol: 'US' }]);
    await fixture.whenStable();
  });

  afterEach(() => httpTesting.verify());

  it('should create', () => {
    expect(component).toBeTruthy();
    expect(component.accountId).toBe(accountId);
  });

  it('sends the order-create contract to the selected account', () => {
    component.onInstrumentSelected(instrumentId);
    component.side = 'BUY';
    component.quantity = 3;

    component.placeOrder();

    const request = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ instrumentId, side: 'BUY', quantity: 3 });
    request.flush({
      orderId: 'e0a80123-4567-489a-8abc-1234567890ab',
      accountId,
      instrumentId,
      side: 'BUY',
      quantity: 3,
      status: 'SUBMITTED',
      tradeDate: '2026-11-17T00:00:00Z',
    });
    expect(component.placedOrder?.status).toBe('SUBMITTED');
  });
});
