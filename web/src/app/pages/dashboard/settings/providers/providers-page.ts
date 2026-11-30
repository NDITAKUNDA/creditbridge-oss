import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ProviderService } from '../../../../services/provider-service';
import { LoadingService } from '../../../../services/loading-service';
import { ToastService } from '../../../../services/toast-service';
import { ProviderDto } from '../../../../contracts/providers/ProviderDto';
import { ManipulateProviderDto } from '../../../../contracts/providers/ManipulateProviderDto';
import { Pagination } from '../../../../shared/pagination/pagination';

@Component({
  selector: 'app-providers-page',
  imports: [CommonModule, FormsModule, Pagination],
  templateUrl: './providers-page.html',
  styles: [],
})
export class ProvidersPage implements OnInit {
  private providerService = inject(ProviderService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  providers: ProviderDto[] = [];
  search = '';
  page = 1;
  pageSize = 10;
  totalRecords = 0;
  private searchTimer: ReturnType<typeof setTimeout> | null = null;

  showForm = false;
  editId: number | null = null;
  formName = '';
  formType = 0;
  formCountry = '';
  formSmsPattern: string | null = null;
  formTransactionCodePattern: string | null = null;
  formIcon: string | null = null;
  formColor = '#000000';
  formIsActive = true;

  ngOnInit() {
    this.load();
  }

  load() {
    this.loader.show();
    this.providerService.getAll(this.page, this.pageSize, this.search || undefined)
      .then(result => {
        this.providers = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load providers.');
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

  openCreate() {
    this.editId = null;
    this.formName = '';
    this.formType = 0;
    this.formCountry = '';
    this.formSmsPattern = null;
    this.formTransactionCodePattern = null;
    this.formIcon = null;
    this.formColor = '#000000';
    this.formIsActive = true;
    this.showForm = true;
  }

  openEdit(provider: ProviderDto) {
    this.editId = provider.Id;
    this.formName = provider.Name;
    this.formType = typeof provider.Type === 'number' ? provider.Type : 0;
    this.formCountry = provider.Country;
    this.formSmsPattern = provider.SmsPattern;
    this.formTransactionCodePattern = provider.TransactionCodePattern;
    this.formIcon = provider.Icon;
    this.formColor = provider.Color;
    this.formIsActive = provider.IsActive;
    this.showForm = true;
  }

  cancelForm() {
    this.showForm = false;
    this.editId = null;
  }

  saveForm() {
    if (!this.formName || !this.formCountry) {
      this.toast.error('Name and Country are required.');
      return;
    }
    const dto: ManipulateProviderDto = {
      Name: this.formName,
      Type: this.formType,
      Country: this.formCountry,
      SmsPattern: this.formSmsPattern,
      TransactionCodePattern: this.formTransactionCodePattern,
      Icon: this.formIcon,
      Color: this.formColor,
      IsActive: this.formIsActive,
    };
    this.loader.show();

    let apiCall: Promise<unknown>;
    if (this.editId !== null) {
      dto.Id = this.editId;
      apiCall = this.providerService.update(dto)
        .then(() => { this.toast.success('Provider updated.'); });
    } else {
      apiCall = this.providerService.create(dto)
        .then(() => { this.toast.success('Provider created.'); });
    }

    apiCall
      .then(() => {
        this.showForm = false;
        this.editId = null;
        return this.load();
      })
      .catch(() => {
        this.toast.error('Failed to save provider.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  confirmDelete(id: number) {
    if (confirm('Are you sure you want to delete this provider?')) {
      this.loader.show();
      this.providerService.delete(id)
        .then(() => {
          this.toast.success('Provider deleted.');
          return this.load();
        })
        .catch(() => {
          this.toast.error('Failed to delete provider.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }
}
