import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { TransactionDto } from '../contracts/transactions/TransactionDto';
import { ManipulateTransactionDto } from '../contracts/transactions/ManipulateTransactionDto';
import { TransactionStatisticsDto } from '../contracts/transactions/TransactionStatisticsDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class TransactionService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getAll(page = 1, pageSize = 10, searchValue?: string, sortDirection?: string): Promise<PagedDto<TransactionDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    if (sortDirection) params = params.set('sortDirection', sortDirection);
    return firstValueFrom(this.http.get<PagedDto<TransactionDto>>(
      Globals.serviceUrl + 'transactions/get-all',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getDetail(id: number): Promise<TransactionDto> {
    return firstValueFrom(this.http.get<TransactionDto>(
      Globals.serviceUrl + `transactions/get-detail/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  create(dto: ManipulateTransactionDto): Promise<TransactionDto> {
    return firstValueFrom(this.http.post<TransactionDto>(
      Globals.serviceUrl + 'transactions/create', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  update(dto: ManipulateTransactionDto): Promise<TransactionDto> {
    return firstValueFrom(this.http.put<TransactionDto>(
      Globals.serviceUrl + 'transactions/update', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  delete(id: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `transactions/delete/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  bulkImport(transactions: ManipulateTransactionDto[]): Promise<{ Imported: number }> {
    return firstValueFrom(this.http.post<{ Imported: number }>(
      Globals.serviceUrl + 'transactions/bulk-import', transactions,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getStatistics(userId: number, months = 6): Promise<TransactionStatisticsDto> {
    const params = new HttpParams().set('months', months.toString());
    return firstValueFrom(this.http.get<TransactionStatisticsDto>(
      Globals.serviceUrl + `transactions/statistics/${userId}`,
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getCategorized(page = 1, pageSize = 10, searchValue?: string): Promise<PagedDto<TransactionDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    return firstValueFrom(this.http.get<PagedDto<TransactionDto>>(
      Globals.serviceUrl + 'transactions/categorized',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }
}
