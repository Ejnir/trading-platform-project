import { Injectable, effect, inject, signal } from '@angular/core';
import { catchError, throwError } from 'rxjs';
import { AuthService } from './auth/auth.service';
import { VolumePreferenceService } from './volume-preference.service';

const DEFAULT_MIN_DELAY_SECONDS = 3 * 60;
const DEFAULT_MAX_DELAY_SECONDS = 10 * 60;
const MIN_DELAY_SECONDS = 1;
const MAX_DELAY_SECONDS = 24 * 60 * 60;
const SHOW_FOR_MS = 1000;
const CRY_VOLUME_MULT = 0.5;
const GIF_URL = 'digiduq_jumpscare_noloop.gif';

@Injectable({ providedIn: 'root' })
export class JumpscareService {
  private readonly auth = inject(AuthService);
  private readonly volumePreference = inject(VolumePreferenceService);
  readonly enabled = signal(false);
  readonly minDelaySeconds = signal(DEFAULT_MIN_DELAY_SECONDS);
  readonly maxDelaySeconds = signal(DEFAULT_MAX_DELAY_SECONDS);
  readonly visible = signal(false);
  readonly gifSrc = signal(GIF_URL);
  private gifBlob: Blob | null = null;
  private timer: ReturnType<typeof setTimeout> | null = null;

  constructor() {
    fetch(GIF_URL).then((r) => r.blob()).then((b) => (this.gifBlob = b)).catch(() => undefined);

    effect(() => {
      if (this.auth.currentUser() === null) {
        this.enabled.set(false);
        return;
      }
      this.auth.getSettings().subscribe({
        next: (settings) => {
          this.minDelaySeconds.set(settings.jumpscareMinDelaySeconds ?? DEFAULT_MIN_DELAY_SECONDS);
          this.maxDelaySeconds.set(settings.jumpscareMaxDelaySeconds ?? DEFAULT_MAX_DELAY_SECONDS);
          this.enabled.set(settings.jumpscares === true);
        },
        error: () => this.enabled.set(false),
      });
    });

    effect((onCleanup) => {
      if (!this.enabled() || this.auth.currentUser() === null) {
        return;
      }
      this.schedule();
      onCleanup(() => this.cancel());
    });
  }

  setEnabled(enabled: boolean): void {
    const previous = this.enabled();
    this.enabled.set(enabled);
    this.auth.patchSettings({ jumpscares: enabled }).subscribe({ error: () => this.enabled.set(previous) });
  }

  setDelayBounds(minSeconds: number, maxSeconds: number) {
    if (
      !Number.isInteger(minSeconds) ||
      !Number.isInteger(maxSeconds) ||
      minSeconds < MIN_DELAY_SECONDS ||
      maxSeconds > MAX_DELAY_SECONDS ||
      minSeconds >= maxSeconds
    ) {
      return null;
    }

    const previousMin = this.minDelaySeconds();
    const previousMax = this.maxDelaySeconds();
    this.minDelaySeconds.set(minSeconds);
    this.maxDelaySeconds.set(maxSeconds);
    return this.auth
      .patchSettings({ jumpscareMinDelaySeconds: minSeconds, jumpscareMaxDelaySeconds: maxSeconds })
      .pipe(
        catchError((error: unknown) => {
          this.minDelaySeconds.set(previousMin);
          this.maxDelaySeconds.set(previousMax);
          return throwError(() => error);
        }),
      );
  }

  private schedule(): void {
    const minDelayMs = this.minDelaySeconds() * 1000;
    const maxDelayMs = this.maxDelaySeconds() * 1000;
    const delay = minDelayMs + Math.random() * (maxDelayMs - minDelayMs);
    this.timer = setTimeout(() => {
      // A fresh object URL per showing forces the gif to restart without a re-download.
      if (this.gifBlob) {
        this.gifSrc.set(URL.createObjectURL(this.gifBlob));
      }
      this.visible.set(true);
      this.playCry();
      this.timer = setTimeout(() => {
        this.visible.set(false);
        this.revokeGifSrc();
        this.schedule();
      }, SHOW_FOR_MS);
    }, delay);
  }

  private playCry(): void {
    const audio = new Audio('/cry_porygon2.mp3');
    audio.volume = this.volumePreference.effectiveVolume() * CRY_VOLUME_MULT / 100;
    void audio.play().catch(() => undefined);
  }

  private cancel(): void {
    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
    this.visible.set(false);
    this.revokeGifSrc();
  }

  private revokeGifSrc(): void {
    const src = this.gifSrc();
    if (src.startsWith('blob:')) {
      URL.revokeObjectURL(src);
      this.gifSrc.set(GIF_URL);
    }
  }
}
