import { ChangeDetectorRef, Component, inject } from '@angular/core';
import { Subscription } from 'rxjs';
import { ToastDto, ToastService } from '../../services/toast-service';

@Component({
  selector: 'app-toast-container',
  imports: [],
  templateUrl: './toast-container.html',
  styleUrl: './toast-container.css',
})
export class ToastContainer {
  toasts: ToastDto[] = [];

  private toastService = inject(ToastService);
  private cdr = inject(ChangeDetectorRef);
  private subscription?: Subscription;

  ngOnInit(): void {
    this.subscription = this.toastService.toast$.subscribe((toast) => {
      this.toasts.push(toast);
      this.cdr.detectChanges();

      setTimeout(() => {
        this.toasts = this.toasts.filter(t => t.id !== toast.id);
        this.cdr.detectChanges();
      }, 2000);
    });
  }

  ngOnDestroy(): void {
    this.subscription?.unsubscribe();
  }
}
