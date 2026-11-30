import { HttpErrorResponse } from '@angular/common/http';

export function authErrorMessage(err: HttpErrorResponse, action: 'login' | 'register'): string {
  if (err.status === 0 || err.status >= 500) {
    return 'We are unable to reach out authentication services right now. Please try again later.';
  }
  if (err.status === 429 || (err.status === 401 && action === 'login')) {
    const message = err.error?.message;
    if (typeof message === 'string' && message) {
      return message;
    }
  }
  if (err.status === 401) {
    return 'Invalid username or password.';
  }
  if (err.status === 409) {
    return 'An account with that username or email already exists.';
  }
  if (err.status === 400) {
    return action === 'register'
      ? 'Please check your details: a valid email and a password of 8 to 72 characters are required.'
      : 'Please enter your username and password.';
  }
  return 'Something went wrong. Please try again.';
}
