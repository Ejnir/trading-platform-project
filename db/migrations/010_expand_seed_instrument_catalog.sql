-- Bring the broader instrument universe from db/seed.sql into existing databases.
-- Generated closes are deterministic demo history, not market-feed data.

INSERT INTO markets (market_id, market_symbol)
SELECT gen_random_uuid(), v.region
FROM (VALUES ('US'), ('UK'), ('IN')) AS v(region)
WHERE NOT EXISTS (SELECT 1 FROM markets m WHERE m.market_symbol = v.region);

INSERT INTO stock_exchanges (exchange_id, name, market_id, region, currency)
SELECT gen_random_uuid(), v.name, m.market_id, v.region, v.currency
FROM (VALUES
    ('NASDAQ', 'US', 'USD'), ('NYSE', 'US', 'USD'),
    ('LSE', 'UK', 'GBP'), ('NSE', 'IN', 'INR'), ('BSE', 'IN', 'INR')
) AS v(name, region, currency)
JOIN markets m ON m.market_symbol = v.region
WHERE NOT EXISTS (SELECT 1 FROM stock_exchanges e WHERE e.name = v.name);

CREATE TEMPORARY TABLE expanded_seed_catalog (
    symbol VARCHAR NOT NULL,
    company_name VARCHAR NOT NULL,
    region VARCHAR NOT NULL,
    exchange_name VARCHAR NOT NULL
);

