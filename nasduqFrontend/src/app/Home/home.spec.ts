import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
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

    const series = home.buildSeries();

    expect(series).toHaveLength(367);
    expect(series.find((point) => point.day === day(-3))?.value).toBeNull();
    expect(series.find((point) => point.day === day(-2))?.value).toBe(260);
    expect(series[0].day).toBe(day(-366));
    expect(series.at(-1)?.day).toBe(day(0));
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
