import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { TransactionService } from '../../../services/transaction-service';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { TransactionStatisticsDto } from '../../../contracts/transactions/TransactionStatisticsDto';
import { UserDto } from '../../../contracts/users/UserDto';
import { UserSessionInfoDto } from '../../../contracts/auth/UserSessionInfoDto';

@Component({
  selector: 'app-transaction-statistics',
  imports: [CommonModule, FormsModule],
  templateUrl: './transaction-statistics.html',
  styles: [],
})
export class TransactionStatistics implements OnInit {
  private transactionService = inject(TransactionService);
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  userId = 0;
  months = 6;
  stats: TransactionStatisticsDto | null = null;
  allUsers: UserDto[] = [];

  ngOnInit() {
    const session = UserSessionInfoDto.RetrieveData();
    if (session) this.userId = session.Id;
    this.loadAllUsers();
  }

  loadAllUsers() {
    return this.userService.getAll(1, 500, undefined, undefined, undefined)
      .then(result => { this.allUsers = result.Data; })
      .catch(() => { /* silently ignore */ });
  }

  load() {
    if (!this.userId) {
      this.toast.error('Please select a user.');
      return;
    }
    this.loader.show();
    this.transactionService.getStatistics(this.userId, this.months)
      .then(stats => {
        this.stats = stats;
      })
      .catch(() => {
        this.toast.error('Failed to load transaction statistics.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
