import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { NotificationDto } from '../contracts/notifications/NotificationDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class NotificationService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getAll(page = 1, pageSize = 10, unreadOnly?: boolean): Promise<PagedDto<NotificationDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (unreadOnly !== undefined) params = params.set('unreadOnly', unreadOnly.toString());
    return firstValueFrom(this.http.get<PagedDto<NotificationDto>>(
      Globals.serviceUrl + 'notifications',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getUnreadCount(): Promise<{ UnreadCount: number }> {
    return firstValueFrom(this.http.get<{ UnreadCount: number }>(
      Globals.serviceUrl + 'notifications/unread-count',
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  markAsRead(id: number): Promise<NotificationDto> {
    return firstValueFrom(this.http.put<NotificationDto>(
      Globals.serviceUrl + `notifications/${id}/read`, null,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  markAllAsRead(): Promise<{ MarkedAsRead: number }> {
    return firstValueFrom(this.http.put<{ MarkedAsRead: number }>(
      Globals.serviceUrl + 'notifications/read-all', null,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  delete(id: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `notifications/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }
}
