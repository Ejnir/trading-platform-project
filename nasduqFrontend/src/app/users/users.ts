import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../auth/auth.service';

export interface ManagedUser {
  userId: string;
  username: string;
  email: string;
  role: string;
  accountCount: number;
  accountTypes: string[];
  hasActiveAccount: boolean;
}

@Component({
  imports: [FormsModule],
  selector: 'app-users',
  styleUrl: './users.css',
  templateUrl: './users.html',
})
export class Users implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly auth = inject(AuthService);

  users: ManagedUser[] = [];
  loading = true;
  loadError = false;
  confirmingId: string | null = null;
  deletingId: string | null = null;
  deleteError = '';
  notice = '';
  newUsername = '';
  newEmail = '';
  newPassword = '';
  creatingUser = false;
  createError = '';

  get usernameWarning(): string {
    if (!this.newUsername) return '';
    if (/\s/.test(this.newUsername)) return 'Username cannot contain spaces.';
    if (this.newUsername.length > 50) return 'Username must be 50 characters or fewer.';
    return '';
  }

  get passwordWarning(): string {
    if (!this.newPassword) return '';
    if (this.newPassword.length < 8) return 'Password must be at least 8 characters.';
    if (this.newPassword.length > 72) return 'Password must be 72 characters or fewer.';
    return '';
  }

  get emailWarning(): string {
    const value = this.newEmail;
    return value && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value) ? 'Enter a valid email address.' : '';
  }

  ngOnInit(): void {
    this.load();
  }

  isSelf(user: ManagedUser): boolean {
    return user.username === this.auth.currentUser();
  }

  canDelete(user: ManagedUser): boolean {
    return user.role !== 'ADMIN';
  }

  load(): void {
    this.loading = true;
    this.loadError = false;
    this.http.get<ManagedUser[]>('/auth/users').subscribe({
      next: (users) => {
        this.users = users;
        this.loading = false;
        this.cdr.markForCheck();
      },
      error: () => {
        this.loading = false;
        this.loadError = true;
        this.cdr.markForCheck();
      },
    });
  }

  createUser(): void {
    if (!this.newUsername || !this.newEmail || !this.newPassword || this.usernameWarning || this.emailWarning || this.passwordWarning) {
      this.createError = 'Please enter a valid username, email and password.';
      return;
    }

    this.creatingUser = true;
    this.createError = '';
    this.notice = '';
    this.http.post<ManagedUser>('/auth/users', {
      username: this.newUsername,
      email: this.newEmail,
      password: this.newPassword,
    }).subscribe({
      next: (user) => {
        this.users = [...this.users, user].sort((a, b) => a.username.localeCompare(b.username));
        this.newUsername = '';
        this.newEmail = '';
        this.newPassword = '';
        this.notice = `Created ${user.username}. They can create their first account when they sign in.`;
        this.creatingUser = false;
        this.cdr.markForCheck();
      },
      error: (err: HttpErrorResponse) => {
        this.createError =
          err.status === 0 || err.status >= 500
            ? 'We are unable to reach the service right now. Please try again later.'
            : err.status === 409
              ? 'A user with that username or email already exists.'
              : 'Could not create the user.';
        this.creatingUser = false;
        this.cdr.markForCheck();
      },
    });
  }

  askDelete(user: ManagedUser): void {
    this.deleteError = '';
    this.notice = '';
    this.confirmingId = user.userId;
  }

  cancelDelete(): void {
    this.confirmingId = null;
  }

  confirmDelete(user: ManagedUser): void {
    this.deletingId = user.userId;
    this.deleteError = '';
    this.http.delete(`/auth/users/${encodeURIComponent(user.userId)}`).subscribe({
      next: () => {
        this.users = this.users.filter((u) => u.userId !== user.userId);
        this.notice = `Deleted ${user.username}.`;
        this.confirmingId = null;
        this.deletingId = null;
        this.cdr.markForCheck();
      },
      error: (err: HttpErrorResponse) => {
        this.deleteError =
          err.status === 0 || err.status >= 500
            ? 'We are unable to reach the service right now. Please try again later.'
            : err.status === 404
              ? 'That user no longer exists.'
              : 'Could not delete the user.';
        this.deletingId = null;
        if (err.status === 404) {
          this.confirmingId = null;
          this.load();
        }
        this.cdr.markForCheck();
      },
    });
  }
}
