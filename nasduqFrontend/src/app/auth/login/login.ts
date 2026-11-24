import { Component, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { Router, RouterLink } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { LoginDto } from './login.dto';
import { AuthService } from '../auth.service';
import { authErrorMessage } from '../auth-error';

@Component({
  imports: [FormsModule, RouterLink],
  selector: 'app-login',
  styleUrl: './login.css',
  templateUrl: './login.html',
})
export class Login {
  private router = inject(Router);
  private auth = inject(AuthService);

  loginData: LoginDto = {
    username: '',
    password: '',
  };
  error = signal('');

  constructor() {
    if (this.auth.isLoggedIn()) {
      this.router.navigate(['/dashboard']);
    }
  }

  onSubmit(): void {
    if (!this.loginData.username || !this.loginData.password) {
      return;
    }

    this.error.set('');
    this.auth.login(this.loginData).subscribe({
      next: () => this.router.navigate(['/dashboard']),
      error: (err: HttpErrorResponse) => this.error.set(authErrorMessage(err, 'login')),
    });
  }
}
