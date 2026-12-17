import { HttpErrorResponse } from '@angular/common/http';
import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { AuthService } from '../auth.service';
import { authErrorMessage } from '../auth-error';

@Component({
  imports: [FormsModule, RouterLink],
  selector: 'app-register',
  styleUrl: '../login/login.css',
  templateUrl: './register.html',
})
export class Register {
  private router = inject(Router);
  private auth = inject(AuthService);

  data = { username: '', email: '', password: '', confirmPassword: '' };
  error = signal('');
  submitting = signal(false);

  // Rules mirror RegisterDto in nasduqAuth; empty fields show no warning.
  get usernameWarning(): string {
    const v = this.data.username;
    if (!v) return '';
    if (/\s/.test(v)) return 'Username cannot contain spaces.';
    if (v.length > 50) return 'Username must be 50 characters or fewer.';
    return '';
  }

  get emailWarning(): string {
    const v = this.data.email;
    return v && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v) ? 'Enter a valid email address.' : '';
  }

  get passwordWarning(): string {
    const v = this.data.password;
    if (!v) return '';
    if (v.length < 8) return 'Password must be at least 8 characters.';
    if (v.length > 72) return 'Password must be 72 characters or fewer.';
    return '';
  }

  get confirmPasswordWarning(): string {
    return this.data.password && this.data.password !== this.data.confirmPassword
      ? 'Passwords do not match.'
      : '';
  }

  onSubmit(): void {
    if (this.usernameWarning || this.emailWarning || this.passwordWarning || this.confirmPasswordWarning || !this.data.username || !this.data.email || !this.data.password || !this.data.confirmPassword) {
      this.error.set('Please fix the highlighted fields.');
      return;
    }

    this.error.set('');
    this.submitting.set(true);
    this.auth.register({
      username: this.data.username,
      email: this.data.email,
      password: this.data.password,
    }).subscribe({
      next: () => this.router.navigate(['/create-account']),
      error: (err: HttpErrorResponse) => {
        this.submitting.set(false);
        this.error.set(authErrorMessage(err, 'register'));
      },
    });
  }
}
