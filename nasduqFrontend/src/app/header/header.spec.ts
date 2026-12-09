import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { importProvidersFrom } from '@angular/core';
import { provideRouter } from '@angular/router';
import { NgbModule } from '@ng-bootstrap/ng-bootstrap';
import { AuthService } from '../auth/auth.service';
import { Header } from './header';

describe('Header', () => {
  let component: Header;
  let fixture: ComponentFixture<Header>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Header],
      providers: [provideRouter([]), provideHttpClient(), importProvidersFrom(NgbModule)],
    }).compileComponents();

    fixture = TestBed.createComponent(Header);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

});

describe('Header menu by account role', () => {
  const labelsFor = async (role: string | null) => {
    await TestBed.configureTestingModule({
      imports: [Header],
      providers: [provideRouter([]), provideHttpClient(), importProvidersFrom(NgbModule)],
    }).compileComponents();
    const auth = TestBed.inject(AuthService);
    if (role) {
      auth.accounts.set([{ accountId: 'a1', accountName: 'Acct', role, status: 'ACTIVE' }]);
      auth.selectedAccountId.set('a1');
    }
    return TestBed.createComponent(Header).componentInstance.menuLinks.map((l) => l.label);
  };

  it('shows investors every investor page but not insights', async () => {
    expect(await labelsFor('INVESTOR')).toEqual([
      'Dashboard', 'Accounts', 'Holdings', 'Deposit', 'Orders', 'Instruments', 'News',
    ]);
  });

  it('shows analysts accounts and insights only', async () => {
    expect(await labelsFor('ANALYST')).toEqual(['Accounts', 'Insights']);
  });

  it('shows trading heads order history instead of orders', async () => {
    expect(await labelsFor('TRADING_HEAD')).toEqual(['Accounts', 'Order history']);
  });

  it('shows other roles only the pages open to everyone', async () => {
    expect(await labelsFor('ADMIN')).toEqual(['Accounts']);
  });
});
