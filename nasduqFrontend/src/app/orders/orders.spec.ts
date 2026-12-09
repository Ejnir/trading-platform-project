import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, TestRequest, provideHttpClientTesting } from '@angular/common/http/testing';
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
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', balances: { USD: 1000, GBP: 0, INR: 0 }, buyingPowers: { USD: 1000, GBP: 0, INR: 0 } });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([{ instrumentId, marketId, quantity: 5 }]);
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush([{ marketId, marketSymbol: 'US' }]);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush([]);
    await fixture.whenStable();
  });

  afterEach(() => httpTesting.verify());

  // Units of the key currency per unit of each currency
  const ratesInto: Record<string, Record<string, number>> = {
    USD: { USD: 1, GBP: 1.25, INR: 0.01 },
    GBP: { USD: 0.8, GBP: 1, INR: 0.008 },
  };

  // Selecting an instrument loads its price and then the rates into its currency
  const selectInstrument = (price: number, currency = 'USD', asOf: string | null = null) => {
    component.onInstrumentSelected({ instrumentId, marketId });
    httpTesting.expectOne(`/markets/${marketId}/instruments/${instrumentId}/price`).flush({ price, currency, asOf });
    httpTesting.expectOne(`/fx/rates?to=${currency}`).flush(ratesInto[currency]);
  };

  it('should create', () => {
    expect(component).toBeTruthy();
    expect(component.accountId).toBe(accountId);
    expect(component.selectedAccount?.accountName).toBe('Demo Investor');
  });

  it('updates the quantity prompt with the selected order side', () => {
    const quantityHelp = fixture.nativeElement.querySelector('#quantity + .form-text') as HTMLElement;
    expect(quantityHelp.textContent).toContain('How many units would you like to buy?');

    (fixture.nativeElement.querySelector('.sell-option') as HTMLButtonElement).click();
    fixture.detectChanges();
    expect((fixture.nativeElement.querySelector('#quantity + .form-text') as HTMLElement).textContent)
      .toContain('How many units would you like to sell?');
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
    selectInstrument(123.45, 'USD', '2026-11-17T00:00:00Z');
    expect(component.instrumentPrice?.price).toBe(123.45);
    component.side = 'BUY';
    component.quantity = 3;

    component.placeOrder();

    const request = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ instrumentId, side: 'BUY', quantity: 3, settlementCurrency: null });
    request.flush({
      orderId: 'e0a80123-4567-489a-8abc-1234567890ab',
      accountId,
      instrumentId,
      side: 'BUY',
      quantity: 3,
      status: 'FILLED',
      tradeDate: '2026-11-17T00:00:00Z',
    });
    expect(component.placedOrder?.status).toBe('FILLED');
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', balances: { USD: 629.65, GBP: 0, INR: 0 }, buyingPowers: { USD: 629.65, GBP: 0, INR: 0 } });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([{ instrumentId, marketId, quantity: 8 }]);
  });

  it('sends a sell order to the selected account and reports execution', () => {
    selectInstrument(123.45);
    component.side = 'SELL';
    component.quantity = 2;

    component.placeOrder();

    const request = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ instrumentId, side: 'SELL', quantity: 2, settlementCurrency: null });
    request.flush({
      orderId: 'e0a80123-4567-489a-8abc-1234567890ab',
      accountId,
      instrumentId,
      side: 'SELL',
      quantity: 2,
      status: 'FILLED',
      tradeDate: '2026-11-17T00:00:00Z',
    });
    expect(component.placedOrder?.side).toBe('SELL');
    expect(component.placedOrder?.status).toBe('FILLED');
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', balances: { USD: 1246.9, GBP: 0, INR: 0 }, buyingPowers: { USD: 1246.9, GBP: 0, INR: 0 } });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([{ instrumentId, marketId, quantity: 3 }]);
  });

  const placeBuyOrder = () => {
    selectInstrument(10);
    component.side = 'BUY';
    component.quantity = 1;
    component.placeOrder();
    httpTesting.expectOne(`/accounts/${accountId}/orders`).flush({
      orderId: 'e0a80123-4567-489a-8abc-1234567890ab',
      accountId,
      instrumentId,
      side: 'BUY',
      quantity: 1,
      status: 'FILLED',
      tradeDate: '2026-11-17T00:00:00Z',
    });
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', balances: { USD: 990, GBP: 0, INR: 0 }, buyingPowers: { USD: 990, GBP: 0, INR: 0 } });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([]);
  };

  it('sets the order market as the default when none is selected', () => {
    component.defaultMarketId = '';

    placeBuyOrder();

    const request = httpTesting.expectOne('/auth/settings');
    expect(request.request.method).toBe('PUT');
    expect(request.request.body).toEqual({ defaultCurrency: 'USD', defaultMarketId: marketId });
    request.flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    expect(component.defaultMarketId).toBe(marketId);
  });

  it('keeps an existing default market when placing an order', () => {
    placeBuyOrder();

    expect(component.defaultMarketId).toBe(marketId);
  });

  it('does not show sell validation before an instrument is selected', () => {
    component.side = 'SELL';
    fixture.detectChanges();

    expect(fixture.nativeElement.querySelector('.order-action-panel .text-danger')).toBeNull();
    expect(component.selectedInstrumentQuantity).toBeNull();
  });

  it('blocks a buy that exceeds the account balance with an explanation', () => {
    selectInstrument(123.45);
    component.side = 'BUY';
    component.quantity = 9;
    fixture.detectChanges();

    const submit = fixture.nativeElement.querySelector('.submit-button') as HTMLButtonElement;
    expect(submit.disabled).toBe(true);
    expect(fixture.nativeElement.querySelector('.order-action-panel .text-danger')?.textContent).toContain('no other balance can cover');
  });

  it('blocks a sell quantity above the units held with an explanation', () => {
    selectInstrument(123.45);
    component.side = 'SELL';
    component.quantity = 6;
    fixture.detectChanges();

    const submit = fixture.nativeElement.querySelector('.submit-button') as HTMLButtonElement;
    expect(submit.disabled).toBe(true);
    expect(fixture.nativeElement.querySelector('.order-action-panel .text-danger')?.textContent).toContain('You have 5 units available to sell');
  });

  let pendingOrder: TestRequest;

  const flushOrder = (side: 'BUY' | 'SELL') =>
    pendingOrder.flush({
      orderId: 'e0a80123-4567-489a-8abc-1234567890ab',
      accountId,
      instrumentId,
      side,
      quantity: 1,
      status: 'SUBMITTED',
      tradeDate: '2026-11-17T00:00:00Z',
    });

  const refreshAfterOrder = () => {
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', balances: { USD: 1000, GBP: 0, INR: 0 }, buyingPowers: { USD: 1000, GBP: 0, INR: 0 } });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([]);
  };

  it('asks for confirmation and sends the chosen currency when a buy needs a conversion', () => {
    selectInstrument(50, 'GBP');
    component.side = 'BUY';
    component.quantity = 1;

    expect(component.buyShortfall).toBe(50);
    expect(component.conversionOptions.map((o) => o.currency)).toEqual(['USD']);
    expect(component.selectedConversion?.amount).toBe(62.5);

    component.placeOrder();
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('.confirm-dialog')?.textContent).toContain('currency conversion');
    httpTesting.expectNone(`/accounts/${accountId}/orders`);

    component.confirmConversion();
    pendingOrder = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(pendingOrder.request.body)
      .toEqual({ instrumentId, side: 'BUY', quantity: 1, settlementCurrency: 'USD' });
    flushOrder('BUY');
    refreshAfterOrder();
  });

  it('offers only balances that can cover the shortfall', () => {
    component.buyingPowers = { USD: 10, GBP: 20, INR: 100000 };
    selectInstrument(50, 'GBP');
    component.quantity = 1;

    // Needs 30 GBP more: 10 USD is too little, 100000 INR is plenty
    expect(component.conversionOptions.map((o) => o.currency)).toEqual(['INR']);
  });

  it('does not ask for confirmation when the held balance covers the buy', () => {
    component.buyingPowers = { USD: 0, GBP: 500, INR: 0 };
    selectInstrument(50, 'GBP');
    component.quantity = 1;

    component.placeOrder();

    expect(component.confirmingConversion).toBe(false);
    pendingOrder = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(pendingOrder.request.body.settlementCurrency).toBeNull();
    flushOrder('BUY');
    refreshAfterOrder();
  });

  it('keeps sell proceeds in the instrument currency unless another is chosen', () => {
    selectInstrument(50, 'GBP');
    component.side = 'SELL';
    component.quantity = 1;
    expect(component.selectedConversion).toBeNull();

    component.settlementChoice = 'USD';
    expect(component.selectedConversion?.currency).toBe('USD');
    component.placeOrder();
    expect(component.confirmingConversion).toBe(true);
    component.confirmConversion();
    pendingOrder = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(pendingOrder.request.body.settlementCurrency).toBe('USD');
    flushOrder('SELL');
    refreshAfterOrder();
  });
});
