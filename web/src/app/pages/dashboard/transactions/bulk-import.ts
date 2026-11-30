import { Component, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { TransactionService } from '../../../services/transaction-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { ManipulateTransactionDto } from '../../../contracts/transactions/ManipulateTransactionDto';

@Component({
  selector: 'app-bulk-import',
  imports: [CommonModule, FormsModule],
  templateUrl: './bulk-import.html',
  styles: [],
})
export class BulkImport {
  private transactionService = inject(TransactionService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);

  jsonInput = '';
  parseError = '';
  parsedData: ManipulateTransactionDto[] = [];
  previewRows: ManipulateTransactionDto[] = [];
  isPreviewed = false;

  preview() {
    this.parseError = '';
    this.parsedData = [];
    this.previewRows = [];
    this.isPreviewed = false;

    try {
      const parsed = JSON.parse(this.jsonInput);
      if (!Array.isArray(parsed)) {
        this.parseError = 'Input must be a JSON array.';
        return;
      }
      this.parsedData = parsed as ManipulateTransactionDto[];
      this.previewRows = this.parsedData.slice(0, 5);
      this.isPreviewed = true;
    } catch (e) {
      this.parseError = 'Invalid JSON: ' + (e instanceof Error ? e.message : String(e));
    }
  }

  importData() {
    if (!this.parsedData.length) {
      this.toast.error('No data to import. Please preview first.');
      return;
    }

    this.loader.show();
    this.transactionService.bulkImport(this.parsedData)
      .then(result => {
        this.toast.success('Imported: ' + (result?.Imported ?? this.parsedData.length) + ' transactions.');
        this.jsonInput = '';
        this.parsedData = [];
        this.previewRows = [];
        this.isPreviewed = false;
      })
      .catch(() => {
        this.toast.error('Failed to import transactions.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
