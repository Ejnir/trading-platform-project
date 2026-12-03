-- Partially filled status, per-order status history and order/event linkage.
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_status_check CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED'));

ALTER TABLE order_events DROP CONSTRAINT IF EXISTS order_events_status_check;
ALTER TABLE order_events ADD CONSTRAINT order_events_status_check CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED'));
ALTER TABLE order_events ADD COLUMN IF NOT EXISTS order_id UUID;

CREATE TABLE IF NOT EXISTS order_status_history (
	history_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
	order_id UUID NOT NULL,
	status VARCHAR CHECK (status IN ('SUBMITTED', 'ACCEPTED', 'PARTIALLY_FILLED', 'FILLED', 'REJECTED', 'USER_CANCELLED', 'SYSTEM_CANCELLED')) NOT NULL,
	changed_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_order_status_history_order ON order_status_history(order_id);
