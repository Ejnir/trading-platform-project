-- New cash flows need an event time to support historical account valuation.
-- Keep existing rows null: their occurrence dates cannot be recovered reliably.
ALTER TABLE cash_movements
    ADD COLUMN IF NOT EXISTS occurred_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_cash_movements_account_occurred_at
    ON cash_movements(account_id, occurred_at);