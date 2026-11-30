import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe, DecimalPipe, PercentPipe } from '@angular/common';
import { Router, ActivatedRoute, RouterLink } from '@angular/router';
import { UserService } from '../../../services/user-service';
import { CreditScoreService } from '../../../services/credit-score-service';
import { ReportingService } from '../../../services/reporting-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { UserDto } from '../../../contracts/users/UserDto';
import { CreditScoreDto } from '../../../contracts/credit-scores/CreditScoreDto';
import { ScoreExplanationDto } from '../../../contracts/credit-scores/ScoreExplanationDto';
import { CreditScoreInsightsDto } from '../../../contracts/credit-scores/CreditScoreInsightsDto';
import { RiskProfileDto } from '../../../contracts/reporting/RiskProfileDto';
import { LoanEligibilityDto } from '../../../contracts/reporting/LoanEligibilityDto';
import { Globals } from '../../../../globals';

@Component({
  selector: 'app-user-detail',
  imports: [CommonModule, RouterLink, DatePipe, DecimalPipe, PercentPipe],
  templateUrl: './user-detail.html',
  styles: [],
})
export class UserDetail implements OnInit {
  private userService = inject(UserService);
  private creditScoreService = inject(CreditScoreService);
  private reportingService = inject(ReportingService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);
  private route = inject(ActivatedRoute);

  user: UserDto | null = null;
  score: CreditScoreDto | null = null;
  scores: CreditScoreDto[] = [];
  insights: CreditScoreInsightsDto | null = null;
  explanation: ScoreExplanationDto | null = null;
  riskProfile: RiskProfileDto | null = null;
  loanEligibility: LoanEligibilityDto | null = null;

  userId = 0;
  noScore = false;
  imageError = false;
  profileImageUrl = '';

  activeTab: 'profile' | 'score' | 'history' | 'insights' | 'risk' | 'eligibility' | 'explanation' = 'profile';

  readonly tabs: { key: 'profile' | 'score' | 'history' | 'insights' | 'risk' | 'eligibility' | 'explanation'; label: string }[] = [
    { key: 'profile',     label: 'Profile' },
    { key: 'score',       label: 'Credit Score' },
    { key: 'history',     label: 'Score History' },
    { key: 'insights',    label: 'Insights' },
    { key: 'risk',        label: 'Risk Profile' },
    { key: 'eligibility', label: 'Loan Eligibility' },
    { key: 'explanation', label: 'Explanation' },
  ];

  loadingRisk = false;
  loadingEligibility = false;
  loadingExplanation = false;
  loadingHistory = false;
  loadingInsights = false;
  historyLoaded = false;
  insightsLoaded = false;

  ngOnInit() {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (idParam) {
      this.userId = +idParam;
      this.load();
    }
  }

