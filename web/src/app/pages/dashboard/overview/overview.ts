import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { UserDto } from '../../../contracts/users/UserDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-overview',
  imports: [CommonModule, FormsModule, RouterLink, Pagination],
  templateUrl: './overview.html',
  styles: [],
})
export class Overview implements OnInit {
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  users: UserDto[] = [];
  search = '';
  page = 1;
  pageSize = 12;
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

  onPageChange(p: number) {
    this.page = p;
    this.load();
  }

  getInitial(user: UserDto): string {
    return user.FirstName?.[0]?.toUpperCase() ?? '?';
  }

  avatarColor(user: UserDto): string {
    const colors = [
      'bg-blue-100 text-blue-700',
      'bg-purple-100 text-purple-700',
      'bg-green-100 text-green-700',
      'bg-orange-100 text-orange-700',
      'bg-pink-100 text-pink-700',
      'bg-teal-100 text-teal-700',
    ];
    return colors[user.Id % colors.length];
  }
}
