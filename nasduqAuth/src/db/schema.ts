import { bigint, boolean, integer, numeric, pgTable, uuid, varchar } from 'drizzle-orm/pg-core';

export const users = pgTable('users', {
  userId: uuid('user_id').primaryKey(),
  username: varchar('username').notNull(),
  email: varchar('email').notNull(),
  passwordHash: varchar('hashed_password').notNull(),
  sessionVersion: integer('session_version').notNull().default(0),
  role: varchar('role').notNull().default('USER'),
});

export const userSettings = pgTable('user_settings', {
  userId: uuid('user_id').primaryKey(),
  defaultCurrency: varchar('default_currency').notNull(),
  defaultMarketId: uuid('default_market_id'),
  jumpscares: boolean('jumpscares').notNull().default(false),
  jumpscareMinDelaySeconds: integer('jumpscare_min_delay_seconds').notNull().default(180),
  jumpscareMaxDelaySeconds: integer('jumpscare_max_delay_seconds').notNull().default(600),
  volume: integer('volume').notNull().default(80),
  muted: boolean('muted').notNull().default(false),
});

export const loginAttempts = pgTable('login_attempts', {
  attemptKey: varchar('attempt_key', { length: 64 }).primaryKey(),
  failures: integer('failures').notNull(),
  lockLevel: integer('lock_level').notNull(),
  lockedUntil: bigint('locked_until', { mode: 'number' }).notNull(),
  lastSeen: bigint('last_seen', { mode: 'number' }).notNull(),
});

export const accounts = pgTable('accounts', {
  accountId: uuid('account_id').primaryKey(),
  userId: uuid('user_id').notNull(),
  accountName: varchar('account_name').notNull(),
  role: varchar('role').notNull(),
  status: varchar('status').notNull(),
  cashBalance: numeric('cash_balance'),
});
