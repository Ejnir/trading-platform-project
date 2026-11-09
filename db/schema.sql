CREATE TABLE accounts ( 
	account_id UUID UNIQUE PRIMARY KEY, 
	user_id UUID REFERENCES users(user_id),
	account_name VARCHAR NOT NULL,
    role VARCHAR CHECK (role IN ('INVESTOR', 'ANALYST', 'TRADING_HEAD', 'ADMIN')) NOT NULL,
	status VARCHAR CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED')) NOT NULL, 
    cash_balance NUMERIC
);

CREATE TABLE users ( 
	user_id UUID PRIMARY KEY, 
	username VARCHAR NOT NULL,
	email VARCHAR NOT NULL,
	hashed_password VARCHAR NOT NULL
);

CREATE TABLE companies (
	company_id UUID PRIMARY KEY,
	name VARCHAR NOT NULL
);

CREATE TABLE markets (
	market_id UUID PRIMARY KEY, 
	market_symbol VARCHAR, -- Make enum with markets in US, UK, IN
	company_id UUID REFERENCES companies(company_id) NOT NULL
);

CREATE TABLE instruments (
	instrument_id UUID PRIMARY KEY,
	market_id UUID REFERENCES markets(market_id) NOT NULL,
	symbol VARCHAR NOT NULL,
	asset_class VARCHAR CHECK (asset_class IN ('EQUITY', 'ETF', 'BOND', 'CRYPTO')), 
	currency VARCHAR NOT NULL CHECK (currency IN ('USD', 'GBP', 'INR')), 
	company_id UUID REFERENCES companies(company_id) NOT NULL,
	tradable BOOLEAN NOT NULL,
);
 
CREATE TABLE holdings (
	account_id UUID REFERENCES accounts(account_id), 
	instrument_id VARCHAR REFERENCES instruments(instrument_id), 
	quantity INT NOT NULL, 
	average_cost NUMERIC NOT NULL,
	PRIMARY KEY (account_id, instrument_id)
);

CREATE TABLE market_prices (
	instrument_id VARCHAR REFERENCES instruments(instrument_id), 
	price_date TIMESTAMPTZ NOT NULL, 
	close_price NUMERIC,
	PRIMARY KEY (instrument_id, price_date)
);

CREATE TABLE orders (
	order_id UUID DEFAULT gen_random_uuid() PRIMARY KEY, 
	account_id UUID REFERENCES accounts(account_id) NOT NULL, 
	instrument_id VARCHAR REFERENCES instruments(instrument_id) NOT NULL, 
	side VARCHAR CHECK (side IN ('BUY', 'SELL', 'UNKNOWN')) NOT NULL, 
	quantity INT NOT NULL,
	status VARCHAR CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED')) NOT NULL, 
);

CREATE TABLE cash_movements (
	movement_id UUID PRIMARY KEY, 
	account_id UUID REFERENCES accounts(account_id) NOT NULL,
	movement_type VARCHAR NOT NULL, 
    amount NUMERIC NOT NULL,
	order_id UUID REFERENCES orders(order_id) NOT NULL
);

CREATE TABLE order_events(
	event_id UUID PRIMARY KEY NOT NULL, 
	order_id UUID REFERENCES orders(order_id) NOT NULL,
	trade_date TIMESTAMPTZ NOT NULL,
	settlement_date TIMESTAMPTZ,
	amount NUMERIC NOT NULL,
	instrument_id VARCHAR REFERENCES instruments(instrument_id),
	quantity INT NOT NULL, 
	side VARCHAR CHECK (side IN ('BUY', 'SELL', 'UNKNOWN')) NOT NULL, 
	status VARCHAR CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED')) NOT NULL
);

CREATE TABLE stock_exchanges(
	exchange_id UUID PRIMARY KEY, 
	name VARCHAR NOT NULL, 
	market_id UUID REFERENCES markets(market_id),
	region VARCHAR CHECK (region IN ('US', 'UK', 'IN')) NOT NULL,
	currency VARCHAR CHECK (currency IN ('USD', 'GBP','INR'))
);


