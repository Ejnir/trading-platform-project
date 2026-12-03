import { DatePipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Footer } from '../footer/footer';
import { NewsArticle, NewsService } from './news.service';

@Component({
  imports: [DatePipe, FormsModule, Footer],
  selector: 'app-news',
  styleUrl: './news.css',
  templateUrl: './news.html',
})
export class News {
  private readonly http = inject(HttpClient);
  private readonly newsService = inject(NewsService);

  readonly symbolInput = signal('');
  readonly symbol = signal<string | null>(null);
  readonly companyArticles = signal<NewsArticle[]>([]);
  readonly companyLoading = signal(false);
  readonly companyError = signal(false);

  readonly articles = computed(() => (this.symbol() ? this.companyArticles() : this.newsService.articles()));
  readonly loading = computed(() => (this.symbol() ? this.companyLoading() : this.newsService.loading()));
  readonly error = computed(() => (this.symbol() ? this.companyError() : this.newsService.error()));
  readonly featured = computed(() => this.articles()[0]);
  readonly rest = computed(() => this.articles().slice(1));

  constructor() {
    this.newsService.load();
  }

  search(): void {
    const symbol = this.symbolInput().trim().toUpperCase();
    if (!symbol) {
      this.clear();
      return;
    }
    this.symbol.set(symbol);
    this.companyLoading.set(true);
    this.companyError.set(false);
    this.companyArticles.set([]);
    this.http.get<NewsArticle[]>(`/markets/news/${encodeURIComponent(symbol)}`).subscribe({
      next: (articles) => {
        this.companyArticles.set(articles);
        this.companyLoading.set(false);
      },
      error: () => {
        this.companyError.set(true);
        this.companyLoading.set(false);
      },
    });
  }

  clear(): void {
    this.symbol.set(null);
    this.symbolInput.set('');
  }

  timestamp(article: NewsArticle): number {
    return article.publishedAt * 1000;
  }

  // Small or oddly shaped images are usually source logos; cropping them cuts off the text.
  fit(event: Event): void {
    const img = event.target as HTMLImageElement;
    const ratio = img.naturalWidth / img.naturalHeight;
    img.classList.toggle('contain', img.naturalWidth < 600 || ratio < 1.2 || ratio > 2.4);
  }
}
