import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, ParamMap, convertToParamMap, provideRouter } from '@angular/router';
import { BehaviorSubject } from 'rxjs';
import { AuthService } from '../auth/auth.service';
import { Holdings } from './holdings';

describe('Holdings', () => {
  let component: Holdings;
  let fixture: ComponentFixture<Holdings>;
  let httpTesting: HttpTestingController;
  let queryParamMap: BehaviorSubject<ParamMap>;
  const accountId = 'c0a80123-4567-489a-8abc-1234567890ab';
  const aaplId = 'd0a80123-4567-489a-8abc-1234567890ab';
  const marketId = 'a0a80123-4567-489a-8abc-1234567890ab';
  const msftId = 'e0a80123-4567-489a-8abc-1234567890ab';

  const text = (selector: string): string =>
    (fixture.nativeElement.querySelector(selector) as HTMLElement).textContent!.replace(/\s+/g, ' ').trim();

  beforeEach(async () => {
    queryParamMap = new BehaviorSubject(convertToParamMap({}));
    await TestBed.configureTestingModule({
      imports: [Holdings],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
        provideRouter([]),
        { provide: ActivatedRoute, useValue: { queryParamMap: queryParamMap.asObservable() } },
      ],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([{ accountId, accountName: 'Demo', role: 'INVESTOR', status: 'ACTIVE' }]);
    auth.selectedAccountId.set(accountId);
    fixture = TestBed.createComponent(Holdings);
    component = fixture.componentInstance;
    fixture.detectChanges();

    httpTesting.expectOne('/auth/settings').flush({ defaultCurrency: 'USD', defaultMarketId: null });
    httpTesting.expectOne('/fx/rates?to=USD').flush({ USD: 1, GBP: 1.25, INR: 0.01 });
    httpTesting.expectOne(`/accounts/${accountId}`).flush({ role: 'INVESTOR', balances: { USD: 1000, GBP: 400, INR: 0 } });
    httpTesting.expectOne(`/accounts/${accountId}/holdings`).flush([
      { holdingId: 'h1', instrumentId: aaplId, marketId, instrumentSymbol: 'AAPL', exchangeName: 'NASDAQ', companyName: 'Apple Inc.', assetClass: 'STOCK', quantity: 10, averageCost: 100 },
      { holdingId: 'h2', instrumentId: msftId, marketId, instrumentSymbol: 'MSFT', exchangeName: 'NASDAQ', companyName: 'Microsoft', assetClass: 'STOCK', quantity: 2, averageCost: 300 },
    ]);
    httpTesting.expectOne(`/markets/${marketId}/instruments/${aaplId}/price`).flush({ price: 150, currency: 'USD', asOf: '2026-01-02T10:00:00Z' });
    httpTesting.expectOne(`/markets/${marketId}/instruments/${msftId}/price`).flush({ price: 250, currency: 'USD', asOf: '2026-01-02T11:00:00Z' });
    await fixture.whenStable();
    fixture.detectChanges();
  });

  it('shows available cash, total value and the latest price time', () => {
    // 1000 USD + 400 GBP at 1.25; only non-zero balances appear in the hover text
    expect(text('#available-cash .breakdown > div')).toBe('$1,500.00');
    expect(Array.from(fixture.nativeElement.querySelectorAll('#available-cash .breakdown-line')).map((e) => (e as HTMLElement).textContent)).toEqual(['$1,000.00', '£400.00']);
    expect(text('#total-holding-value .breakdown > div')).toBe('$2,000.00');
    expect(text('#total-gain-loss')).toBe('+$400.00');
    expect(component.lastUpdated?.toISOString()).toBe('2026-01-02T11:00:00.000Z');
    expect(text('#last-updated')).toContain('Last updated');
  });

  it('calculates gain/loss per holding', () => {
    const rows = fixture.nativeElement.querySelectorAll('tbody tr');
    expect(rows.length).toBe(2);
    expect(rows[0].querySelector('.gain-loss').classList).toContain('text-success');
    expect(rows[0].querySelector('.gain-loss').textContent).toContain('+$500.00');
    expect(rows[0].querySelector('.gain-loss').textContent).toContain('+50.00%');
    expect(rows[1].querySelector('.gain-loss').classList).toContain('text-danger');
    expect(rows[1].querySelector('.gain-loss').textContent).toContain('-$100.00');
  });

  it('filters holdings by symbol or name', async () => {
    const input = fixture.nativeElement.querySelector('#holdings-search') as HTMLInputElement;
    input.value = 'micro';
    input.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    expect(Array.from(fixture.nativeElement.querySelectorAll('tbody tr strong')).map((e) => (e as HTMLElement).textContent)).toEqual(['MSFT']);

    input.value = 'zzz';
    input.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('tbody')).toBeNull();
    expect(text('[role="status"]')).toContain('No holdings match');
  });

  it('links Buy and Sell to order placement for the instrument', () => {
    const links = fixture.nativeElement.querySelectorAll('tbody tr:first-child a') as NodeListOf<HTMLAnchorElement>;
    expect(links[0].getAttribute('href')).toContain(`/orders/new?instrumentId=${aaplId}&marketId=${marketId}&side=BUY`);
    expect(links[1].getAttribute('href')).toContain(`instrumentId=${aaplId}&marketId=${marketId}&side=SELL`);
  });

  it('selects only the requested event instrument for the chart', () => {
    queryParamMap.next(convertToParamMap({ instrumentId: msftId }));

    expect(component.selectedIds).toEqual([msftId]);
    expect(component.chartSeries.map((series) => series.instrumentId)).toEqual([msftId]);

    httpTesting.expectOne((request) => request.url === '/order-events' && request.params.get('accountId') === accountId).flush([
      { instrumentId: aaplId, tradeDate: '2026-01-01T00:00:00Z', status: 'FILLED', amount: 100, side: 'BUY', quantity: 1 },
    ]);

    expect(component.selectedIds).toEqual([msftId]);
    expect(component.chartSeries.map((series) => series.instrumentId)).toEqual([msftId]);
  });
});
