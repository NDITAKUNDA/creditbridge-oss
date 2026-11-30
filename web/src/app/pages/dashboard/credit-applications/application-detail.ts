import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, ActivatedRoute } from '@angular/router';
import { CreditApplicationService } from '../../../services/credit-application-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreditApplicationDto } from '../../../contracts/credit-applications/CreditApplicationDto';
import { UpdateCreditApplicationStatusDto } from '../../../contracts/credit-applications/UpdateCreditApplicationStatusDto';

@Component({
  selector: 'app-application-detail',
  imports: [CommonModule, FormsModule, DatePipe],
  templateUrl: './application-detail.html',
  styles: [],
})
export class ApplicationDetail implements OnInit {
  private appService = inject(CreditApplicationService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);
  private route = inject(ActivatedRoute);

  application: CreditApplicationDto | null = null;
  appId = 0;

  newStatus = 0;
  decisionNotes: string | null = null;

  readonly statusOptions = [
    { value: 0, label: 'Pending' },
    { value: 1, label: 'Under Review' },
    { value: 2, label: 'Approved' },
    { value: 3, label: 'Rejected' },
    { value: 4, label: 'Expired' },
    { value: 5, label: 'Cancelled' },
  ];

  ngOnInit() {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (idParam) {
      this.appId = +idParam;
      this.load();
    }
  }

  load() {
    this.loader.show();
    this.appService.getDetail(this.appId)
      .then(application => {
        this.application = application;
      })
      .catch(() => {
        this.toast.error('Failed to load application details.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  saveStatus() {
    const dto: UpdateCreditApplicationStatusDto = {
      Status: this.newStatus,
      DecisionNotes: this.decisionNotes,
    };
    this.loader.show();
    this.appService.updateStatus(this.appId, dto)
      .then(() => {
        this.toast.success('Application status updated.');
        return this.load();
      })
      .catch(() => {
        this.toast.error('Failed to update status.');
      })
      .finally(() => {
        this.loader.hide();
      });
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
