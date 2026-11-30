import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { CreditScoreService } from './credit-score-service';
import { Globals } from '../../globals';

describe('CreditScoreService', () => {
  let service: CreditScoreService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    service = TestBed.inject(CreditScoreService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('fetches the current score for a user', async () => {
    const promise = service.getCurrent(3);
    const req = http.expectOne(`${Globals.serviceUrl}credit-scores/3`);
    expect(req.request.method).toBe('GET');
    req.flush({ Id: 1, UserId: 3, Score: 710 });
    expect((await promise).Score).toBe(710);
  });

  it('fetches the ML cross-check for a user', async () => {
    const promise = service.getMlCrossCheck(5);
    const req = http.expectOne(`${Globals.serviceUrl}credit-scores/5/ml-crosscheck`);
    expect(req.request.method).toBe('GET');
    req.flush({ UserId: 5, RuleBasedScore: 220, MlCrossCheckScore: 316, DifferencePoints: 96 });
    const result = await promise;
    expect(result.DifferencePoints).toBe(96);
  });

  it('posts to calculate the caller\'s own score', async () => {
    const promise = service.calculate();
    const req = http.expectOne(`${Globals.serviceUrl}credit-scores/calculate`);
    expect(req.request.method).toBe('POST');
    req.flush({ Id: 2, UserId: 3, Score: 712 });
    expect((await promise).Score).toBe(712);
  });

  it('surfaces a 403 when consent is missing', async () => {
    const promise = service.getCurrent(7);
    http.expectOne(`${Globals.serviceUrl}credit-scores/7`)
      .flush({ message: "You do not have access to this user's data." }, { status: 403, statusText: 'Forbidden' });
    await expect(promise).rejects.toMatchObject({ status: 403 });
  });
});
