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

import { NON_ADMIN_ROLES, PAGE_ROLES, canAccess } from '../auth/access';
import { AuthService } from '../auth/auth.service';
import { DashboardLayoutService } from '../dashboard-layout.service';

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
  private readonly dashboardLayout = inject(DashboardLayoutService);
  readonly auth = inject(AuthService);

  get selectedAccount() {
    return this.auth.accounts().find((a) => a.accountId === this.auth.selectedAccountId());
  }

  switchAccount(accountId: string) {
    this.auth.selectAccount(accountId);
    this.router.navigate([this.auth.landingPath()]);
  }

  signOut(offcanvas: { dismiss: () => void }) {
    offcanvas.dismiss();
    this.auth.logout();
    this.router.navigate(['/login'], { replaceUrl: true });
  }
  // `roles` omitted means every account sees the link.
  private allMenuLinks: { label: string; icon: string; url: string; roles?: readonly string[] }[] = [
    { label: 'Dashboard', icon: 'bootstrapHouse', url: '/dashboard', roles: PAGE_ROLES.dashboard },
    { label: 'Users', icon: 'bootstrapPeople', url: '/users', roles: PAGE_ROLES.users },
    { label: 'Accounts', icon: 'bootstrapPeople', url: '/accounts', roles: NON_ADMIN_ROLES },
    { label: 'Holdings', icon: 'bootstrapWallet2', url: '/holdings', roles: PAGE_ROLES.holdings },
    { label: 'Deposit', icon: 'bootstrapCashCoin', url: '/deposit', roles: PAGE_ROLES.deposit },
    { label: 'Orders', icon: 'bootstrapClockHistory', url: '/orders', roles: PAGE_ROLES.newOrder },
    { label: 'Order history', icon: 'bootstrapClockHistory', url: '/orders', roles: ['TRADING_HEAD'] },
    { label: 'Insights', icon: 'bootstrapLightbulbFill', url: '/insights', roles: PAGE_ROLES.insights },
    { label: 'Instruments', icon: 'bootstrapGraphUp', url: '/instruments', roles: PAGE_ROLES.instruments },
    { label: 'News', icon: 'bootstrapNewspaper', url: '/news', roles: PAGE_ROLES.news },
  ];

  get menuLinks() {
    const role = this.auth.selectedRole();
    return this.allMenuLinks.filter((l) => !l.roles || canAccess(role, l.roles));
  }

  private allProfileMenuLinks: { label: string; icon: string; url: string; roles?: readonly string[] }[] = [
    { label: 'Profile Information', icon: 'bootstrapPerson', url: '/profile', roles: NON_ADMIN_ROLES },
    { label: 'Manage Accounts', icon: 'bootstrapPeople', url: '/accounts', roles: NON_ADMIN_ROLES },
    { label: 'Settings', icon: 'bootstrapGear', url: '/settings' },
  ];

  get profileMenuLinks() {
    const role = this.auth.selectedRole();
    return this.allProfileMenuLinks.filter((l) => !l.roles || canAccess(role, l.roles));
  }

  get isAdmin() {
    return this.auth.selectedRole() === 'ADMIN';
  }

  openMenu(content: TemplateRef<unknown>, position: 'start' | 'end' = 'start') {
    this.dashboardLayout.finishEditing();
    this.offcanvas.open(content, {
      position,
      ariaLabelledBy: position === 'start' ? 'leftMenuTitle' : 'rightMenuTitle',
    });
  }
}
