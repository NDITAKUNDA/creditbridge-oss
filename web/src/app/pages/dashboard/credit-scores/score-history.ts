import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { CreditScoreService } from '../../../services/credit-score-service';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreditScoreDto } from '../../../contracts/credit-scores/CreditScoreDto';
import { UserDto } from '../../../contracts/users/UserDto';
import { UserSessionInfoDto } from '../../../contracts/auth/UserSessionInfoDto';

@Component({
  selector: 'app-score-history',
  imports: [CommonModule, FormsModule, DatePipe],
  templateUrl: './score-history.html',
  styles: [],
})
export class ScoreHistory implements OnInit {
  private creditScoreService = inject(CreditScoreService);
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  private route = inject(ActivatedRoute);

  scores: CreditScoreDto[] = [];
  userId = 0;
  allUsers: UserDto[] = [];

  ngOnInit() {
    const qp = this.route.snapshot.queryParamMap.get('userId');
    if (qp) {
      this.userId = +qp;
    } else {
      const session = UserSessionInfoDto.RetrieveData();
      if (session) this.userId = session.Id;
    }
    this.loadAllUsers();
    if (this.userId) this.load();
  }

  loadAllUsers() {
    return this.userService.getAll(1, 500, undefined, undefined, undefined)
      .then(result => { this.allUsers = result.Data; })
      .catch(() => { /* silently ignore */ });
  }

  load() {
    if (!this.userId) return;
    this.loader.show();
    this.scores = [];
    this.creditScoreService.getHistory(this.userId)
      .then(scores => {
        this.scores = scores;
      })
      .catch(() => {
        this.toast.error('Failed to load score history.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  onUserChange() {
    this.load();
  }

  getTierLabel(score: number): string {
    if (score < 300) return 'Poor';
    if (score < 500) return 'Fair';
    if (score < 650) return 'Good';
    if (score < 800) return 'Very Good';
    return 'Excellent';
  }

  getTierClass(score: number): string {
    if (score < 300) return 'bg-red-100 text-red-800';
    if (score < 500) return 'bg-orange-100 text-orange-800';
    if (score < 650) return 'bg-yellow-100 text-yellow-800';
    if (score < 800) return 'bg-blue-100 text-blue-800';
    return 'bg-green-100 text-green-800';
  }
}
