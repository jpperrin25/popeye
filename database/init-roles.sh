#!/usr/bin/env bash

set -Eeuo pipefail

# ==================================================
# POPEYE — PostgreSQL application roles
# ==================================================

# Required environment variables

: "${POSTGRES_USER:?POSTGRES_USER is required}"
: "${POSTGRES_DB:?POSTGRES_DB is required}"

: "${POSTGRES_WORKER_USER:?POSTGRES_WORKER_USER is required}"
: "${POSTGRES_WORKER_PASSWORD:?POSTGRES_WORKER_PASSWORD is required}"

: "${POSTGRES_RESULT_USER:?POSTGRES_RESULT_USER is required}"
: "${POSTGRES_RESULT_PASSWORD:?POSTGRES_RESULT_PASSWORD is required}"

# Validate expected application identities

if [[ "$POSTGRES_WORKER_USER" != "popeye_worker" ||
      "$POSTGRES_RESULT_USER" != "popeye_result" ||
      "$POSTGRES_USER" == "$POSTGRES_WORKER_USER" ||
      "$POSTGRES_USER" == "$POSTGRES_RESULT_USER" ]]; then
    echo "ERROR: invalid application role configuration" >&2
    exit 1
fi

echo "[POPEYE] Configuring PostgreSQL application roles"

# Create roles and configure privileges atomically

psql \
    --username="$POSTGRES_USER" \
    --dbname="$POSTGRES_DB" \
    --no-password \
    --no-psqlrc \
    --set=ON_ERROR_STOP=1 \
    --set=db_name="$POSTGRES_DB" <<'SQL'

BEGIN;

CREATE ROLE popeye_worker
    NOLOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOREPLICATION
    NOBYPASSRLS;

CREATE ROLE popeye_result
    NOLOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOREPLICATION
    NOBYPASSRLS;

REVOKE ALL PRIVILEGES
ON DATABASE :"db_name"
FROM PUBLIC;

REVOKE ALL PRIVILEGES
ON SCHEMA public
FROM PUBLIC;

REVOKE ALL PRIVILEGES
ON TABLE public.votes
FROM PUBLIC;

GRANT CONNECT
ON DATABASE :"db_name"
TO popeye_worker, popeye_result;

GRANT USAGE
ON SCHEMA public
TO popeye_worker, popeye_result;

GRANT SELECT, INSERT, UPDATE
ON TABLE public.votes
TO popeye_worker;

GRANT SELECT
ON TABLE public.votes
TO popeye_result;

COMMIT;

SQL

# Assign passwords using psql's secure password command

set_role_password() {
    local role="$1"
    local password="$2"

    printf '%s\n%s\n' "$password" "$password" |
        psql \
            --username="$POSTGRES_USER" \
            --dbname="$POSTGRES_DB" \
            --no-password \
            --no-psqlrc \
            --set=ON_ERROR_STOP=1 \
            --command="\\password $role"
}

set_role_password \
    "$POSTGRES_WORKER_USER" \
    "$POSTGRES_WORKER_PASSWORD"

set_role_password \
    "$POSTGRES_RESULT_USER" \
    "$POSTGRES_RESULT_PASSWORD"

# Enable login only after password configuration

psql \
    --username="$POSTGRES_USER" \
    --dbname="$POSTGRES_DB" \
    --no-password \
    --no-psqlrc \
    --set=ON_ERROR_STOP=1 <<'SQL'

BEGIN;

ALTER ROLE popeye_worker LOGIN;

ALTER ROLE popeye_result LOGIN;

COMMIT;

SQL

echo "[POPEYE] Application roles configured successfully"