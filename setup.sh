
#!/usr/bin/env bash

# ==========================================
# POPEYE — Automated Setup
# ==========================================
# Secure local configuration and Docker build.
# Existing credentials are never overwritten.
# ==========================================

set +x
set +v
set -Eeuo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

umask 077

# ==========================================
# DISPLAY
# ==========================================

info() {
    printf '\n[INFO] %s\n' "$1"
}

success() {
    printf '[OK] %s\n' "$1"
}

fail() {
    printf '[ERROR] %s\n' "$1" >&2
    exit 1
}

printf '\n'
printf '%s\n' '=========================================='
printf '%s\n' '        POPEYE — AUTOMATED SETUP'
printf '%s\n' '=========================================='

# ==========================================
# STEP 1 — PREREQUISITES
# ==========================================

info "Checking prerequisites..."

for tool in git docker openssl; do
    command -v "$tool" >/dev/null 2>&1 \
        || fail "$tool is not installed."

    success "$tool is available."
done

docker compose version >/dev/null 2>&1 \
    || fail "Docker Compose is not available."

success "Docker Compose is available."

docker info >/dev/null 2>&1 \
    || fail "Docker daemon is unavailable. Start Docker and check permissions."

success "Docker daemon is running."

# ==========================================
# STEP 2 — PROJECT FILES
# ==========================================

info "Checking project files..."

for file in \
    compose.yaml \
    .env.example \
    poll/Dockerfile \
    worker/Dockerfile \
    result/Dockerfile \
    database/schema.sql \
    database/init-roles.sh
do
    [[ -f "$file" && -r "$file" ]] \
        || fail "Missing or unreadable file: $file"
done

success "All required project files are available."

git check-ignore -q .env \
    || fail ".env is not protected by Git."

success ".env is ignored by Git."

# ==========================================
# STEP 3 — LOCAL CONFIGURATION
# ==========================================

info "Preparing local configuration..."

[[ ! -L .env ]] \
    || fail ".env must not be a symbolic link."

if [[ -e .env ]]; then

    [[ -f .env && -r .env ]] \
        || fail "Existing .env is not a readable regular file."

    chmod 600 .env

    success "Existing .env preserved."

else

    # Refuse to generate new credentials if persistent
    # data already exists for the selected project.

    project_name="${COMPOSE_PROJECT_NAME:-popeye}"

    for volume in \
        "${project_name}_redis_data" \
        "${project_name}_postgres_data"
    do
        if docker volume inspect "$volume" >/dev/null 2>&1; then
            fail "Existing volume $volume detected. Restore the original .env before continuing."
        fi
    done

    # Validate the expected template.

    grep -qx 'POSTGRES_WORKER_USER=popeye_worker' .env.example \
        || fail "Invalid Worker user in .env.example."

    grep -qx 'POSTGRES_RESULT_USER=popeye_result' .env.example \
        || fail "Invalid Result user in .env.example."

    for key in \
        REDIS_PASSWORD \
        POSTGRES_DB \
        POSTGRES_USER \
        POSTGRES_PASSWORD \
        POSTGRES_WORKER_PASSWORD \
        POSTGRES_RESULT_PASSWORD
    do
        count=$(grep -c "^${key}=" .env.example || true)

        [[ "$count" -eq 1 ]] \
            || fail "Invalid template variable: $key"
    done

    # Generate four independent 256-bit secrets.

    redis_password=$(openssl rand -hex 32)
    admin_password=$(openssl rand -hex 32)
    worker_password=$(openssl rand -hex 32)
    result_password=$(openssl rand -hex 32)

    # Prevent accidental overwrite.

    (
        set -o noclobber

        exec 3> .env
        trap 'rm -f -- .env' EXIT

        while IFS= read -r line || [[ -n "$line" ]]; do
            case "$line" in

                REDIS_PASSWORD=*)
                    printf 'REDIS_PASSWORD=%s\n' "$redis_password"
                    ;;

                POSTGRES_PASSWORD=*)
                    printf 'POSTGRES_PASSWORD=%s\n' "$admin_password"
                    ;;

                POSTGRES_WORKER_PASSWORD=*)
                    printf 'POSTGRES_WORKER_PASSWORD=%s\n' "$worker_password"
                    ;;

                POSTGRES_RESULT_PASSWORD=*)
                    printf 'POSTGRES_RESULT_PASSWORD=%s\n' "$result_password"
                    ;;

                POSTGRES_DB=CHANGE_ME|POSTGRES_DB=)
                    printf 'POSTGRES_DB=popeye\n'
                    ;;

                POSTGRES_USER=CHANGE_ME|POSTGRES_USER=)
                    printf 'POSTGRES_USER=popeye\n'
                    ;;

                *)
                    printf '%s\n' "$line"
                    ;;

            esac

        done < .env.example >&3

        exec 3>&-

        chmod 600 .env

        trap - EXIT
    )

    unset redis_password
    unset admin_password
    unset worker_password
    unset result_password

    success "Four secure passwords generated."
    success "Local .env created."

fi

success ".env permissions restricted to 600."

# ==========================================
# STEP 4 — COMPOSE VALIDATION
# ==========================================

info "Validating Docker Compose configuration..."

docker compose config --quiet \
    || fail "Docker Compose configuration is invalid."

success "Docker Compose configuration is valid."

# ==========================================
# STEP 5 — BUILD WITHOUT CACHE
# ==========================================

info "Building application images without cache..."

for service in poll worker result; do

    info "Building $service..."

    docker compose build --no-cache "$service" \
        || fail "Build failed for $service."

    success "$service image built successfully."

done

# ==========================================
# STEP 6 — COMPLETION
# ==========================================

printf '\n'
printf '%s\n' '=========================================='
printf '%s\n' '         SETUP COMPLETED'
printf '%s\n' '=========================================='

printf '\nStart the application:\n\n'
printf '%s\n' '  docker compose up -d --no-build --wait --wait-timeout 120'

printf '\nApplication interfaces:\n\n'
printf '%s\n' '  POLL   : http://localhost:8081'
printf '%s\n' '  RESULT : http://localhost:8082'

printf '\nCheck service status:\n\n'
printf '%s\n' '  docker compose ps'

printf '\nStop the application without losing data:\n\n'
printf '%s\n' '  docker compose down'

printf '\n'
success "POPEYE is ready to start."
