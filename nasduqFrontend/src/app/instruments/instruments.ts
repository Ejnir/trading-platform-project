import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { Footer } from '../footer/footer';
import { InstrumentPicker } from '../instrument-picker/instrument-picker';

@Component({
  imports: [Footer, InstrumentPicker, RouterLink],
  selector: 'app-instruments',
  styleUrl: './instruments.css',
  templateUrl: './instruments.html',
})
export class Instruments implements OnInit {
  private readonly auth = inject(AuthService);
  private readonly cdr = inject(ChangeDetectorRef);
  selection: { instrumentId: string; marketId: string } | null = null;
  defaultMarketId = '';
  settingsLoaded = false;

  ngOnInit(): void {
    this.auth.getSettings().subscribe({
      next: (settings) => {
        this.defaultMarketId = settings.defaultMarketId ?? '';
        this.settingsLoaded = true;
        this.cdr.markForCheck();
      },
      error: () => {
        this.settingsLoaded = true;
        this.cdr.markForCheck();
      },
    });
  }
}
