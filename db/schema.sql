
CREATE TABLE users ( 
	user_id UUID PRIMARY KEY, 
	username VARCHAR NOT NULL UNIQUE,
	email VARCHAR NOT NULL UNIQUE,
	hashed_password VARCHAR NOT NULL,
	session_version INTEGER NOT NULL DEFAULT 0,
	role VARCHAR NOT NULL DEFAULT 'USER' CONSTRAINT users_role_check CHECK (role IN ('USER', 'ADMIN'))
);
CREATE TABLE user_settings (
	user_id UUID PRIMARY KEY REFERENCES users(user_id),
	default_currency VARCHAR NOT NULL CHECK (default_currency IN ('USD', 'GBP', 'INR')),
	default_market_id UUID,
	jumpscares BOOLEAN NOT NULL DEFAULT FALSE,
	jumpscare_min_delay_seconds INTEGER NOT NULL DEFAULT 180 CHECK (jumpscare_min_delay_seconds BETWEEN 1 AND 86399),
	jumpscare_max_delay_seconds INTEGER NOT NULL DEFAULT 600 CHECK (jumpscare_max_delay_seconds BETWEEN 2 AND 86400),
	CONSTRAINT user_settings_jumpscare_delay_order_check CHECK (jumpscare_min_delay_seconds < jumpscare_max_delay_seconds),
	volume INTEGER NOT NULL DEFAULT 80 CHECK (volume BETWEEN 0 AND 100),
	muted BOOLEAN NOT NULL DEFAULT FALSE
);
CREATE TABLE login_attempts (
	attempt_key VARCHAR(64) PRIMARY KEY,
	failures INTEGER NOT NULL,
	lock_level INTEGER NOT NULL,
	locked_until BIGINT NOT NULL,
	last_seen BIGINT NOT NULL
);
CREATE INDEX login_attempts_last_seen_idx ON login_attempts(last_seen);
CREATE TABLE accounts ( 
	account_id UUID UNIQUE PRIMARY KEY, 
	user_id UUID REFERENCES users(user_id) NOT NULL,
	account_name VARCHAR NOT NULL,
    role VARCHAR CHECK (role IN ('INVESTOR', 'ANALYST', 'TRADING_HEAD', 'ADMIN')) NOT NULL,
	status VARCHAR CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED')) NOT NULL, 
    cash_balance NUMERIC -- legacy, superseded by account_balances
);

CREATE TABLE account_balances (
        account_id UUID REFERENCES accounts(account_id) NOT NULL,
        currency VARCHAR CHECK (currency IN ('USD', 'GBP', 'INR')) NOT NULL,
        amount NUMERIC NOT NULL DEFAULT 0,
        PRIMARY KEY (account_id, currency)
);

CREATE TABLE markets (
	market_id UUID PRIMARY KEY, 
	market_symbol VARCHAR NOT NULL -- Make enum with markets in US, UK, IN
);

CREATE TABLE companies (
	company_id UUID PRIMARY KEY,
	name VARCHAR NOT NULL,
	market_id UUID REFERENCES markets(market_id) NOT NULL
);

CREATE TABLE stock_exchanges(
	exchange_id UUID PRIMARY KEY, 
	name VARCHAR NOT NULL, 
	market_id UUID REFERENCES markets(market_id) NOT NULL,
	region VARCHAR CHECK (region IN ('US', 'UK', 'IN', 'FX', 'CRYPTO')) NOT NULL,
	currency VARCHAR CHECK (currency IN ('USD', 'GBP','INR')) NOT NULL
);

CREATE TABLE instruments (
	instrument_id UUID PRIMARY KEY,
	exchange_id UUID REFERENCES stock_exchanges(exchange_id) NOT NULL,
	symbol VARCHAR NOT NULL,
	asset_class VARCHAR CHECK (asset_class IN ('EQUITY', 'ETF', 'BOND', 'CRYPTO', 'FX')),
	currency VARCHAR NOT NULL CHECK (currency IN ('USD', 'GBP', 'INR')),
	company_id UUID REFERENCES companies(company_id),
	tradable BOOLEAN NOT NULL
);
 
CREATE TABLE holdings (
	holding_id UUID PRIMARY KEY,
	account_id UUID REFERENCES accounts(account_id) NOT NULL, 
	instrument_id UUID REFERENCES instruments(instrument_id) NOT NULL, 
	quantity INT NOT NULL, 
	average_cost NUMERIC NOT NULL
);

CREATE TABLE market_prices (
	instrument_id UUID REFERENCES instruments(instrument_id), 
	price_date TIMESTAMPTZ NOT NULL, 
	close_price NUMERIC,
	PRIMARY KEY (instrument_id, price_date)
);

CREATE TABLE orders (
	order_id UUID DEFAULT gen_random_uuid() PRIMARY KEY, 
	account_id UUID REFERENCES accounts(account_id) NOT NULL, 
	instrument_id UUID REFERENCES instruments(instrument_id) NOT NULL, 
	side VARCHAR CHECK (side IN ('BUY', 'SELL', 'UNKNOWN')) NOT NULL, 
	quantity INT NOT NULL,
	status VARCHAR CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED')) NOT NULL,
	trade_date TIMESTAMPTZ NOT NULL,
	settlement_currency VARCHAR CHECK (settlement_currency IN ('USD', 'GBP', 'INR'))

);

CREATE TABLE news_articles (
	news_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	headline VARCHAR NOT NULL,
	source VARCHAR NOT NULL,
	published_at TIMESTAMPTZ NOT NULL,
	url VARCHAR
);
CREATE INDEX news_articles_published_at_idx ON news_articles(published_at DESC);

CREATE TABLE order_events(
	event_id UUID PRIMARY KEY NOT NULL, 
	account_id UUID REFERENCES accounts(account_id),
	trade_date TIMESTAMPTZ NOT NULL,
	settlement_date TIMESTAMPTZ,
	amount NUMERIC NOT NULL,
	instrument_id UUID REFERENCES instruments(instrument_id) NOT NULL,
	quantity INT NOT NULL, 
	side VARCHAR CHECK (side IN ('BUY', 'SELL', 'UNKNOWN')) NOT NULL, 
	status VARCHAR CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED')) NOT NULL,
	order_id UUID
);

-- No FK on order_id: the orders row is deleted once the order reaches a final state.
CREATE TABLE order_status_history (
	history_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
	order_id UUID NOT NULL,
	status VARCHAR CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED')) NOT NULL,
	changed_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX idx_order_status_history_order ON order_status_history(order_id);

CREATE TABLE cash_movements (
	movement_id UUID PRIMARY KEY, 
	account_id UUID REFERENCES accounts(account_id) NOT NULL,
	movement_type VARCHAR NOT NULL, 
	amount NUMERIC NOT NULL,
	occurred_at TIMESTAMPTZ,
	currency VARCHAR CHECK (currency IN ('USD', 'GBP', 'INR')) NOT NULL,
	fx_rate NUMERIC,
	order_event_id UUID REFERENCES order_events(event_id) UNIQUE
);


