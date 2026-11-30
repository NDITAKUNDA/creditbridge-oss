import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, ActivatedRoute } from '@angular/router';
import { TransactionService } from '../../../services/transaction-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { ManipulateTransactionDto } from '../../../contracts/transactions/ManipulateTransactionDto';

@Component({
  selector: 'app-transaction-form',
  imports: [CommonModule, FormsModule],
  templateUrl: './transaction-form.html',
  styles: [],
})
export class TransactionForm implements OnInit {
  private transactionService = inject(TransactionService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);
  private route = inject(ActivatedRoute);

  editId: number | null = null;
  isEditMode = false;

  providerId = 0;
  amount = 0;
  currencyId = 0;
  date = '';
  receiverName: string | null = null;
  receiverPhone: string | null = null;
  referenceNumber: string | null = null;
  accountNumber: string | null = null;
  balance = 0;
  type = 0;
  category = 0;
  merchantCategoryCode = 0;
  direction = 0;
  isRecurring = false;
  latitude: number | null = null;
  longitude: number | null = null;
  externalTransactionId: string | null = null;
  merchantName: string | null = null;
  rawMessage: string | null = null;

  ngOnInit() {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (idParam) {
      this.editId = +idParam;
      this.isEditMode = true;
      this.loadTransaction(this.editId);
    }
  }

  loadTransaction(id: number) {
    this.loader.show();
    this.transactionService.getDetail(id)
      .then(tx => {
        this.providerId = tx.ProviderId;
        this.amount = tx.Amount;
        this.currencyId = tx.CurrencyId;
        this.date = tx.Date ? tx.Date.substring(0, 10) : '';
        this.receiverName = tx.ReceiverName;
        this.receiverPhone = tx.ReceiverPhone;
        this.referenceNumber = tx.ReferenceNumber;
        this.accountNumber = tx.AccountNumber;
        this.balance = tx.Balance;
        this.type = typeof tx.Type === 'number' ? tx.Type : 0;
        this.category = typeof tx.Category === 'number' ? tx.Category : 0;
        this.merchantCategoryCode = typeof tx.MerchantCategoryCode === 'number' ? tx.MerchantCategoryCode : 0;
        this.direction = typeof tx.Direction === 'number' ? tx.Direction : 0;
        this.isRecurring = tx.IsRecurring;
        this.latitude = tx.Latitude;
        this.longitude = tx.Longitude;
        this.externalTransactionId = tx.ExternalTransactionId;
        this.merchantName = tx.MerchantName;
        this.rawMessage = tx.RawMessage;
      })
      .catch(() => {
        this.toast.error('Failed to load transaction details.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  submit() {
    const dto: ManipulateTransactionDto = {
      ProviderId: this.providerId,
      Amount: this.amount,
      CurrencyId: this.currencyId,
      Date: this.date,
      ReceiverName: this.receiverName,
      ReceiverPhone: this.receiverPhone,
      ReferenceNumber: this.referenceNumber,
      AccountNumber: this.accountNumber,
      Balance: this.balance,
      Type: this.type,
      Category: this.category,
      MerchantCategoryCode: this.merchantCategoryCode,
      Direction: this.direction,
      IsRecurring: this.isRecurring,
      Latitude: this.latitude,
      Longitude: this.longitude,
      ExternalTransactionId: this.externalTransactionId,
      MerchantName: this.merchantName,
      RawMessage: this.rawMessage,
    };

    this.loader.show();

    let apiCall: Promise<unknown>;
    if (this.isEditMode && this.editId !== null) {
      dto.Id = this.editId;
      apiCall = this.transactionService.update(dto)
        .then(() => { this.toast.success('Transaction updated successfully.'); });
    } else {
      apiCall = this.transactionService.create(dto)
        .then(() => { this.toast.success('Transaction created successfully.'); });
    }

    apiCall
      .then(() => this.router.navigate(['/dashboard/transactions']))
      .catch(() => this.toast.error('Failed to save transaction.'))
      .finally(() => this.loader.hide());
  }
}
