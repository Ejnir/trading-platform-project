ALTER TABLE user_settings
    DROP CONSTRAINT IF EXISTS user_settings_jumpscare_min_delay_minutes_check;
ALTER TABLE user_settings
    DROP CONSTRAINT IF EXISTS user_settings_jumpscare_max_delay_minutes_check;
ALTER TABLE user_settings
    DROP CONSTRAINT IF EXISTS user_settings_jumpscare_min_delay_seconds_check;
ALTER TABLE user_settings
    DROP CONSTRAINT IF EXISTS user_settings_jumpscare_max_delay_seconds_check;
ALTER TABLE user_settings
    DROP CONSTRAINT IF EXISTS user_settings_jumpscare_delay_order_check;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'user_settings' AND column_name = 'jumpscare_min_delay_minutes'
    ) THEN
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'user_settings' AND column_name = 'jumpscare_min_delay_seconds'
        ) THEN
            UPDATE user_settings
            SET jumpscare_min_delay_seconds = jumpscare_min_delay_minutes * 60;
            ALTER TABLE user_settings DROP COLUMN jumpscare_min_delay_minutes;
        ELSE
            ALTER TABLE user_settings RENAME COLUMN jumpscare_min_delay_minutes TO jumpscare_min_delay_seconds;
            UPDATE user_settings SET jumpscare_min_delay_seconds = jumpscare_min_delay_seconds * 60;
        END IF;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'user_settings' AND column_name = 'jumpscare_max_delay_minutes'
    ) THEN
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'user_settings' AND column_name = 'jumpscare_max_delay_seconds'
        ) THEN
            UPDATE user_settings
            SET jumpscare_max_delay_seconds = jumpscare_max_delay_minutes * 60;
            ALTER TABLE user_settings DROP COLUMN jumpscare_max_delay_minutes;
        ELSE
            ALTER TABLE user_settings RENAME COLUMN jumpscare_max_delay_minutes TO jumpscare_max_delay_seconds;
            UPDATE user_settings SET jumpscare_max_delay_seconds = jumpscare_max_delay_seconds * 60;
        END IF;
    END IF;
END $$;

ALTER TABLE user_settings
    ALTER COLUMN jumpscare_min_delay_seconds SET DEFAULT 180,
    ALTER COLUMN jumpscare_max_delay_seconds SET DEFAULT 600;

ALTER TABLE user_settings
    ADD CONSTRAINT user_settings_jumpscare_min_delay_seconds_check
        CHECK (jumpscare_min_delay_seconds BETWEEN 1 AND 86399);
ALTER TABLE user_settings
    ADD CONSTRAINT user_settings_jumpscare_max_delay_seconds_check
        CHECK (jumpscare_max_delay_seconds BETWEEN 2 AND 86400);
ALTER TABLE user_settings
    ADD CONSTRAINT user_settings_jumpscare_delay_order_check
        CHECK (jumpscare_min_delay_seconds < jumpscare_max_delay_seconds);