#!/usr/bin/env bash
#
# Build step: install dependencies and compile frontend assets.
#
# This step only gets build variables. It does not need APP_KEY, a database or
# a .env file, and it never touches the database. Database migrations, the
# storage link and Laravel caches belong to the release step (scripts/release.sh),
# which runs with the application's runtime variables.
#
# Legacy mode: if your deployment has no release step yet (the old "build +
# start" setup), set DPANEL_RELEASE_IN_BUILD=true and this script also runs
# scripts/release.sh at the end.
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${APP_DIR}"

export COMPOSER_ALLOW_SUPERUSER="${COMPOSER_ALLOW_SUPERUSER:-1}"
export APP_ENV="${APP_ENV:-production}"
export APP_DEBUG="${APP_DEBUG:-false}"
export OCTANE_SERVER="${OCTANE_SERVER:-frankenphp}"
export LOG_CHANNEL="${LOG_CHANNEL:-stderr}"

echo "==> Building Laravel application in ${APP_DIR}"

mkdir -p bootstrap/cache storage/app/public storage/framework/cache \
  storage/framework/sessions storage/framework/views storage/logs

echo "==> Installing PHP dependencies"
composer install --no-dev --optimize-autoloader --no-interaction --prefer-dist

# Octane needs a FrankenPHP binary. dPanel's FrankenPHP dependency puts one on
# PATH; download it into the project only when none is available.
if ! command -v frankenphp >/dev/null 2>&1 && [[ ! -x "frankenphp" ]]; then
  echo "==> FrankenPHP not found on PATH, downloading it with Octane"
  php artisan octane:install --server=frankenphp --no-interaction
fi

echo "==> Installing frontend dependencies"
if [[ -f "package-lock.json" ]]; then
  npm ci --include=dev --no-audit --no-fund
elif [[ -f "pnpm-lock.yaml" ]] && command -v pnpm >/dev/null 2>&1; then
  pnpm install --frozen-lockfile --prod=false
elif [[ -f "yarn.lock" ]] && command -v yarn >/dev/null 2>&1; then
  yarn install --frozen-lockfile --production=false
else
  npm install --include=dev --no-audit --no-fund
fi

echo "==> Building frontend assets"
rm -rf public/build
rm -f public/hot
npm run build

if [[ ! -f "public/build/manifest.json" ]]; then
  echo "ERROR: the Vite build finished without public/build/manifest.json." >&2
  echo "       Check the npm output above for errors." >&2
  exit 1
fi

case "${DPANEL_RELEASE_IN_BUILD:-false}" in
  1|true|TRUE|yes|YES|on|ON)
    echo "==> DPANEL_RELEASE_IN_BUILD is set: running the release step now (legacy mode)"
    # Older setups had no Runtime variables for APP_KEY: keep a local .env
    # with a generated key, as the previous version of this script did.
    if [[ -z "${APP_KEY:-}" && ! -f ".env" ]]; then
      cp .env.example .env
      sed -i.bak -e 's/^APP_ENV=.*/APP_ENV=production/' -e 's/^APP_DEBUG=.*/APP_DEBUG=false/' .env
      rm -f .env.bak
    fi
    if [[ -z "${APP_KEY:-}" ]] && ! grep -qE '^APP_KEY=base64:.+' .env; then
      php artisan key:generate --force --no-interaction
    fi
    "${APP_DIR}/scripts/release.sh"
    ;;
esac

echo "==> Build completed."
