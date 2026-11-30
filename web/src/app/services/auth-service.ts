import { ChangePasswordDto } from './../contracts/auth/ChangePasswordDto';
import { UserSessionInfoDto } from './../contracts/auth/UserSessionInfoDto';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { LoginDto } from '../contracts/auth/LoginDto';
import { ResetPasswordDto } from '../contracts/auth/ResetPasswordDto';

@Injectable({
  providedIn: 'root',
})
export class AuthService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  login(login: LoginDto): Promise<UserSessionInfoDto> {
    return firstValueFrom(this.http.post<UserSessionInfoDto>(
      Globals.serviceUrl + 'auth/login', JSON.stringify(login),
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getCurrentUser(): Promise<UserSessionInfoDto> {
    return firstValueFrom(this.http.get<UserSessionInfoDto>(
      Globals.serviceUrl + 'auth/current-user',
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  logout(): Promise<void> {
    return firstValueFrom(this.http.post<void>(
      Globals.serviceUrl + 'auth/logout', null,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  forgotPassword(email: string): Promise<void> {
    return firstValueFrom(this.http.post<void>(
      Globals.serviceUrl + 'auth/forgot-password', { Email: email },
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  changePassword(change: ChangePasswordDto): Promise<void> {
    return firstValueFrom(this.http.post<void>(
      Globals.serviceUrl + 'auth/change-password', change,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  resetPassword(reset: ResetPasswordDto): Promise<void> {
    return firstValueFrom(this.http.post<void>(
      Globals.serviceUrl + 'auth/reset-password', reset,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }
}
