import { DOCUMENT } from '@angular/common';
import { Injectable, inject, signal } from '@angular/core';

export type ThemePreference = 'auto' | 'light' | 'dark';

const THEME_PREFERENCE_KEY = 'nasduq.themePreference';
const DARK_MODE_QUERY = '(prefers-color-scheme: dark)';

const isThemePreference = (value: string | null): value is ThemePreference =>
  value === 'auto' || value === 'light' || value === 'dark';

@Injectable({ providedIn: 'root' })
export class ThemePreferenceService {
  private readonly document = inject(DOCUMENT);
  private readonly media = this.document.defaultView?.matchMedia?.(DARK_MODE_QUERY);
  readonly preference = signal<ThemePreference>(this.readPreference());

  constructor() {
    this.applyTheme();
    this.media?.addEventListener('change', () => this.applyTheme());
    this.document.defaultView?.addEventListener('storage', (event: StorageEvent) => {
      if (event.key !== THEME_PREFERENCE_KEY) {
        return;
      }
      this.preference.set(isThemePreference(event.newValue) ? event.newValue : 'auto');
      this.applyTheme();
    });
  }

  setPreference(preference: ThemePreference): void {
    this.preference.set(preference);
    try {
      this.document.defaultView?.localStorage.setItem(THEME_PREFERENCE_KEY, preference);
    } catch {
      // The preference still applies for this session when storage is unavailable.
    }
    this.applyTheme();
  }

  private readPreference(): ThemePreference {
    try {
      const stored = this.document.defaultView?.localStorage.getItem(THEME_PREFERENCE_KEY) ?? null;
      return isThemePreference(stored) ? stored : 'auto';
    } catch {
      return 'auto';
    }
  }

  private applyTheme(): void {
    const preference = this.preference();
    const isDark = preference === 'dark' || (preference === 'auto' && this.media?.matches === true);
    this.document.documentElement.setAttribute('data-bs-theme', isDark ? 'dark' : 'light');
  }
}