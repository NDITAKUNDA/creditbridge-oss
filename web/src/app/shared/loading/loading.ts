import { Component, inject } from '@angular/core';
import { LoadingService } from '../../services/loading-service';
import { AsyncPipe } from '@angular/common';

@Component({
  selector: 'app-loading',
  imports: [
    AsyncPipe
  ],
  templateUrl: './loading.html',
  styleUrl: './loading.css',
})
export class Loading {
  public loaderService = inject(LoadingService);

  loading$ = this.loaderService.loading$;
}
