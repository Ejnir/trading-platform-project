import { HttpClient } from '@angular/common/http';
import { Component, DestroyRef, ElementRef, computed, effect, inject, input, signal, untracked, viewChild } from '@angular/core';
import {
  CategoryScale,
  Chart,
  Filler,
  Legend,
  LineController,
  LineElement,
  LinearScale,
  PointElement,
  Tooltip,
} from 'chart.js';
import { catchError, forkJoin, of } from 'rxjs';

Chart.register(LineController, LineElement, PointElement, LinearScale, CategoryScale, Filler, Tooltip, Legend);

export interface ChartTrade {
  tradeDate: string;
  side: 'BUY' | 'SELL';
  quantity: number;
  amount: number;
}

export interface ChartSeries {
  instrumentId: string;
  marketId: string;
  label: string;
  currency: string;
  // Units held; 1 plots the plain price.
  quantity?: number;
  latestPrice: number | null;
  trades?: ChartTrade[];
}

interface CandlePoint {
  date: string;
  adjclose: number;
}

type RangeKey = '1W' | '1M' | '3M' | '1Y';
type ChartMode = 'value' | 'percent';
type TradeNotes = Map<number, { side: 'BUY' | 'SELL'; note: string }[]>;

const RANGE_DAYS: Record<RangeKey, number> = { '1W': 7, '1M': 30, '3M': 91, '1Y': 366 };
export const SERIES_COLORS = ['#368727', '#c9a227', '#2f7fb8', '#b5524a', '#7a5ab8'];

@Component({
  selector: 'app-price-history-chart',
  styleUrl: './price-history-chart.css',
  templateUrl: './price-history-chart.html',
})
export class PriceHistoryChart {
  private readonly http = inject(HttpClient);
  private readonly candleCache = new Map<string, CandlePoint[]>();
  private chart: Chart | null = null;
  private requestSeq = 0;

  readonly series = input.required<ChartSeries[]>();
  readonly title = input('Performance');
  readonly hint = input('');
  readonly valueTitle = input('Price');
  readonly emptyMessage = input('Select an instrument to see its chart.');
  readonly canvas = viewChild<ElementRef<HTMLCanvasElement>>('chartCanvas');

  readonly ranges: RangeKey[] = ['1W', '1M', '3M', '1Y'];
  readonly range = signal<RangeKey>('3M');
  readonly mode = signal<ChartMode>('value');
  readonly loading = signal(false);
  readonly failed = signal(false);
  private readonly candleVersion = signal(0);

  // Series priced in different currencies can only be compared as percent change.
  readonly mixedCurrencies = computed(() => new Set(this.series().map((s) => s.currency)).size > 1);
  readonly effectiveMode = computed<ChartMode>(() => (this.mixedCurrencies() ? 'percent' : this.mode()));
  readonly hasTrades = computed(() => this.series().some((s) => (s.trades?.length ?? 0) > 0));
  readonly chartDescription = computed(() => {
    const plot = this.plot();
    const names = plot.items.map(({ s }) => s.label).join(', ') || 'selected instruments';
    const measure = plot.percent ? 'percent change' : this.valueTitle();
    return `${names}: ${measure} over ${this.range()}. Open the chart data table for plotted values and any buy or sell details.`;
  });

  readonly plot = computed(() => {
    this.candleVersion();
    const range = this.range();
    const percent = this.effectiveMode() === 'percent';
    const items = this.series()
      .map((s, i) => ({ s, color: SERIES_COLORS[i % SERIES_COLORS.length] }))
      .filter(({ s }) => this.candleCache.has(s.instrumentId));
    const values = items.map(({ s }) => {
      const points = this.pointsFor(s, range);
      if (!percent) {
        return points;
      }
      const base = [...points.entries()].sort(([a], [b]) => a.localeCompare(b))[0]?.[1];
      return new Map([...points].map(([day, v]) => [day, base ? (v / base - 1) * 100 : 0]));
    });
    const labels = [...new Set(values.flatMap((v) => [...v.keys()]))].sort();
    const notes = items.map(({ s }) => this.tradeNotes(s, labels));
    return { items, values, labels, notes, percent };
  });

  readonly noData = computed(
    () => this.series().length > 0 && !this.loading() && this.plot().labels.length === 0,
  );

