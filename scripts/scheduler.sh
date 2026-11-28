#!/usr/bin/env bash
#
# Scheduler: runs the tasks defined in routes/console.php.
#
# Call this every minute (for example from cron):
#   * * * * * /path/to/app/scripts/scheduler.sh
# or run `php artisan schedule:work` as one long-running process instead.
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${APP_DIR}"

export LOG_CHANNEL="${LOG_CHANNEL:-stderr}"

exec php artisan schedule:run --no-interaction
