CREATE TABLE IF NOT EXISTS user_settings (
    user_id UUID PRIMARY KEY REFERENCES users(user_id),
    default_currency VARCHAR NOT NULL CHECK (default_currency IN ('USD', 'GBP', 'INR')),
    default_market_id UUID
);
