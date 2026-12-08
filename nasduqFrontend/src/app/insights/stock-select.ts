import { Component, ElementRef, HostListener, computed, inject, input, output, signal } from '@angular/core';

@Component({
  selector: 'app-stock-select',
  template: `
    <div class="dropdown">
      <button
        type="button"
        class="btn btn-outline-secondary btn-sm dropdown-toggle"
        [attr.aria-label]="label()"
        [attr.aria-expanded]="open()"
        (click)="toggle()"
      >
        {{ value() || allLabel() }}
      </button>
      @if (open()) {
        <div class="dropdown-menu show p-2 stock-menu">
          <input
            type="search"
            class="form-control form-control-sm mb-2"
            placeholder="Search stocks…"
            aria-label="Search stocks"
            autofocus
            [value]="query()"
            (input)="query.set($any($event.target).value)"
            (keydown.enter)="selectFirst()"
          />
          <div class="stock-options" role="listbox" [attr.aria-label]="label()">
            @if (showAll()) {
              <button type="button" role="option" class="dropdown-item" [class.active]="!value()" [attr.aria-selected]="!value()" (click)="select('')">
                {{ allLabel() }}
              </button>
            }
            @for (s of filtered(); track s) {
              <button type="button" role="option" class="dropdown-item" [class.active]="s === value()" [attr.aria-selected]="s === value()" (click)="select(s)">
                {{ s }}
              </button>
            }
            @if (!showAll() && !filtered().length) {
              <p class="text-body-secondary small px-2 mb-0">No matching stocks</p>
            }
          </div>
        </div>
      }
    </div>
  `,
  styles: `
    .stock-menu {
      min-width: 12rem;
    }
    .stock-options {
      max-height: 14rem;
      overflow-y: auto;
    }
  `,
})
export class StockSelect {
  private readonly host = inject(ElementRef<HTMLElement>);

  readonly options = input.required<string[]>();
  readonly value = input('');
  readonly label = input('Stock');
  readonly allLabel = input('All stocks');
  readonly valueChange = output<string>();

  readonly open = signal(false);
  readonly query = signal('');

  readonly filtered = computed(() => {
    const q = this.query().trim().toLowerCase();
    return q ? this.options().filter((s) => s.toLowerCase().includes(q)) : this.options();
  });

  readonly showAll = computed(() => !this.query().trim());

  toggle(): void {
    this.query.set('');
    this.open.update((o) => !o);
  }

  select(symbol: string): void {
    this.open.set(false);
    this.valueChange.emit(symbol);
  }

  selectFirst(): void {
    const first = this.filtered()[0];
    if (first) {
      this.select(first);
    }
  }

  @HostListener('document:click', ['$event'])
  onDocumentClick(event: Event): void {
    if (!this.host.nativeElement.contains(event.target)) {
      this.open.set(false);
    }
  }

  @HostListener('keydown.escape')
  onEscape(): void {
    this.open.set(false);
  }
}
