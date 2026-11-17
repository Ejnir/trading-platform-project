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
  bootstrapNewspaper,
  bootstrapLightbulbFill,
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
      bootstrapNewspaper,
      bootstrapLightbulbFill,
    }),
  ],
  selector: 'app-header',
  styleUrl: './header.css',
  templateUrl: './header.html',
})

export class Header {
  private offcanvas = inject(NgbOffcanvas);

  menuLinks = [
    { label: 'Dashboard', icon: 'bootstrapHouse', url: '/dashboard' },
    { label: 'Accounts', icon: 'bootstrapPeople', url: '/accounts' },
    { label: 'Holdings', icon: 'bootstrapWallet2', url: '/holdings' },
    { label: 'Order History', icon: 'bootstrapClockHistory', url: '/orders' },
    { label: 'Insights', icon: 'bootstrapLightbulbFill', url: '/insights' },
    { label: 'Markets', icon: 'bootstrapGraphUp', url: '/markets' },
    { label: 'News', icon: 'bootstrapNewspaper', url: '/news'},
  ];

  profileMenuLinks = [
    { label: 'Profile Information', icon: 'bootstrapPerson', url: 'profile' },
    { label: 'Manage Accounts', icon: 'bootstrapPeople', url: 'accounts' },
    { label: 'Settings', icon: 'bootstrapGear', url: 'settings' },
  ];

  openMenu(content: TemplateRef<unknown>, position: 'start' | 'end' = 'start') {
    this.offcanvas.open(content, {
      position,
      ariaLabelledBy: position === 'start' ? 'leftMenuTitle' : 'rightMenuTitle',
    });
  }
}
