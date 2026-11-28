#!/usr/bin/env bash
#
# Release step: runs once per deploy, after the build and before the new
# version starts. It needs the application's runtime variables (APP_KEY, DB_*).
#
#   - links public/storage to storage/app/public
#   - runs database migrations (set DPANEL_RUN_MIGRATIONS=false to skip)
#   - caches config, routes, views and events (php artisan optimize)
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${APP_DIR}"

# Reads a value from the environment first, then from .env when present.
env_value() {
  local name="$1"
  if [[ -n "${!name:-}" ]]; then
    printf '%s' "${!name}"
  elif [[ -f ".env" ]]; then
    grep -E "^${name}=" .env | tail -n 1 | cut -d '=' -f 2- | tr -d '"' || true
  fi
}

app_key="$(env_value APP_KEY)"

if [[ -z "${app_key}" ]]; then
  echo "ERROR: APP_KEY is not set." >&2
  echo "       Set APP_KEY in Runtime variables (generate one with: php artisan key:generate --show)." >&2
  exit 1
fi

if [[ ! -d "vendor" ]]; then
  echo "ERROR: vendor/ is missing. Run scripts/build.sh first." >&2
  exit 1
fi

mkdir -p bootstrap/cache storage/app/public storage/framework/cache \
  storage/framework/sessions storage/framework/views storage/logs

# Log to stderr unless LOG_CHANNEL is set: `optimize` bakes this into the
# config cache that the web, worker and scheduler processes all read.
if [[ -z "$(env_value LOG_CHANNEL)" ]]; then
  export LOG_CHANNEL=stderr
fi

# SQLite needs its database file to exist before the first migration.
db_connection="$(env_value DB_CONNECTION)"
db_database="$(env_value DB_DATABASE)"
if [[ "${db_connection:-sqlite}" == "sqlite" && -z "${db_database}" ]]; then
  touch database/database.sqlite
fi

# Drop the config, route, view and event caches of an earlier release so the
# commands below read the current runtime variables. (optimize:clear is not
# used: it also flushes the cache store, which may not exist yet.)
echo "==> Clearing old caches"
php artisan config:clear
php artisan route:clear
php artisan view:clear
php artisan event:clear

echo "==> Linking public/storage"
php artisan storage:link --force

case "${DPANEL_RUN_MIGRATIONS:-true}" in
  0|false|FALSE|no|NO|off|OFF)
    echo "==> Skipping migrations (DPANEL_RUN_MIGRATIONS=${DPANEL_RUN_MIGRATIONS})"
    ;;
  *)
    # --isolated takes a lock in the cache store so only one server migrates
    # at a time. With CACHE_STORE=database that lock lives in the cache_locks
    # table, which does not exist before the first migration: migrate once
    # without the lock in that case.
    cache_store="$(env_value CACHE_STORE)"
    if [[ "${cache_store:-database}" == "database" ]] \
      && ! php artisan db:table cache_locks --json >/dev/null 2>&1; then
      echo "==> Running database migrations (first run, no cache_locks table yet)"
      php artisan migrate --force
    else
      echo "==> Running database migrations"
      php artisan migrate --force --isolated
    fi
    ;;
esac

echo "==> Caching config, routes, views and events"
php artisan optimize

echo "==> Release completed."
