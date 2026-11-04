DROP TABLE IF EXISTS 
    accounts,
	users,
	user_accounts,
    instruments, 
    positions, 
    market_prices, 
    orders, 
    cash_movements, 
    settlements, 
    order_events,
	stock_exchanges,
	markets,
	companies
CASCADE;

CREATE TABLE accounts ( 
	id BIGINT PRIMARY KEY, 
	account_id BIGINT UNIQUE NOT NULL, 
	holder_name VARCHAR NOT NULL,
    role VARCHAR CHECK (role IN ('INVESTOR', 'ANALYST', 'TRADING_HEAD', 'ADMIN')) NOT NULL,
	status VARCHAR CHECK (status IN ('ACTIVE', 'SUSPENDED', 'CLOSED')) NOT NULL, 
    cash_balance NUMERIC
);

CREATE TABLE users ( 
	user_id BIGINT PRIMARY KEY, 
	account_id BIGINT UNIQUE REFERENCES accounts(account_id) NOT NULL
	
);

CREATE TABLE user_accounts ( 
	user_accounts_id BIGINT PRIMARY KEY, 
	account_id BIGINT UNIQUE REFERENCES accounts(account_id) NOT NULL,
	user_id BIGINT UNIQUE REFERENCSE users(user_id) NOT NULL
	
);

CREATE TABLE instruments (
	symbol VARCHAR PRIMARY KEY NOT NULL,
	asset_class VARCHAR CHECK (asset_class IN ('EQUITY', 'ETF', 'BOND')), 
	currency CHAR NOT NULL, 
	tradable BOOLEAN NOT NULL
);

CREATE TABLE positions (
	account_id BIGINT REFERENCES accounts(account_id), 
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
	account_id BIGINT REFERENCES accounts(account_id) NOT NULL, 
	symbol VARCHAR REFERENCES instruments (symbol) NOT NULL, 
	side VARCHAR CHECK (side IN ('BUY', 'SELL')) NOT NULL, 
	quantity NUMERIC NOT NULL,
	status VARCHAR CHECK (status IN ('NEW', 'FILLED', 'REJECTED', 'CANCELLED')) NOT NULL, 
	idempotency_key UUID DEFAULT gen_random_uuid() NOT NULL
);


CREATE TABLE cash_movements (
	movement_id BIGINT PRIMARY KEY, 
	account_id BIGINT REFERENCES accounts(account_id) NOT NULL,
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
	stock_exchange_id INT PRIMARY KEY, 
	name VARCHAR NOT NULL, 
	region VARCHAR CHECK (region IN ('USA', 'UK', 'India')) NOT NULL,
	currency VARCHAR CHECK (currency IN ('USD', 'GBP','RS'))
);

CREATE TABLE companies (
	company_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
	name VARCHAR NOT NULL
);

CREATE TABLE markets (
	market_id INT PRIMARY KEY, 
	stock_id INT REFERENCES stock_exchanges(stock_exchange_id), 
	symbol VARCHAR REFERENCES instruments(symbol),
	company_id UUID REFERENCES companies(company_id)
);

