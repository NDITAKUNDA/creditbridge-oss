import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { DashboardDto } from '../contracts/admin/DashboardDto';
import { AuditLogDto } from '../contracts/admin/AuditLogDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class AdminService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getDashboard(): Promise<DashboardDto> {
    return firstValueFrom(this.http.get<DashboardDto>(
      Globals.serviceUrl + 'admin/dashboard',
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getAuditLog(
    page = 1,
    pageSize = 10,
    action?: number,
    entityType?: string,
    userId?: number,
    from?: string,
    to?: string
  ): Promise<PagedDto<AuditLogDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (action !== undefined) params = params.set('action', action.toString());
    if (entityType) params = params.set('entityType', entityType);
    if (userId !== undefined) params = params.set('userId', userId.toString());
    if (from) params = params.set('from', from);
    if (to) params = params.set('to', to);
    return firstValueFrom(this.http.get<PagedDto<AuditLogDto>>(
      Globals.serviceUrl + 'admin/audit-log',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }
}
