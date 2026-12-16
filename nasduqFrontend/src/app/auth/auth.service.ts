import { HttpClient } from '@angular/common/http';
import { Injectable, computed, inject, signal } from '@angular/core';
import { Observable, catchError, finalize, map, of, shareReplay, switchMap, tap } from 'rxjs';
import { landingPathFor } from './access';
import { LoginDto } from './login/login.dto';

interface LoginResponse {
  accessToken: string;
  expiresIn: number;
  username: string;
}

export interface UserAccount {
  accountId: string;
  accountName: string;
  role: string;
  status: string;
}

export interface UserProfile {
  username: string;
  email: string;
}

export interface UserSettings {
  defaultCurrency: string;
  defaultMarketId: string | null;
  jumpscares?: boolean;
  jumpscareMinDelaySeconds?: number;
  jumpscareMaxDelaySeconds?: number;
  volume?: number;
  muted?: boolean;
}

interface StoredSession {
  token: string;
  username: string;
  expiresAt: number;
  // Last user activity; background refreshes keep it so polling can't extend the session.
  activityAt?: number;
  selectedAccountId?: string;
}

const SESSION_KEY = 'nasduq.session';
const SELECTED_ACCOUNT_KEY_PREFIX = 'nasduq.selectedAccount.';
const TOKEN_LIFETIME_MS = 30 * 1000;
const IDLE_TIMEOUT_MS = 5 * 60 * 1000;
const REFRESH_WITHIN_MS = 15 * 1000;

