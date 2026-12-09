-- Add two popular US equities so the dashboard's seven-row market snapshot is populated.
INSERT INTO companies (company_id, name, market_id)
SELECT gen_random_uuid(), v.name, m.market_id
FROM (VALUES ('Alphabet Inc'), ('Meta Platforms Inc')) AS v(name)
JOIN markets m ON m.market_symbol = 'US'
WHERE NOT EXISTS (SELECT 1 FROM companies c WHERE c.name = v.name);

INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, company_id, tradable)
SELECT gen_random_uuid(), e.exchange_id, v.symbol, 'EQUITY', 'USD', c.company_id, TRUE
FROM (VALUES ('GOOGL', 'Alphabet Inc'), ('META', 'Meta Platforms Inc')) AS v(symbol, company)
JOIN stock_exchanges e ON e.name = 'NASDAQ'
JOIN companies c ON c.name = v.company
WHERE NOT EXISTS (SELECT 1 FROM instruments i WHERE i.symbol = v.symbol AND i.exchange_id = e.exchange_id);

-- Keep the same deterministic demo-history model as the original dashboard seed.
INSERT INTO market_prices (instrument_id, price_date, close_price)
SELECT i.instrument_id,
       d.day::timestamp AT TIME ZONE 'UTC',
       round((v.base
              * (1 - v.growth * (CURRENT_DATE - d.day::date) / 365.0)
              * (1 + 0.03 * sin((CURRENT_DATE - d.day::date) / 11.0 + v.phase)
                   + 0.012 * sin((CURRENT_DATE - d.day::date) * 0.9 + v.phase * 2)))::numeric, 2)
FROM (VALUES
  ('GOOGL', 175.00, 0.25, 1.7),
  ('META', 500.00, 0.30, 3.6)
) AS v(symbol, base, growth, phase)
JOIN instruments i ON i.symbol = v.symbol
JOIN stock_exchanges e ON e.exchange_id = i.exchange_id AND e.name = 'NASDAQ'
CROSS JOIN generate_series(CURRENT_DATE - 400, CURRENT_DATE, INTERVAL '1 day') AS d(day)
WHERE extract(isodow FROM d.day) < 6
ON CONFLICT (instrument_id, price_date) DO NOTHING;