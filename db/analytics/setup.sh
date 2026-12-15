#!/bin/sh
set -eu

for migration in /migrations/*.sql; do
  psql --set=ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$migration"
done
sh /setup/setup-roles.sh
