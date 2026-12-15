#!/bin/sh
set -eu

if [ "$ANALYST_MIRROR_WRITER_USER" = "$POSTGRES_USER" ] ||
   [ "$ANALYST_READ_USER" = "$POSTGRES_USER" ] ||
   [ "$ANALYST_MIRROR_WRITER_USER" = "$ANALYST_READ_USER" ]; then
  echo "Analyst database admin, mirror writer, and Insights reader must use distinct role names" >&2
  exit 1
fi

psql --set=ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --set=database="$POSTGRES_DB" \
  --set=admin_role="$POSTGRES_USER" \
  --set=writer_user="$ANALYST_MIRROR_WRITER_USER" \
  --set=writer_password="$ANALYST_MIRROR_WRITER_PASSWORD" \
  --set=reader_user="$ANALYST_READ_USER" \
  --set=reader_password="$ANALYST_READ_PASSWORD" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', :'writer_user', :'writer_password')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'writer_user')\gexec
SELECT format('ALTER ROLE %I WITH LOGIN PASSWORD %L NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT', :'writer_user', :'writer_password')\gexec
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', :'reader_user', :'reader_password')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'reader_user')\gexec
SELECT format('ALTER ROLE %I WITH LOGIN PASSWORD %L NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT', :'reader_user', :'reader_password')\gexec
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE :"database" TO :"writer_user", :"reader_user";
GRANT USAGE ON SCHEMA public TO :"writer_user", :"reader_user";
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM :"writer_user", :"reader_user";
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO :"writer_user";
GRANT SELECT ON ALL TABLES IN SCHEMA public TO :"reader_user";
ALTER DEFAULT PRIVILEGES FOR ROLE :"admin_role" IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO :"writer_user";
ALTER DEFAULT PRIVILEGES FOR ROLE :"admin_role" IN SCHEMA public
  GRANT SELECT ON TABLES TO :"reader_user";
SQL
