import { LoginDto } from './../../../contracts/auth/LoginDto';
import { Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { AuthService } from '../../../services/auth-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { UserSessionInfoDto } from '../../../contracts/auth/UserSessionInfoDto';

@Component({
  selector: 'app-login',
  imports: [FormsModule],
  templateUrl: './login.html',
  styleUrl: './login.css',
})
export class Login {
  username = '';
  password = '';
  rememberMe = false;

  private auth = inject(AuthService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  private router = inject(Router);

  login() {
    if (!this.username || !this.password) {
      this.toast.error('Please enter your username and password.');
      return;
    }

    const loginInfo: LoginDto = {
      UserName: this.username,
      Password: this.password,
      RememberMe: this.rememberMe,
    };

    this.loader.show();
    this.auth.login(loginInfo)
      .then(user => {
        UserSessionInfoDto.PersistData(user);
        this.toast.success('Welcome back, ' + user.FullName + '!');
        this.router.navigate(['/dashboard']);
      })
      .catch(() => {
        this.toast.error('Login failed. Please check your credentials.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
