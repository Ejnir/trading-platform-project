import { HttpClient } from '@angular/common/http';
import { Injectable, inject, signal } from '@angular/core';
import { Observable, tap } from 'rxjs';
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
}

interface StoredSession {
  token: string;
  username: string;
  expiresAt: number;
  selectedAccountId?: string;
}

const SESSION_KEY = 'nasduq.session';

const sortByName = (accounts: UserAccount[]): UserAccount[] =>
  [...accounts].sort((a, b) => a.accountName.localeCompare(b.accountName, undefined, { sensitivity: 'base' }));

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly http = inject(HttpClient);
  readonly currentUser = signal<string | null>(null);
  readonly accounts = signal<UserAccount[]>([]);
  readonly selectedAccountId = signal<string | null>(null);

  constructor() {
    const session = this.readSession();
    this.currentUser.set(session?.username ?? null);
    this.selectedAccountId.set(session?.selectedAccountId ?? null);
    if (session) {
      // Deferred: the interceptor injects this service, so requesting during construction would be circular.
      queueMicrotask(() => this.loadAccounts());
    }
  }

  login(credentials: LoginDto): Observable<LoginResponse> {
    return this.http.post<LoginResponse>('/auth/login', credentials).pipe(
      tap((res) => this.saveSession(res)),
    );
  }

  register(data: { username: string; email: string; password: string }): Observable<LoginResponse> {
    return this.http.post<LoginResponse>('/auth/register', data).pipe(
      tap((res) => this.saveSession(res)),
    );
  }

  getProfile(): Observable<UserProfile> {
    return this.http.get<UserProfile>('/auth/profile');
  }

  updateProfile(profile: UserProfile & { currentPassword: string }): Observable<LoginResponse & { email: string }> {
    return this.http.put<LoginResponse & { email: string }>('/auth/profile', profile).pipe(
      tap((res) => {
        // A rename reissues the token; keep the selected account.
        const selected = this.selectedAccountId();
        const session: StoredSession = {
          token: res.accessToken,
          username: res.username,
          expiresAt: Date.now() + res.expiresIn * 1000,
          selectedAccountId: selected ?? undefined,
        };
        sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
        this.currentUser.set(res.username);
      }),
    );
  }

  changePassword(currentPassword: string, newPassword: string): Observable<void> {
    return this.http.put<void>('/auth/password', { currentPassword, newPassword });
  }

  getSettings(): Observable<UserSettings> {
    return this.http.get<UserSettings>('/auth/settings');
  }

  updateSettings(settings: UserSettings): Observable<UserSettings> {
    return this.http.put<UserSettings>('/auth/settings', settings);
  }

  selectAccount(accountId: string): void {
    const session = this.readSession();
    if (!session) {
      return;
    }
    sessionStorage.setItem(SESSION_KEY, JSON.stringify({ ...session, selectedAccountId: accountId }));
    this.selectedAccountId.set(accountId);
  }

  private saveSession(res: LoginResponse): void {
    const session: StoredSession = {
      token: res.accessToken,
      username: res.username,
      expiresAt: Date.now() + res.expiresIn * 1000,
    };
    sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
    this.currentUser.set(res.username);
    this.selectedAccountId.set(null);
    this.loadAccounts();
  }

  private loadAccounts(): void {
    this.fetchAccounts().subscribe({ error: () => this.accounts.set([]) });
  }

  fetchAccounts(): Observable<UserAccount[]> {
    return this.http.get<UserAccount[]>('/auth/accounts').pipe(
      tap((accounts) => {
        this.accounts.set(sortByName(accounts));
        const selected = this.selectedAccountId();
        if (accounts.length && !accounts.some((a) => a.accountId === selected)) {
          this.selectAccount(accounts[0].accountId);
        }
      }),
    );
  }

  createAccount(accountName: string): Observable<UserAccount> {
    return this.http.post<UserAccount>('/auth/accounts', { accountName }).pipe(
      tap((account) => {
        this.accounts.update((list) => sortByName([...list, account]));
        this.selectAccount(account.accountId);
      }),
    );
  }

  logout(): void {
    sessionStorage.removeItem(SESSION_KEY);
    this.currentUser.set(null);
    this.accounts.set([]);
    this.selectedAccountId.set(null);
  }

  get token(): string | null {
    return this.readSession()?.token ?? null;
  }

  get username(): string | null {
    return this.readSession()?.username ?? null;
  }

  isLoggedIn(): boolean {
    return this.readSession() !== null;
  }

  private readSession(): StoredSession | null {
    const raw = sessionStorage.getItem(SESSION_KEY);
    if (!raw) {
      return null;
    }
    try {
      const session = JSON.parse(raw) as StoredSession;
      if (typeof session.token === 'string' && session.expiresAt > Date.now()) {
        return session;
      }
    } catch {
      // fall through to clear a corrupt entry
    }
    this.logout();
    return null;
  }
}
