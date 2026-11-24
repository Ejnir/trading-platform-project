import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { AuthService } from '../auth/auth.service';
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
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([
      { accountId, accountName: 'Demo Investor', role: 'INVESTOR', status: 'ACTIVE' },
      { accountId: instrumentId, accountName: 'Analyst', role: 'ANALYST', status: 'ACTIVE' },
    ]);
    auth.selectedAccountId.set(accountId);
    fixture = TestBed.createComponent(Orders);
    component = fixture.componentInstance;
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush([{ marketId, marketSymbol: 'US' }]);
    await fixture.whenStable();
  });

  afterEach(() => httpTesting.verify());

  it('should create', () => {
    expect(component).toBeTruthy();
    expect(component.accountId).toBe(accountId);
    expect(component.selectedAccount?.accountName).toBe('Demo Investor');
  });

  it('toggles the order disclaimer from the information button', () => {
    const infoButton = fixture.nativeElement.querySelector('.info-toggle') as HTMLButtonElement;
    expect(infoButton.getAttribute('aria-expanded')).toBe('false');
    expect(fixture.nativeElement.querySelector('#order-disclaimer')).toBeNull();

    infoButton.click();
    fixture.detectChanges();

    expect(infoButton.getAttribute('aria-expanded')).toBe('true');
    expect(fixture.nativeElement.querySelector('#order-disclaimer')).not.toBeNull();

    infoButton.click();
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('#order-disclaimer')).toBeNull();
  });

  it('sends the order-create contract to the selected account', () => {
    component.onInstrumentSelected(instrumentId);
    const priceRequest = httpTesting.expectOne(`/instruments/${instrumentId}/price`);
    expect(priceRequest.request.method).toBe('GET');
    priceRequest.flush({ price: 123.45, currency: 'USD', asOf: '2026-11-17T00:00:00Z' });
    expect(component.instrumentPrice?.price).toBe(123.45);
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
