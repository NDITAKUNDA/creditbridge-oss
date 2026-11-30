import { HttpClient, HttpHeaders, HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Globals } from '../../globals';
import { UserDto } from '../contracts/users/UserDto';
import { CreateUserDto } from '../contracts/users/CreateUserDto';
import { UpdateUserDto } from '../contracts/users/UpdateUserDto';
import { PagedDto } from '../contracts/shared/PagedDto';

@Injectable({
  providedIn: 'root',
})
export class UserService {
  private contentTypeHeader = new HttpHeaders({ 'Content-Type': 'application/json' });

  private http = inject(HttpClient);

  getMe(): Promise<UserDto> {
    return firstValueFrom(this.http.get<UserDto>(
      Globals.serviceUrl + 'users/me',
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  getAll(page = 1, pageSize = 10, searchValue?: string, sortColumn?: string, sortDirection?: string): Promise<PagedDto<UserDto>> {
    let params = new HttpParams()
      .set('page', page.toString())
      .set('pageSize', pageSize.toString());
    if (searchValue) params = params.set('searchValue', searchValue);
    if (sortColumn) params = params.set('sortColumn', sortColumn);
    if (sortDirection) params = params.set('sortDirection', sortDirection);
    return firstValueFrom(this.http.get<PagedDto<UserDto>>(
      Globals.serviceUrl + 'users/get-all',
      { headers: this.contentTypeHeader, params, withCredentials: true }
    ));
  }

  getDetail(id: number): Promise<UserDto> {
    return firstValueFrom(this.http.get<UserDto>(
      Globals.serviceUrl + `users/get-detail/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  create(dto: CreateUserDto): Promise<UserDto> {
    return firstValueFrom(this.http.post<UserDto>(
      Globals.serviceUrl + 'users/create', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  signup(dto: CreateUserDto): Promise<UserDto> {
    return firstValueFrom(this.http.post<UserDto>(
      Globals.serviceUrl + 'users/signup', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  update(dto: UpdateUserDto): Promise<UserDto> {
    return firstValueFrom(this.http.put<UserDto>(
      Globals.serviceUrl + 'users/update', dto,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }

  delete(id: number): Promise<void> {
    return firstValueFrom(this.http.delete<void>(
      Globals.serviceUrl + `users/delete/${id}`,
      { headers: this.contentTypeHeader, withCredentials: true }
    )).then(() => undefined);
  }

  exportData(id: number): Promise<unknown> {
    return firstValueFrom(this.http.get<unknown>(
      Globals.serviceUrl + `users/${id}/export-data`,
      { headers: this.contentTypeHeader, withCredentials: true }
    ));
  }
}
