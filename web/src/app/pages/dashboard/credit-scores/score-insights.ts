import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { CreditScoreService } from '../../../services/credit-score-service';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreditScoreInsightsDto } from '../../../contracts/credit-scores/CreditScoreInsightsDto';
import { UserDto } from '../../../contracts/users/UserDto';
import { UserSessionInfoDto } from '../../../contracts/auth/UserSessionInfoDto';

@Component({
  selector: 'app-score-insights',
  imports: [CommonModule, FormsModule],
  templateUrl: './score-insights.html',
  styles: [],
})
export class ScoreInsights implements OnInit {
  private creditScoreService = inject(CreditScoreService);
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  private route = inject(ActivatedRoute);

  insights: CreditScoreInsightsDto | null = null;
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
    this.insights = null;
    this.creditScoreService.getInsights(this.userId)
      .then(insights => {
        this.insights = insights;
      })
      .catch(() => {
        this.toast.error('Failed to load credit score insights.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  onUserChange() {
    this.load();
  }

  getTierClass(tier: string): string {
    const t = tier?.toLowerCase();
    if (t === 'poor') return 'bg-red-100 text-red-800';
    if (t === 'fair') return 'bg-orange-100 text-orange-800';
    if (t === 'good') return 'bg-yellow-100 text-yellow-800';
    if (t === 'very good') return 'bg-blue-100 text-blue-800';
    if (t === 'excellent') return 'bg-green-100 text-green-800';
    return 'bg-gray-100 text-gray-700';
  }
}
