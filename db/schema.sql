CREATE TABLE accounts ( 
	account_id UUID UNIQUE PRIMARY KEY, 
	holder_name VARCHAR NOT NULL,
    role VARCHAR CHECK (role IN ('INVESTOR', 'ANALYST', 'TRADING_HEAD', 'ADMIN')) NOT NULL,
	status VARCHAR CHECK (status IN ('ACTIVE', 'SUSPENDED', 'CLOSED')) NOT NULL, 
    cash_balance NUMERIC
);

CREATE TABLE users ( 
	user_id BIGINT PRIMARY KEY, 
	username VARCHAR NOT NULL,
	password VARCHAR NOT NULL
);

CREATE TABLE user_accounts ( 
	user_accounts_id BIGINT PRIMARY KEY, 
	account_id UUID UNIQUE REFERENCES accounts(account_id) NOT NULL,
	user_id BIGINT UNIQUE REFERENCES users(user_id) NOT NULL
);

CREATE TABLE instruments (
	symbol VARCHAR PRIMARY KEY NOT NULL,
	asset_class VARCHAR CHECK (asset_class IN ('EQUITY', 'ETF', 'BOND', 'CRYPTO')), 
	currency VARCHAR NOT NULL CHECK (currency IN ('USD', 'GBP', 'INR')), 
	company_id BIGINT REFERENCES companies(company_id),
	market_id BIGINT REFERENCES markets(market_id),
	tradable BOOLEAN NOT NULL
);

CREATE TABLE holdings (
	account_id UUID REFERENCES accounts(account_id), 
	symbol VARCHAR REFERENCES instruments(symbol), 
	quantity INT NOT NULL, 
	average_cost NUMERIC NOT NULL,
	PRIMARY KEY (account_id, symbol)
);

CREATE TABLE market_prices (
	symbol VARCHAR REFERENCES instruments(symbol), 
	price_date TIMESTAMPTZ NOT NULL, 
	close_price NUMERIC,
	PRIMARY KEY (symbol, price_date)
);

CREATE TABLE orders (
	order_id UUID DEFAULT gen_random_uuid() PRIMARY KEY, 
	account_id UUID REFERENCES accounts(account_id) NOT NULL, 
	symbol VARCHAR REFERENCES instruments (symbol) NOT NULL, 
	side VARCHAR CHECK (side IN ('BUY', 'SELL')) NOT NULL, 
	quantity NUMERIC NOT NULL,
	status VARCHAR CHECK (status IN ('NEW', 'FILLED', 'REJECTED', 'CANCELLED')) NOT NULL, 
	idempotency_key UUID DEFAULT gen_random_uuid() NOT NULL
);


CREATE TABLE cash_movements (
	movement_id BIGINT PRIMARY KEY, 
	account_id UUID REFERENCES accounts(account_id) NOT NULL,
	movement_type VARCHAR NOT NULL, 
    amount NUMERIC NOT NULL,
	order_id UUID DEFAULT gen_random_uuid() NOT NULL
);

CREATE TABLE settlements( 
	settlement_id BIGINT PRIMARY KEY,
	order_id UUID DEFAULT gen_random_uuid() REFERENCES orders(order_id) NOT NULL,
	trade_date TIMESTAMPTZ NOT NULL, 
	settlement_date TIMESTAMPTZ,
	status VARCHAR
);

CREATE TABLE order_events(
	event_id BIGINT PRIMARY KEY NOT NULL, 
	order_id UUID DEFAULT gen_random_uuid() REFERENCES orders(order_id) NOT NULL,
	event_type VARCHAR NOT NULL, 
	event_time TIMESTAMPTZ NOT NULL
);

CREATE TABLE stock_exchanges(
	exchange_id INT PRIMARY KEY, 
	name VARCHAR NOT NULL, 
	region VARCHAR CHECK (region IN ('US', 'UK', 'IN')) NOT NULL,
	currency VARCHAR CHECK (currency IN ('USD', 'GBP','INR'))
);

CREATE TABLE companies (
	company_id BIGINT DEFAULT gen_random_uuid() PRIMARY KEY,
	name VARCHAR NOT NULL
);

CREATE TABLE markets (
	market_id INT PRIMARY KEY, 
	symbol VARCHAR REFERENCES instruments(symbol), -- Make enum with markets in US, UK, IN
	company_id BIGINT REFERENCES companies(company_id)
);

