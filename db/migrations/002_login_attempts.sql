CREATE TABLE IF NOT EXISTS login_attempts (
    attempt_key VARCHAR(64) PRIMARY KEY,
    failures INTEGER NOT NULL,
    lock_level INTEGER NOT NULL,
    locked_until BIGINT NOT NULL,
    last_seen BIGINT NOT NULL
);
CREATE INDEX IF NOT EXISTS login_attempts_last_seen_idx ON login_attempts(last_seen);
