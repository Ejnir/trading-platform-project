ALTER TABLE stock_exchanges DROP CONSTRAINT IF EXISTS stock_exchanges_region_check;
ALTER TABLE stock_exchanges
    ADD CONSTRAINT stock_exchanges_region_check
    CHECK (region IN ('US', 'UK', 'IN', 'FX', 'CRYPTO'));

ALTER TABLE instruments DROP CONSTRAINT IF EXISTS instruments_asset_class_check;
ALTER TABLE instruments
    ADD CONSTRAINT instruments_asset_class_check
    CHECK (asset_class IN ('EQUITY', 'ETF', 'BOND', 'CRYPTO', 'FX'));
