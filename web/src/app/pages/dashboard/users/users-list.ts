import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { UserDto } from '../../../contracts/users/UserDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-users-list',
  imports: [CommonModule, FormsModule, RouterLink, Pagination],
  templateUrl: './users-list.html',
  styles: [],
})
export class UsersList implements OnInit {
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);

  users: UserDto[] = [];
  search = '';
  page = 1;
  pageSize = 10;
  totalRecords = 0;
  private searchTimer: ReturnType<typeof setTimeout> | null = null;

  ngOnInit() {
    this.load();
  }

  load() {
    this.loader.show();
    this.userService.getAll(this.page, this.pageSize, this.search || undefined, undefined, undefined)
      .then(result => {
        this.users = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load users.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  onSearch() {
    if (this.searchTimer) clearTimeout(this.searchTimer);
    this.searchTimer = setTimeout(() => {
      this.page = 1;
      this.load();
    }, 400);
  }

  onPageChange(newPage: number) {
    this.page = newPage;
    this.load();
  }

  confirmDelete(id: number) {
    if (confirm('Are you sure you want to delete this user?')) {
      this.loader.show();
      this.userService.delete(id)
        .then(() => {
          this.toast.success('User deleted successfully.');
          return this.load();
        })
        .catch(() => {
          this.toast.error('Failed to delete user.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }
}
