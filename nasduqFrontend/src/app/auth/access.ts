export type Role = 'INVESTOR' | 'ANALYST' | 'TRADING_HEAD' | 'ADMIN';

// Roles allowed on each restricted page. Pages not listed here are open to every account.
export const PAGE_ROLES = {
  dashboard: ['INVESTOR'],
  holdings: ['INVESTOR'],
  deposit: ['INVESTOR'],
  newOrder: ['INVESTOR'],
  // Investors see their own orders; trading heads see everyone's, read-only.
  orders: ['INVESTOR', 'TRADING_HEAD'],
  insights: ['ANALYST'],
  instruments: ['INVESTOR'],
  news: ['INVESTOR'],
} as const satisfies Record<string, readonly Role[]>;

// Where each role lands after login or switching account; every other role lands on the accounts page.
const LANDING: Partial<Record<Role, string>> = {
  INVESTOR: '/dashboard',
  ANALYST: '/insights',
  TRADING_HEAD: '/orders',
};

export const DEFAULT_LANDING = '/accounts';

export const canAccess = (role: string | null, allowed: readonly string[]): boolean =>
  role !== null && allowed.includes(role);

export const landingPathFor = (role: string | null): string => LANDING[role as Role] ?? DEFAULT_LANDING;
