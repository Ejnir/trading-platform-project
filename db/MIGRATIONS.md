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

## Analyst reporting mirror

Compose also runs an isolated `analyst-db` PostgreSQL instance and a dedicated `analyst-sync` worker. The primary database remains authoritative. The worker takes a consistent, read-only snapshot of `order_events`, `instruments`, `stock_exchanges`, and `markets`, then replaces those reporting tables and the sync marker in one mirror transaction. It performs an initial refresh when it starts and then refreshes at the top of each UTC hour. Insights connects to the mirror with a SELECT-only role; the source sync role can SELECT only the four copied tables, and the mirror writer role is separate from the Insights role.

The mirror intentionally does not copy user or account-profile data. `order_events.account_id` is retained as an opaque UUID because buyer analysis needs to distinguish accounts. The mirror keeps all order-event history because first-purchase analysis depends on purchases before the selected reporting window.

Set unique values for `ANALYST_SOURCE_SYNC_PASSWORD`, `ANALYST_DB_ADMIN_PASSWORD`, `ANALYST_MIRROR_WRITER_PASSWORD`, and `ANALYST_READ_PASSWORD` in `.env` before starting Compose. The mirror has a separate persistent `analystdata` volume. Its schema is applied from `db/analytics/migrations` by `analyst-db-setup`; the sync worker is held until both database setup jobs finish. The analyst page displays the last committed refresh time.

This first implementation is a full hourly refresh, not CDC. It handles source inserts, updates, and deletes without a business-timestamp watermark, but rereads the full selected history each run. Monitor sync duration, source load, mirror disk use, and the worker health; the worker is considered fresh for up to two hours. If refresh time or load becomes material, replace the full refresh with CDC or a dedicated reporting pipeline. Recovery from a failed refresh is automatic on the next scheduled run; the target transaction ensures readers keep seeing the prior committed snapshot until a replacement is complete.