INSERT INTO expanded_seed_catalog (symbol, company_name, region, exchange_name) VALUES
    ('AAPL', 'Apple Inc', 'US', 'NASDAQ'),
    ('MSFT', 'Microsoft Corp', 'US', 'NASDAQ'), ('GOOGL', 'Alphabet Inc', 'US', 'NASDAQ'),
    ('AMZN', 'Amazon.com Inc', 'US', 'NASDAQ'), ('NVDA', 'NVIDIA Corp', 'US', 'NASDAQ'),
    ('META', 'Meta Platforms Inc', 'US', 'NASDAQ'), ('TSLA', 'Tesla Inc', 'US', 'NASDAQ'),
    ('NFLX', 'Netflix Inc', 'US', 'NASDAQ'), ('AMD', 'Advanced Micro Devices Inc', 'US', 'NASDAQ'),
    ('INTC', 'Intel Corp', 'US', 'NASDAQ'), ('COST', 'Costco Wholesale Corp', 'US', 'NASDAQ'),
    ('AVGO', 'Broadcom Inc', 'US', 'NASDAQ'), ('ADBE', 'Adobe Inc', 'US', 'NASDAQ'),
    ('CSCO', 'Cisco Systems Inc', 'US', 'NASDAQ'), ('PEP', 'PepsiCo Inc', 'US', 'NASDAQ'),
    ('QCOM', 'Qualcomm Inc', 'US', 'NASDAQ'), ('TXN', 'Texas Instruments Inc', 'US', 'NASDAQ'),
    ('AMAT', 'Applied Materials Inc', 'US', 'NASDAQ'), ('INTU', 'Intuit Inc', 'US', 'NASDAQ'),
    ('AMGN', 'Amgen Inc', 'US', 'NASDAQ'), ('SBUX', 'Starbucks Corp', 'US', 'NASDAQ'),
    ('PYPL', 'PayPal Holdings Inc', 'US', 'NASDAQ'), ('CMCSA', 'Comcast Corp', 'US', 'NASDAQ'),
    ('MU', 'Micron Technology Inc', 'US', 'NASDAQ'), ('LRCX', 'Lam Research Corp', 'US', 'NASDAQ'),
    ('ADI', 'Analog Devices Inc', 'US', 'NASDAQ'), ('GILD', 'Gilead Sciences Inc', 'US', 'NASDAQ'),
    ('BKNG', 'Booking Holdings Inc', 'US', 'NASDAQ'), ('ISRG', 'Intuitive Surgical Inc', 'US', 'NASDAQ'),
    ('MDLZ', 'Mondelez International Inc', 'US', 'NASDAQ'),
    ('ADP', 'Automatic Data Processing Inc', 'US', 'NASDAQ'),
    ('PANW', 'Palo Alto Networks Inc', 'US', 'NASDAQ'), ('SNPS', 'Synopsys Inc', 'US', 'NASDAQ'),
    ('CDNS', 'Cadence Design Systems Inc', 'US', 'NASDAQ'), ('KLAC', 'KLA Corp', 'US', 'NASDAQ'),
    ('MRVL', 'Marvell Technology Inc', 'US', 'NASDAQ'), ('ABNB', 'Airbnb Inc', 'US', 'NASDAQ'),
    ('CRWD', 'CrowdStrike Holdings Inc', 'US', 'NASDAQ'), ('MELI', 'MercadoLibre Inc', 'US', 'NASDAQ'),
    ('ORLY', 'O''Reilly Automotive Inc', 'US', 'NASDAQ'),
    ('LULU', 'Lululemon Athletica Inc', 'US', 'NASDAQ'),
    ('EA', 'Electronic Arts Inc', 'US', 'NASDAQ'), ('ROKU', 'Roku Inc', 'US', 'NASDAQ'),
    ('ZM', 'Zoom Communications Inc', 'US', 'NASDAQ'), ('DDOG', 'Datadog Inc', 'US', 'NASDAQ'),
    ('TEAM', 'Atlassian Corp', 'US', 'NASDAQ'), ('PLTR', 'Palantir Technologies Inc', 'US', 'NASDAQ'),
    ('COIN', 'Coinbase Global Inc', 'US', 'NASDAQ'),
    ('MAR', 'Marriott International Inc', 'US', 'NASDAQ'), ('CSX', 'CSX Corp', 'US', 'NASDAQ'),
    ('KDP', 'Keurig Dr Pepper Inc', 'US', 'NASDAQ'),
    ('JPM', 'JPMorgan Chase & Co', 'US', 'NYSE'), ('V', 'Visa Inc', 'US', 'NYSE'),
    ('WMT', 'Walmart Inc', 'US', 'NYSE'), ('DIS', 'Walt Disney Co', 'US', 'NYSE'),
    ('KO', 'Coca-Cola Co', 'US', 'NYSE'), ('PFE', 'Pfizer Inc', 'US', 'NYSE'),
    ('XOM', 'Exxon Mobil Corp', 'US', 'NYSE'), ('BA', 'Boeing Co', 'US', 'NYSE'),
    ('NKE', 'Nike Inc', 'US', 'NYSE'), ('MCD', 'McDonald''s Corp', 'US', 'NYSE'),
    ('BRK.B', 'Berkshire Hathaway Inc', 'US', 'NYSE'),
    ('UNH', 'UnitedHealth Group Inc', 'US', 'NYSE'), ('JNJ', 'Johnson & Johnson', 'US', 'NYSE'),
    ('PG', 'Procter & Gamble Co', 'US', 'NYSE'), ('MA', 'Mastercard Inc', 'US', 'NYSE'),
    ('HD', 'Home Depot Inc', 'US', 'NYSE'), ('CVX', 'Chevron Corp', 'US', 'NYSE'),
    ('LLY', 'Eli Lilly and Co', 'US', 'NYSE'), ('ABBV', 'AbbVie Inc', 'US', 'NYSE'),
    ('MRK', 'Merck & Co Inc', 'US', 'NYSE'), ('BAC', 'Bank of America Corp', 'US', 'NYSE'),
    ('WFC', 'Wells Fargo & Co', 'US', 'NYSE'), ('GS', 'Goldman Sachs Group Inc', 'US', 'NYSE'),
    ('MS', 'Morgan Stanley', 'US', 'NYSE'), ('C', 'Citigroup Inc', 'US', 'NYSE'),
    ('AXP', 'American Express Co', 'US', 'NYSE'), ('BLK', 'BlackRock Inc', 'US', 'NYSE'),
    ('SCHW', 'Charles Schwab Corp', 'US', 'NYSE'), ('T', 'AT&T Inc', 'US', 'NYSE'),
    ('VZ', 'Verizon Communications Inc', 'US', 'NYSE'), ('ORCL', 'Oracle Corp', 'US', 'NYSE'),
    ('CRM', 'Salesforce Inc', 'US', 'NYSE'),
    ('IBM', 'International Business Machines Corp', 'US', 'NYSE'),
    ('UBER', 'Uber Technologies Inc', 'US', 'NYSE'), ('SHOP', 'Shopify Inc', 'US', 'NYSE'),
    ('NOW', 'ServiceNow Inc', 'US', 'NYSE'), ('SNOW', 'Snowflake Inc', 'US', 'NYSE'),
    ('F', 'Ford Motor Co', 'US', 'NYSE'), ('GM', 'General Motors Co', 'US', 'NYSE'),
    ('GE', 'GE Aerospace', 'US', 'NYSE'), ('CAT', 'Caterpillar Inc', 'US', 'NYSE'),
    ('DE', 'Deere & Co', 'US', 'NYSE'), ('HON', 'Honeywell International Inc', 'US', 'NYSE'),
    ('LMT', 'Lockheed Martin Corp', 'US', 'NYSE'), ('RTX', 'RTX Corp', 'US', 'NYSE'),
    ('UPS', 'United Parcel Service Inc', 'US', 'NYSE'), ('FDX', 'FedEx Corp', 'US', 'NYSE'),
    ('TGT', 'Target Corp', 'US', 'NYSE'), ('LOW', 'Lowe''s Companies Inc', 'US', 'NYSE'),
    ('CVS', 'CVS Health Corp', 'US', 'NYSE'),
    ('TMO', 'Thermo Fisher Scientific Inc', 'US', 'NYSE'),
    ('ABT', 'Abbott Laboratories', 'US', 'NYSE'), ('MMM', '3M Co', 'US', 'NYSE'),
    ('COP', 'ConocoPhillips', 'US', 'NYSE'), ('SLB', 'SLB', 'US', 'NYSE'),
    ('PM', 'Philip Morris International Inc', 'US', 'NYSE'), ('MO', 'Altria Group Inc', 'US', 'NYSE'),
    ('SPGI', 'S&P Global Inc', 'US', 'NYSE'), ('NEE', 'NextEra Energy Inc', 'US', 'NYSE'),
    ('TJX', 'TJX Companies Inc', 'US', 'NYSE'),
    ('HSBA', 'HSBC Holdings plc', 'UK', 'LSE'), ('BARC', 'Barclays plc', 'UK', 'LSE'),
    ('LLOY', 'Lloyds Banking Group plc', 'UK', 'LSE'), ('BP', 'BP p.l.c.', 'UK', 'LSE'),
    ('SHEL', 'Shell plc', 'UK', 'LSE'), ('AZN', 'AstraZeneca plc', 'UK', 'LSE'),
    ('GSK', 'GSK plc', 'UK', 'LSE'), ('ULVR', 'Unilever plc', 'UK', 'LSE'),
    ('VOD', 'Vodafone Group plc', 'UK', 'LSE'), ('RIO', 'Rio Tinto plc', 'UK', 'LSE'),
    ('DGE', 'Diageo plc', 'UK', 'LSE'), ('BATS', 'British American Tobacco plc', 'UK', 'LSE'),
    ('NG', 'National Grid plc', 'UK', 'LSE'),
    ('TCS', 'Tata Consultancy Services Ltd', 'IN', 'NSE'),
    ('HDFCBANK', 'HDFC Bank Ltd', 'IN', 'NSE'), ('INFY', 'Infosys Ltd', 'IN', 'NSE'),
    ('ICICIBANK', 'ICICI Bank Ltd', 'IN', 'NSE'), ('SBIN', 'State Bank of India', 'IN', 'NSE'),
    ('AXISBANK', 'Axis Bank Ltd', 'IN', 'NSE'), ('KOTAKBANK', 'Kotak Mahindra Bank Ltd', 'IN', 'NSE'),
    ('ITC', 'ITC Ltd', 'IN', 'NSE'), ('BAJFINANCE', 'Bajaj Finance Ltd', 'IN', 'NSE'),
    ('SUNPHARMA', 'Sun Pharmaceutical Industries Ltd', 'IN', 'NSE'),
    ('TITAN', 'Titan Company Ltd', 'IN', 'NSE'),
    ('HINDUNILVR', 'Hindustan Unilever Ltd', 'IN', 'NSE'),
    ('HCLTECH', 'HCL Technologies Ltd', 'IN', 'NSE'), ('TATASTEEL', 'Tata Steel Ltd', 'IN', 'NSE'),
    ('LT', 'Larsen & Toubro Ltd', 'IN', 'NSE'), ('MARUTI', 'Maruti Suzuki India Ltd', 'IN', 'NSE'),
    ('RELIANCE', 'Reliance Industries Ltd', 'IN', 'NSE');

