-- Idempotent seed data; parents are looked up by name/symbol so IDs can be random.

INSERT INTO markets (market_id, market_symbol)
SELECT gen_random_uuid(), v.symbol
FROM (VALUES ('US'), ('IN')) AS v(symbol)
WHERE NOT EXISTS (SELECT 1 FROM markets m WHERE m.market_symbol = v.symbol);

INSERT INTO stock_exchanges (exchange_id, name, market_id, region, currency)
SELECT gen_random_uuid(), v.name, m.market_id, v.region, v.currency
FROM (VALUES
  ('NASDAQ', 'US', 'USD'),
  ('NYSE',   'US', 'USD'),
  ('BSE',    'IN', 'INR'),
  ('NSE',    'IN', 'INR')
) AS v(name, region, currency)
JOIN markets m ON m.market_symbol = v.region
WHERE NOT EXISTS (SELECT 1 FROM stock_exchanges e WHERE e.name = v.name);

INSERT INTO companies (company_id, name, market_id)
SELECT gen_random_uuid(), 'Apple Inc', m.market_id
FROM markets m
WHERE m.market_symbol = 'US'
  AND NOT EXISTS (SELECT 1 FROM companies c WHERE c.name = 'Apple Inc');

INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, company_id, tradable)
SELECT gen_random_uuid(), e.exchange_id, 'AAPL', 'EQUITY', 'USD', c.company_id, TRUE
FROM stock_exchanges e, companies c
WHERE e.name = 'NASDAQ'
  AND c.name = 'Apple Inc'
  AND NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = 'AAPL' AND i.exchange_id = e.exchange_id);

INSERT INTO markets (market_id, market_symbol)
SELECT gen_random_uuid(), 'UK'
WHERE NOT EXISTS (SELECT 1 FROM markets WHERE market_symbol = 'UK');

INSERT INTO stock_exchanges (exchange_id, name, market_id, region, currency)
SELECT gen_random_uuid(), 'LSE', m.market_id, 'UK', 'GBP'
FROM markets m
WHERE m.market_symbol = 'UK'
  AND NOT EXISTS (SELECT 1 FROM stock_exchanges WHERE name = 'LSE');

INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, 'HSBA', 'EQUITY', 'GBP', TRUE
FROM stock_exchanges e
WHERE e.name = 'LSE'
  AND NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = 'HSBA' AND i.exchange_id = e.exchange_id);

INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, 'RELIANCE', 'EQUITY', 'INR', TRUE
FROM stock_exchanges e
WHERE e.name IN ('NSE', 'BSE')
  AND NOT EXISTS (
      SELECT 1
      FROM instruments i
      WHERE i.symbol = 'RELIANCE'
        AND i.exchange_id = e.exchange_id
  );

-- Test admin login (username: admin, password: password). Not for production.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

INSERT INTO users (user_id, username, email, hashed_password, role)
SELECT gen_random_uuid(), 'admin', 'admin@example.com', crypt('password', gen_salt('bf', 10)), 'ADMIN'
WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.username = 'admin');

INSERT INTO user_settings (user_id, default_currency)
SELECT u.user_id, 'USD'
FROM users u
WHERE u.username = 'admin'
  AND NOT EXISTS (SELECT 1 FROM user_settings s WHERE s.user_id = u.user_id);
