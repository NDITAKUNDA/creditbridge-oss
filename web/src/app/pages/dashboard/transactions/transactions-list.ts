import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { TransactionService } from '../../../services/transaction-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { TransactionDto } from '../../../contracts/transactions/TransactionDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-transactions-list',
  imports: [CommonModule, FormsModule, RouterLink, Pagination, DatePipe],
  templateUrl: './transactions-list.html',
  styles: [],
})
export class TransactionsList implements OnInit {
  private transactionService = inject(TransactionService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);

  transactions: TransactionDto[] = [];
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
    this.transactionService.getAll(this.page, this.pageSize, this.search || undefined)
      .then(result => {
        this.transactions = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load transactions.');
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
    if (confirm('Are you sure you want to delete this transaction?')) {
      this.loader.show();
      this.transactionService.delete(id)
        .then(() => {
          this.toast.success('Transaction deleted successfully.');
          return this.load();
        })
        .catch(() => {
          this.toast.error('Failed to delete transaction.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }
}
