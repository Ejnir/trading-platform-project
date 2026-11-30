# Database setup and migrations

## Fresh database

Copy `.env.example` to `.env` and set unique random values for `POSTGRES_ADMIN_PASSWORD`, `APP_DB_PASSWORD`, `VALKEY_PASSWORD`, and `JWT_SECRET`.

The Compose database image creates the schema and least-privilege app role when its data volume is first initialized. Application services connect as `APP_DB_USER`, not the PostgreSQL superuser.

## Existing database volume

The PostgreSQL image only runs initialization scripts for an empty data directory. Compose now runs the idempotent SQL migrations and synchronizes the app-role password/grants in a one-shot `db-setup` service before starting either application. For an existing volume, back up the database before running `docker-compose up --build`; the setup service applies the tracked migrations and updates the app role automatically.

1. Back up the database.
2. Set `POSTGRES_ADMIN_PASSWORD` to the current admin password for the existing volume, plus a new `APP_DB_PASSWORD` and the other required secrets.
3. Run `docker-compose up --build`. The `db-setup` service applies migrations in order and updates the role/grants before applications start.
4. Keep the backup until application smoke tests pass. If your admin password has changed, update the PostgreSQL admin role separately before starting Compose; the initialization environment variable does not change an existing volume's admin password.

Compose binds the HTTP frontend to loopback only and does not publish the backend, database, or Valkey ports. For shared access, terminate HTTPS at a maintained host reverse proxy and forward to `127.0.0.1:8090`; do not expose the HTTP listener directly to untrusted networks.

Migrations are intended to be repeatable where practical. Review them before applying them to shared or production data.
