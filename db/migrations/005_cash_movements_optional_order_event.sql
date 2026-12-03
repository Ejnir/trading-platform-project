-- Deposits are cash movements with no order event.
ALTER TABLE cash_movements ALTER COLUMN order_event_id DROP NOT NULL;
