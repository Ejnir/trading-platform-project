#!/bin/sh
set -eu

psql --set=ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --set=database="$POSTGRES_DB" \
  --set=sync_user="$ANALYST_SOURCE_SYNC_USER" \
  --set=sync_password="$ANALYST_SOURCE_SYNC_PASSWORD" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', :'sync_user', :'sync_password')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'sync_user')\gexec
SELECT format('ALTER ROLE %I WITH LOGIN PASSWORD %L NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT', :'sync_user', :'sync_password')\gexec
GRANT CONNECT ON DATABASE :"database" TO :"sync_user";
GRANT USAGE ON SCHEMA public TO :"sync_user";
REVOKE CREATE ON SCHEMA public FROM :"sync_user";
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM :"sync_user";
GRANT SELECT ON TABLE public.order_events, public.instruments, public.stock_exchanges, public.markets TO :"sync_user";
SQL
