import { Component, inject } from '@angular/core';
import { Router } from '@angular/router';
import { CommonModule } from '@angular/common';
import { FormsModule} from '@angular/forms';
import {LoginDto} from './login.dto'


@Component({
  imports: [CommonModule, FormsModule],
  selector: 'app-login',
  styleUrl: './login.css',
  templateUrl: './login.html',
})
export class Login {
  private router = inject(Router);

  loginData : LoginDto = {

    username: '',
    password: ''
  };

  onSubmit(): void {

    console.log ('Login request:', this.loginData)

    if (!this.loginData.username || !this.loginData.password) {
      return;
    }

    // we will add an api call here
    this.router.navigate(['/dashboard']);
  }


}
