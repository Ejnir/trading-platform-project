import { DOCUMENT } from '@angular/common';
import { Injectable, computed, inject, signal } from '@angular/core';

const VOLUME_KEY = 'nasduq.volume';
const MUTED_KEY = 'nasduq.muted';
const DEFAULT_VOLUME = 80;

@Injectable({ providedIn: 'root' })
export class VolumePreferenceService {
  private readonly document = inject(DOCUMENT);
  /** Slider level as a percentage, 0-100; kept while muted so unmuting restores it. */
  readonly volume = signal<number>(this.readVolume());
  readonly muted = signal<boolean>(this.readStorage(MUTED_KEY) === 'true');
  /** Level actually applied to audio, 0-100. */
  readonly effectiveVolume = computed(() => (this.muted() ? 0 : this.volume()));

  setVolume(volume: number): void {
    const clamped = Math.min(100, Math.max(0, Math.round(Number(volume)) || 0));
    this.volume.set(clamped);
    this.writeStorage(VOLUME_KEY, String(clamped));
    if (this.muted()) {
      this.setMuted(false);
    }
  }

  setMuted(muted: boolean): void {
    this.muted.set(muted);
    this.writeStorage(MUTED_KEY, String(muted));
  }

  toggleMuted(): void {
    this.setMuted(!this.muted());
  }

  private readVolume(): number {
    const stored = this.readStorage(VOLUME_KEY);
    const parsed = stored == null ? NaN : Number(stored);
    return Number.isFinite(parsed) ? Math.min(100, Math.max(0, parsed)) : DEFAULT_VOLUME;
  }

  private readStorage(key: string): string | null {
    try {
      return this.document.defaultView?.localStorage.getItem(key) ?? null;
    } catch {
      return null;
    }
  }

  private writeStorage(key: string, value: string): void {
    try {
      this.document.defaultView?.localStorage.setItem(key, value);
    } catch {
      // The value still applies for this session when storage is unavailable.
    }
  }
}
