import { HttpClient, HttpHeaders } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { UserConsentDto } from '../contracts/consent/UserConsentDto';
import { ManipulateUserConsentDto } from '../contracts/consent/ManipulateUserConsentDto';

@Injectable({
  providedIn: 'root',
})
export class ConsentService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  grant(dto: ManipulateUserConsentDto): Promise<UserConsentDto> {
    return firstValueFrom(this.http.post<UserConsentDto>(
      Globals.serviceUrl + 'consent/grant', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getMyConsents(): Promise<UserConsentDto[]> {
    return firstValueFrom(this.http.get<UserConsentDto[]>(
      Globals.serviceUrl + 'consent/my-consents',
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getByUser(userId: number): Promise<UserConsentDto[]> {
    return firstValueFrom(this.http.get<UserConsentDto[]>(
      Globals.serviceUrl + `consent/${userId}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  revoke(consentId: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `consent/${consentId}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }
}
