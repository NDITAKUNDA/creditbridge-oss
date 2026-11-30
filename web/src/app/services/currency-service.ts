import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { CurrencyDto } from '../contracts/currencies/CurrencyDto';
import { ManipulateCurrencyDto } from '../contracts/currencies/ManipulateCurrencyDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class CurrencyService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getAll(page = 1, pageSize = 10, searchValue?: string, sortDirection?: string): Promise<PagedDto<CurrencyDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    if (sortDirection) params = params.set('sortDirection', sortDirection);
    return firstValueFrom(this.http.get<PagedDto<CurrencyDto>>(
      Globals.serviceUrl + 'currencies/get-all',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getDetail(id: number): Promise<CurrencyDto> {
    return firstValueFrom(this.http.get<CurrencyDto>(
      Globals.serviceUrl + `currencies/get-detail/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  create(dto: ManipulateCurrencyDto): Promise<CurrencyDto> {
    return firstValueFrom(this.http.post<CurrencyDto>(
      Globals.serviceUrl + 'currencies/create', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  update(dto: ManipulateCurrencyDto): Promise<CurrencyDto> {
    return firstValueFrom(this.http.put<CurrencyDto>(
      Globals.serviceUrl + 'currencies/update', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  delete(id: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `currencies/delete/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }
}
