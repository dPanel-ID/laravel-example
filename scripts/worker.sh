#!/usr/bin/env bash
#
# Queue worker: processes queued jobs (for example App\Jobs\RecordPing).
# Run it as a separate long-running process next to scripts/start.sh.
#
# Workers stop by themselves after QUEUE_MAX_TIME seconds (default one hour)
# so the process manager restarts them with fresh code and memory.
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${APP_DIR}"

export LOG_CHANNEL="${LOG_CHANNEL:-stderr}"

args=(
  --tries="${QUEUE_TRIES:-3}"
  --max-time="${QUEUE_MAX_TIME:-3600}"
  --sleep="${QUEUE_SLEEP:-3}"
)

if [[ -n "${QUEUE_NAMES:-}" ]]; then
  args+=(--queue="${QUEUE_NAMES}")
fi

echo "Starting queue worker on connection ${QUEUE_CONNECTION:-database}"
exec php artisan queue:work "${args[@]}"
