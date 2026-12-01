import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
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
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', cashBalance: 1000, buyingPower: 1000 });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([{ instrumentId, marketId, quantity: 5 }]);
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: marketId });
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush([{ marketId, marketSymbol: 'US' }]);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush([]);
    await fixture.whenStable();
  });

  afterEach(() => httpTesting.verify());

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
    component.onInstrumentSelected({ instrumentId, marketId });
    const priceRequest = httpTesting.expectOne(`/markets/${marketId}/instruments/${instrumentId}/price`);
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
      status: 'FILLED',
      tradeDate: '2026-11-17T00:00:00Z',
    });
    expect(component.placedOrder?.status).toBe('FILLED');
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', cashBalance: 629.65, buyingPower: 629.65 });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([{ instrumentId, marketId, quantity: 8 }]);
  });

  it('sends a sell order to the selected account and reports execution', () => {
    component.onInstrumentSelected({ instrumentId, marketId });
    httpTesting.expectOne(`/markets/${marketId}/instruments/${instrumentId}/price`).flush({ price: 123.45, currency: 'USD', asOf: null });
    component.side = 'SELL';
    component.quantity = 2;

    component.placeOrder();

    const request = httpTesting.expectOne(`/accounts/${accountId}/orders`);
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ instrumentId, side: 'SELL', quantity: 2 });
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
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', cashBalance: 1246.9, buyingPower: 1246.9 });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([{ instrumentId, marketId, quantity: 3 }]);
  });

  it('does not show sell validation before an instrument is selected', () => {
    component.side = 'SELL';
    fixture.detectChanges();

    expect(fixture.nativeElement.querySelector('.order-action-panel .text-danger')).toBeNull();
    expect(component.selectedInstrumentQuantity).toBeNull();
  });

  it('blocks a buy that exceeds the account balance with an explanation', () => {
    component.onInstrumentSelected({ instrumentId, marketId });
    httpTesting.expectOne(`/markets/${marketId}/instruments/${instrumentId}/price`).flush({ price: 123.45, currency: 'USD', asOf: null });
    component.side = 'BUY';
    component.quantity = 9;
    fixture.detectChanges();

    const submit = fixture.nativeElement.querySelector('.submit-button') as HTMLButtonElement;
    expect(submit.disabled).toBe(true);
    expect(fixture.nativeElement.querySelector('.order-action-panel .text-danger')?.textContent).toContain('above your buying power');
  });

  it('blocks a sell quantity above the units held with an explanation', () => {
    component.onInstrumentSelected({ instrumentId, marketId });
    httpTesting.expectOne(`/markets/${marketId}/instruments/${instrumentId}/price`).flush({ price: 123.45, currency: 'USD', asOf: null });
    component.side = 'SELL';
    component.quantity = 6;
    fixture.detectChanges();

    const submit = fixture.nativeElement.querySelector('.submit-button') as HTMLButtonElement;
    expect(submit.disabled).toBe(true);
    expect(fixture.nativeElement.querySelector('.order-action-panel .text-danger')?.textContent).toContain('You have 5 units available to sell');
  });
});

describe('Orders opened from holdings', () => {
  const accountId = 'c0a80123-4567-489a-8abc-1234567890ab';
  const instrumentId = 'd0a80123-4567-489a-8abc-1234567890ab';
  const marketId = 'a0a80123-4567-489a-8abc-1234567890ab';

  it('preselects the instrument and side from the query params', async () => {
    await TestBed.configureTestingModule({
      imports: [Orders],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
        provideRouter([]),
        {
          provide: ActivatedRoute,
          useValue: {
            snapshot: { queryParamMap: convertToParamMap({ instrumentId, marketId, side: 'SELL', symbol: 'AAPL', companyName: 'Apple Inc.', assetClass: 'STOCK', exchangeName: 'NASDAQ' }) },
          },
        },
      ],
    }).compileComponents();
    const httpTesting = TestBed.inject(HttpTestingController);
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([{ accountId, accountName: 'Demo Investor', role: 'INVESTOR', status: 'ACTIVE' }]);
    auth.selectedAccountId.set(accountId);

    const fixture = TestBed.createComponent(Orders);
    fixture.detectChanges();
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', cashBalance: 1000 });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([]);
    httpTesting.expectOne(`/markets/${marketId}/instruments/${instrumentId}/price`).flush({ price: 10, currency: 'USD', asOf: null });
    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush([]);
    fixture.detectChanges();

    expect(fixture.componentInstance.side).toBe('SELL');
    expect(fixture.componentInstance.instrumentId).toBe(instrumentId);
    expect((fixture.nativeElement.querySelector('.instrument-symbol') as HTMLElement).textContent).toBe('AAPL');
    httpTesting.verify();
  });
});