const sortByName = (accounts: UserAccount[]): UserAccount[] =>
  [...accounts].sort((a, b) => a.accountName.localeCompare(b.accountName, undefined, { sensitivity: 'base' }));

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly http = inject(HttpClient);
  private refreshing: Observable<LoginResponse> | null = null;
  private refreshingBackground = false;
  readonly currentUser = signal<string | null>(null);
  readonly sessionExpired = signal(false);
  readonly accounts = signal<UserAccount[]>([]);
  readonly selectedAccountId = signal<string | null>(null);
  readonly selectedRole = computed(
    () => this.accounts().find((a) => a.accountId === this.selectedAccountId())?.role ?? null,
  );
  readonly isInvestor = computed(() => this.selectedRole() === 'INVESTOR');

  constructor() {
    const session = this.readSession();
    this.currentUser.set(session?.username ?? null);
    this.selectedAccountId.set(
      session ? this.readSelectedAccount(session.username) ?? session.selectedAccountId ?? null : null,
    );
    if (session) {
      // Deferred: the interceptor injects this service, so requesting during construction would be circular.
      queueMicrotask(() => this.loadAccounts());
    }
  }

  login(credentials: LoginDto): Observable<LoginResponse> {
    return this.http.post<LoginResponse>('/auth/login', credentials).pipe(
      tap((res) => this.saveSession(res, false)),
      switchMap((res) =>
        this.fetchAccounts().pipe(
          map(() => res),
          catchError(() => {
            this.accounts.set([]);
            this.selectedAccountId.set(null);
            return of(res);
          }),
        ),
      ),
    );
  }

  register(data: { username: string; email: string; password: string }): Observable<LoginResponse> {
    return this.http.post<LoginResponse>('/auth/register', data).pipe(
      tap((res) => this.saveSession(res)),
    );
  }

  // Rotates the short-lived token; concurrent callers share one request. A background refresh keeps the token alive without counting as activity.
  refreshToken(background = false): Observable<LoginResponse> {
    if (this.refreshing && (!background || !this.refreshingBackground)) {
      return this.refreshing;
    }
    this.refreshingBackground = background;
    const request = this.http.post<LoginResponse>('/auth/refresh', { background }).pipe(
      tap((res) => {
        const session = this.readSession();
        if (!session) {
          return;
        }
        const next: StoredSession = {
          ...session,
          token: res.accessToken,
          expiresAt: Date.now() + res.expiresIn * 1000,
          activityAt: background ? this.activityOf(session) : Date.now(),
        };
        sessionStorage.setItem(SESSION_KEY, JSON.stringify(next));
      }),
      finalize(() => {
        if (this.refreshing === request) {
          this.refreshing = null;
        }
      }),
      shareReplay({ bufferSize: 1, refCount: false }),
    );
    this.refreshing = request;
    return request;
  }

  landingPath(): string {
    return landingPathFor(this.selectedRole());
  }

  // Milliseconds since the current token was issued, or null when logged out.
  idleMs(): number | null {
    const session = this.readSession();
    return session ? Date.now() - this.activityOf(session) : null;
  }

  needsRefresh(): boolean {
    const session = this.readSession();
    return !!session && session.expiresAt - Date.now() < REFRESH_WITHIN_MS;
  }

  getProfile(): Observable<UserProfile> {
    return this.http.get<UserProfile>('/auth/profile');
  }

  updateProfile(profile: UserProfile & { currentPassword: string }): Observable<LoginResponse & { email: string }> {
    return this.http.put<LoginResponse & { email: string }>('/auth/profile', profile).pipe(
      tap((res) => {
        // A rename reissues the token; keep the selected account.
        const previousUsername = this.username;
        const selected = this.selectedAccountId();
        const session: StoredSession = {
          token: res.accessToken,
          username: res.username,
          expiresAt: Date.now() + res.expiresIn * 1000,
          selectedAccountId: selected ?? undefined,
        };
        sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
        if (selected) {
          this.rememberSelectedAccount(res.username, selected);
        }
        if (previousUsername && previousUsername !== res.username) {
          this.forgetSelectedAccount(previousUsername);
        }
        this.currentUser.set(res.username);
      }),
    );
  }

  changePassword(currentPassword: string, newPassword: string): Observable<LoginResponse> {
    return this.http.put<LoginResponse>('/auth/password', { currentPassword, newPassword }).pipe(
      tap((res) => this.saveSession(res)),
    );
  }

  getSettings(): Observable<UserSettings> {
    return this.http.get<UserSettings>('/auth/settings');
  }

  updateSettings(settings: UserSettings): Observable<UserSettings> {
    return this.http.put<UserSettings>('/auth/settings', settings);
  }

  // Re-reads first so a stale copy of the other fields is never written back.
  patchSettings(patch: Partial<UserSettings>): Observable<UserSettings> {
    return this.getSettings().pipe(switchMap((current) => this.updateSettings({ ...current, ...patch })));
  }

  selectAccount(accountId: string): void {
    const session = this.readSession();
    if (!session) {
      return;
    }
    sessionStorage.setItem(SESSION_KEY, JSON.stringify({ ...session, selectedAccountId: accountId }));
    this.rememberSelectedAccount(session.username, accountId);
    this.selectedAccountId.set(accountId);
  }

  private saveSession(res: LoginResponse, loadAccounts = true): void {
    // Never let the previous user's role/account state survive a new login.
    this.accounts.set([]);
    this.selectedAccountId.set(null);
    const selectedAccountId = this.readSelectedAccount(res.username) ?? undefined;
    const session: StoredSession = {
      token: res.accessToken,
      username: res.username,
      expiresAt: Date.now() + res.expiresIn * 1000,
      selectedAccountId,
    };
    sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
    this.currentUser.set(res.username);
    this.sessionExpired.set(false);
    this.selectedAccountId.set(selectedAccountId ?? null);
    if (loadAccounts) {
      this.loadAccounts();
    }
  }

  private loadAccounts(): void {
    this.fetchAccounts().subscribe({ error: () => this.accounts.set([]) });
  }

  fetchAccounts(): Observable<UserAccount[]> {
    return this.http.get<UserAccount[]>('/auth/accounts').pipe(
      tap((accounts) => {
        this.accounts.set(sortByName(accounts));
        const selected = this.selectedAccountId();
        if (accounts.length) {
          this.selectAccount(accounts.some((account) => account.accountId === selected) ? selected! : accounts[0].accountId);
        }
      }),
    );
  }

  createAccount(accountName: string, role: 'INVESTOR' | 'ANALYST' | 'TRADING_HEAD'): Observable<UserAccount> {
    return this.http.post<UserAccount>('/auth/accounts', { accountName, role }).pipe(
      tap((account) => {
        this.accounts.update((list) => sortByName([...list, account]));
        this.selectAccount(account.accountId);
      }),
    );
  }

  // Ends the session because of idle or a rejected refresh; the app shell redirects to login.
  expireSession(reason = 'unspecified'): void {
    console.warn(`[Auth] Clearing session: ${reason}`);
    if (this.currentUser() !== null) {
      this.sessionExpired.set(true);
    }
    this.logout();
  }

  logout(): void {
    sessionStorage.removeItem(SESSION_KEY);
    this.currentUser.set(null);
    this.accounts.set([]);
    this.selectedAccountId.set(null);
  }

  get username(): string | null {
    return this.readSession()?.username ?? null;
  }

  get token(): string | null {
    return this.readSession()?.token ?? null;
  }

  isLoggedIn(): boolean {
    return this.readSession() !== null;
  }

  private activityOf(session: StoredSession): number {
    return session.activityAt ?? session.expiresAt - TOKEN_LIFETIME_MS;
  }

  private readSession(): StoredSession | null {
    const raw = sessionStorage.getItem(SESSION_KEY);
    if (!raw) {
      return null;
    }
    try {
      const session = JSON.parse(raw) as StoredSession;
      if (typeof session.token === 'string' && typeof session.username === 'string' &&
          typeof session.expiresAt === 'number' &&
          this.activityOf(session) + IDLE_TIMEOUT_MS > Date.now()) {
        return session;
      }
    } catch {
      // fall through to clear a corrupt entry
    }
    this.expireSession('stored session is invalid or has exceeded the idle timeout');
    return null;
  }

  private readSelectedAccount(username: string): string | null {
    try {
      return localStorage.getItem(this.selectedAccountStorageKey(username));
    } catch {
      return null;
    }
  }

  private rememberSelectedAccount(username: string, accountId: string): void {
    try {
      localStorage.setItem(this.selectedAccountStorageKey(username), accountId);
    } catch {
      // Account selection still works for this session when persistent storage is unavailable.
    }
  }

  private forgetSelectedAccount(username: string): void {
    try {
      localStorage.removeItem(this.selectedAccountStorageKey(username));
    } catch {
      // Ignore storage restrictions; the new username preference has already been saved.
    }
  }

  private selectedAccountStorageKey(username: string): string {
    return `${SELECTED_ACCOUNT_KEY_PREFIX}${encodeURIComponent(username)}`;
  }
}
