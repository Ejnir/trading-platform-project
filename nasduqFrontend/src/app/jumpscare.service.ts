import { Injectable, effect, inject, signal } from '@angular/core';
import { AuthService } from './auth/auth.service';

const MIN_DELAY_MS = 10 * 60 * 1000;
const MAX_DELAY_MS = 45 * 60 * 1000;
const SHOW_FOR_MS = 1000;

@Injectable({ providedIn: 'root' })
export class JumpscareService {
  private readonly auth = inject(AuthService);
  readonly enabled = signal(false);
  readonly visible = signal(false);
  private timer: ReturnType<typeof setTimeout> | null = null;

  constructor() {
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
      this.visible.set(true);
      this.timer = setTimeout(() => {
        this.visible.set(false);
        this.schedule();
      }, SHOW_FOR_MS);
    }, delay);
  }

  private cancel(): void {
    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
    this.visible.set(false);
  }
}
