import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { CurrencyService } from '../../../../services/currency-service';
import { LoadingService } from '../../../../services/loading-service';
import { ToastService } from '../../../../services/toast-service';
import { CurrencyDto } from '../../../../contracts/currencies/CurrencyDto';
import { ManipulateCurrencyDto } from '../../../../contracts/currencies/ManipulateCurrencyDto';
import { Pagination } from '../../../../shared/pagination/pagination';

@Component({
  selector: 'app-currencies-page',
  imports: [CommonModule, FormsModule, DatePipe, Pagination],
  templateUrl: './currencies-page.html',
  styles: [],
})
export class CurrenciesPage implements OnInit {
  private currencyService = inject(CurrencyService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  currencies: CurrencyDto[] = [];
  search = '';
  page = 1;
  pageSize = 10;
  totalRecords = 0;
  private searchTimer: ReturnType<typeof setTimeout> | null = null;

  showForm = false;
  editId: number | null = null;
  formName = '';
  formCode = '';
  formIsActive = true;

  ngOnInit() {
    this.load();
  }

  load() {
    this.loader.show();
    this.currencyService.getAll(this.page, this.pageSize, this.search || undefined)
      .then(result => {
        this.currencies = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load currencies.');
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
    this.formCode = '';
    this.formIsActive = true;
    this.showForm = true;
  }

  openEdit(currency: CurrencyDto) {
    this.editId = currency.Id;
    this.formName = currency.Name;
    this.formCode = currency.Code;
    this.formIsActive = true;
    this.showForm = true;
  }

  cancelForm() {
    this.showForm = false;
    this.editId = null;
  }

  saveForm() {
    if (!this.formName || !this.formCode) {
      this.toast.error('Name and Code are required.');
      return;
    }
    const dto: ManipulateCurrencyDto = {
      Name: this.formName,
      Code: this.formCode,
      IsActive: this.formIsActive,
    };
    this.loader.show();

    let apiCall: Promise<unknown>;
    if (this.editId !== null) {
      dto.Id = this.editId;
      apiCall = this.currencyService.update(dto)
        .then(() => { this.toast.success('Currency updated.'); });
    } else {
      apiCall = this.currencyService.create(dto)
        .then(() => { this.toast.success('Currency created.'); });
    }

    apiCall
      .then(() => {
        this.showForm = false;
        this.editId = null;
        return this.load();
      })
      .catch(() => {
        this.toast.error('Failed to save currency.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  confirmDelete(id: number) {
    if (confirm('Are you sure you want to delete this currency?')) {
      this.loader.show();
      this.currencyService.delete(id)
        .then(() => {
          this.toast.success('Currency deleted.');
          return this.load();
        })
        .catch(() => {
          this.toast.error('Failed to delete currency.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }
}
