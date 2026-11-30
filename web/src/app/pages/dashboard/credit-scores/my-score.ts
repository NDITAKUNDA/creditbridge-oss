import { Component, inject, OnInit, signal } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { RouterLink, ActivatedRoute } from '@angular/router';
import { CreditScoreService } from '../../../services/credit-score-service';
import { UserService } from '../../../services/user-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { CreditScoreDto } from '../../../contracts/credit-scores/CreditScoreDto';
import { MlCrossCheckDto } from '../../../contracts/credit-scores/MlCrossCheckDto';
import { UserDto } from '../../../contracts/users/UserDto';
import { UserSessionInfoDto } from '../../../contracts/auth/UserSessionInfoDto';

@Component({
  selector: 'app-my-score',
  imports: [CommonModule, FormsModule, RouterLink, DatePipe],
  templateUrl: './my-score.html',
  styles: [],
})
export class MyScore implements OnInit {
  private creditScoreService = inject(CreditScoreService);
  private userService = inject(UserService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  private route = inject(ActivatedRoute);

  score: CreditScoreDto | null = null;
  // A signal so the panel renders when the request resolves (the app is zoneless).
  crossCheck = signal<MlCrossCheckDto | null>(null);
  userId = 0;
  noScore = false;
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
    this.noScore = false;
    this.score = null;
    this.crossCheck.set(null);
    this.creditScoreService.getCurrent(this.userId)
      .then(score => {
        this.score = score;
        this.loadCrossCheck();
      })
      .catch((err: unknown) => {
        const status = (err as { status?: number })?.status;
        if (status === 404) {
          this.noScore = true;
        } else {
          this.toast.error('Failed to load credit score.');
        }
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  /** Optional panel: failures are ignored so the main score still shows. */
  loadCrossCheck() {
    const requestedFor = this.userId;
    this.creditScoreService.getMlCrossCheck(requestedFor)
      .then(result => { if (this.userId === requestedFor) this.crossCheck.set(result); })
      .catch(() => this.crossCheck.set(null));
  }

  agrees(c: MlCrossCheckDto): boolean {
    return Math.abs(c.DifferencePoints) <= 50;
  }

  onUserChange() {
    this.load();
  }

  selectedUserName(): string {
    const u = this.allUsers.find(x => x.Id === this.userId);
    return u ? `${u.FirstName} ${u.LastName}` : '';
  }

  getTierClass(score: number): string {
    if (score < 300) return 'bg-red-100 text-red-800';
    if (score < 500) return 'bg-orange-100 text-orange-800';
    if (score < 650) return 'bg-yellow-100 text-yellow-800';
    if (score < 800) return 'bg-blue-100 text-blue-800';
    return 'bg-green-100 text-green-800';
  }

  getTierLabel(score: number): string {
    if (score < 300) return 'Poor';
    if (score < 500) return 'Fair';
    if (score < 650) return 'Good';
    if (score < 800) return 'Very Good';
    return 'Excellent';
  }

  calculate() {
    this.loader.show();
    this.creditScoreService.calculate()
      .then(() => {
        this.toast.success('Credit score calculated.');
        return this.load();
      })
      .catch(() => {
        this.toast.error('Failed to calculate credit score.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  refresh() {
    this.loader.show();
    this.creditScoreService.refresh(this.userId)
      .then(() => {
        this.toast.success('Credit score refreshed.');
        return this.load();
      })
      .catch(() => {
        this.toast.error('Failed to refresh credit score.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  downloadReport() {
    this.loader.show();
    this.creditScoreService.downloadReport(this.userId)
      .then(blob => {
        const url = window.URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `credit-report-${this.userId}.pdf`;
        a.click();
        window.URL.revokeObjectURL(url);
        this.toast.success('Report downloaded.');
      })
      .catch(() => {
        this.toast.error('Failed to download report.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }
}
