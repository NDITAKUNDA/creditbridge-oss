import { Component, inject, OnInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ConsentService } from '../../../services/consent-service';
import { LoadingService } from '../../../services/loading-service';
import { ToastService } from '../../../services/toast-service';
import { UserConsentDto } from '../../../contracts/consent/UserConsentDto';
import { ManipulateUserConsentDto } from '../../../contracts/consent/ManipulateUserConsentDto';

@Component({
  selector: 'app-consent-page',
  imports: [CommonModule, FormsModule, DatePipe],
  templateUrl: './consent-page.html',
  styles: [],
})
export class ConsentPage implements OnInit {
  private consentService = inject(ConsentService);
  private loader = inject(LoadingService);
  private toast = inject(ToastService);

  consents: UserConsentDto[] = [];
  showGrantForm = false;

  grantLenderId = 0;
  grantConsentType = 0;
  grantExpiresAt = '';

  ngOnInit() {
    this.load();
  }

  load() {
    this.loader.show();
    this.consentService.getMyConsents()
      .then(consents => {
        this.consents = consents;
      })
      .catch(() => {
        this.toast.error('Failed to load consents.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  grantConsent() {
    if (!this.grantLenderId || !this.grantExpiresAt) {
      this.toast.error('Please fill in all required fields.');
      return;
    }
    const dto: ManipulateUserConsentDto = {
      LenderId: this.grantLenderId,
      ConsentType: this.grantConsentType,
      ExpiresAt: this.grantExpiresAt,
    };
    this.loader.show();
    this.consentService.grant(dto)
      .then(() => {
        this.toast.success('Consent granted successfully.');
        this.showGrantForm = false;
        this.grantLenderId = 0;
        this.grantConsentType = 0;
        this.grantExpiresAt = '';
        return this.load();
      })
      .catch(() => {
        this.toast.error('Failed to grant consent.');
      })
      .finally(() => {
        this.loader.hide();
      });
  }

  revokeConsent(consentId: number) {
    if (confirm('Are you sure you want to revoke this consent?')) {
      this.loader.show();
      this.consentService.revoke(consentId)
        .then(() => {
          this.toast.success('Consent revoked.');
          return this.load();
        })
        .catch(() => {
          this.toast.error('Failed to revoke consent.');
        })
        .finally(() => {
          this.loader.hide();
        });
    }
  }

  consentTypeLabel(type: string): string {
    const labels: Record<string, string> = {
      '0': 'Credit Score Access',
      '1': 'Transaction Data Access',
      '2': 'Full Profile Access',
      'CreditScoreAccess': 'Credit Score Access',
      'TransactionDataAccess': 'Transaction Data Access',
      'FullProfileAccess': 'Full Profile Access',
    };
    return labels[type] ?? type;
  }
}