  readonly accessibleRows = computed(() => {
    const { items, values, labels, notes } = this.plot();
    return items.flatMap(({ s }, seriesIndex) => labels.flatMap((date, pointIndex) => {
      const value = values[seriesIndex].get(date);
      const trades = notes[seriesIndex].get(pointIndex)?.map(({ note }) => note) ?? [];
      return value === undefined && trades.length === 0
        ? []
        : [{ date, instrument: s.label, value: value ?? null, currency: s.currency, trades }];
    }));
  });

  formatAccessibleValue(value: number | null, currency: string): string {
    if (value === null) {
      return 'No plotted value';
    }
    if (this.effectiveMode() === 'percent') {
      return `${value >= 0 ? '+' : ''}${value.toFixed(2)}%`;
    }
    return new Intl.NumberFormat(undefined, { style: 'currency', currency }).format(value);
  }

  constructor() {
    effect(() => {
      const series = this.series();
      untracked(() => this.loadCandles(series));
    });
    effect(() => {
      const canvas = this.canvas()?.nativeElement;
      const plot = this.plot();
      if (canvas) {
        untracked(() => this.draw(canvas, plot));
      }
    });
    inject(DestroyRef).onDestroy(() => this.chart?.destroy());
  }

  private loadCandles(series: ChartSeries[]): void {
    const seq = ++this.requestSeq;
    const missing = series.filter(
      (s, i) => !this.candleCache.has(s.instrumentId) && series.findIndex((o) => o.instrumentId === s.instrumentId) === i,
    );
    this.failed.set(false);
    if (missing.length === 0) {
      this.loading.set(false);
      return;
    }
    this.loading.set(true);
    forkJoin(
      missing.map((s) =>
        this.http.get<CandlePoint[]>(this.candlesUrl(s)).pipe(catchError(() => of<CandlePoint[] | null>(null))),
      ),
    ).subscribe((results) => {
      results.forEach((candles, i) => {
        if (candles) {
          this.candleCache.set(missing[i].instrumentId, candles);
        } else if (seq === this.requestSeq) {
          this.failed.set(true);
        }
      });
      if (seq !== this.requestSeq) {
        return;
      }
      this.loading.set(false);
      this.candleVersion.update((v) => v + 1);
    });
  }

  private candlesUrl(s: ChartSeries): string {
    return `/markets/${encodeURIComponent(s.marketId)}/instruments/${encodeURIComponent(s.instrumentId)}/candles`;
  }

