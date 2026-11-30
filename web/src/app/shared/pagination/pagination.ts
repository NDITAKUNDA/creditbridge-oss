import { Component, EventEmitter, Input, Output } from '@angular/core';

@Component({
  selector: 'app-pagination',
  imports: [],
  template: `
    @if (totalPages > 1) {
      <div class="flex items-center justify-between border-t border-gray-200 bg-white px-4 py-3 mt-4">
        <div class="text-sm text-gray-500">
          Showing {{ startRecord }}–{{ endRecord }} of {{ totalRecords }}
        </div>
        <div class="flex items-center gap-1">
          <button
            (click)="go(page - 1)"
            [disabled]="page <= 1"
            class="px-3 py-1.5 text-sm rounded border border-gray-300 text-gray-700 hover:bg-gray-50 disabled:opacity-40 disabled:cursor-not-allowed">
            Previous
          </button>

          @for (p of pages; track p) {
            @if (p === -1) {
              <span class="px-2 py-1 text-sm text-gray-400">…</span>
            } @else {
              <button
                (click)="go(p)"
                [class.bg-blue-600]="p === page"
                [class.text-white]="p === page"
                [class.border-blue-600]="p === page"
                [class.text-gray-700]="p !== page"
                class="min-w-[2rem] px-3 py-1.5 text-sm rounded border hover:bg-gray-50">
                {{ p }}
              </button>
            }
          }

          <button
            (click)="go(page + 1)"
            [disabled]="page >= totalPages"
            class="px-3 py-1.5 text-sm rounded border border-gray-300 text-gray-700 hover:bg-gray-50 disabled:opacity-40 disabled:cursor-not-allowed">
            Next
          </button>
        </div>
      </div>
    }
  `,
  styles: [],
})
export class Pagination {
  @Input() page = 1;
  @Input() pageSize = 10;
  @Input() totalRecords = 0;
  @Output() pageChange = new EventEmitter<number>();

  get totalPages(): number {
    return Math.ceil(this.totalRecords / this.pageSize);
  }

  get startRecord(): number {
    return Math.min((this.page - 1) * this.pageSize + 1, this.totalRecords);
  }

  get endRecord(): number {
    return Math.min(this.page * this.pageSize, this.totalRecords);
  }

  get pages(): number[] {
    const total = this.totalPages;
    const current = this.page;
    const result: number[] = [];

    if (total <= 7) {
      for (let i = 1; i <= total; i++) result.push(i);
      return result;
    }

    result.push(1);
    if (current > 3) result.push(-1);
    for (let i = Math.max(2, current - 1); i <= Math.min(total - 1, current + 1); i++) {
      result.push(i);
    }
    if (current < total - 2) result.push(-1);
    result.push(total);

    return result;
  }

  go(p: number) {
    if (p >= 1 && p <= this.totalPages) {
      this.pageChange.emit(p);
    }
  }
}
