CREATE UNIQUE INDEX IF NOT EXISTS instruments_exchange_symbol_uidx
    ON instruments (exchange_id, symbol);
