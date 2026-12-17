-- Merge Nasdaq tier aliases into the catalog's canonical NASDAQ exchange.
-- Preserve dependent records by re-pointing them before deleting duplicate instruments.
BEGIN;

INSERT INTO stock_exchanges (exchange_id, name, market_id, region, currency)
SELECT gen_random_uuid(), 'NASDAQ', m.market_id, 'US', 'USD'
FROM markets m
WHERE m.market_symbol = 'US'
  AND NOT EXISTS (
      SELECT 1 FROM stock_exchanges e
      WHERE e.market_id = m.market_id AND upper(btrim(e.name)) = 'NASDAQ'
  );

CREATE TEMP TABLE canonical_nasdaq_exchanges AS
SELECT market_id,
       (array_agg(exchange_id ORDER BY
           CASE WHEN upper(btrim(name)) = 'NASDAQ' THEN 0 ELSE 1 END,
           exchange_id))[1] AS canonical_exchange_id
FROM stock_exchanges
WHERE market_id IN (SELECT market_id FROM markets WHERE market_symbol = 'US')
  AND upper(btrim(name)) IN (
      'NASDAQ', 'NASDAQGM', 'NASDAQGS', 'NASDAQCM',
      'NASDAQ GLOBAL MARKET', 'NASDAQ GLOBAL SELECT MARKET', 'NASDAQ CAPITAL MARKET'
  )
GROUP BY market_id;

CREATE TEMP TABLE nasdaq_exchange_aliases AS
SELECT e.exchange_id AS alias_exchange_id, c.canonical_exchange_id
FROM stock_exchanges e
JOIN canonical_nasdaq_exchanges c ON c.market_id = e.market_id
WHERE upper(btrim(e.name)) IN (
      'NASDAQ', 'NASDAQGM', 'NASDAQGS', 'NASDAQCM',
      'NASDAQ GLOBAL MARKET', 'NASDAQ GLOBAL SELECT MARKET', 'NASDAQ CAPITAL MARKET'
  )
  AND e.exchange_id <> c.canonical_exchange_id;

CREATE TEMP TABLE duplicate_nasdaq_instruments AS
WITH ranked AS (
    SELECT i.instrument_id,
           c.market_id,
           first_value(i.instrument_id) OVER (
               PARTITION BY c.market_id, i.symbol
               ORDER BY CASE WHEN i.exchange_id = c.canonical_exchange_id THEN 0 ELSE 1 END,
                        i.instrument_id
           ) AS canonical_instrument_id
    FROM instruments i
    JOIN stock_exchanges e ON e.exchange_id = i.exchange_id
    JOIN canonical_nasdaq_exchanges c ON c.market_id = e.market_id
    WHERE i.exchange_id = c.canonical_exchange_id
       OR i.exchange_id IN (SELECT alias_exchange_id FROM nasdaq_exchange_aliases)
)
SELECT instrument_id AS duplicate_instrument_id,
       canonical_instrument_id
FROM ranked
WHERE instrument_id <> canonical_instrument_id;

INSERT INTO market_prices (instrument_id, price_date, close_price)
SELECT d.canonical_instrument_id, p.price_date, p.close_price
FROM duplicate_nasdaq_instruments d
JOIN market_prices p ON p.instrument_id = d.duplicate_instrument_id
ON CONFLICT (instrument_id, price_date) DO NOTHING;

DELETE FROM market_prices p
USING duplicate_nasdaq_instruments d
WHERE p.instrument_id = d.duplicate_instrument_id;

UPDATE holdings h
SET instrument_id = d.canonical_instrument_id
FROM duplicate_nasdaq_instruments d
WHERE h.instrument_id = d.duplicate_instrument_id;

CREATE TEMP TABLE consolidated_nasdaq_holdings AS
WITH instrument_targets AS (
  SELECT duplicate_instrument_id AS source_instrument_id, canonical_instrument_id
  FROM duplicate_nasdaq_instruments
  UNION
  SELECT canonical_instrument_id, canonical_instrument_id
  FROM duplicate_nasdaq_instruments
), grouped_holdings AS (
  SELECT h.account_id,
           t.canonical_instrument_id,
            (array_agg(h.holding_id ORDER BY h.holding_id))[1] AS keep_holding_id,
           sum(h.quantity)::integer AS quantity,
           coalesce(
               sum(h.quantity::numeric * h.average_cost) / nullif(sum(h.quantity), 0),
               max(h.average_cost)
           ) AS average_cost
  FROM holdings h
  JOIN instrument_targets t ON t.source_instrument_id = h.instrument_id
  GROUP BY h.account_id, t.canonical_instrument_id
)
SELECT * FROM grouped_holdings;

UPDATE holdings h
SET instrument_id = c.canonical_instrument_id,
    quantity = c.quantity,
    average_cost = c.average_cost
FROM consolidated_nasdaq_holdings c
WHERE h.holding_id = c.keep_holding_id;

DELETE FROM holdings h
USING consolidated_nasdaq_holdings c
WHERE h.account_id = c.account_id
  AND h.instrument_id = c.canonical_instrument_id
  AND h.holding_id <> c.keep_holding_id;

UPDATE orders o
SET instrument_id = d.canonical_instrument_id
FROM duplicate_nasdaq_instruments d
WHERE o.instrument_id = d.duplicate_instrument_id;

UPDATE order_events oe
SET instrument_id = d.canonical_instrument_id
FROM duplicate_nasdaq_instruments d
WHERE oe.instrument_id = d.duplicate_instrument_id;

DELETE FROM instruments i
USING duplicate_nasdaq_instruments d
WHERE i.instrument_id = d.duplicate_instrument_id;

UPDATE instruments i
SET exchange_id = a.canonical_exchange_id
FROM nasdaq_exchange_aliases a
WHERE i.exchange_id = a.alias_exchange_id;

DELETE FROM stock_exchanges e
USING nasdaq_exchange_aliases a
WHERE e.exchange_id = a.alias_exchange_id;

COMMIT;