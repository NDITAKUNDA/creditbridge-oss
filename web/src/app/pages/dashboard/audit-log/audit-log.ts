import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { AdminService } from '../../../services/admin-service';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { AuditLogDto } from '../../../contracts/admin/AuditLogDto';
import { UserDto } from '../../../contracts/users/UserDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-audit-log',
  imports: [CommonModule, FormsModule, DatePipe, Pagination],
  templateUrl: './audit-log.html',
  styles: [],
})
export class AuditLog implements OnInit {
  private adminService = inject(AdminService);
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  logs: AuditLogDto[] = [];
  allUsers: UserDto[] = [];
  page = 1;
  pageSize = 20;
  totalRecords = 0;

  filterAction: number | undefined = undefined;
  filterEntityType = '';
  filterUserId: number | undefined = undefined;
  filterFrom = '';
  filterTo = '';

  readonly actionOptions = [
    { value: 0, label: 'Create' },
    { value: 1, label: 'Update' },
    { value: 2, label: 'Delete' },
    { value: 3, label: 'Login' },
    { value: 4, label: 'Logout' },
    { value: 5, label: 'Export' },
    { value: 6, label: 'Import' },
    { value: 7, label: 'Calculate' },
    { value: 8, label: 'Inquire' },
  ];

  ngOnInit() {
    this.loadAllUsers();
    this.load();
  }

  loadAllUsers() {
    return this.userService.getAll(1, 500, undefined, undefined, undefined)
      .then(result => { this.allUsers = result.Data; })
      .catch(() => { /* silently ignore */ });
  }

  load() {
    this.loader.show();
    this.adminService.getAuditLog(
      this.page, this.pageSize,
      this.filterAction,
      this.filterEntityType || undefined,
      this.filterUserId,
      this.filterFrom || undefined,
      this.filterTo || undefined
    )
      .then(result => {
        this.logs = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load audit log.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  applyFilters() { this.page = 1; this.load(); }
  onPageChange(p: number) { this.page = p; this.load(); }

  clearFilters() {
    this.filterAction = undefined;
    this.filterEntityType = '';
    this.filterUserId = undefined;
    this.filterFrom = '';
    this.filterTo = '';
    this.page = 1;
    this.load();
  }
}
