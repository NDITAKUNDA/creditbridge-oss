import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, ActivatedRoute } from '@angular/router';
import { LenderService } from '../../../services/lender-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { ManipulateLenderDto } from '../../../contracts/lenders/ManipulateLenderDto';

@Component({
  selector: 'app-lender-form',
  imports: [CommonModule, FormsModule],
  templateUrl: './lender-form.html',
  styles: [],
})
export class LenderForm implements OnInit {
  private lenderService = inject(LenderService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);
  private route = inject(ActivatedRoute);

  editId: number | null = null;
  isEditMode = false;

  name = '';
  registrationNumber = '';
  contactEmail = '';
  contactPhone: string | null = null;
  address: string | null = null;
  isVerified = false;
  isActive = true;

  ngOnInit() {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (idParam) {
      this.editId = +idParam;
      this.isEditMode = true;
      this.loadLender(this.editId);
    }
  }

  loadLender(id: number) {
    this.loader.show();
    this.lenderService.getDetail(id)
      .then(lender => {
        this.name = lender.Name;
        this.registrationNumber = lender.RegistrationNumber;
        this.contactEmail = lender.ContactEmail;
        this.contactPhone = lender.ContactPhone;
        this.address = lender.Address;
        this.isVerified = lender.IsVerified;
        this.isActive = lender.IsActive;
      })
      .catch(() => {
        this.toast.error('Failed to load lender details.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  submit() {
    const dto: ManipulateLenderDto = {
      Name: this.name,
      RegistrationNumber: this.registrationNumber,
      ContactEmail: this.contactEmail,
      ContactPhone: this.contactPhone,
      Address: this.address,
      IsVerified: this.isVerified,
      IsActive: this.isActive,
    };

    this.loader.show();

    let apiCall: Promise<unknown>;
    if (this.isEditMode && this.editId !== null) {
      dto.Id = this.editId;
      apiCall = this.lenderService.update(dto)
        .then(() => { this.toast.success('Lender updated successfully.'); });
    } else {
      apiCall = this.lenderService.create(dto)
        .then(() => { this.toast.success('Lender created successfully.'); });
    }

    apiCall
      .then(() => this.router.navigate(['/dashboard/lenders']))
      .catch(() => this.toast.error('Failed to save lender.'))
      .finally(() => this.loader.hide());
  }
}
