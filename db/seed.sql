-- Optional local development admin account only. Instruments come from catalog-sync.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

INSERT INTO users (user_id, username, email, hashed_password, role)
SELECT gen_random_uuid(), 'admin', 'admin@example.com', crypt('password', gen_salt('bf', 10)), 'ADMIN'
WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.username = 'admin');

INSERT INTO user_settings (user_id, default_currency)
SELECT u.user_id, 'USD'
FROM users u
WHERE u.username = 'admin'
  AND NOT EXISTS (SELECT 1 FROM user_settings s WHERE s.user_id = u.user_id);
