import { numeric, pgTable, uuid, varchar } from 'drizzle-orm/pg-core';

export const users = pgTable('users', {
  userId: uuid('user_id').primaryKey(),
  username: varchar('username').notNull(),
  email: varchar('email').notNull(),
  passwordHash: varchar('hashed_password').notNull(),
});

export const accounts = pgTable('accounts', {
  accountId: uuid('account_id').primaryKey(),
  userId: uuid('user_id').notNull(),
  accountName: varchar('account_name').notNull(),
  role: varchar('role').notNull(),
  status: varchar('status').notNull(),
  cashBalance: numeric('cash_balance'),
});
