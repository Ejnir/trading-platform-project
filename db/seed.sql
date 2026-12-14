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

-- US (NASDAQ), additional
INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'USD', TRUE
FROM (VALUES
  ('AVGO'), ('ADBE'), ('CSCO'), ('PEP'), ('QCOM'), ('TXN'), ('AMAT'), ('INTU'), ('AMGN'), ('SBUX'),
  ('PYPL'), ('CMCSA'), ('MU'), ('LRCX'), ('ADI'), ('GILD'), ('BKNG'), ('ISRG'), ('MDLZ'), ('ADP'),
  ('PANW'), ('SNPS'), ('CDNS'), ('KLAC'), ('MRVL'), ('ABNB'), ('CRWD'), ('MELI'), ('ORLY'), ('LULU'),
  ('EA'), ('ROKU'), ('ZM'), ('DDOG'), ('TEAM'), ('PLTR'), ('COIN'), ('MAR'), ('CSX'), ('KDP')
) AS v(symbol)
JOIN stock_exchanges e ON e.name = 'NASDAQ'
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- US (NYSE), additional
INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'USD', TRUE
FROM (VALUES
  ('BRK.B'), ('UNH'), ('JNJ'), ('PG'), ('MA'), ('HD'), ('CVX'), ('LLY'), ('ABBV'), ('MRK'),
  ('BAC'), ('WFC'), ('GS'), ('MS'), ('C'), ('AXP'), ('BLK'), ('SCHW'), ('T'), ('VZ'),
  ('ORCL'), ('CRM'), ('IBM'), ('UBER'), ('SHOP'), ('NOW'), ('SNOW'), ('F'), ('GM'), ('GE'),
  ('CAT'), ('DE'), ('HON'), ('LMT'), ('RTX'), ('UPS'), ('FDX'), ('TGT'), ('LOW'), ('CVS'),
  ('TMO'), ('ABT'), ('MMM'), ('COP'), ('SLB'), ('PM'), ('MO'), ('SPGI'), ('NEE'), ('TJX')
) AS v(symbol)
JOIN stock_exchanges e ON e.name = 'NYSE'
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- Company names for US instruments (AAPL is seeded above).
CREATE TEMP TABLE seed_us_names (symbol VARCHAR, name VARCHAR);
INSERT INTO seed_us_names (symbol, name) VALUES
  ('MSFT', 'Microsoft Corp'), ('GOOGL', 'Alphabet Inc'), ('AMZN', 'Amazon.com Inc'), ('NVDA', 'NVIDIA Corp'),
  ('META', 'Meta Platforms Inc'), ('TSLA', 'Tesla Inc'), ('NFLX', 'Netflix Inc'), ('AMD', 'Advanced Micro Devices Inc'),
  ('INTC', 'Intel Corp'), ('COST', 'Costco Wholesale Corp'),
  ('JPM', 'JPMorgan Chase & Co'), ('V', 'Visa Inc'), ('WMT', 'Walmart Inc'), ('DIS', 'Walt Disney Co'),
  ('KO', 'Coca-Cola Co'), ('PFE', 'Pfizer Inc'), ('XOM', 'Exxon Mobil Corp'), ('BA', 'Boeing Co'),
  ('NKE', 'Nike Inc'), ('MCD', 'McDonald''s Corp'),
  ('AVGO', 'Broadcom Inc'), ('ADBE', 'Adobe Inc'), ('CSCO', 'Cisco Systems Inc'), ('PEP', 'PepsiCo Inc'),
  ('QCOM', 'Qualcomm Inc'), ('TXN', 'Texas Instruments Inc'), ('AMAT', 'Applied Materials Inc'), ('INTU', 'Intuit Inc'),
  ('AMGN', 'Amgen Inc'), ('SBUX', 'Starbucks Corp'), ('PYPL', 'PayPal Holdings Inc'), ('CMCSA', 'Comcast Corp'),
  ('MU', 'Micron Technology Inc'), ('LRCX', 'Lam Research Corp'), ('ADI', 'Analog Devices Inc'),
  ('GILD', 'Gilead Sciences Inc'), ('BKNG', 'Booking Holdings Inc'), ('ISRG', 'Intuitive Surgical Inc'),
  ('MDLZ', 'Mondelez International Inc'), ('ADP', 'Automatic Data Processing Inc'),
  ('PANW', 'Palo Alto Networks Inc'), ('SNPS', 'Synopsys Inc'), ('CDNS', 'Cadence Design Systems Inc'),
  ('KLAC', 'KLA Corp'), ('MRVL', 'Marvell Technology Inc'), ('ABNB', 'Airbnb Inc'),
  ('CRWD', 'CrowdStrike Holdings Inc'), ('MELI', 'MercadoLibre Inc'), ('ORLY', 'O''Reilly Automotive Inc'),
  ('LULU', 'Lululemon Athletica Inc'), ('EA', 'Electronic Arts Inc'), ('ROKU', 'Roku Inc'),
  ('ZM', 'Zoom Communications Inc'), ('DDOG', 'Datadog Inc'), ('TEAM', 'Atlassian Corp'),
  ('PLTR', 'Palantir Technologies Inc'), ('COIN', 'Coinbase Global Inc'), ('MAR', 'Marriott International Inc'),
  ('CSX', 'CSX Corp'), ('KDP', 'Keurig Dr Pepper Inc'),
  ('BRK.B', 'Berkshire Hathaway Inc'), ('UNH', 'UnitedHealth Group Inc'), ('JNJ', 'Johnson & Johnson'),
  ('PG', 'Procter & Gamble Co'), ('MA', 'Mastercard Inc'), ('HD', 'Home Depot Inc'), ('CVX', 'Chevron Corp'),
  ('LLY', 'Eli Lilly and Co'), ('ABBV', 'AbbVie Inc'), ('MRK', 'Merck & Co Inc'), ('BAC', 'Bank of America Corp'),
  ('WFC', 'Wells Fargo & Co'), ('GS', 'Goldman Sachs Group Inc'), ('MS', 'Morgan Stanley'), ('C', 'Citigroup Inc'),
  ('AXP', 'American Express Co'), ('BLK', 'BlackRock Inc'), ('SCHW', 'Charles Schwab Corp'), ('T', 'AT&T Inc'),
  ('VZ', 'Verizon Communications Inc'), ('ORCL', 'Oracle Corp'), ('CRM', 'Salesforce Inc'),
  ('IBM', 'International Business Machines Corp'), ('UBER', 'Uber Technologies Inc'), ('SHOP', 'Shopify Inc'),
  ('NOW', 'ServiceNow Inc'), ('SNOW', 'Snowflake Inc'), ('F', 'Ford Motor Co'), ('GM', 'General Motors Co'),
  ('GE', 'GE Aerospace'), ('CAT', 'Caterpillar Inc'), ('DE', 'Deere & Co'), ('HON', 'Honeywell International Inc'),
  ('LMT', 'Lockheed Martin Corp'), ('RTX', 'RTX Corp'), ('UPS', 'United Parcel Service Inc'), ('FDX', 'FedEx Corp'),
  ('TGT', 'Target Corp'), ('LOW', 'Lowe''s Companies Inc'), ('CVS', 'CVS Health Corp'),
  ('TMO', 'Thermo Fisher Scientific Inc'), ('ABT', 'Abbott Laboratories'), ('MMM', '3M Co'), ('COP', 'ConocoPhillips'),
  ('SLB', 'SLB'), ('PM', 'Philip Morris International Inc'), ('MO', 'Altria Group Inc'), ('SPGI', 'S&P Global Inc'),
  ('NEE', 'NextEra Energy Inc'), ('TJX', 'TJX Companies Inc');

INSERT INTO companies (company_id, name, market_id)
SELECT gen_random_uuid(), v.name, m.market_id
FROM seed_us_names v
JOIN markets m ON m.market_symbol = 'US'
WHERE NOT EXISTS (SELECT 1 FROM companies c WHERE c.name = v.name);

UPDATE instruments i
SET company_id = c.company_id
FROM seed_us_names v
JOIN companies c ON c.name = v.name
JOIN stock_exchanges e ON e.region = 'US'
WHERE i.symbol = v.symbol
  AND i.exchange_id = e.exchange_id
  AND i.company_id IS NULL;

DROP TABLE seed_us_names;
