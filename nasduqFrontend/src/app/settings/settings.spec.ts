import { ComponentFixture, TestBed } from '@angular/core/testing';
import { AuthService } from '../auth/auth.service';
import { Settings } from './settings';

describe('Settings', () => {
  let component: Settings;
  let fixture: ComponentFixture<Settings>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Settings],
    }).compileComponents();

    fixture = TestBed.createComponent(Settings);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it.each(['INVESTOR', 'ANALYST', 'TRADING_HEAD'])('shows currency but only investor market preference for %s', (role) => {
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([{ accountId: 'a1', accountName: 'Acct', role, status: 'ACTIVE' }]);
    auth.selectedAccountId.set('a1');
    fixture.detectChanges();

    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('#currency')).not.toBeNull();
    expect(element.querySelector('#market') !== null).toBe(role === 'INVESTOR');
  });

  it('hides trading defaults from admins while keeping general preferences', () => {
    const auth = TestBed.inject(AuthService);
    auth.accounts.set([{ accountId: 'a1', accountName: 'Admin', role: 'ADMIN', status: 'ACTIVE' }]);
    auth.selectedAccountId.set('a1');
    fixture.detectChanges();

    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('#currency')).toBeNull();
    expect(element.querySelector('#market')).toBeNull();
    expect(element.querySelector('#theme-preference')).not.toBeNull();
    expect(element.querySelector('#volume')).not.toBeNull();
    expect(element.querySelector('#jumpscares')).not.toBeNull();
  });
});
