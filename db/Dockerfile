FROM postgres:16-alpine
COPY schema.sql /docker-entrypoint-initdb.d/10-schema.sql
COPY init.sh /docker-entrypoint-initdb.d/20-init-app-role.sh
