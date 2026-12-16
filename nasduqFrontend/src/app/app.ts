import { Component, HostListener, OnDestroy, effect, inject, signal } from '@angular/core';
import { Router, RouterOutlet } from '@angular/router';
import { AuthService } from './auth/auth.service';
import { Header } from './header/header';
import { OrderNotificationService } from './order-notification.service';
import { JumpscareService } from './jumpscare.service';
import { VolumePreferenceService } from './volume-preference.service';

const WARN_AFTER_MS = 3 * 60 * 1000;
const LOGOUT_AFTER_MS = 5 * 60 * 1000;
const ACTIVITY_REFRESH_AFTER_MS = 5 * 1000;

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, Header],
  template: `
  <app-header></app-header>
  @if (secondsLeft() !== null) {
    <span class="visually-hidden" role="status">Your session is about to expire due to inactivity. Interact with the page to stay logged in.</span>
    <button type="button" class="idle-warning">
      Are you still there? You will be logged out in {{ secondsLeft() }}s for being idle. Interact with the page to stay logged in.
    </button>
  }
  @if (orderNotices.pollError()) {
    <div class="order-poll-error" role="alert">{{ orderNotices.pollError() }}</div>
  }
  <div class="order-toasts" role="status" aria-live="polite">
    @for (notice of orderNotices.notifications(); track notice.id) {
      <div class="order-toast" [class]="'order-toast order-toast-' + notice.kind">
        <span>{{ notice.message }}</span>
        <button type="button" class="order-toast-close" aria-label="Dismiss notification" (click)="orderNotices.dismiss(notice.id)">×</button>
      </div>
    }
  </div>
  <main>
    <section class="content">
      <router-outlet></router-outlet>
    </section>
  </main>
  @if (jumpscare.visible()) {
    <img class="jumpscare" [src]="jumpscare.gifSrc()" alt="" aria-hidden="true" />
  }
  `,
  styleUrls: ['./app.css']
})
export class App implements OnDestroy {
  protected readonly title = signal('NasDuq');
  protected readonly secondsLeft = signal<number | null>(null);
  private readonly timer = setInterval(() => this.tick(), 1000);
  protected readonly jumpscare = inject(JumpscareService);
  private readonly volume = inject(VolumePreferenceService);
  protected readonly orderNotices = inject(OrderNotificationService);
  private lastActivityRefreshAt = 0;

  constructor(private readonly auth: AuthService, router: Router) {
    effect(() => {
      if (this.auth.sessionExpired()) {
        this.secondsLeft.set(null);
        void router.navigateByUrl('/login');
      }
    });
  }

  ngOnDestroy(): void {
    clearInterval(this.timer);
  }

  // A page restored from the back/forward cache keeps the previous user's in-memory state and skips route guards.
  @HostListener('window:pageshow', ['$event'])
  protected onPageShow(event: PageTransitionEvent): void {
    if (event.persisted) {
      location.reload();
    }
  }

  @HostListener('document:click')
  protected onClick(): void {
    this.refreshAfterActivity();
  }

  @HostListener('document:focusin')
  protected onFocusIn(): void {
    this.refreshAfterActivity();
  }

  private refreshAfterActivity(): void {
    // Throttle combined click/focus events so one interaction starts at most one refresh.
    const now = Date.now();
    if (
      (this.auth.idleMs() ?? 0) > ACTIVITY_REFRESH_AFTER_MS &&
      now - this.lastActivityRefreshAt > ACTIVITY_REFRESH_AFTER_MS
    ) {
      this.lastActivityRefreshAt = now;
      this.stayLoggedIn();
    }
  }

  protected stayLoggedIn(): void {
    this.auth.refreshToken().subscribe({
      error: (err: { status?: number }) => {
        if (err.status === 401) {
          this.auth.expireSession('activity refresh returned 401');
        }
      },
    });
    this.secondsLeft.set(null);
  }

  private tick(): void {
    const idle = this.auth.idleMs();
    this.secondsLeft.set(
      idle !== null && idle >= WARN_AFTER_MS ? Math.max(0, Math.ceil((LOGOUT_AFTER_MS - idle) / 1000)) : null,
    );
  }
}
