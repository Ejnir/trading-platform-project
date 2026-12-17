import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { DashboardLayoutService } from '../dashboard-layout.service';
import { Home } from './home';

describe('Home', () => {
  let component: Home;
  let fixture: ComponentFixture<Home>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Home],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();

    fixture = TestBed.createComponent(Home);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
    expect(component.includeCashBalance()).toBe(false);
  });

  it('toggles widget arrange mode and reorders dashboard panels', () => {
    expect(component.rearrangeMode()).toBe(false);
    expect(component.isWidgetAlone(0)).toBe(true);
    component.toggleRearrangeMode();
    expect(component.rearrangeMode()).toBe(true);

    component.dropWidget({ previousIndex: 0, currentIndex: 2 } as Parameters<Home['dropWidget']>[0]);

    expect(component.widgetOrder()).toEqual([
      'performance', 'holdings', 'accountSummary', 'orders', 'market', 'news',
    ]);
    expect(component.isWidgetAlone(2)).toBe(false);
    expect(component.isWidgetAlone(5)).toBe(true);
    component.toggleRearrangeMode();
    expect(component.rearrangeMode()).toBe(false);
  });

  it('applies built-in presets and saves and loads a custom layout per account', () => {
    const accountId = 'dashboard-preset-test';
    const auth = TestBed.inject(AuthService);
    const layoutKey = `nasduq.dashboard.layout.${accountId}`;
    const customKey = `nasduq.dashboard.custom.${accountId}`;
    const customOrder: Parameters<typeof component.widgetOrder.set>[0] = [
      'market', 'orders', 'accountSummary', 'performance', 'holdings', 'news',
    ];
    auth.selectedAccountId.set(accountId);

    component.applyPreset('performanceFirst');
    expect(component.widgetOrder()[0]).toBe('performance');
    component.applyPreset('marketAndOrdersFirst');
    expect(component.widgetOrder().slice(0, 2)).toEqual(['market', 'orders']);

    component.widgetOrder.set(customOrder);
    component.saveCustomPreset();
    component.applyPreset('default');
    expect(component.widgetOrder()[0]).toBe('accountSummary');
    component.applyPreset('custom');
    expect(component.widgetOrder()).toEqual(customOrder);

    component.toggleRearrangeMode();
    component.toggleRearrangeMode();
    expect(JSON.parse(localStorage.getItem(layoutKey) ?? 'null')).toEqual(customOrder);

    const otherAccountId = 'dashboard-preset-other-account';
    const otherLayoutKey = `nasduq.dashboard.layout.${otherAccountId}`;
    const otherOrder: Parameters<typeof component.widgetOrder.set>[0] = [
      'performance', 'accountSummary', 'orders', 'holdings', 'news', 'market',
    ];
    localStorage.setItem(otherLayoutKey, JSON.stringify(otherOrder));
    const home = component as unknown as { syncDashboardLayout: (id: string | null) => void };
    home.syncDashboardLayout(otherAccountId);
    expect(component.widgetOrder()).toEqual(otherOrder);
    home.syncDashboardLayout(accountId);
    expect(component.widgetOrder()).toEqual(customOrder);

    auth.selectedAccountId.set(null);
    localStorage.removeItem(layoutKey);
    localStorage.removeItem(customKey);
    localStorage.removeItem(otherLayoutKey);
  });

  it('closes the presets menu after an outside click', () => {
    component.presetMenuOpen.set(true);
    fixture.detectChanges();

    document.body.dispatchEvent(new MouseEvent('click', { bubbles: true }));

    expect(component.presetMenuOpen()).toBe(false);
  });

  it('finishes and saves arrangement when the header requests a menu', () => {
    const accountId = 'dashboard-header-menu-account';
    const layoutKey = `nasduq.dashboard.layout.${accountId}`;
    TestBed.inject(AuthService).selectedAccountId.set(accountId);
    component.widgetOrder.set(['performance', 'accountSummary', 'orders', 'holdings', 'news', 'market']);
    component.toggleRearrangeMode();

    TestBed.inject(DashboardLayoutService).finishEditing();

    expect(component.rearrangeMode()).toBe(false);
    expect(JSON.parse(localStorage.getItem(layoutKey) ?? 'null')).toEqual(component.widgetOrder());
    localStorage.removeItem(layoutKey);
    TestBed.inject(AuthService).selectedAccountId.set(null);
  });

  it('keeps the selected date range and leaves values blank before the first filled purchase', () => {
    const day = (offset: number) => {
      const date = new Date();
      date.setUTCDate(date.getUTCDate() + offset);
      return date.toISOString().slice(0, 10);
    };
    const home = component as unknown as {
      candleCache: Map<string, { date: string; adjclose: number }[]>;
      buildSeries: () => { day: string; value: number }[];
    };
    component.holdings.set([{
      instrumentId: 'instrument-1',
      marketId: 'market-1',
      symbol: 'TEST',
      quantity: 2,
      marketValue: 220,
    }]);
    component.cash.set(50);
    component.selectedRange.set('year');
    component.tradeHistory.set([{
      eventId: 'event-1',
      instrumentId: 'instrument-1',
      marketId: 'market-1',
      instrumentSymbol: 'TEST',
      side: 'BUY',
      quantity: 2,
      amount: 210,
      status: 'FILLED',
      tradeDate: `${day(-2)}T15:00:00Z`,
      settlementDate: `${day(-2)}T15:00:00Z`,
    }]);
    component.cashMovements.set([{
      movementId: 'movement-1',
      movementType: 'BUY',
      amount: -210,
      occurredAt: `${day(-2)}T15:00:00Z`,
      orderEventId: 'event-1',
    }]);
    home.candleCache.set('instrument-1', [
      { date: day(-3), adjclose: 100 },
      { date: day(-2), adjclose: 105 },
      { date: day(-1), adjclose: 110 },
    ]);

    const investmentsOnly = home.buildSeries();

    expect(investmentsOnly).toHaveLength(367);
    expect(investmentsOnly.find((point) => point.day === day(-3))?.value).toBeNull();
    expect(investmentsOnly.find((point) => point.day === day(-2))?.value).toBe(210);
    component.includeCashBalance.set(true);
    const withCash = home.buildSeries();
    expect(withCash.find((point) => point.day === day(-2))?.value).toBe(260);
    expect(component.chartValueLabel()).toBe('Account value');
    expect(investmentsOnly[0].day).toBe(day(-366));
    expect(investmentsOnly.at(-1)?.day).toBe(day(0));
  });

  it('replays buys and sells when calculating daily position values', () => {
    const day = (offset: number) => {
      const date = new Date();
      date.setUTCDate(date.getUTCDate() + offset);
      return date.toISOString().slice(0, 10);
    };
    const home = component as unknown as {
      candleCache: Map<string, { date: string; adjclose: number }[]>;
      buildSeries: () => { day: string; value: number | null }[];
    };
    component.includeCashBalance.set(true);
    component.selectedRange.set('year');
    component.cash.set(2000);
    component.tradeHistory.set([
      { eventId: 'buy-1', instrumentId: 'aapl', marketId: 'us', instrumentSymbol: 'AAPL', side: 'BUY', quantity: 100, amount: 10000, status: 'FILLED', tradeDate: `${day(-5)}T20:00:00Z`, settlementDate: `${day(-5)}T20:00:00Z` },
      { eventId: 'sell-1', instrumentId: 'aapl', marketId: 'us', instrumentSymbol: 'AAPL', side: 'SELL', quantity: 70, amount: 7700, status: 'FILLED', tradeDate: `${day(-3)}T20:00:00Z`, settlementDate: `${day(-3)}T20:00:00Z` },
      { eventId: 'buy-2', instrumentId: 'aapl', marketId: 'us', instrumentSymbol: 'AAPL', side: 'BUY', quantity: 100, amount: 12000, status: 'FILLED', tradeDate: `${day(-1)}T20:00:00Z`, settlementDate: `${day(-1)}T20:00:00Z` },
    ]);
    component.cashMovements.set([
      { movementId: 'move-1', movementType: 'BUY', amount: -10000, occurredAt: `${day(-5)}T20:00:00Z`, orderEventId: 'buy-1' },
      { movementId: 'deposit-1', movementType: 'DEPOSIT', amount: 1000, occurredAt: `${day(-4)}T12:00:00Z`, orderEventId: null },
      { movementId: 'move-2', movementType: 'SELL', amount: 7700, occurredAt: `${day(-3)}T20:00:00Z`, orderEventId: 'sell-1' },
      { movementId: 'move-3', movementType: 'BUY', amount: -12000, occurredAt: `${day(-1)}T20:00:00Z`, orderEventId: 'buy-2' },
    ]);
    home.candleCache.set('aapl', [
      { date: day(-5), adjclose: 100 },
      { date: day(-4), adjclose: 105 },
      { date: day(-3), adjclose: 110 },
      { date: day(-2), adjclose: 115 },
      { date: day(-1), adjclose: 120 },
      { date: day(0), adjclose: 121 },
    ]);

    const series = home.buildSeries();

    expect(series.find((point) => point.day === day(-5))?.value).toBe(15300);
    expect(series.find((point) => point.day === day(-4))?.value).toBe(16800);
    expect(series.find((point) => point.day === day(-3))?.value).toBe(17300);
    expect(series.find((point) => point.day === day(-1))?.value).toBe(17600);
    expect(series.find((point) => point.day === day(0))?.value).toBe(17730);
  });
});
