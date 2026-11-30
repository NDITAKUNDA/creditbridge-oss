import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, ActivatedRoute } from '@angular/router';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreateUserDto } from '../../../contracts/users/CreateUserDto';
import { UpdateUserDto } from '../../../contracts/users/UpdateUserDto';

@Component({
  selector: 'app-user-form',
  imports: [CommonModule, FormsModule],
  templateUrl: './user-form.html',
  styles: [],
})
export class UserForm implements OnInit {
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);
  private route = inject(ActivatedRoute);

  editId: number | null = null;
  isEditMode = false;

  roleId = 0;
  firstName = '';
  lastName = '';
  userName = '';
  email: string | null = null;
  password = '';
  phone = '';
  dateOfBirth = '';
  province: string | null = null;
  district: string | null = null;
  occupationCategory = 0;
  primaryMobilePlatform = 0;
  yearsUsing = 0;
  isActive = true;
  isLocked = false;

  ngOnInit() {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (idParam) {
      this.editId = +idParam;
      this.isEditMode = true;
      this.loadUser(this.editId);
    }
  }

  loadUser(id: number) {
    this.loader.show();
    this.userService.getDetail(id)
      .then(user => {
        this.roleId = user.RoleId;
        this.firstName = user.FirstName;
        this.lastName = user.LastName;
        this.userName = user.UserName;
        this.email = user.Email;
        this.phone = user.Phone;
        this.dateOfBirth = user.DateofBirth ? user.DateofBirth.substring(0, 10) : '';
        this.province = user.Province;
        this.district = user.District;
        this.occupationCategory = user.OccupationCategory;
        this.primaryMobilePlatform = user.PrimaryMobilePlatform;
        this.yearsUsing = user.YearsUsing;
        this.isActive = user.IsActive;
        this.isLocked = user.IsLocked;
      })
      .catch(() => {
        this.toast.error('Failed to load user details.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  submit() {
    this.loader.show();

    let apiCall: Promise<unknown>;
    if (this.isEditMode && this.editId !== null) {
      const dto: UpdateUserDto = {
        Id: this.editId,
        RoleId: this.roleId,
        FirstName: this.firstName,
        LastName: this.lastName,
        Email: this.email,
        Password: this.password || null,
        Phone: this.phone,
        DateofBirth: this.dateOfBirth,
        Province: this.province,
        District: this.district,
        OccupationCategory: this.occupationCategory,
        PrimaryMobilePlatform: this.primaryMobilePlatform,
        YearsUsing: this.yearsUsing,
        IsActive: this.isActive,
        IsLocked: this.isLocked,
      };
      apiCall = this.userService.update(dto)
        .then(() => { this.toast.success('User updated successfully.'); });
    } else {
      const dto: CreateUserDto = {
        RoleId: this.roleId,
        FirstName: this.firstName,
        LastName: this.lastName,
        UserName: this.userName,
        Email: this.email,
        Password: this.password,
        Phone: this.phone,
        DateofBirth: this.dateOfBirth,
        Province: this.province,
        District: this.district,
        OccupationCategory: this.occupationCategory,
        PrimaryMobilePlatform: this.primaryMobilePlatform,
        YearsUsing: this.yearsUsing,
      };
      apiCall = this.userService.create(dto)
        .then(() => { this.toast.success('User created successfully.'); });
    }

    apiCall
      .then(() => this.router.navigate(['/dashboard/users']))
      .catch(() => this.toast.error('Failed to save user.'))
      .finally(() => this.loader.hide());
  }
}
