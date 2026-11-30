import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { LenderService } from '../../../services/lender-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { LenderDto } from '../../../contracts/lenders/LenderDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-lenders-list',
  imports: [CommonModule, FormsModule, RouterLink, Pagination],
  templateUrl: './lenders-list.html',
  styles: [],
})
export class LendersList implements OnInit {
  private lenderService = inject(LenderService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);

  lenders: LenderDto[] = [];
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
    this.lenderService.getAll(this.page, this.pageSize, this.search || undefined)
      .then(result => {
        this.lenders = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load lenders.');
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
    if (confirm('Are you sure you want to delete this lender?')) {
      this.loader.show();
      this.lenderService.delete(id)
        .then(() => {
          this.toast.success('Lender deleted successfully.');
          return this.load();
        })
        .catch(() => {
          this.toast.error('Failed to delete lender.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }
}
