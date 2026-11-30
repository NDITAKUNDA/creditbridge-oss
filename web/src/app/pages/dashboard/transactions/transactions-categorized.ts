import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { TransactionService } from '../../../services/transaction-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { TransactionDto } from '../../../contracts/transactions/TransactionDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-transactions-categorized',
  imports: [CommonModule, FormsModule, Pagination, DatePipe],
  templateUrl: './transactions-categorized.html',
  styles: [],
})
export class TransactionsCategorized implements OnInit {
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
    this.transactionService.getCategorized(this.page, this.pageSize, this.search || undefined)
      .then(result => {
        this.transactions = result.Data;
        this.totalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.toast.error('Failed to load categorized transactions.');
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
}
