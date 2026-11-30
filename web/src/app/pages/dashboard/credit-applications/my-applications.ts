import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { RouterLink } from '@angular/router';
import { CreditApplicationService } from '../../../services/credit-application-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreditApplicationDto } from '../../../contracts/credit-applications/CreditApplicationDto';
import { UserSessionInfoDto } from '../../../contracts/auth/UserSessionInfoDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-my-applications',
  imports: [CommonModule, RouterLink, Pagination, DatePipe],
  templateUrl: './my-applications.html',
  styles: [],
})
export class MyApplications implements OnInit {
  private appService = inject(CreditApplicationService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  applications: CreditApplicationDto[] = [];
  userId = 0;
  page = 1;
  pageSize = 10;
  totalRecords = 0;

  ngOnInit() {
    const session = UserSessionInfoDto.RetrieveData();
    if (session) {
      this.userId = session.Id;
    }
    this.load();
  }

  load() {
    if (!this.userId) return;
    this.loader.show();
    this.appService.getByUser(this.userId, this.page, this.pageSize)
      .then(result => {
        this.applications = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load your applications.');
      })
      .finally(() => {
        this.loader.hide();
      });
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
