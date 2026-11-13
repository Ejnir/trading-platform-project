import { Component, inject, TemplateRef } from '@angular/core';
import { RouterLink } from '@angular/router';
import { NgbOffcanvas } from '@ng-bootstrap/ng-bootstrap';
import { NgIcon, provideIcons } from '@ng-icons/core';
import {
  bootstrapList,
  bootstrapPersonCircle,
  bootstrapHouse,
  bootstrapGraphUp,
  bootstrapWallet2,
  bootstrapClockHistory,
  bootstrapGear,
  bootstrapPerson,
  bootstrapPeople,
  bootstrapBoxArrowRight,
} from '@ng-icons/bootstrap-icons'

@Component({
  imports: [NgIcon, RouterLink],
  providers: [
    provideIcons({
      bootstrapList,
      bootstrapPersonCircle,
      bootstrapHouse,
      bootstrapGraphUp,
      bootstrapWallet2,
      bootstrapClockHistory,
      bootstrapGear,
      bootstrapPerson,
      bootstrapPeople,
      bootstrapBoxArrowRight,
    }),
  ],
  selector: 'app-header',
  styleUrl: './header.css',
  templateUrl: './header.html',
})
export class Header {
  private offcanvas = inject(NgbOffcanvas);

  menuLinks = [
    { label: 'Home', icon: 'bootstrapHouse' },
    { label: 'Markets', icon: 'bootstrapGraphUp' },
    { label: 'Portfolio', icon: 'bootstrapWallet2' },
    { label: 'Order History', icon: 'bootstrapClockHistory' },
    { label: 'Settings', icon: 'bootstrapGear' },
  ];

  profileMenuLinks = [
    { label: 'Profile Information', icon: 'bootstrapPerson' },
    { label: 'Manage Accounts', icon: 'bootstrapPeople' },
    { label: 'Settings', icon: 'bootstrapGear' },
  ];

  openMenu(content: TemplateRef<unknown>, position: 'start' | 'end' = 'start') {
    this.offcanvas.open(content, {
      position,
      ariaLabelledBy: position === 'start' ? 'leftMenuTitle' : 'rightMenuTitle',
    });
  }
}
