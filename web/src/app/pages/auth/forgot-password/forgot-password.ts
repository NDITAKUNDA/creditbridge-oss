import { Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../../services/auth-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';

@Component({
  selector: 'app-forgot-password',
  imports: [FormsModule],
  templateUrl: './forgot-password.html',
  styleUrl: './forgot-password.css',
})
export class ForgotPassword {
  email = '';
  submitted = false;

  private auth = inject(AuthService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  submit() {
    if (!this.email) {
      this.toast.error('Please enter your email address.');
      return;
    }

    this.loader.show();
    this.auth.forgotPassword(this.email)
      .then(() => {
        this.submitted = true;
        this.toast.success('If that email exists, a reset link has been sent.');
      })
      .catch(() => {
        this.toast.error('Something went wrong. Please try again.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
