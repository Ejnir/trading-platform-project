import { isCancellable, statusDetailLabel, statusKind, statusLabel } from './order-status';

describe('order status helpers', () => {
  it('maps backend statuses to easy-to-read labels', () => {
    expect(statusLabel('SUBMITTED')).toBe('Pending');
    expect(statusLabel('ACCEPTED')).toBe('Pending');
    expect(statusLabel('PARTIALLY_FILLED')).toBe('Partially filled');
    expect(statusLabel('FILLED')).toBe('Filled');
    expect(statusLabel('USER_CANCELLED')).toBe('User Cancelled');
    expect(statusLabel('SYSTEM_CANCELLED')).toBe('Cancelled');
    expect(statusLabel('REJECTED')).toBe('Rejected');
  });

  it('groups statuses into display kinds', () => {
    expect(statusKind('PARTIALLY_FILLED')).toBe('partial');
    expect(statusKind('USER_CANCELLED')).toBe('cancelled');
    expect(statusKind('REJECTED')).toBe('rejected');
  });

  it('distinguishes who cancelled in the tooltip wording', () => {
    expect(statusDetailLabel('USER_CANCELLED')).toBe('Cancelled by you');
    expect(statusDetailLabel('USER_CANCELLED', false)).toBe('Cancelled by user');
    expect(statusDetailLabel('SYSTEM_CANCELLED')).toBe('Cancelled by the system');
  });

  it('only allows cancelling orders that have not reached a final state', () => {
    expect(isCancellable('SUBMITTED')).toBe(true);
    expect(isCancellable('ACCEPTED')).toBe(true);
    expect(isCancellable('PARTIALLY_FILLED')).toBe(true);
    expect(isCancellable('FILLED')).toBe(false);
    expect(isCancellable('REJECTED')).toBe(false);
    expect(isCancellable('USER_CANCELLED')).toBe(false);
  });
});
