import { Component, OnDestroy, OnInit, effect, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { VolumePreferenceService } from '../volume-preference.service';

@Component({
  imports: [RouterLink],
  selector: 'app-page-not-found',
  styleUrl: './page-not-found.css',
  templateUrl: './page-not-found.html',
})
export class PageNotFound implements OnInit, OnDestroy {
  private audio = new Audio('surprise_visit.mp3');
  private readonly volumePreference = inject(VolumePreferenceService);
  private destroyed = false;
  private retry: (() => void) | null = null;

  constructor() {
    effect(() => {
      this.audio.volume = this.volumePreference.effectiveVolume() / 100;
    });
  }

  ngOnInit(): void {
    this.audio.loop = true;
    // Browsers may block autoplay with sound; retry on first user interaction.
    this.audio.play().catch(() => {
      if (this.destroyed) {
        return;
      }
      this.retry = () => {
        this.removeRetry();
        if (!this.destroyed) {
          this.audio.play().catch(() => {});
        }
      };
      document.addEventListener('click', this.retry);
      document.addEventListener('keydown', this.retry);
    });
  }

  ngOnDestroy(): void {
    this.destroyed = true;
    this.removeRetry();
    this.audio.pause();
    // Dropping the source also cancels any play() still pending.
    this.audio.removeAttribute('src');
    this.audio.load();
  }

  private removeRetry(): void {
    if (this.retry) {
      document.removeEventListener('click', this.retry);
      document.removeEventListener('keydown', this.retry);
      this.retry = null;
    }
  }
}
