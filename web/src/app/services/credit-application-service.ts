import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { CreditApplicationDto } from '../contracts/credit-applications/CreditApplicationDto';
import { ManipulateCreditApplicationDto } from '../contracts/credit-applications/ManipulateCreditApplicationDto';
import { UpdateCreditApplicationStatusDto } from '../contracts/credit-applications/UpdateCreditApplicationStatusDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class CreditApplicationService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  create(dto: ManipulateCreditApplicationDto): Promise<CreditApplicationDto> {
    return firstValueFrom(this.http.post<CreditApplicationDto>(
      Globals.serviceUrl + 'credit-applications/create', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getAll(page = 1, pageSize = 10, searchValue?: string): Promise<PagedDto<CreditApplicationDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    return firstValueFrom(this.http.get<PagedDto<CreditApplicationDto>>(
      Globals.serviceUrl + 'credit-applications/get-all',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getDetail(id: number): Promise<CreditApplicationDto> {
    return firstValueFrom(this.http.get<CreditApplicationDto>(
      Globals.serviceUrl + `credit-applications/get-detail/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getByUser(userId: number, page = 1, pageSize = 10): Promise<PagedDto<CreditApplicationDto>> {
    const params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    return firstValueFrom(this.http.get<PagedDto<CreditApplicationDto>>(
      Globals.serviceUrl + `credit-applications/user/${userId}`,
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  updateStatus(id: number, dto: UpdateCreditApplicationStatusDto): Promise<CreditApplicationDto> {
    return firstValueFrom(this.http.put<CreditApplicationDto>(
      Globals.serviceUrl + `credit-applications/${id}/status`, dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }
}
