export interface StatusChange {
  status: string;
  changedAt: string;
}

export type StatusKind = 'pending' | 'partial' | 'filled' | 'cancelled' | 'rejected';

const KINDS: Record<string, StatusKind> = {
  SUBMITTED: 'pending',
  ACCEPTED: 'pending',
  PARTIALLY_FILLED: 'partial',
  FILLED: 'filled',
  USER_CANCELLED: 'cancelled',
  SYSTEM_CANCELLED: 'cancelled',
  REJECTED: 'rejected',
};

const LABELS: Record<StatusKind, string> = {
  pending: 'Pending',
  partial: 'Partially filled',
  filled: 'Filled',
  cancelled: 'Cancelled',
  rejected: 'Rejected',
};

// More specific wording for the timestamp tooltip, where each step is listed separately.
const DETAIL_LABELS: Record<string, string> = {
  SUBMITTED: 'Submitted',
  ACCEPTED: 'Accepted',
  PARTIALLY_FILLED: 'Partially filled',
  FILLED: 'Filled',
  USER_CANCELLED: 'Cancelled by you',
  SYSTEM_CANCELLED: 'Cancelled by the system',
  REJECTED: 'Rejected',
};

const CANCELLABLE = new Set(['SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED']);
export const NOTIFIABLE = new Set(['FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED']);

export const statusKind = (status: string): StatusKind => KINDS[status] ?? 'pending';
export const statusLabel = (status: string): string =>
  status === 'USER_CANCELLED' ? 'User Cancelled' : LABELS[statusKind(status)];
export const statusDetailLabel = (status: string, isOwnOrder = true): string =>
  status === 'USER_CANCELLED' && !isOwnOrder ? 'Cancelled by user' : DETAIL_LABELS[status] ?? status;
export const isCancellable = (status: string): boolean => CANCELLABLE.has(status);
