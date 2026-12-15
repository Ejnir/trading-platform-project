import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, effect, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { TimeoutError, timeout } from 'rxjs';
import { AuthService, UserAccount } from '../auth/auth.service';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { InstrumentPicker } from '../instrument-picker/instrument-picker';

type OrderSide = 'BUY' | 'SELL';

interface OrderResponse {
  orderId: string;
  accountId: string;
  instrumentId: string;
  side: OrderSide;
  quantity: number;
  status: string;
  tradeDate: string;
}

interface InstrumentPriceResponse {
  price: number;
  currency: string;
  asOf: string | null;
}

interface AccountSnapshotResponse {
  role: string;
  balances: Record<string, number> | null;
  buyingPowers: Record<string, number> | null;
}

// BUY: `amount` is what would be taken from `currency` and `rate` is instrument-currency units per unit of it.
// SELL: `amount` is the estimated credit in `currency` and `rate` is its units per unit of the instrument currency.
export interface ConversionOption {
  currency: string;
  rate: number;
  balance: number;
  amount: number;
}

interface HoldingSnapshot {
  instrumentId: string;
  quantity: number;
}

@Component({
  imports: [CurrencyPipe, DatePipe, DecimalPipe, FormsModule, InstrumentPicker, RouterLink],
  selector: 'app-orders',
  styleUrl: './orders.css',
  templateUrl: './orders.html',
})
export class Orders implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);
  private readonly route = inject(ActivatedRoute);
  readonly requestedMarketId = this.route.snapshot.queryParamMap.get('marketId') ?? '';
  readonly requestedInstrumentId = this.route.snapshot.queryParamMap.get('instrumentId') ?? '';
  private readonly requestTimeoutMs = 30000;
  private readonly uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  get selectedAccount(): UserAccount | undefined {
    return this.auth.accounts().find((account) => account.accountId === this.auth.selectedAccountId());
  }

  get accountId(): string {
    return this.selectedAccount?.accountId ?? '';
  }

  instrumentId = '';
  instrumentMarketId = '';
  side: OrderSide = this.route.snapshot.queryParamMap.get('side') === 'SELL' ? 'SELL' : 'BUY';
  quantity = 1;
  placingOrder = false;
  errorMessage = '';
  placedOrder: OrderResponse | null = null;
  instrumentPrice: InstrumentPriceResponse | null = null;
  loadingInstrumentPrice = false;
  instrumentPriceError = '';
  disclaimerOpen = false;
  defaultMarketId = '';
  settingsLoaded = false;
  defaultCurrency = 'USD';
  readonly currencies = ['USD', 'GBP', 'INR'];
  buyingPowers: Record<string, number> | null = null;
  rates: Record<string, number> | null = null;
  ratesLoading = false;
  ratesError = false;
  settlementChoice = '';
  confirmingConversion = false;
  private ratesRequestId = 0;
  holdings: HoldingSnapshot[] | null = null;
  accountBalanceLoading = false;
  holdingsLoading = false;
  accountBalanceLoadError = false;
  holdingsLoadError = false;
  private priceRequestId = 0;
  private accountRequestId = 0;

  constructor() {
    effect(() => this.loadAccountSnapshot(this.accountId));
  }

  get selectedInstrumentQuantity(): number | null {
    if (!this.instrumentId || this.holdings === null) {
      return null;
    }
    return this.holdings.find((holding) => holding.instrumentId === this.instrumentId)?.quantity ?? 0;
  }

  // Non-zero buying powers only; a zero default-currency entry when there are none
  get visibleBuyingPowers(): { code: string; amount: number }[] {
    const powers = this.buyingPowers ?? {};
    const shown = this.currencies.filter((code) => (powers[code] ?? 0) > 0).map((code) => ({ code, amount: powers[code] }));
    return shown.length ? shown : [{ code: this.defaultCurrency, amount: 0 }];
  }

  get instrumentCurrency(): string | null {
    return this.instrumentPrice?.currency ?? null;
  }

  get orderTotal(): number | null {
    return this.instrumentPrice ? this.instrumentPrice.price * this.quantity : null;
  }

  // How much of a BUY the instrument-currency balance can't cover
  get buyShortfall(): number {
    const currency = this.instrumentCurrency;
    const total = this.orderTotal;
    if (this.side !== 'BUY' || !currency || total === null || !this.buyingPowers) {
      return 0;
    }
    return Math.max(0, total - (this.buyingPowers[currency] ?? 0));
  }

  get conversionOptions(): ConversionOption[] {
    const currency = this.instrumentCurrency;
    const total = this.orderTotal;
    const rates = this.rates;
    if (!currency || total === null || !this.buyingPowers || !rates) {
      return [];
    }
    const others = this.currencies.filter((other) => other !== currency && rates[other] > 0);
    if (this.side === 'BUY') {
      const shortfall = this.buyShortfall;
      if (shortfall <= 0) {
        return [];
      }
      return others
        .map((other) => ({
          currency: other,
          rate: rates[other],
          balance: this.buyingPowers?.[other] ?? 0,
          amount: Math.ceil((shortfall / rates[other]) * 100) / 100,
        }))
        .filter((option) => option.balance >= option.amount);
    }
    return others.map((other) => ({
      currency: other,
      rate: 1 / rates[other],
      balance: this.buyingPowers?.[other] ?? 0,
      amount: total / rates[other],
    }));
  }

  get selectedConversion(): ConversionOption | null {
    const options = this.conversionOptions;
    const chosen = options.find((option) => option.currency === this.settlementChoice);
    return chosen ?? (this.side === 'BUY' ? options[0] ?? null : null);
  }

  get orderValidationMessage(): string | null {
    if (!this.instrumentId || !Number.isInteger(this.quantity) || this.quantity < 1) {
      return null;
    }
    if (this.side === 'SELL' && this.selectedInstrumentQuantity !== null && this.quantity > this.selectedInstrumentQuantity) {
      return `You have ${this.selectedInstrumentQuantity} units available to sell, but entered ${this.quantity}.`;
    }
    const currency = this.instrumentCurrency;
    if (this.side === 'BUY' && this.buyingPowers && this.instrumentPrice && currency) {
      const shortfall = this.buyShortfall;
      if (shortfall > 0 && this.rates && this.conversionOptions.length === 0) {
        const held = this.buyingPowers[currency] ?? 0;
        return `This order is estimated at ${this.orderTotal?.toFixed(2)} ${currency}, but your ${currency} buying power is ${held.toFixed(2)} and no other balance can cover the ${shortfall.toFixed(2)} ${currency} difference.`;
      }
    }
    return null;
  }

  get orderReadinessMessage(): string | null {
    if (!this.instrumentId || !this.selectedAccount) {
      return null;
    }
    if (this.selectedAccount.role !== 'INVESTOR') {
      return 'Select an investor account to place an order.';
    }
    if (this.side === 'BUY') {
      if (this.accountBalanceLoading) {
        return 'Loading account balance…';
      }
      if (this.accountBalanceLoadError || this.buyingPowers === null) {
        return 'Account balance is unavailable, so buying power cannot be checked.';
      }
      if (!this.instrumentPrice) {
        return 'A live price is required to check whether this order is affordable.';
      }
      if (this.buyShortfall > 0) {
        if (this.ratesLoading) {
          return 'Loading exchange rates…';
        }
        if (this.ratesError || !this.rates) {
          return 'Exchange rates are unavailable, so a currency conversion cannot be quoted.';
        }
      }
    } else {
      if (this.holdingsLoading) {
        return 'Loading your holdings…';
      }
      if (this.holdingsLoadError || this.holdings === null) {
        return 'Holdings are unavailable, so sellable units cannot be checked.';
      }
    }
    return null;
  }

  ngOnInit(): void {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.defaultMarketId = settings.defaultMarketId ?? '';
        this.defaultCurrency = settings.defaultCurrency || 'USD';
        this.settingsLoaded = true;
        this.cdr.markForCheck();
      },
      error: () => {
        this.settingsLoaded = true;
        this.cdr.markForCheck();
      },
    });
  }

  placeOrder(): void {
    this.errorMessage = '';
    this.placedOrder = null;

    if (!this.selectedAccount || !this.uuidPattern.test(this.accountId.trim())) {
      this.errorMessage = 'Select a valid investor account from the account menu.';
      return;
    }
    if (!this.uuidPattern.test(this.instrumentId.trim())) {
      this.errorMessage = 'Enter a valid instrument ID.';
      return;
    }
    if (!Number.isInteger(this.quantity) || this.quantity < 1) {
      this.errorMessage = 'Quantity must be a whole number greater than zero.';
      return;
    }
    if (this.orderReadinessMessage || this.orderValidationMessage) {
      return;
    }
    if (this.selectedConversion) {
      this.confirmingConversion = true;
      return;
    }
    this.submitOrder();
  }

  confirmConversion(): void {
    this.confirmingConversion = false;
    this.submitOrder();
  }

  cancelConversion(): void {
    this.confirmingConversion = false;
  }

  private submitOrder(): void {
    const settlementCurrency = this.selectedConversion?.currency ?? null;
    this.placingOrder = true;
    this.http
      .post<OrderResponse>(`/accounts/${this.accountId.trim()}/orders`, {
        instrumentId: this.instrumentId.trim(),
        side: this.side,
        quantity: this.quantity,
        settlementCurrency,
      })
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (order) => {
          this.placedOrder = order;
          this.placingOrder = false;
          this.setDefaultMarketIfUnset();
          this.loadAccountSnapshot(this.accountId);
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse | TimeoutError) => {
          this.errorMessage =
            error instanceof TimeoutError
              ? 'The trading service took too long to respond. Check your orders before trying again.'
              : this.getErrorMessage(error);
          this.placingOrder = false;
          this.cdr.markForCheck();
        },
      });
  }

  onInstrumentSelected(selection: { instrumentId: string; marketId: string } | null): void {
    const instrumentId = selection?.instrumentId ?? '';
    this.instrumentId = instrumentId;
    this.instrumentMarketId = selection?.marketId ?? '';
    this.instrumentPrice = null;
    this.instrumentPriceError = '';
    this.loadingInstrumentPrice = false;
    this.rates = null;
    this.ratesError = false;
    this.ratesLoading = false;
    this.settlementChoice = '';
    this.confirmingConversion = false;
    const requestId = ++this.priceRequestId;

    if (!instrumentId) {
      return;
    }

    this.loadingInstrumentPrice = true;
    this.http
      .get<InstrumentPriceResponse>(`/markets/${encodeURIComponent(this.instrumentMarketId)}/instruments/${encodeURIComponent(instrumentId)}/price`)
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (price) => {
          if (requestId !== this.priceRequestId) {
            return;
          }
          this.instrumentPrice = price;
          this.loadingInstrumentPrice = false;
          this.loadRates(price.currency);
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse | TimeoutError) => {
          if (requestId !== this.priceRequestId) {
            return;
          }
          this.instrumentPriceError = error instanceof TimeoutError
            ? 'The price service took too long to respond.'
            : error.status === 503
              ? 'The live price is temporarily unavailable. The backend will check again when you submit.'
              : error.status === 200
                ? 'The price service returned an unreadable response. Check that the backend and API proxy are up to date.'
              : `Could not load the live price${error.status ? ` (HTTP ${error.status})` : ''}.`;
          this.loadingInstrumentPrice = false;
          this.cdr.markForCheck();
        },
      });
  }

  private loadRates(currency: string): void {
    const requestId = ++this.ratesRequestId;
    this.rates = null;
    this.ratesError = false;
    this.ratesLoading = true;
    this.http
      .get<Record<string, number>>(`/fx/rates`, { params: { to: currency } })
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (rates) => {
          if (requestId !== this.ratesRequestId) {
            return;
          }
          this.rates = rates;
          this.ratesLoading = false;
          this.cdr.markForCheck();
        },
        error: () => {
          if (requestId !== this.ratesRequestId) {
            return;
          }
          this.ratesError = true;
          this.ratesLoading = false;
          this.cdr.markForCheck();
        },
      });
  }

  private setDefaultMarketIfUnset(): void {
    if (!this.settingsLoaded || this.defaultMarketId || !this.instrumentMarketId) {
      return;
    }
    const marketId = this.instrumentMarketId;
    this.auth.updateSettings({ defaultCurrency: this.defaultCurrency, defaultMarketId: marketId }).subscribe({
      next: () => {
        this.defaultMarketId = marketId;
        this.cdr.markForCheck();
      },
    });
  }

  private loadAccountSnapshot(accountId: string): void {
    const requestId = ++this.accountRequestId;
    this.buyingPowers = null;
    this.holdings = null;
    this.accountBalanceLoadError = false;
    this.holdingsLoadError = false;
    this.accountBalanceLoading = false;
    this.holdingsLoading = false;

    if (!accountId || this.selectedAccount?.role !== 'INVESTOR') {
      this.cdr.markForCheck();
      return;
    }

    this.accountBalanceLoading = true;
    this.holdingsLoading = true;
    this.http.get<AccountSnapshotResponse>(`/accounts/${encodeURIComponent(accountId)}`)
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (account) => {
          if (requestId !== this.accountRequestId) {
            return;
          }
          this.buyingPowers = account.buyingPowers;
          this.accountBalanceLoading = false;
          this.cdr.markForCheck();
        },
        error: () => {
          if (requestId !== this.accountRequestId) {
            return;
          }
          this.accountBalanceLoadError = true;
          this.accountBalanceLoading = false;
          this.cdr.markForCheck();
        },
      });

    this.http.get<HoldingSnapshot[]>(`/accounts/${encodeURIComponent(accountId)}/holdings`)
      .pipe(timeout({ first: this.requestTimeoutMs }))
      .subscribe({
        next: (holdings) => {
          if (requestId !== this.accountRequestId) {
            return;
          }
          this.holdings = holdings;
          this.holdingsLoading = false;
          this.cdr.markForCheck();
        },
        error: () => {
          if (requestId !== this.accountRequestId) {
            return;
          }
          this.holdingsLoadError = true;
          this.holdingsLoading = false;
          this.cdr.markForCheck();
        },
      });
  }

  private getErrorMessage(error: HttpErrorResponse): string {
    if (error.status === 0) {
      return 'Could not reach the trading service. Check that the backend is running on port 8081.';
    }

    const body = error.error as { message?: unknown; error?: unknown } | string | null;
    if (typeof body === 'string' && body.trim()) {
      return body;
    }
    if (body && typeof body === 'object') {
      if (typeof body.message === 'string' && body.message.trim()) {
        return body.message;
      }
      if (typeof body.error === 'string' && body.error.trim()) {
        return body.error;
      }
    }

    return `Order could not be placed (HTTP ${error.status}). Check the account, instrument, and available funds.`;
  }
}
