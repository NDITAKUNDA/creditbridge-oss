import { Component, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { CreditApplicationService } from '../../../services/credit-application-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { ManipulateCreditApplicationDto } from '../../../contracts/credit-applications/ManipulateCreditApplicationDto';

@Component({
  selector: 'app-application-form',
  imports: [CommonModule, FormsModule],
  templateUrl: './application-form.html',
  styles: [],
})
export class ApplicationForm {
  private appService = inject(CreditApplicationService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);

  lenderId = 0;
  requestedAmount = 0;
  currencyId = 0;

  submit() {
    if (!this.lenderId || !this.requestedAmount || !this.currencyId) {
      this.toast.error('Please fill in all required fields.');
      return;
    }
    const dto: ManipulateCreditApplicationDto = {
      LenderId: this.lenderId,
      RequestedAmount: this.requestedAmount,
      CurrencyId: this.currencyId,
    };
    this.loader.show();
    this.appService.create(dto)
      .then(() => {
        this.toast.success('Credit application submitted successfully.');
        this.router.navigate(['/dashboard/credit-applications']);
      })
      .catch(() => {
        this.toast.error('Failed to submit credit application.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