  // Close price times units held per day, ending at the live price.
  private pointsFor(s: ChartSeries, range: RangeKey): Map<string, number> {
    const quantity = s.quantity ?? 1;
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - RANGE_DAYS[range]);
    const cutoffKey = cutoff.toISOString().slice(0, 10);
    const points = new Map<string, number>();
    for (const candle of this.candleCache.get(s.instrumentId) ?? []) {
      const day = candle.date.slice(0, 10);
      if (day >= cutoffKey && candle.adjclose != null) {
        points.set(day, candle.adjclose * quantity);
      }
    }
    if (points.size > 0 && s.latestPrice != null) {
      points.set(new Date().toISOString().slice(0, 10), s.latestPrice * quantity);
    }
    return points;
  }

  // Maps chart label index to trade notes; trades snap to the first plotted day on or after the trade.
  private tradeNotes(s: ChartSeries, labels: string[]): TradeNotes {
    const notes: TradeNotes = new Map();
    if (labels.length === 0) {
      return notes;
    }
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency: s.currency });
    for (const trade of s.trades ?? []) {
      const day = trade.tradeDate.slice(0, 10);
      if (day < labels[0] || day > labels[labels.length - 1]) {
        continue;
      }
      const idx = labels.findIndex((l) => l >= day);
      const unit = trade.quantity ? money.format(trade.amount / trade.quantity) : money.format(0);
      const note = `${trade.side === 'BUY' ? 'Bought' : 'Sold'} ${trade.quantity} @ ${unit}`;
      notes.set(idx, [...(notes.get(idx) ?? []), { side: trade.side, note }]);
    }
    return notes;
  }

  private draw(canvas: HTMLCanvasElement, plot: ReturnType<typeof this.plot>): void {
    const { items, values, labels, notes, percent } = plot;
    const dark = document.documentElement.getAttribute('data-bs-theme') === 'dark';
    const text = dark ? '#adb5bd' : '#566259';
    const grid = dark ? 'rgba(255, 255, 255, 0.07)' : 'rgba(30, 55, 32, 0.07)';
    const money = new Intl.NumberFormat(undefined, { style: 'currency', currency: items[0]?.s.currency ?? 'USD' });
    const format = percent
      ? (v: number) => `${v >= 0 ? '+' : ''}${v.toFixed(2)}%`
      : (v: number) => money.format(v);
    const yTitle = percent ? 'Change since start of range' : this.valueTitle();

    const datasets = items.map(({ s, color }, i) => ({
      label: s.label,
      data: labels.map((day) => values[i].get(day) ?? null),
      borderColor: color,
      backgroundColor: (ctx: { chart: Chart }) => {
        const { ctx: c, chartArea } = ctx.chart;
        if (!chartArea) {
          return 'transparent';
        }
        const gradient = c.createLinearGradient(0, chartArea.top, 0, chartArea.bottom);
        gradient.addColorStop(0, `${color}33`);
        gradient.addColorStop(1, `${color}00`);
        return gradient;
      },
      borderWidth: 2.5,
      fill: true,
      tension: 0.3,
      spanGaps: true,
      pointRadius: labels.map((_, idx) => (notes[i].has(idx) ? 7 : 0)),
      pointStyle: labels.map((_, idx) => {
        const here = notes[i].get(idx);
        return here && !here.some((n) => n.side === 'BUY') ? ('triangle' as const) : ('rectRot' as const);
      }),
      pointBackgroundColor: dark ? '#212529' : '#fff',
      pointBorderColor: color,
      pointBorderWidth: 3,
      pointHoverRadius: 6,
      pointHoverBackgroundColor: color,
      pointHoverBorderColor: dark ? '#212529' : '#fff',
      pointHoverBorderWidth: 2,
    }));

    const options = this.options(text, grid, format, yTitle, notes, labels);
    if (!this.chart) {
      this.chart = new Chart(canvas, { type: 'line', data: { labels, datasets }, options });
      return;
    }
    this.chart.data = { labels, datasets };
    this.chart.options = options;
    this.chart.update();
  }

  private options(
    text: string,
    grid: string,
    format: (v: number) => string,
    yTitle: string,
    notes: TradeNotes[],
    labels: string[],
  ) {
    return {
      responsive: true,
      maintainAspectRatio: false,
      interaction: { mode: 'index' as const, intersect: false },
      plugins: {
        legend: {
          position: 'top' as const,
          align: 'end' as const,
          labels: { color: text, usePointStyle: true, boxWidth: 12, font: { weight: 600 as const } },
        },
        tooltip: {
          padding: 12,
          cornerRadius: 10,
          backgroundColor: 'rgba(23, 36, 26, 0.94)',
          titleColor: '#d4f1cd',
          bodyColor: '#fff',
          callbacks: {
            title: (items: { dataIndex: number }[]) =>
              items.length ? this.formatChartDate(labels[items[0].dataIndex]) : '',
            afterLabel: (item: { datasetIndex: number; dataIndex: number }) =>
              notes[item.datasetIndex]?.get(item.dataIndex)?.map((n) => n.note) ?? [],
            label: (item: { dataset: { label?: string }; parsed: { y: number | null } }) =>
              ` ${item.dataset.label}: ${format(item.parsed.y ?? 0)}`,
          },
        },
      },
      scales: {
        x: {
          grid: { display: false },
          border: { display: false },
          ticks: {
            color: text,
            maxTicksLimit: 8,
            maxRotation: 0,
            autoSkip: true,
            callback: (_value: string | number, index: number) => this.formatChartDate(labels[index]),
          },
          title: { display: true, text: 'Day', color: text },
        },
        y: {
          grid: { color: grid },
          border: { display: false },
          ticks: { color: text, callback: (value: string | number) => format(Number(value)) },
          title: { display: true, text: yTitle, color: text },
        },
      },
    };
  }

  private formatChartDate(day: string): string {
    const [year, month, date] = day.split('-').map(Number);
    const monthName = new Intl.DateTimeFormat('en-US', { month: 'short', timeZone: 'UTC' })
      .format(new Date(Date.UTC(year, month - 1, date)))
      .replace(/\.$/, '');
    const includeYear = year !== new Date().getFullYear();
    return `${monthName}. ${date}${includeYear ? `, ${year}` : ''}`;
  }
}
