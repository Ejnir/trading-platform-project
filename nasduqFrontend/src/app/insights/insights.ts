import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { ChartConfiguration } from 'chart.js';
import { BaseChartDirective, provideCharts, withDefaultRegisterables } from 'ng2-charts';
import { AuthService } from '../auth/auth.service';

interface DailyVolume {
  labels: string[];
  orderCount: number[];
  totalAmount: number[];
  symbols: string[];
}

interface BuyerTypes {
  labels: string[];
  newCustomers: number[];
  returningCustomers: number[];
  symbols: string[];
}

interface TradingHours {
  labels: string[];
  orderCount: number[];
  markets: string[];
}

@Component({
  imports: [BaseChartDirective],
  providers: [provideCharts(withDefaultRegisterables())],
  selector: 'app-insights',
  styleUrl: './insights.css',
  templateUrl: './insights.html',
})
export class Insights implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);

  // The backend only serves insights to analyst accounts, identified by the selected account.
  private get accountId(): string {
    return this.auth.selectedAccountId() ?? '';
  }

  readonly dayOptions = [7, 30, 90];
  days = 30;
  symbols: string[] = [];
  symbol = '';
  state: 'loading' | 'ready' | 'empty' | 'error' = 'loading';

  chartData: ChartConfiguration<'line'>['data'] = { labels: [], datasets: [] };
  readonly chartOptions: ChartConfiguration<'line'>['options'] = {
    responsive: true,
    maintainAspectRatio: false,
    scales: {
      x: {
        type: 'category',
        title: { display: true, text: 'Date' },
        ticks: { autoSkip: false, minRotation: 45, maxRotation: 90 },
      },
      amount: { type: 'linear', position: 'left', title: { display: true, text: 'Total amount' } },
      count: {
        type: 'linear',
        position: 'right',
        title: { display: true, text: 'Orders' },
        grid: { drawOnChartArea: false },
        ticks: { precision: 0 },
      },
    },
  };

  buyerDays = 30;
  buyerSymbols: string[] = [];
  buyerSymbol = '';
  buyerState: 'loading' | 'ready' | 'empty' | 'error' = 'loading';

  buyerChartData: ChartConfiguration<'bar'>['data'] = { labels: [], datasets: [] };
  readonly buyerChartOptions: ChartConfiguration<'bar'>['options'] = {
    responsive: true,
    maintainAspectRatio: false,
    scales: {
      x: {
        type: 'category',
        title: { display: true, text: 'Date' },
        ticks: { autoSkip: false, minRotation: 45, maxRotation: 90 },
      },
      y: { type: 'linear', beginAtZero: true, title: { display: true, text: 'Buyers' }, ticks: { precision: 0 } },
    },
  };

  hoursDays = 30;
  hoursMarkets: string[] = [];
  hoursMarket = '';
  hoursState: 'loading' | 'ready' | 'empty' | 'error' = 'loading';

  hoursChartData: ChartConfiguration<'bar'>['data'] = { labels: [], datasets: [] };
  readonly hoursChartOptions: ChartConfiguration<'bar'>['options'] = {
    responsive: true,
    maintainAspectRatio: false,
    scales: {
      x: { type: 'category', title: { display: true, text: 'Hour of day (UTC)' }, ticks: { autoSkip: false, minRotation: 45, maxRotation: 90 } },
      y: { type: 'linear', beginAtZero: true, title: { display: true, text: 'Orders' }, ticks: { precision: 0 } },
    },
  };

  ngOnInit(): void {
    this.load();
    this.loadBuyers();
    this.loadHours();
  }

  setHoursDays(days: number): void {
    this.hoursDays = days;
    this.loadHours();
  }

  setHoursMarket(market: string): void {
    this.hoursMarket = market;
    this.loadHours();
  }

  private loadHours(): void {
    this.hoursState = 'loading';
    const params: Record<string, string | number> = { accountId: this.accountId, days: this.hoursDays };
    if (this.hoursMarket) {
      params['market'] = this.hoursMarket;
    }
    this.http.get<TradingHours>('/insights/trading-hours', { params }).subscribe({
      next: (data) => {
        this.hoursMarkets = data.markets ?? [];
        this.hoursChartData = { labels: data.labels, datasets: [{ label: 'Orders', data: data.orderCount }] };
        this.hoursState = data.labels.length ? 'ready' : 'empty';
        this.cdr.markForCheck();
      },
      error: () => {
        this.hoursState = 'error';
        this.cdr.markForCheck();
      },
    });
  }

  setBuyerDays(days: number): void {
    this.buyerDays = days;
    this.loadBuyers();
  }

  setBuyerSymbol(symbol: string): void {
    this.buyerSymbol = symbol;
    this.loadBuyers();
  }

  private loadBuyers(): void {
    this.buyerState = 'loading';
    const params: Record<string, string | number> = { accountId: this.accountId, days: this.buyerDays };
    if (this.buyerSymbol) {
      params['symbol'] = this.buyerSymbol;
    }
    this.http.get<BuyerTypes>('/insights/buyer-types', { params }).subscribe({
      next: (data) => {
        this.buyerSymbols = data.symbols ?? [];
        this.buyerChartData = {
          labels: data.labels,
          datasets: [
            { label: 'New customers', data: data.newCustomers },
            { label: 'Returning customers', data: data.returningCustomers },
          ],
        };
        this.buyerState = data.labels.length ? 'ready' : 'empty';
        this.cdr.markForCheck();
      },
      error: () => {
        this.buyerState = 'error';
        this.cdr.markForCheck();
      },
    });
  }

  setDays(days: number): void {
    this.days = days;
    this.load();
  }

  setSymbol(symbol: string): void {
    this.symbol = symbol;
    this.load();
  }

  private load(): void {
    this.state = 'loading';
    const params: Record<string, string | number> = { accountId: this.accountId, days: this.days };
    if (this.symbol) {
      params['symbol'] = this.symbol;
    }
    this.http.get<DailyVolume>('/insights/daily-volume', { params }).subscribe({
      next: (data) => {
        this.symbols = data.symbols ?? [];
        this.chartData = {
          labels: data.labels,
          datasets: [
            { label: 'Total amount', data: data.totalAmount, yAxisID: 'amount', tension: 0.3 },
            { label: 'Orders', data: data.orderCount, yAxisID: 'count', tension: 0.3 },
          ],
        };
        this.state = data.labels.length ? 'ready' : 'empty';
        this.cdr.markForCheck();
      },
      error: () => {
        this.state = 'error';
        this.cdr.markForCheck();
      },
    });
  }
}
