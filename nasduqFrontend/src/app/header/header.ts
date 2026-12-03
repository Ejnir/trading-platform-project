import { Component, inject, TemplateRef } from '@angular/core';
import { Router, RouterLink } from '@angular/router';
import { NgbDropdown, NgbDropdownItem, NgbDropdownMenu, NgbDropdownToggle, NgbOffcanvas } from '@ng-bootstrap/ng-bootstrap';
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
  bootstrapCashCoin,
} from '@ng-icons/bootstrap-icons'

import { AuthService } from '../auth/auth.service';

@Component({
  imports: [NgIcon, RouterLink, NgbDropdown, NgbDropdownToggle, NgbDropdownMenu, NgbDropdownItem],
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
      bootstrapCashCoin,
    }),
  ],
  selector: 'app-header',
  styleUrl: './header.css',
  templateUrl: './header.html',
})

export class Header {
  private offcanvas = inject(NgbOffcanvas);
  private router = inject(Router);
  readonly auth = inject(AuthService);

  get selectedAccount() {
    return this.auth.accounts().find((a) => a.accountId === this.auth.selectedAccountId());
  }

  switchAccount(accountId: string) {
    this.auth.selectAccount(accountId);
    this.router.navigate(['/dashboard']);
  }

  signOut(offcanvas: { dismiss: () => void }) {
    offcanvas.dismiss();
    this.auth.logout();
    this.router.navigate(['/login']);
  }
  private allMenuLinks = [
    { label: 'Dashboard', icon: 'bootstrapHouse', url: '/dashboard' },
    { label: 'Accounts', icon: 'bootstrapPeople', url: '/accounts' },
    { label: 'Holdings', icon: 'bootstrapWallet2', url: '/holdings', investorOnly: true },
    { label: 'Deposit', icon: 'bootstrapCashCoin', url: '/deposit' },
    { label: 'Orders', icon: 'bootstrapClockHistory', url: '/orders', investorOnly: true },
    { label: 'Insights', icon: 'bootstrapLightbulbFill', url: '/insights' },
    { label: 'Instruments', icon: 'bootstrapGraphUp', url: '/instruments' },
    { label: 'News', icon: 'bootstrapNewspaper', url: '/news'},
  ];

  get menuLinks() {
    return this.allMenuLinks.filter((l) => !('investorOnly' in l) || this.auth.isInvestor());
  }

  profileMenuLinks = [
    { label: 'Profile Information', icon: 'bootstrapPerson', url: '/profile' },
    { label: 'Manage Accounts', icon: 'bootstrapPeople', url: '/accounts' },
    { label: 'Settings', icon: 'bootstrapGear', url: '/settings' },
  ];

  openMenu(content: TemplateRef<unknown>, position: 'start' | 'end' = 'start') {
    this.offcanvas.open(content, {
      position,
      ariaLabelledBy: position === 'start' ? 'leftMenuTitle' : 'rightMenuTitle',
    });
  }
}
