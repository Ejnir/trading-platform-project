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

-- US (NASDAQ)
INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'USD', TRUE
FROM (VALUES ('MSFT'), ('GOOGL'), ('AMZN'), ('NVDA'), ('META'), ('TSLA'), ('NFLX'), ('AMD'), ('INTC'), ('COST')) AS v(symbol)
JOIN stock_exchanges e ON e.name = 'NASDAQ'
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- US (NYSE)
INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'USD', TRUE
FROM (VALUES ('JPM'), ('V'), ('WMT'), ('DIS'), ('KO'), ('PFE'), ('XOM'), ('BA'), ('NKE'), ('MCD')) AS v(symbol)
JOIN stock_exchanges e ON e.name = 'NYSE'
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- UK (LSE)
INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'GBP', TRUE
FROM (VALUES ('BARC'), ('LLOY'), ('BP'), ('SHEL'), ('AZN'), ('GSK'), ('ULVR'), ('VOD'), ('RIO'), ('DGE'), ('BATS'), ('NG')) AS v(symbol)
JOIN stock_exchanges e ON e.name = 'LSE'
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- IN (NSE and BSE)
INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'INR', TRUE
FROM (VALUES ('TCS'), ('HDFCBANK'), ('INFY'), ('ICICIBANK'), ('SBIN'), ('AXISBANK'), ('KOTAKBANK'), ('ITC'),
             ('BAJFINANCE'), ('SUNPHARMA'), ('TITAN'), ('HINDUNILVR'), ('HCLTECH'), ('TATASTEEL'), ('LT'), ('MARUTI')) AS v(symbol)
JOIN stock_exchanges e ON e.name IN ('NSE', 'BSE')
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);
