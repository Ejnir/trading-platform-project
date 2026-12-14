-- Instruments and daily close history used by the dashboard market snapshot and portfolio chart.
INSERT INTO markets (market_id, market_symbol)
SELECT gen_random_uuid(), 'US'
WHERE NOT EXISTS (SELECT 1 FROM markets WHERE market_symbol = 'US');

INSERT INTO stock_exchanges (exchange_id, name, market_id, region, currency)
SELECT gen_random_uuid(), 'NASDAQ', m.market_id, 'US', 'USD'
FROM markets m
WHERE m.market_symbol = 'US'
  AND NOT EXISTS (SELECT 1 FROM stock_exchanges WHERE name = 'NASDAQ');

INSERT INTO companies (company_id, name, market_id)
SELECT gen_random_uuid(), v.name, m.market_id
FROM (VALUES ('Apple Inc'), ('Microsoft Corp'), ('NVIDIA Corp'), ('Tesla Inc'), ('Amazon.com Inc')) AS v(name)
JOIN markets m ON m.market_symbol = 'US'
WHERE NOT EXISTS (SELECT 1 FROM companies c WHERE c.name = v.name);

INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, company_id, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'USD', c.company_id, TRUE
FROM (VALUES
  ('AAPL', 'Apple Inc'),
  ('MSFT', 'Microsoft Corp'),
  ('NVDA', 'NVIDIA Corp'),
  ('TSLA', 'Tesla Inc'),
  ('AMZN', 'Amazon.com Inc')
) AS v(symbol, company)
JOIN stock_exchanges e ON e.name = 'NASDAQ'
JOIN companies c ON c.name = v.company
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- Weekday closes for the last 400 days: a gentle upward trend plus two oscillations.
-- INSERT INTO market_prices (instrument_id, price_date, close_price)
-- SELECT i.instrument_id,
--        d.day::timestamp AT TIME ZONE 'UTC',
--        round((v.base
--               * (1 - v.growth * (CURRENT_DATE - d.day::date) / 365.0)
--               * (1 + 0.03 * sin((CURRENT_DATE - d.day::date) / 11.0 + v.phase)
--                    + 0.012 * sin((CURRENT_DATE - d.day::date) * 0.9 + v.phase * 2)))::numeric, 2)
-- FROM (VALUES
--   ('AAPL', 187.00, 0.20, 0.3),
--   ('MSFT', 421.00, 0.25, 1.1),
--   ('NVDA', 880.00, 0.60, 2.0),
--   ('TSLA', 248.00, 0.05, 2.9),
--   ('AMZN', 178.00, 0.30, 4.1)
-- ) AS v(symbol, base, growth, phase)
-- JOIN instruments i ON i.symbol = v.symbol
-- JOIN stock_exchanges e ON e.exchange_id = i.exchange_id AND e.name = 'NASDAQ'
-- CROSS JOIN generate_series(CURRENT_DATE - 400, CURRENT_DATE, INTERVAL '1 day') AS d(day)
-- WHERE extract(isodow FROM d.day) < 6
-- ON CONFLICT (instrument_id, price_date) DO NOTHING;
