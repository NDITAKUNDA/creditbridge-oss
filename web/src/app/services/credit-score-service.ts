import { HttpClient, HttpHeaders } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { CreditScoreDto } from '../contracts/credit-scores/CreditScoreDto';
import { CreditScoreFactorDto } from '../contracts/credit-scores/CreditScoreFactorDto';
import { CreditScoreInsightsDto } from '../contracts/credit-scores/CreditScoreInsightsDto';
import { ScoreExplanationDto } from '../contracts/credit-scores/ScoreExplanationDto';
import { MlCrossCheckDto } from '../contracts/credit-scores/MlCrossCheckDto';

@Injectable({
  providedIn: 'root',
})
export class CreditScoreService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  calculate(): Promise<CreditScoreDto> {
    return firstValueFrom(this.http.post<CreditScoreDto>(
      Globals.serviceUrl + 'credit-scores/calculate', null,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getCurrent(userId: number): Promise<CreditScoreDto> {
    return firstValueFrom(this.http.get<CreditScoreDto>(
      Globals.serviceUrl + `credit-scores/${userId}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  /** Rule-based score vs. the ML.NET model's prediction on the user's current transactions. */
  getMlCrossCheck(userId: number): Promise<MlCrossCheckDto> {
    return firstValueFrom(this.http.get<MlCrossCheckDto>(
      Globals.serviceUrl + `credit-scores/${userId}/ml-crosscheck`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getHistory(userId: number): Promise<CreditScoreDto[]> {
    return firstValueFrom(this.http.get<CreditScoreDto[]>(
      Globals.serviceUrl + `credit-scores/${userId}/history`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getFactors(userId: number): Promise<CreditScoreFactorDto[]> {
    return firstValueFrom(this.http.get<CreditScoreFactorDto[]>(
      Globals.serviceUrl + `credit-scores/${userId}/factors`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  refresh(userId: number): Promise<CreditScoreDto> {
    return firstValueFrom(this.http.post<CreditScoreDto>(
      Globals.serviceUrl + `credit-scores/${userId}/refresh`, null,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getInsights(userId: number): Promise<CreditScoreInsightsDto> {
    return firstValueFrom(this.http.get<CreditScoreInsightsDto>(
      Globals.serviceUrl + `credit-scores/${userId}/insights`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  downloadReport(userId: number): Promise<Blob> {
    return firstValueFrom(this.http.get(
      Globals.serviceUrl + `credit-scores/${userId}/report`,
      { headers: new HttpHeaders({ 'Accept': 'application/pdf' }), responseType: 'blob', withCredentials: true }
    ));
  }

  explain(userId: number): Promise<ScoreExplanationDto> {
    return firstValueFrom(this.http.get<ScoreExplanationDto>(
      Globals.serviceUrl + `credit-scores/${userId}/explain`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getFormula(): Promise<unknown> {
    return firstValueFrom(this.http.get(
      Globals.serviceUrl + 'credit-scores/formula',
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }
}
