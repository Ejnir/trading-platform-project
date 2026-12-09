import { Injectable } from '@angular/core';
import { Subject } from 'rxjs';

@Injectable({ providedIn: 'root' })
export class DashboardLayoutService {
  private readonly finishEditingSubject = new Subject<void>();
  readonly finishEditing$ = this.finishEditingSubject.asObservable();

  finishEditing(): void {
    this.finishEditingSubject.next();
  }
}