INSERT INTO expanded_seed_catalog (symbol, company_name, region, exchange_name)
SELECT symbol, company_name, region, 'BSE'
FROM expanded_seed_catalog
WHERE region = 'IN' AND exchange_name = 'NSE';

-- Keep company records and instruments normalized; IN symbols are listed on both exchanges.
INSERT INTO companies (company_id, name, market_id)
SELECT gen_random_uuid(), c.company_name, m.market_id
FROM (SELECT DISTINCT company_name, region FROM expanded_seed_catalog) c
JOIN markets m ON m.market_symbol = c.region
WHERE NOT EXISTS (
    SELECT 1 FROM companies existing
    WHERE existing.name = c.company_name AND existing.market_id = m.market_id
);

INSERT INTO instruments (instrument_id, exchange_id, symbol, asset_class, currency, company_id, tradable)
SELECT gen_random_uuid(), e.exchange_id, c.symbol, 'EQUITY', e.currency, co.company_id, TRUE
FROM expanded_seed_catalog c
JOIN stock_exchanges e ON e.name = c.exchange_name
JOIN markets m ON m.market_id = e.market_id AND m.market_symbol = c.region
JOIN companies co ON co.name = c.company_name AND co.market_id = m.market_id
WHERE NOT EXISTS (
    SELECT 1 FROM instruments existing
    WHERE existing.symbol = c.symbol AND existing.exchange_id = e.exchange_id
);

