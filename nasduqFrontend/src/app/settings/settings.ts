import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { NgIcon, provideIcons } from '@ng-icons/core';
import { bootstrapVolumeDown, bootstrapVolumeMute, bootstrapVolumeUp } from '@ng-icons/bootstrap-icons';
import { AuthService, UserSettings } from '../auth/auth.service';
import { NON_ADMIN_ROLES } from '../auth/access';
import { ThemePreferenceService } from '../theme-preference.service';
import { VolumePreferenceService } from '../volume-preference.service';
import { JumpscareService } from '../jumpscare.service';

interface MarketOption {
  marketId: string;
  marketSymbol: string;
}

@Component({
  imports: [FormsModule, NgIcon],
  providers: [provideIcons({ bootstrapVolumeDown, bootstrapVolumeMute, bootstrapVolumeUp })],
  selector: 'app-settings',
  styleUrl: '../profile/profile.css',
  templateUrl: './settings.html',
})
export class Settings implements OnInit {
  private readonly auth = inject(AuthService);
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  readonly themePreference = inject(ThemePreferenceService);
  readonly volumePreference = inject(VolumePreferenceService);
  readonly jumpscares = inject(JumpscareService);

  readonly currencies = ['USD', 'GBP', 'INR'];
  markets: MarketOption[] = [];
  saved: UserSettings = { defaultCurrency: 'USD', defaultMarketId: null };
  draft = { defaultCurrency: 'USD', defaultMarketId: '' };
  loading = true;
  saving = false;
  confirming = false;
  errorMessage = '';
  successMessage = '';
  jumpscareMinDelayMinutes = 3;
  jumpscareMinDelaySeconds = 0;
  jumpscareMaxDelayMinutes = 10;
  jumpscareMaxDelaySeconds = 0;
  jumpscareDelayError = '';

  get dirty(): boolean {
    return (
      this.draft.defaultCurrency !== this.saved.defaultCurrency ||
      this.draft.defaultMarketId !== (this.saved.defaultMarketId ?? '')
    );
  }

  get showTradingDefaults(): boolean {
    return NON_ADMIN_ROLES.some((role) => role === this.auth.selectedRole());
  }

  get showDefaultMarket(): boolean {
    return this.auth.selectedRole() === 'INVESTOR';
  }

  get marketName(): string {
    return this.markets.find((m) => m.marketId === this.draft.defaultMarketId)?.marketSymbol ?? 'None';
  }

  ngOnInit(): void {
    if (this.showDefaultMarket) {
      this.http.get<MarketOption[]>('/markets').subscribe({
        next: (markets) => {
          this.markets = markets;
          this.cdr.markForCheck();
        },
        error: () => {
          // Market choice is simply unavailable; currency can still be edited.
        },
      });
    }
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.saved = settings;
        this.draft = { defaultCurrency: settings.defaultCurrency, defaultMarketId: settings.defaultMarketId ?? '' };
        this.setJumpscareDelayDrafts(
          settings.jumpscareMinDelaySeconds ?? 180,
          settings.jumpscareMaxDelaySeconds ?? 600,
        );
        this.loading = false;
        this.cdr.markForCheck();
      },
      error: () => {
        this.errorMessage = 'Could not load your settings. Please try again later.';
        this.loading = false;
        this.cdr.markForCheck();
      },
    });
  }

  requestSave(): void {
    this.errorMessage = '';
    this.successMessage = '';
    this.confirming = true;
  }

  cancelConfirm(): void {
    this.confirming = false;
  }

  discard(): void {
    this.draft = { defaultCurrency: this.saved.defaultCurrency, defaultMarketId: this.saved.defaultMarketId ?? '' };
    this.confirming = false;
    this.errorMessage = '';
  }

  confirmSave(): void {
    this.saving = true;
    this.auth
      .updateSettings({
        defaultCurrency: this.draft.defaultCurrency,
        defaultMarketId: this.draft.defaultMarketId || null,
      })
      .subscribe({
        next: (settings) => {
          this.saved = settings;
          this.saving = false;
          this.confirming = false;
          this.successMessage = 'Your settings have been saved.';
          this.cdr.markForCheck();
        },
        error: (error: HttpErrorResponse) => {
          const message = (error.error as { message?: unknown } | null)?.message;
          this.errorMessage = Array.isArray(message)
            ? message.join(' ')
            : typeof message === 'string'
              ? message
              : 'Your settings could not be saved.';
          this.saving = false;
          this.confirming = false;
          this.cdr.markForCheck();
        },
      });
  }

  updateJumpscareDelayBounds(): void {
    const minSeconds = this.jumpscareMinDelayMinutes * 60 + this.jumpscareMinDelaySeconds;
    const maxSeconds = this.jumpscareMaxDelayMinutes * 60 + this.jumpscareMaxDelaySeconds;
    if (
      !Number.isInteger(this.jumpscareMinDelayMinutes) ||
      !Number.isInteger(this.jumpscareMinDelaySeconds) ||
      !Number.isInteger(this.jumpscareMaxDelayMinutes) ||
      !Number.isInteger(this.jumpscareMaxDelaySeconds) ||
      this.jumpscareMinDelayMinutes < 0 ||
      this.jumpscareMinDelayMinutes > 1439 ||
      this.jumpscareMinDelaySeconds < 0 ||
      this.jumpscareMinDelaySeconds > 59 ||
      this.jumpscareMaxDelayMinutes < 0 ||
      this.jumpscareMaxDelayMinutes > 1440 ||
      this.jumpscareMaxDelaySeconds < 0 ||
      this.jumpscareMaxDelaySeconds > 59 ||
      !Number.isInteger(minSeconds) ||
      !Number.isInteger(maxSeconds) ||
      minSeconds < 1 ||
      maxSeconds < 2 ||
      maxSeconds > 86400 ||
      minSeconds >= maxSeconds
    ) {
      this.jumpscareDelayError = 'The minimum must be at least one second and the maximum must be greater.';
      return;
    }

    this.jumpscareDelayError = '';
    this.jumpscares.setDelayBounds(minSeconds, maxSeconds)?.subscribe({
      error: () => {
        this.setJumpscareDelayDrafts(this.jumpscares.minDelaySeconds(), this.jumpscares.maxDelaySeconds());
        this.jumpscareDelayError = 'Could not save the jumpscare delay settings.';
        this.cdr.markForCheck();
      },
    });
  }

  private setJumpscareDelayDrafts(minSeconds: number, maxSeconds: number): void {
    this.jumpscareMinDelayMinutes = Math.floor(minSeconds / 60);
    this.jumpscareMinDelaySeconds = minSeconds % 60;
    this.jumpscareMaxDelayMinutes = Math.floor(maxSeconds / 60);
    this.jumpscareMaxDelaySeconds = maxSeconds % 60;
  }
}
