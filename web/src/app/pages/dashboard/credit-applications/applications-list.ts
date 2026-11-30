import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { CreditApplicationService } from '../../../services/credit-application-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreditApplicationDto } from '../../../contracts/credit-applications/CreditApplicationDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-applications-list',
  imports: [CommonModule, FormsModule, RouterLink, Pagination, DatePipe],
  templateUrl: './applications-list.html',
  styles: [],
})
export class ApplicationsList implements OnInit {
  private appService = inject(CreditApplicationService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);

  applications: CreditApplicationDto[] = [];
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
    this.appService.getAll(this.page, this.pageSize, this.search || undefined)
      .then(result => {
        this.applications = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load applications.');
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

  statusClass(status: string): string {
    const s = status?.toLowerCase();
    if (s === 'approved' || s === '2') return 'bg-green-100 text-green-800';
    if (s === 'rejected' || s === '3') return 'bg-red-100 text-red-800';
    if (s === 'pending' || s === '0') return 'bg-yellow-100 text-yellow-800';
    if (s === 'underreview' || s === '1') return 'bg-blue-100 text-blue-800';
    if (s === 'expired' || s === '4') return 'bg-gray-100 text-gray-500';
    if (s === 'cancelled' || s === '5') return 'bg-gray-100 text-gray-500';
    return 'bg-gray-100 text-gray-600';
  }
}
