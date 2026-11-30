import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { ProviderDto } from '../contracts/providers/ProviderDto';
import { ManipulateProviderDto } from '../contracts/providers/ManipulateProviderDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class ProviderService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getAll(page = 1, pageSize = 10, searchValue?: string, sortDirection?: string): Promise<PagedDto<ProviderDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    if (sortDirection) params = params.set('sortDirection', sortDirection);
    return firstValueFrom(this.http.get<PagedDto<ProviderDto>>(
      Globals.serviceUrl + 'providers/get-all',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getDetail(id: number): Promise<ProviderDto> {
    return firstValueFrom(this.http.get<ProviderDto>(
      Globals.serviceUrl + `providers/get-detail/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  create(dto: ManipulateProviderDto): Promise<ProviderDto> {
    return firstValueFrom(this.http.post<ProviderDto>(
      Globals.serviceUrl + 'providers/create', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  update(dto: ManipulateProviderDto): Promise<ProviderDto> {
    return firstValueFrom(this.http.put<ProviderDto>(
      Globals.serviceUrl + 'providers/update', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  delete(id: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `providers/delete/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }
}
