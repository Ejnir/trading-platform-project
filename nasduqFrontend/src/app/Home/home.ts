import { Component, computed, signal } from '@angular/core';
import { CommonModule, CurrencyPipe, DecimalPipe, DatePipe } from '@angular/common';
import { RouterLink } from '@angular/router';
import { Footer } from '../footer/footer';

type Range = 'week' | 'month' | 'year';

interface Holding { symbol: string; quantity: number; marketValue: number; }
interface RecentOrder { order: string; status: 'Filled' | 'Pending' | 'Cancelled'; submittedAt: Date; }
interface MarketQuote { symbol: string; price: number; changePercent: number; }
interface NewsItem { title: string; source: string; time: string; }

const CHART_W = 600;
const CHART_H = 220;
const PAD = 10;

@Component({
  imports: [CommonModule, CurrencyPipe, DecimalPipe, DatePipe, RouterLink, Footer],
  standalone: true,
  selector: 'app-home',
  styleUrls: ['./home.css'],
  templateUrl: './home.html',
})
export class Home {
  readonly chartW = CHART_W;
  readonly chartH = CHART_H;

  readonly ranges: { key: Range; label: string }[] = [
    { key: 'week', label: '1 Week' },
    { key: 'month', label: '1 Month' },
    { key: 'year', label: '1 Year' },
  ];

  // Placeholder data until the backend endpoints are wired in
  readonly holdings: Holding[] = [
    { symbol: 'AAPL', quantity: 50, marketValue: 9350.5 },
    { symbol: 'MSFT', quantity: 20, marketValue: 8420.0 },
    { symbol: 'NVDA', quantity: 15, marketValue: 13200.75 },
    { symbol: 'TSLA', quantity: 10, marketValue: 2480.3 },
  ];

  readonly recentOrders: RecentOrder[] = [
    { order: 'Buy 10 NVDA', status: 'Filled', submittedAt: new Date('2026-11-30T14:32:00') },
    { order: 'Sell 5 TSLA', status: 'Pending', submittedAt: new Date('2026-11-30T10:05:00') },
    { order: 'Buy 20 MSFT', status: 'Filled', submittedAt: new Date('2026-11-27T15:48:00') },
    { order: 'Buy 8 AMZN', status: 'Cancelled', submittedAt: new Date('2026-11-25T09:12:00') },
  ];

  readonly market: MarketQuote[] = [
    { symbol: 'AAPL', price: 187.01, changePercent: 1.24 },
    { symbol: 'MSFT', price: 421.0, changePercent: -0.45 },
    { symbol: 'NVDA', price: 880.05, changePercent: 2.87 },
    { symbol: 'TSLA', price: 248.03, changePercent: -1.62 },
    { symbol: 'AMZN', price: 178.25, changePercent: 0.38 },
  ];

  readonly news: NewsItem[] = [
    { title: 'Tech stocks rally as inflation cools', source: 'MarketWatch', time: '1h ago' },
    { title: 'Fed signals steady rates through next quarter', source: 'Reuters', time: '3h ago' },
    { title: 'Chipmakers lead Nasdaq to new highs', source: 'Bloomberg', time: '5h ago' },
    { title: 'Earnings season: what investors should watch', source: 'CNBC', time: 'Yesterday' },
  ];

  readonly cash = signal(12500.0);
  readonly holdingsValue = computed(() => this.holdings.reduce((s, h) => s + h.marketValue, 0));
  readonly totalValue = computed(() => this.cash() + this.holdingsValue());

  readonly selectedRange = signal<Range>('week');

  private readonly series: Record<Range, number[]> = {
    week: [44200, 44650, 44400, 45100, 45500, 45300, 45951],
    month: [41800, 42300, 41900, 42800, 43100, 42700, 43500, 43900, 44300, 44100, 45000, 45500, 45300, 45951],
    year: [32000, 33500, 34200, 33800, 35600, 36900, 38100, 37500, 39800, 41200, 42600, 43900, 45951],
  };

  readonly points = computed(() => this.series[this.selectedRange()]);

  private readonly coords = computed(() => {
    const p = this.points();
    const min = Math.min(...p);
    const span = Math.max(...p) - min || 1;
    return p.map((v, i) => ({
      x: PAD + (i / (p.length - 1)) * (CHART_W - 2 * PAD),
      y: CHART_H - PAD - ((v - min) / span) * (CHART_H - 2 * PAD),
    }));
  });

  readonly linePath = computed(() => this.coords().map((p, i) => `${i ? 'L' : 'M'}${p.x},${p.y}`).join(' '));
  readonly areaPath = computed(() => {
    const c = this.coords();
    return `${this.linePath()} L${c[c.length - 1].x},${CHART_H - PAD} L${c[0].x},${CHART_H - PAD} Z`;
  });

  readonly change = computed(() => {
    const p = this.points();
    return ((p[p.length - 1] - p[0]) / p[0]) * 100;
  });

  readonly minValue = computed(() => Math.min(...this.points()));
  readonly maxValue = computed(() => Math.max(...this.points()));

  selectRange(r: Range) {
    this.selectedRange.set(r);
  }

  absChange(q: MarketQuote) {
    return Math.abs(q.changePercent);
  }

  statusClass(status: RecentOrder['status']) {
    return { Filled: 'text-bg-success', Pending: 'text-bg-warning', Cancelled: 'text-bg-secondary' }[status];
  }
}
