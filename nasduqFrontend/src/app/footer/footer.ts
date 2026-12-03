import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';

@Component({
  imports: [RouterLink],
  selector: 'app-footer',
  styleUrl: './footer.css',
  templateUrl: './footer.html',
})
export class Footer {
  readonly stories = [
    { title: 'Markets open higher', summary: 'Investors weigh upcoming earnings reports.' },
    { title: 'Tech leads the gains', summary: 'Energy stocks lag behind the broader market.' },
    { title: 'Rates held steady', summary: 'Central bank signals no change next quarter.' },
    { title: 'Oil prices slip', summary: 'Supply concerns ease as inventories build.' },
  ];
}
