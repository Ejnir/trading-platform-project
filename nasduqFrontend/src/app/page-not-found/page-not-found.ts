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

  constructor() {
    effect(() => {
      this.audio.volume = this.volumePreference.effectiveVolume() / 100;
    });
  }

  ngOnInit(): void {
    this.audio.loop = true;
    // Browsers may block autoplay with sound; retry on first user interaction.
    this.audio.play().catch(() => {
      const retry = () => this.audio.play().catch(() => {});
      document.addEventListener('click', retry, { once: true });
      document.addEventListener('keydown', retry, { once: true });
    });
  }

  ngOnDestroy(): void {
    this.audio.pause();
  }
}
