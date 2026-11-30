import { CurrencyPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject, input, output } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { bootstrapSearch } from '@ng-icons/bootstrap-icons';
import { NgIcon, provideIcons } from '@ng-icons/core';
import { timeout } from 'rxjs';

export interface TradableInstrument {
  instrumentId: string;
  symbol: string;
  exchangeName: string;
  companyName: string | null;
  assetClass: string;
  currency: string;
  latestPrice: number | null;
}

interface MarketOption {
  marketId: string;
  marketSymbol: string;
}

@Component({
  selector: 'app-instrument-picker',
  imports: [CurrencyPipe, FormsModule, NgIcon],
  providers: [
    provideIcons({
      bootstrapSearch
    }),
  ],
  templateUrl: './instrument-picker.html',
  styleUrl: './instrument-picker.css',
})
export class InstrumentPicker implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly requestTimeoutMs = 8000;

  readonly instrumentSelected = output<{ instrumentId: string; marketId: string } | null>();
  readonly defaultMarketId = input('');
  readonly initialInstrumentId = input('');
  private pendingInstrumentId = '';
  markets: MarketOption[] = [];
  instruments: TradableInstrument[] = [];
  selectedInstrument: TradableInstrument | null = null;
  selectedMarketId = '';
  searchTerm = '';
  resultsOpen = false;
  marketsLoading = true;
  instrumentsLoading = false;
  marketsUnavailable = false;
  instrumentsUnavailable = false;
  private instrumentRequestId = 0;

  get filteredInstruments(): TradableInstrument[] {
    const query = this.searchTerm.trim().toLocaleLowerCase();
    if (!query) {
      return this.instruments;
    }

    return this.instruments.filter((instrument) =>
      `${instrument.symbol} ${instrument.companyName ?? ''} ${instrument.exchangeName} ${instrument.assetClass}`
        .toLocaleLowerCase()
        .includes(query),
    );
  }

  ngOnInit(): void {
    this.pendingInstrumentId = this.initialInstrumentId();
    this.http.get<MarketOption[]>('/markets').pipe(timeout({ first: this.requestTimeoutMs })).subscribe({
      next: (markets) => {
        this.markets = markets;
        this.marketsLoading = false;
        const preferred = this.defaultMarketId();
        if (preferred && markets.some((m) => m.marketId === preferred)) {
          this.selectMarket(preferred);
        }
        this.cdr.markForCheck();
      },
      error: () => {
        this.marketsLoading = false;
        this.marketsUnavailable = true;
        this.cdr.markForCheck();
      },
    });
  }

  selectMarket(marketId: string): void {
    const pendingInstrumentId = this.pendingInstrumentId;
    this.pendingInstrumentId = '';
    this.selectedMarketId = marketId;
    this.searchTerm = '';
    this.selectedInstrument = null;
    this.instrumentSelected.emit(null);
    this.resultsOpen = false;
    this.instruments = [];
    this.instrumentsUnavailable = false;
    this.instrumentsLoading = false;

    const requestId = ++this.instrumentRequestId;
    if (!marketId) {
      return;
    }

    this.instrumentsLoading = true;
    this.http
      .get<TradableInstrument[]>(`/markets/${encodeURIComponent(marketId)}/instruments`)
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (instruments) => {
          if (requestId !== this.instrumentRequestId) {
            return;
          }
          this.instruments = instruments;
          this.instrumentsLoading = false;
          const pending = instruments.find((i) => i.instrumentId === pendingInstrumentId);
          if (pending) {
            this.selectInstrument(pending);
          }
          this.cdr.markForCheck();
        },
        error: () => {
          if (requestId !== this.instrumentRequestId) {
            return;
          }
          this.instrumentsLoading = false;
          this.instrumentsUnavailable = true;
          this.cdr.markForCheck();
        },
      });
  }

  selectInstrument(instrument: TradableInstrument): void {
    this.selectedInstrument = instrument;
    this.searchTerm = '';
    this.resultsOpen = false;
    this.instrumentSelected.emit({ instrumentId: instrument.instrumentId, marketId: this.selectedMarketId });
  }

  changeInstrument(): void {
    this.selectedInstrument = null;
    this.searchTerm = '';
    this.resultsOpen = false;
    this.instrumentSelected.emit(null);
  }

  onResultsFocusOut(event: FocusEvent, searchControl: HTMLElement): void {
    const nextTarget = event.relatedTarget;
    if (!(nextTarget instanceof Node) || !searchControl.contains(nextTarget)) {
      this.resultsOpen = false;
    }
  }
}