import { HttpErrorResponse } from '@angular/common/http';
import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { AuthService } from '../auth.service';

@Component({
  imports: [FormsModule],
  selector: 'app-create-account',
  styleUrl: '../login/login.css',
  templateUrl: './create-account.html',
})
export class CreateAccount {
  private router = inject(Router);
  private auth = inject(AuthService);

  accountName = '';
  role: 'INVESTOR' | 'ANALYST' | 'TRADING_HEAD' = 'INVESTOR';
  error = signal('');
  submitting = signal(false);

  get nameWarning(): string {
    if (!this.accountName) return '';
    if (!this.accountName.trim()) return 'Account name cannot be only spaces.';
    if (this.accountName.length > 50) return 'Account name must be 50 characters or fewer.';
    return '';
  }

  onSubmit(): void {
    if (!this.accountName || this.nameWarning) {
      this.error.set('Please enter a valid account name.');
      return;
    }

    this.error.set('');
    this.submitting.set(true);
    this.auth.createAccount(this.accountName.trim(), this.role).subscribe({
      next: () => this.router.navigate([this.auth.landingPath()]),
      error: (err: HttpErrorResponse) => {
        this.submitting.set(false);
        this.error.set(
          err.status === 0 || err.status >= 500
            ? 'We are unable to reach the service right now. Please try again later.'
            : 'Could not create the account. Please try again.',
        );
      },
    });
  }
}
