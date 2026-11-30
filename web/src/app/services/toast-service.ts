import { Injectable } from '@angular/core';
import { Subject } from 'rxjs';

export interface ToastDto {
  type: 'success' | 'error' | 'info';
  message: string;
  id: number;
}

@Injectable({
  providedIn: 'root',
})
export class ToastService {
  private toastsSubject = new Subject<ToastDto>();
  toast$ = this.toastsSubject.asObservable();

  private counter = 0;

  show(type: ToastDto['type'], message: string) {
    const id = ++this.counter;
    this.toastsSubject.next({ type, message, id });
  }

  success(msg: string) {
    this.show('success', msg);
  }

  error(msg: string) {
    this.show('error', msg);
  }

  info(msg: string) {
    this.show('info', msg);
  }
}
