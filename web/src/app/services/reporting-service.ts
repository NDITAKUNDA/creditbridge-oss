import { HttpClient, HttpHeaders } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { RiskProfileDto } from '../contracts/reporting/RiskProfileDto';
import { LoanEligibilityDto } from '../contracts/reporting/LoanEligibilityDto';
import { BehaviorReportDto } from '../contracts/reporting/BehaviorReportDto';

@Injectable({
  providedIn: 'root',
})
export class ReportingService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });
  private http = inject(HttpClient);

  getRiskProfile(userId: number): Promise<RiskProfileDto> {
    return firstValueFrom(this.http.get<RiskProfileDto>(
      Globals.serviceUrl + `reporting/${userId}/risk-profile`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getLoanEligibility(userId: number): Promise<LoanEligibilityDto> {
    return firstValueFrom(this.http.get<LoanEligibilityDto>(
      Globals.serviceUrl + `reporting/${userId}/loan-eligibility`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getBehaviorReport(userId: number): Promise<BehaviorReportDto> {
    return firstValueFrom(this.http.get<BehaviorReportDto>(
      Globals.serviceUrl + `reporting/${userId}/behavior`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }
}
