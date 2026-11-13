import { Component } from '@angular/core';
import { NgIcon, provideIcons } from '@ng-icons/core';
import { bootstrapList, bootstrapPersonCircle } from '@ng-icons/bootstrap-icons'

@Component({
  imports: [(NgIcon)],
  providers: [provideIcons({ bootstrapList, bootstrapPersonCircle })],
  selector: 'app-header',
  styleUrl: './header.css',
  templateUrl: './header.html',
})
export class Header {
}
