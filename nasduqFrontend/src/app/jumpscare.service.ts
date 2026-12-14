import { Injectable, effect, inject, signal } from '@angular/core';
import { AuthService } from './auth/auth.service';
import { VolumePreferenceService } from './volume-preference.service';

const MIN_DELAY_MS = 3 * 60 * 1000;
const MAX_DELAY_MS = 10 * 60 * 1000;
const SHOW_FOR_MS = 1000;
const CRY_VOLUME_MULT = 0.5;
const GIF_URL = 'digiduq_jumpscare_noloop.gif';

@Injectable({ providedIn: 'root' })
export class JumpscareService {
  private readonly auth = inject(AuthService);
  private readonly volumePreference = inject(VolumePreferenceService);
  readonly enabled = signal(false);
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
        next: (settings) => this.enabled.set(settings.jumpscares === true),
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

  private schedule(): void {
    const delay = MIN_DELAY_MS + Math.random() * (MAX_DELAY_MS - MIN_DELAY_MS);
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
