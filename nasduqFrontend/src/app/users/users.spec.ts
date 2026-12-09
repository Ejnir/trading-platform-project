import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { Users } from './users';

const user = (over: object = {}) => ({
  userId: 'u1', username: 'alice', email: 'alice@example.com', role: 'USER',
  accountCount: 1, accountTypes: ['INVESTOR'], hasActiveAccount: true, ...over,
});

describe('Users', () => {
  let fixture: ComponentFixture<Users>;
  let http: HttpTestingController;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Users],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    }).compileComponents();
    http = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Users);
    fixture.detectChanges();
  });

  it('lists every user and protects admins from deletion', () => {
    http.expectOne('/auth/users').flush([user(), user({ userId: 'u2', username: 'admin', role: 'ADMIN', accountTypes: ['ADMIN'] })]);
    fixture.detectChanges();

    const rows = (fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr');
    expect(rows.length).toBe(2);
    expect(rows[1].textContent).toContain('Protected');
    expect(rows[0].querySelector('button')?.textContent).toContain('Delete');
  });

  it('asks for confirmation before deleting and removes the row afterwards', () => {
    http.expectOne('/auth/users').flush([user()]);
    const component = fixture.componentInstance;

    component.askDelete(component.users[0]);
    http.expectNone((r) => r.method === 'DELETE');

    component.confirmDelete(component.users[0]);
    http.expectOne((r) => r.method === 'DELETE' && r.url === '/auth/users/u1').flush(null, { status: 204, statusText: 'No Content' });

    expect(component.users).toEqual([]);
    expect(component.notice).toBe('Deleted alice.');
  });

  it('shows an error and keeps the user when deletion fails', () => {
    http.expectOne('/auth/users').flush([user()]);
    const component = fixture.componentInstance;

    component.confirmDelete(component.users[0]);
    http.expectOne((r) => r.method === 'DELETE').flush({}, { status: 403, statusText: 'Forbidden' });

    expect(component.users.length).toBe(1);
    expect(component.deleteError).toBe('Could not delete the user.');
  });
});
