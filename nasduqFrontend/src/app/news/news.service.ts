import { HttpClient } from '@angular/common/http';
import { Injectable, DestroyRef, inject, signal } from '@angular/core';

export interface NewsArticle {
  id: number;
  headline: string;
  summary: string;
  source: string;
  url: string;
  imageUrl: string | null;
  publishedAt: number;
}

const REFRESH_MS = 5 * 60 * 1000;

/** Shared market-news feed so every page footer reuses one request. */
@Injectable({ providedIn: 'root' })
export class NewsService {
  private readonly http = inject(HttpClient);
  private lastLoaded = 0;
  private timer: ReturnType<typeof setInterval> | undefined;

  constructor() {
    inject(DestroyRef).onDestroy(() => clearInterval(this.timer));
  }

  readonly articles = signal<NewsArticle[]>([]);
  readonly loading = signal(false);
  readonly error = signal(false);

  load(force = false): void {
    // Polling starts on first use so an idle app never hits the endpoint.
    this.timer ??= setInterval(() => this.load(true), REFRESH_MS);
    if (this.loading() || (!force && Date.now() - this.lastLoaded < REFRESH_MS)) {
      return;
    }
    this.loading.set(true);
    this.http.get<NewsArticle[]>('/markets/news').subscribe({
      next: (articles) => {
        this.articles.set(articles);
        this.error.set(false);
        this.lastLoaded = Date.now();
        this.loading.set(false);
      },
      error: () => {
        this.error.set(true);
        this.loading.set(false);
      },
    });
  }
}
