-- cash_movements now references order_events instead of orders; old rows cannot be mapped and nothing writes them.
ALTER TABLE cash_movements ADD COLUMN IF NOT EXISTS order_event_id UUID UNIQUE REFERENCES order_events(event_id);
ALTER TABLE cash_movements DROP COLUMN IF EXISTS order_id;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM cash_movements WHERE order_event_id IS NULL) THEN
    ALTER TABLE cash_movements ALTER COLUMN order_event_id SET NOT NULL;
  END IF;
END $$;
