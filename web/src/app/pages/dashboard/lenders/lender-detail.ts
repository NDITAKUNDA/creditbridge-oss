import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe, DecimalPipe, PercentPipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, ActivatedRoute, RouterLink } from '@angular/router';
import { LenderService } from '../../../services/lender-service';
import { UserService } from '../../../services/user-service';
import { ReportingService } from '../../../services/reporting-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { LenderDto } from '../../../contracts/lenders/LenderDto';
import { LenderUserDto } from '../../../contracts/lenders/LenderUserDto';
import { AuditLogDto } from '../../../contracts/admin/AuditLogDto';
import { UserDto } from '../../../contracts/users/UserDto';
import { RiskProfileDto } from '../../../contracts/reporting/RiskProfileDto';
import { Pagination } from '../../../shared/pagination/pagination';

@Component({
  selector: 'app-lender-detail',
  imports: [
    CommonModule,
    FormsModule,
    RouterLink,
    DatePipe,
    DecimalPipe,
    PercentPipe,
    Pagination
  ],
  templateUrl: './lender-detail.html',
  styles: [],
})
export class LenderDetail implements OnInit {
  private lenderService = inject(LenderService);
  private userService = inject(UserService);
  private reportingService = inject(ReportingService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);
  router = inject(Router);
  private route = inject(ActivatedRoute);

  lender: LenderDto | null = null;
  lenderId = 0;
  activeTab: 'users' | 'inquiries' | 'risk' = 'users';

  assignedUsers: LenderUserDto[] = [];
  allUsers: UserDto[] = [];
  usersPage = 1;
  usersPageSize = 10;
  usersTotalRecords = 0;
  assignUserId = 0;

  inquiries: AuditLogDto[] = [];
  inquiriesPage = 1;
  inquiriesPageSize = 10;
  inquiriesTotalRecords = 0;

  riskProfiles: { userId: number; name: string; profile: RiskProfileDto | null; error: boolean }[] = [];
  loadingRisk = false;
  riskProfilesLoaded = false;

  ngOnInit() {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (idParam) {
      this.lenderId = +idParam;
      this.load();
    }
  }

  load() {
    this.loader.show();
    Promise.all([
      this.lenderService.getDetail(this.lenderId),
      this.loadUsers(),
      this.loadInquiries(),
      this.loadAllUsers(),
    ])
      .then(([lender]) => {
        this.lender = lender;
      })
      .catch(() => {
        this.toast.error('Failed to load lender details.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  loadAllUsers() {
    return this.userService.getAll(1, 500, undefined, undefined, undefined)
      .then(result => { this.allUsers = result.Data; })
      .catch(() => { /* silently ignore */ });
  }

  loadUsers() {
    return this.lenderService.getUsers(this.lenderId, this.usersPage, this.usersPageSize)
      .then(result => {
        this.assignedUsers = result.Data;
        this.usersTotalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.assignedUsers = [];
      });
  }

  loadInquiries() {
    return this.lenderService.getCreditInquiries(this.lenderId, this.inquiriesPage, this.inquiriesPageSize)
      .then(result => {
        this.inquiries = result.Data;
        this.inquiriesTotalRecords = result.TotalRecords;
      })
      .catch(() => {
        this.inquiries = [];
      });
  }

  assignUser() {
    if (!this.assignUserId) {
      this.toast.error('Please select a user.');
      return;
    }
    this.loader.show();
    this.lenderService.assignUser(this.lenderId, this.assignUserId)
      .then(() => {
        this.toast.success('User assigned successfully.');
        this.assignUserId = 0;
        return this.loadUsers();
      })
      .catch(() => {
        this.toast.error('Failed to assign user.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  removeUser(userId: number) {
    if (confirm('Are you sure you want to remove this user from the lender?')) {
      this.loader.show();
      this.lenderService.removeUser(this.lenderId, userId)
        .then(() => {
          this.toast.success('User removed.');
          return this.loadUsers();
        })
        .catch(() => {
          this.toast.error('Failed to remove user.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }

  onUsersPageChange(p: number) { this.usersPage = p; this.loadUsers(); }
  onInquiriesPageChange(p: number) { this.inquiriesPage = p; this.loadInquiries(); }

  switchTab(tab: typeof this.activeTab) {
    this.activeTab = tab;
    if (tab === 'risk' && !this.riskProfilesLoaded) this.loadRiskProfiles();
  }

  loadRiskProfiles() {
    if (this.assignedUsers.length === 0) {
      this.riskProfilesLoaded = true;
      return;
    }
    this.loadingRisk = true;
    this.riskProfiles = this.assignedUsers.map(lu => ({
      userId: lu.UserId,
      name: lu.User ? `${lu.User.FirstName} ${lu.User.LastName}` : `User #${lu.UserId}`,
      profile: null,
      error: false,
    }));
    Promise.all(
      this.riskProfiles.map(entry =>
        this.reportingService.getRiskProfile(entry.userId)
          .then(profile => { entry.profile = profile; })
          .catch(() => { entry.error = true; })
      )
    ).then(() => {
      this.loadingRisk = false;
      this.riskProfilesLoaded = true;
    });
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
}
