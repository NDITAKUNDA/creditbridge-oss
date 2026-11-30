import { Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';

@Component({
  selector: 'app-signup',
  imports: [FormsModule],
  templateUrl: './signup.html',
  styleUrl: './signup.css',
})
export class Signup {
  firstName = '';
  lastName = '';
  username = '';
  email = '';
  phone = '';
  dateOfBirth = '';
  password = '';
  confirmPassword = '';

  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  private router = inject(Router);

  submit() {
    if (!this.firstName || !this.lastName || !this.username || !this.phone || !this.password || !this.confirmPassword) {
      this.toast.error('Please fill in all required fields.');
      return;
    }
    if (this.password !== this.confirmPassword) {
      this.toast.error('Passwords do not match.');
      return;
    }

    this.loader.show();
    this.userService.signup({
      RoleId: 3,
      FirstName: this.firstName,
      LastName: this.lastName,
      UserName: this.username,
      Email: this.email || null,
      Password: this.password,
      Phone: this.phone,
      DateofBirth: this.dateOfBirth || new Date().toISOString(),
      Province: null,
      District: null,
      OccupationCategory: 0,
      PrimaryMobilePlatform: 0,
      YearsUsing: 1,
    })
      .then(() => {
        this.toast.success('Account created! Please sign in.');
        this.router.navigate(['/']);
      })
      .catch(() => {
        this.toast.error('Registration failed. Username, email, or phone may already be in use.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
