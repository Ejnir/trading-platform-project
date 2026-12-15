-- Curated reporting projection. No account/profile data is copied; account_id remains an opaque analytics key.
CREATE TABLE IF NOT EXISTS markets (
    market_id UUID PRIMARY KEY,
    market_symbol VARCHAR NOT NULL
);

CREATE TABLE IF NOT EXISTS stock_exchanges (
    exchange_id UUID PRIMARY KEY,
    name VARCHAR NOT NULL,
    market_id UUID NOT NULL,
    region VARCHAR NOT NULL,
    currency VARCHAR NOT NULL
);

CREATE TABLE IF NOT EXISTS instruments (
    instrument_id UUID PRIMARY KEY,
    exchange_id UUID NOT NULL,
    symbol VARCHAR NOT NULL,
    asset_class VARCHAR,
    currency VARCHAR NOT NULL,
    company_id UUID,
    tradable BOOLEAN NOT NULL
);

CREATE TABLE IF NOT EXISTS order_events (
    event_id UUID PRIMARY KEY,
    account_id UUID,
    trade_date TIMESTAMPTZ NOT NULL,
    settlement_date TIMESTAMPTZ,
    amount NUMERIC NOT NULL,
    instrument_id UUID NOT NULL,
    quantity INTEGER NOT NULL,
    side VARCHAR NOT NULL,
    status VARCHAR NOT NULL,
    order_id UUID
);

CREATE INDEX IF NOT EXISTS analyst_order_events_trade_date_idx ON order_events (trade_date);
CREATE INDEX IF NOT EXISTS analyst_order_events_account_instrument_date_idx
    ON order_events (account_id, instrument_id, trade_date)
    WHERE side = 'BUY' AND status = 'FILLED';
CREATE INDEX IF NOT EXISTS analyst_order_events_market_join_idx ON order_events (instrument_id);

CREATE TABLE IF NOT EXISTS analyst_sync_status (
    sync_id SMALLINT PRIMARY KEY CHECK (sync_id = 1),
    last_successful_sync TIMESTAMPTZ NOT NULL,
    row_counts JSONB NOT NULL
);
