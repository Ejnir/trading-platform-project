import { Component, computed, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { NewsService } from '../news/news.service';

@Component({
  imports: [RouterLink],
  selector: 'app-footer',
  styleUrl: './footer.css',
  templateUrl: './footer.html',
})
export class Footer {
  private readonly news = inject(NewsService);
  readonly auth = inject(AuthService);

  readonly stories = computed(() => this.news.articles().slice(0, 15));
  readonly error = this.news.error;
  readonly loading = this.news.loading;
  // Longer lists scroll slower so the reading pace stays constant.
  readonly duration = computed(() => `${Math.max(40, this.stories().length * 8)}s`);

  constructor() {
    this.news.load();
  }

  ago(unixSeconds: number): string {
    const minutes = Math.max(0, Math.floor((Date.now() / 1000 - unixSeconds) / 60));
    if (minutes < 60) return `${minutes}m ago`;
    const hours = Math.floor(minutes / 60);
    return hours < 24 ? `${hours}h ago` : `${Math.floor(hours / 24)}d ago`;
  }
}
