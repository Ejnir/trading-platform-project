import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AuthService } from '../auth/auth.service';
import { Insights } from './insights';

describe('Insights', () => {
  let component: Insights;
  let fixture: ComponentFixture<Insights>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Insights],
      providers: [provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();

    TestBed.inject(AuthService).selectedAccountId.set('analyst-1');
    fixture = TestBed.createComponent(Insights);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('shows the empty state when no data is returned', () => {
    const http = TestBed.inject(HttpTestingController);
    http.expectOne((r) => r.url === '/insights/daily-volume').flush({ labels: [], orderCount: [], totalAmount: [] });
    expect(component.state).toBe('empty');
  });

  it('requests a single stock when one is selected and all stocks otherwise', () => {
    const http = TestBed.inject(HttpTestingController);
    const body = { labels: ['2026-01-01'], orderCount: [1], totalAmount: [5], symbols: ['AAPL', 'MSFT'] };
    http.expectOne((r) => r.url === '/insights/daily-volume').flush(body);
    expect(component.symbols).toEqual(['AAPL', 'MSFT']);

    component.setSymbol('AAPL');
    http.expectOne((r) => r.url === '/insights/daily-volume' && r.params.get('symbol') === 'AAPL').flush(body);

    component.setSymbol('');
    http.expectOne((r) => r.url === '/insights/daily-volume' && !r.params.has('symbol')).flush(body);
  });

  it('loads buyer types for the selected stock independently of the volume chart', () => {
    const http = TestBed.inject(HttpTestingController);
    http.expectOne((r) => r.url === '/insights/daily-volume').flush({ labels: [], orderCount: [], totalAmount: [], symbols: [] });
    http
      .expectOne((r) => r.url === '/insights/buyer-types')
      .flush({ labels: ['2026-01-01'], newCustomers: [1], returningCustomers: [2], symbols: ['AAPL'] });
    expect(component.buyerState).toBe('ready');
    expect(component.buyerSymbols).toEqual(['AAPL']);

    component.setBuyerSymbol('AAPL');
    http.expectOne((r) => r.url === '/insights/buyer-types' && r.params.get('symbol') === 'AAPL').flush({
      labels: [],
      newCustomers: [],
      returningCustomers: [],
      symbols: [],
    });
    expect(component.buyerState).toBe('empty');
    http.expectNone((r) => r.url === '/insights/daily-volume');
  });

  it('requests trading hours for the selected market only', () => {
    const http = TestBed.inject(HttpTestingController);
    const body = { labels: ['09:00'], orderCount: [3], markets: ['US', 'UK'] };
    http.expectOne((r) => r.url === '/insights/trading-hours' && !r.params.has('market')).flush(body);
    expect(component.hoursState).toBe('ready');
    expect(component.hoursMarkets).toEqual(['US', 'UK']);

    component.setHoursMarket('UK');
    http.expectOne((r) => r.url === '/insights/trading-hours' && r.params.get('market') === 'UK').flush(body);
  });

  it('identifies the selected account on every insights request', () => {
    const http = TestBed.inject(HttpTestingController);
    for (const path of ['daily-volume', 'buyer-types', 'trading-hours']) {
      http.expectOne((r) => r.url === `/insights/${path}` && r.params.get('accountId') === 'analyst-1').flush({
        labels: [],
        orderCount: [],
        totalAmount: [],
        newCustomers: [],
        returningCustomers: [],
        symbols: [],
        markets: [],
      });
    }
  });
});
