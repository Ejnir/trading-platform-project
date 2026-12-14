import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService, UserProfile } from '../auth/auth.service';

@Component({
  imports: [FormsModule],
  selector: 'app-profile',
  styleUrl: './profile.css',
  templateUrl: './profile.html',
})
export class Profile implements OnInit {
  private readonly auth = inject(AuthService);
  private readonly cdr = inject(ChangeDetectorRef);

  saved: UserProfile = { username: '', email: '' };
  draft: UserProfile = { username: '', email: '' };
  loading = true;
  profilePassword = '';
  saving = false;
  confirming = false;
  errorMessage = '';
  successMessage = '';

  pw = { current: '', next: '', confirm: '' };
  pwConfirming = false;
  pwSaving = false;
  pwError = '';
  pwSuccess = '';

  get pwMismatch(): boolean {
    return this.pw.confirm !== '' && this.pw.next !== this.pw.confirm;
  }

  get pwValid(): boolean {
    return !!this.pw.current && this.pw.next.length >= 8 && this.pw.next.length <= 72 && this.pw.next === this.pw.confirm;
  }

  requestPasswordChange(): void {
    this.pwError = '';
    this.pwSuccess = '';
    this.pwConfirming = true;
  }

  confirmPasswordChange(): void {
    this.pwSaving = true;
    this.auth.changePassword(this.pw.current, this.pw.next).subscribe({
      next: () => {
        this.pw = { current: '', next: '', confirm: '' };
        this.pwSaving = false;
        this.pwConfirming = false;
        this.pwSuccess = 'Your password has been changed.';
        this.cdr.markForCheck();
      },
      error: (error: HttpErrorResponse) => {
        const message = (error.error as { message?: unknown } | null)?.message;
        this.pwError = Array.isArray(message)
          ? message.join(' ')
          : typeof message === 'string'
            ? message
            : 'Your password could not be changed.';
        this.pwSaving = false;
        this.pwConfirming = false;
        this.cdr.markForCheck();
      },
    });
  }

  get dirty(): boolean {
    return this.draft.username.trim() !== this.saved.username || this.draft.email.trim() !== this.saved.email;
  }

  ngOnInit(): void {
    this.auth.getProfile().subscribe({
      next: (profile) => {
        this.saved = profile;
        this.draft = { ...profile };
        this.loading = false;
        this.cdr.markForCheck();
      },
      error: () => {
        this.errorMessage = 'Could not load your profile. Please try again later.';
        this.loading = false;
        this.cdr.markForCheck();
      },
    });
  }

  requestSave(): void {
    this.errorMessage = '';
    this.successMessage = '';
    this.confirming = true;
  }

  cancelConfirm(): void {
    this.confirming = false;
    this.profilePassword = '';
  }

  discard(): void {
    this.draft = { ...this.saved };
    this.confirming = false;
    this.errorMessage = '';
  }

  confirmSave(): void {
    this.saving = true;
    const currentPassword = this.profilePassword;
    this.auth.updateProfile({ username: this.draft.username.trim(), email: this.draft.email.trim(), currentPassword }).subscribe({
      next: (res) => {
        this.profilePassword = '';
        this.saved = { username: res.username, email: res.email };
        this.draft = { ...this.saved };
        this.saving = false;
        this.confirming = false;
        this.successMessage = 'Your profile has been updated.';
        this.cdr.markForCheck();
      },
      error: (error: HttpErrorResponse) => {
        const message = (error.error as { message?: unknown } | null)?.message;
        this.errorMessage = Array.isArray(message)
          ? message.join(' ')
          : typeof message === 'string'
            ? message
            : 'Your profile could not be updated.';
        this.saving = false;
        this.confirming = false;
        this.cdr.markForCheck();
      },
    });
  }
}
