import { TestBed } from '@angular/core/testing';
import { HttpClient, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { firstValueFrom } from 'rxjs';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { authInterceptor } from './auth-interceptor';

describe('authInterceptor', () => {
  let client: HttpClient;
  let http: HttpTestingController;

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideHttpClient(withInterceptors([authInterceptor])), provideHttpClientTesting()],
    });
    client = TestBed.inject(HttpClient);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    http.verify();
    localStorage.clear();
  });

  it('adds the bearer token when the user is signed in', async () => {
    localStorage.setItem('authToken', 'test-token');
    const promise = firstValueFrom(client.get('/anything'));
    const req = http.expectOne('/anything');
    expect(req.request.headers.get('Authorization')).toBe('Bearer test-token');
    req.flush({});
    await promise;
  });

  it('sends no Authorization header when signed out', async () => {
    const promise = firstValueFrom(client.get('/anything'));
    const req = http.expectOne('/anything');
    expect(req.request.headers.has('Authorization')).toBe(false);
    req.flush({});
    await promise;
  });
});
