-- Demo data (not a migration, so it is not run automatically). Aborts if demo users already exist.
-- Run:  Get-Content db/demo_data.sql | docker exec -i rmrf-db psql -v ON_ERROR_STOP=1 -U postgres -d nasduqdb
-- Logins (password for all: Demo1234!):
--   demo_investor1, demo_investor2, demo_investor3 (INVESTOR) -> see holdings
--   demo_insights (ANALYST)                                    -> see insights across accounts
CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$
DECLARE
  u RECORD;
  uid UUID;
BEGIN
  IF EXISTS (SELECT 1 FROM users WHERE username LIKE 'demo\_%') THEN
    RAISE EXCEPTION 'Demo data already present';
  END IF;

  FOR u IN SELECT * FROM (VALUES
    ('demo_investor1', 'Growth Portfolio',   'INVESTOR', 0),
    ('demo_investor2', 'Tech Trader',        'INVESTOR', 1),
    ('demo_investor3', 'Long Term Savings',  'INVESTOR', 2),
    ('demo_insights',  'Insights Analyst',   'ANALYST', -1)
  ) AS t(username, account_name, role, idx)
  LOOP
    uid := gen_random_uuid();
    INSERT INTO users (user_id, username, email, hashed_password)
    VALUES (uid, u.username, u.username || '@example.com', crypt('Demo1234!', gen_salt('bf', 10)));
    INSERT INTO user_settings (user_id, default_currency) VALUES (uid, 'USD');
    INSERT INTO accounts (account_id, user_id, account_name, role, status, cash_balance)
    VALUES (gen_random_uuid(), uid, u.account_name, u.role, 'ACTIVE', 0);
  END LOOP;
END $$;

-- Order events: every few days over the last 180 days, per investor account and symbol.
-- Quantity, side and status are derived deterministically from hashes of the day/account/symbol.
CREATE TEMP TABLE demo_events AS
SELECT gen_random_uuid() AS event_id,
       a.account_id,
       i.instrument_id,
       i.symbol,
       (CURRENT_DATE - d.n) + make_interval(hours => 9 + abs(hashtext(a.account_name || i.symbol || d.n)) % 8,
                                            mins => abs(hashtext(i.symbol || d.n)) % 60) AS trade_date,
       10 + abs(hashtext(i.symbol || a.account_name || d.n)) % 50 AS quantity,
       CASE WHEN abs(hashtext(d.n || a.account_name || i.symbol)) % 7 = 0 THEN 'SELL' ELSE 'BUY' END AS side,
       CASE abs(hashtext(a.account_name || d.n || i.symbol)) % 10
            WHEN 0 THEN 'REJECTED'
            WHEN 1 THEN 'USER_CANCELLED'
            ELSE 'FILLED' END AS status
FROM accounts a
JOIN users usr ON usr.user_id = a.user_id AND usr.username LIKE 'demo\_investor%'
JOIN instruments i ON i.symbol IN ('AAPL', 'MSFT', 'NVDA', 'TSLA', 'AMZN')
CROSS JOIN generate_series(1, 180) AS d(n)
WHERE abs(hashtext(a.account_name || i.symbol || d.n)) % 9 = 0
  -- Each investor favours different stocks so the accounts look distinct.
  AND (usr.username = 'demo_investor1' AND i.symbol IN ('AAPL', 'MSFT', 'AMZN')
    OR usr.username = 'demo_investor2' AND i.symbol IN ('NVDA', 'TSLA', 'AAPL')
    OR usr.username = 'demo_investor3' AND i.symbol IN ('MSFT', 'AMZN', 'NVDA', 'AAPL', 'TSLA'));

-- Drop sells that would happen before the first buy of that instrument.
DELETE FROM demo_events s
WHERE s.side = 'SELL'
  AND NOT EXISTS (
    SELECT 1 FROM demo_events b
    WHERE b.account_id = s.account_id AND b.instrument_id = s.instrument_id
      AND b.side = 'BUY' AND b.status = 'FILLED' AND b.trade_date < s.trade_date);

-- Make every sell small so cumulative sells never exceed cumulative buys (buys are >= 10, sells <= 5).
UPDATE demo_events SET quantity = 1 + quantity % 5 WHERE side = 'SELL';

INSERT INTO order_events (event_id, account_id, trade_date, settlement_date, amount, instrument_id, quantity, side, status)
SELECT e.event_id, e.account_id, e.trade_date,
       CASE WHEN e.status = 'FILLED' THEN e.trade_date + INTERVAL '2 days' END,
       CASE WHEN e.status = 'FILLED' THEN round(e.quantity * p.close_price, 2) ELSE 0 END,
       e.instrument_id, e.quantity, e.side, e.status
FROM demo_events e
JOIN LATERAL (
  SELECT close_price FROM market_prices mp
  WHERE mp.instrument_id = e.instrument_id AND mp.price_date <= e.trade_date
  ORDER BY mp.price_date DESC LIMIT 1
) p ON TRUE;

-- Holdings from filled events.
INSERT INTO holdings (holding_id, account_id, instrument_id, quantity, average_cost)
SELECT gen_random_uuid(), e.account_id, e.instrument_id,
       sum(CASE WHEN e.side = 'BUY' THEN e.quantity ELSE -e.quantity END),
       round(sum(CASE WHEN e.side = 'BUY' THEN oe.amount END) / NULLIF(sum(CASE WHEN e.side = 'BUY' THEN e.quantity END), 0), 2)
FROM demo_events e
JOIN order_events oe ON oe.event_id = e.event_id
WHERE e.status = 'FILLED'
GROUP BY e.account_id, e.instrument_id
HAVING sum(CASE WHEN e.side = 'BUY' THEN e.quantity ELSE -e.quantity END) > 0
   AND sum(CASE WHEN e.side = 'BUY' THEN e.quantity END) > 0;

-- Cash: an initial deposit plus one movement per filled order; balance is the net.
INSERT INTO cash_movements (movement_id, account_id, movement_type, amount)
SELECT gen_random_uuid(), account_id, 'DEPOSIT', 5000000
FROM accounts WHERE account_id IN (SELECT DISTINCT account_id FROM demo_events);

INSERT INTO cash_movements (movement_id, account_id, movement_type, amount, order_event_id)
SELECT gen_random_uuid(), e.account_id, e.side,
       CASE WHEN e.side = 'BUY' THEN -oe.amount ELSE oe.amount END, e.event_id
FROM demo_events e
JOIN order_events oe ON oe.event_id = e.event_id
WHERE e.status = 'FILLED';

UPDATE accounts a
SET cash_balance = (SELECT sum(amount) FROM cash_movements c WHERE c.account_id = a.account_id)
WHERE a.account_id IN (SELECT DISTINCT account_id FROM demo_events);

DROP TABLE demo_events;
