import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Footer } from '../footer/footer';
import { InstrumentPicker } from '../instrument-picker/instrument-picker';

@Component({
  imports: [Footer, InstrumentPicker, RouterLink],
  selector: 'app-instruments',
  styleUrl: './instruments.css',
  templateUrl: './instruments.html',
})
export class Instruments {
  selection: { instrumentId: string; marketId: string } | null = null;
}