  load() {
    this.loader.show();
    this.userService.getDetail(this.userId)
      .then(user => {
        this.user = user;
        this.profileImageUrl = `${Globals.serviceUrl}users/${this.userId}/profile-image`;
        return this.loadScore();
      })
      .catch(() => {
        this.toast.error('Failed to load user details.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  loadScore() {
    this.noScore = false;
    return this.creditScoreService.getCurrent(this.userId)
      .then(score => {
        this.score = score;
      })
      .catch((err: unknown) => {
        const status = (err as { status?: number })?.status;
        if (status === 404) this.noScore = true;
      });
  }

  switchTab(tab: typeof this.activeTab) {
    this.activeTab = tab;
    if (tab === 'history' && !this.historyLoaded) this.loadScoreHistory();
    if (tab === 'insights' && !this.insightsLoaded) this.loadInsights();
    if (tab === 'risk' && !this.riskProfile) this.loadRiskProfile();
    if (tab === 'eligibility' && !this.loanEligibility) this.loadLoanEligibility();
    if (tab === 'explanation' && !this.explanation) this.loadExplanation();
  }

  loadScoreHistory() {
    this.loadingHistory = true;
    this.creditScoreService.getHistory(this.userId)
      .then(scores => {
        this.scores = scores;
        this.historyLoaded = true;
      })
      .catch(() => {
        this.toast.error('Could not load score history.');
      })
      .finally(() => {
        this.loadingHistory = false;
      });
  }

  loadInsights() {
    this.loadingInsights = true;
    this.creditScoreService.getInsights(this.userId)
      .then(insights => {
        this.insights = insights;
        this.insightsLoaded = true;
      })
      .catch(() => {
        this.toast.error('Could not load score insights.');
      })
      .finally(() => {
        this.loadingInsights = false;
      });
  }

  loadRiskProfile() {
    this.loadingRisk = true;
    this.reportingService.getRiskProfile(this.userId)
      .then(profile => {
        this.riskProfile = profile;
      })
      .catch(() => {
        this.toast.error('Could not load risk profile.');
      })
      .finally(() => {
        this.loadingRisk = false;
      });
  }

  loadLoanEligibility() {
    this.loadingEligibility = true;
    this.reportingService.getLoanEligibility(this.userId)
      .then(eligibility => {
        this.loanEligibility = eligibility;
      })
      .catch(() => {
        this.toast.error('Could not load loan eligibility.');
      })
      .finally(() => {
        this.loadingEligibility = false;
      });
  }

  loadExplanation() {
    this.loadingExplanation = true;
    this.creditScoreService.explain(this.userId)
      .then(explanation => {
        this.explanation = explanation;
      })
      .catch(() => {
        this.toast.error('Could not load score explanation.');
      })
      .finally(() => {
        this.loadingExplanation = false;
      });
  }

  calculate() {
    this.loader.show();
    this.creditScoreService.calculate()
      .then(() => {
        this.toast.success('Credit score calculated.');
        return this.loadScore();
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
        return this.loadScore();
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

  exportData() {
    this.loader.show();
    this.userService.exportData(this.userId)
      .then(data => {
        const json = JSON.stringify(data, null, 2);
        const blob = new Blob([json], { type: 'application/json' });
        const url = window.URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `user-${this.userId}-data.json`;
        a.click();
        window.URL.revokeObjectURL(url);
        this.toast.success('Data exported successfully.');
      })
      .catch(() => {
        this.toast.error('Failed to export data.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  confirmDelete() {
    if (confirm('Are you sure you want to delete this user?')) {
      this.loader.show();
      this.userService.delete(this.userId)
        .then(() => {
          this.toast.success('User deleted.');
          this.router.navigate(['/dashboard/users']);
        })
        .catch(() => {
          this.toast.error('Failed to delete user.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }

  getInitial(): string {
    return this.user?.FirstName?.[0]?.toUpperCase() ?? '?';
  }

  getTierLabel(score: number): string {
    if (score >= 800) return 'Excellent';
    if (score >= 650) return 'Very Good';
    if (score >= 500) return 'Good';
    if (score >= 300) return 'Fair';
    return 'Poor';
  }

  getTierClass(score: number): string {
    if (score >= 800) return 'bg-green-100 text-green-800';
    if (score >= 650) return 'bg-blue-100 text-blue-800';
    if (score >= 500) return 'bg-yellow-100 text-yellow-800';
    if (score >= 300) return 'bg-orange-100 text-orange-800';
    return 'bg-red-100 text-red-800';
  }

  getInsightsTierClass(tier: string): string {
    const t = tier?.toLowerCase();
    if (t === 'poor') return 'bg-red-100 text-red-800';
    if (t === 'fair') return 'bg-orange-100 text-orange-800';
    if (t === 'good') return 'bg-yellow-100 text-yellow-800';
    if (t === 'very good') return 'bg-blue-100 text-blue-800';
    if (t === 'excellent') return 'bg-green-100 text-green-800';
    return 'bg-gray-100 text-gray-700';
  }

  getKycLabel(status: number): string {
    switch (status) {
      case 1: return 'Pending';
      case 2: return 'Verified';
      case 3: return 'Rejected';
      default: return 'Unverified';
    }
  }

  getKycClass(status: number): string {
    switch (status) {
      case 2: return 'bg-green-100 text-green-800';
      case 1: return 'bg-yellow-100 text-yellow-800';
      case 3: return 'bg-red-100 text-red-800';
      default: return 'bg-gray-100 text-gray-500';
    }
  }

  getRiskBandClass(band: string): string {
    switch (band) {
      case 'Low': return 'bg-green-100 text-green-800';
      case 'Low-Medium': return 'bg-blue-100 text-blue-800';
      case 'Medium': return 'bg-yellow-100 text-yellow-800';
      case 'High': return 'bg-orange-100 text-orange-800';
      default: return 'bg-red-100 text-red-800';
    }
  }

  getImpactClass(impact: string): string {
    switch (impact) {
      case 'positive': return 'text-green-600';
      case 'negative': return 'text-red-600';
      default: return 'text-gray-500';
    }
  }

  getConsistencyClass(c: string): string {
    switch (c) {
      case 'High': return 'bg-green-100 text-green-800';
      case 'Medium': return 'bg-yellow-100 text-yellow-800';
      default: return 'bg-red-100 text-red-800';
    }
  }
}
