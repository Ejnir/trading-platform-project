ALTER TABLE user_settings
    ADD COLUMN IF NOT EXISTS jumpscare_min_delay_seconds INTEGER NOT NULL DEFAULT 180
        CHECK (jumpscare_min_delay_seconds BETWEEN 1 AND 86399);

ALTER TABLE user_settings
    ADD COLUMN IF NOT EXISTS jumpscare_max_delay_seconds INTEGER NOT NULL DEFAULT 600
        CHECK (jumpscare_max_delay_seconds BETWEEN 2 AND 86400);

ALTER TABLE user_settings
    DROP CONSTRAINT IF EXISTS user_settings_jumpscare_delay_order_check;
ALTER TABLE user_settings
    ADD CONSTRAINT user_settings_jumpscare_delay_order_check
        CHECK (jumpscare_min_delay_seconds < jumpscare_max_delay_seconds);