import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { LenderService } from './lender-service';
import { Globals } from '../../globals';

describe('LenderService.inquire', () => {
  let service: LenderService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    service = TestBed.inject(LenderService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('sends the borrower id in the path and the lender id as a query parameter', async () => {
    const promise = service.inquire(3, 1);
    const req = http.expectOne(r => r.url === `${Globals.serviceUrl}lenders/inquire/3`);
    expect(req.request.method).toBe('POST');
    expect(req.request.params.get('lenderId')).toBe('1');
    req.flush({ Id: 1, UserId: 3, Score: 710 });
    expect((await promise).Score).toBe(710);
  });

  it('rejects with 403 when the borrower has not consented', async () => {
    const promise = service.inquire(7, 1);
    http.expectOne(r => r.url === `${Globals.serviceUrl}lenders/inquire/7`)
      .flush({ message: 'User has not granted credit score access consent to this lender.' }, { status: 403, statusText: 'Forbidden' });
    await expect(promise).rejects.toMatchObject({ status: 403 });
  });
});
