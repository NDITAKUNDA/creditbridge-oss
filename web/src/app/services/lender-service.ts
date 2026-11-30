import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { LenderDto } from '../contracts/lenders/LenderDto';
import { ManipulateLenderDto } from '../contracts/lenders/ManipulateLenderDto';
import { LenderUserDto } from '../contracts/lenders/LenderUserDto';
import { AuditLogDto } from '../contracts/admin/AuditLogDto';
import { CreditScoreDto } from '../contracts/credit-scores/CreditScoreDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class LenderService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getAll(page = 1, pageSize = 10, searchValue?: string): Promise<PagedDto<LenderDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    return firstValueFrom(this.http.get<PagedDto<LenderDto>>(
      Globals.serviceUrl + 'lenders/get-all',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getDetail(id: number): Promise<LenderDto> {
    return firstValueFrom(this.http.get<LenderDto>(
      Globals.serviceUrl + `lenders/get-detail/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  create(dto: ManipulateLenderDto): Promise<LenderDto> {
    return firstValueFrom(this.http.post<LenderDto>(
      Globals.serviceUrl + 'lenders/create', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  update(dto: ManipulateLenderDto): Promise<LenderDto> {
    return firstValueFrom(this.http.put<LenderDto>(
      Globals.serviceUrl + 'lenders/update', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  delete(id: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `lenders/delete/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  getCreditInquiries(id: number, page = 1, pageSize = 10): Promise<PagedDto<AuditLogDto>> {
    const params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    return firstValueFrom(this.http.get<PagedDto<AuditLogDto>>(
      Globals.serviceUrl + `lenders/${id}/credit-inquiries`,
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getUsers(id: number, page = 1, pageSize = 10): Promise<PagedDto<LenderUserDto>> {
    const params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    return firstValueFrom(this.http.get<PagedDto<LenderUserDto>>(
      Globals.serviceUrl + `lenders/${id}/users`,
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  assignUser(id: number, userId: number): Promise<LenderUserDto> {
    return firstValueFrom(this.http.post<LenderUserDto>(
      Globals.serviceUrl + `lenders/${id}/users/${userId}`, null,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  removeUser(id: number, userId: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `lenders/${id}/users/${userId}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  inquire(userId: number, lenderId: number): Promise<CreditScoreDto> {
    const params = new HttpParams().set('lenderId', lenderId.toString());
    return firstValueFrom(this.http.post<CreditScoreDto>(
      Globals.serviceUrl + `lenders/inquire/${userId}`, null,
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }
}
