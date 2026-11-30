import { Component, inject, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { AuthService } from '../../../services/auth-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';

@Component({
  selector: 'app-reset-password',
  imports: [FormsModule],
  templateUrl: './reset-password.html',
  styleUrl: './reset-password.css',
})
export class ResetPassword implements OnInit {
  token = '';
  newPassword = '';
  confirmPassword = '';

  private auth = inject(AuthService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  private router = inject(Router);
  private route = inject(ActivatedRoute);

  ngOnInit() {
    this.token = this.route.snapshot.queryParamMap.get('token') ?? '';
    if (!this.token) {
      this.toast.error('Invalid or missing reset token.');
      this.router.navigate(['/forgot-password']);
    }
  }

  submit() {
    if (!this.newPassword || !this.confirmPassword) {
      this.toast.error('Please fill in all fields.');
      return;
    }
    if (this.newPassword !== this.confirmPassword) {
      this.toast.error('Passwords do not match.');
      return;
    }

    this.loader.show();
    this.auth.resetPassword({ Token: this.token, NewPassword: this.newPassword, ConfirmPassword: this.confirmPassword })
      .then(() => {
        this.toast.success('Password reset successfully. Please sign in.');
        this.router.navigate(['/']);
      })
      .catch(() => {
        this.toast.error('Reset failed. The link may have expired.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
