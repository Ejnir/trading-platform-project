-- Per-currency cash balances, currency on cash movements and a settlement currency on orders.
CREATE TABLE IF NOT EXISTS account_balances (
        account_id UUID REFERENCES accounts(account_id) NOT NULL,
        currency VARCHAR CHECK (currency IN ('USD', 'GBP', 'INR')) NOT NULL,
        amount NUMERIC NOT NULL DEFAULT 0,
        PRIMARY KEY (account_id, currency)
);

-- accounts.cash_balance is legacy: its value is moved into the owner's default currency and no longer read.
INSERT INTO account_balances (account_id, currency, amount)
SELECT a.account_id, COALESCE(s.default_currency, 'USD'), a.cash_balance
FROM accounts a
LEFT JOIN user_settings s ON s.user_id = a.user_id
WHERE a.role = 'INVESTOR' AND a.cash_balance IS NOT NULL AND a.cash_balance <> 0
ON CONFLICT DO NOTHING;
UPDATE accounts SET cash_balance = NULL WHERE role = 'INVESTOR' AND cash_balance IS NOT NULL;

ALTER TABLE cash_movements ADD COLUMN IF NOT EXISTS currency VARCHAR;
ALTER TABLE cash_movements ADD COLUMN IF NOT EXISTS fx_rate NUMERIC;
UPDATE cash_movements cm SET currency = COALESCE(
        (SELECT s.default_currency FROM accounts a JOIN user_settings s ON s.user_id = a.user_id
         WHERE a.account_id = cm.account_id), 'USD')
WHERE cm.currency IS NULL;
ALTER TABLE cash_movements ALTER COLUMN currency SET NOT NULL;
ALTER TABLE cash_movements DROP CONSTRAINT IF EXISTS cash_movements_currency_check;
ALTER TABLE cash_movements ADD CONSTRAINT cash_movements_currency_check CHECK (currency IN ('USD', 'GBP', 'INR'));

-- BUY: currency a cash shortfall is converted from. SELL: currency the proceeds are converted into. NULL: no conversion.
ALTER TABLE orders ADD COLUMN IF NOT EXISTS settlement_currency VARCHAR;
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_settlement_currency_check;
ALTER TABLE orders ADD CONSTRAINT orders_settlement_currency_check CHECK (settlement_currency IN ('USD', 'GBP', 'INR'));
