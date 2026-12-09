import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { Footer } from '../footer/footer';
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
  imports: [Footer],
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