-- Attach company records to matching instruments that were created by older seed scripts.
UPDATE instruments i
SET company_id = co.company_id
FROM expanded_seed_catalog c
JOIN stock_exchanges e ON e.name = c.exchange_name
JOIN companies co ON co.name = c.company_name
JOIN markets m ON m.market_id = e.market_id AND m.market_symbol = c.region AND co.market_id = m.market_id
WHERE i.exchange_id = e.exchange_id AND i.symbol = c.symbol AND i.company_id IS NULL;

-- Populate roughly 400 days of deterministic demo closes for chart/snapshot fallbacks.
-- India instruments are duplicated for NSE and BSE, matching the catalog in db/seed.sql.
-- INSERT INTO market_prices (instrument_id, price_date, close_price)
-- SELECT i.instrument_id,
--        d.day::timestamp AT TIME ZONE 'UTC',
--        round((v.base_price
--               * (1 - v.growth * (CURRENT_DATE - d.day::date) / 365.0)
--               * (1 + 0.03 * sin((CURRENT_DATE - d.day::date) / 11.0 + v.phase)
--                    + 0.012 * sin((CURRENT_DATE - d.day::date) * 0.9 + v.phase * 2)))::numeric, 2)
-- FROM expanded_seed_catalog c
-- JOIN stock_exchanges e ON e.name = c.exchange_name
-- JOIN instruments i ON i.exchange_id = e.exchange_id AND i.symbol = c.symbol
-- CROSS JOIN LATERAL (
--     SELECT (40 + mod(abs(hashtextextended(c.symbol, 0)), 1000))::numeric AS base_price,
--            (0.03 + mod(abs(hashtextextended(c.symbol, 1)), 40) / 100.0)::numeric AS growth,
--            (mod(abs(hashtextextended(c.symbol, 2)), 628) / 100.0)::numeric AS phase
-- ) v
-- CROSS JOIN generate_series(CURRENT_DATE - 400, CURRENT_DATE, INTERVAL '1 day') AS d(day)
-- WHERE extract(isodow FROM d.day) < 6
-- ON CONFLICT (instrument_id, price_date) DO NOTHING;

DROP TABLE expanded_seed_catalog;
