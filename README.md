# Laravel Example for dPanel

A small, ready-to-deploy Laravel 13 app that shows how to run Laravel on a
server managed by [dPanel](https://dnocs.devetek.app). Use it to try a deploy,
or copy its `scripts/` folder into your own Laravel project.

What is inside:

- **Laravel 13** from the official **React starter kit** (Inertia + React, Vite,
  Tailwind CSS), with registration, login, password reset, email verification,
  two-factor authentication and profile settings.
- **Laravel Octane** with **FrankenPHP**: the app stays loaded in memory, so
  pages answer fast.
- A **queue and scheduler demo** at `/background-demo` (after logging in): a button queues a
  `RecordPing` job, a worker processes it, and the scheduler writes
  `scheduler alive` to the log every minute.
- A health check at **`/up`**.
- Deploy scripts in `scripts/` that split the work into **build**, **release**
  and **run**.

## Requirements

| Tool     | Version                                                      |
| -------- | ------------------------------------------------------------ |
| PHP      | 8.4 or newer                                                 |
| Node.js  | 20.19+ or 22.12+                                             |
| Composer | 2                                                            |
| Database | PostgreSQL or MariaDB (SQLite is fine for a quick local try) |

PHP extensions: the usual Laravel set (`ctype`, `curl`, `dom`, `fileinfo`,
`mbstring`, `openssl`, `pdo` plus the driver for your database, `tokenizer`,
`xml`). FrankenPHP is used to serve the app; if it is not installed, the build
downloads it.

## Deploy on dPanel

Follow the step-by-step tutorial:
**[Deploy a Laravel app](https://dnocs.devetek.app/docs/tutorials/deploy-laravel)**.

In short:

1. Create a server (or connect your own) and add a **PostgreSQL** or
   **MariaDB** database, plus the **PHP**, **Node.js** and **FrankenPHP**
   modules.
2. Create an application from this repository. dPanel recognises Laravel (the
   `artisan` file) and fills in the **Laravel preset**: runtimes, build,
   release, start command, health check and production variables. Check it and
   change what you need.
3. In the **Environment** step, press **Create database**: dPanel creates the
   database and its user on your server and writes `DB_CONNECTION`,
   `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME` and `DB_PASSWORD` into
   the **Runtime variables** (with Redis installed, **Connect Redis** does the
   same for `REDIS_*`). Then add your address:

    ```dotenv
    APP_URL=https://your-domain.example
    ```

    You do not set `APP_KEY`: dPanel creates it and keeps it.
    `.env.example` lists every option with a short explanation.

4. Turn on the **queue worker** and the **scheduler** if you want the
   `/background-demo` page to work (see below). Any signed-in user can open
   it, also before confirming their email address.
5. Deploy, then add a load balancer with HTTPS and open `https://your-domain/up`.

### The definition file

`.devetek/laravel.yml` is this repository's application definition, in the
same format dPanel uses for the preset: `setup`, `build`, `release`, `run`,
`post_deploy`, `processes` and `health_check` (and an optional `php_ini`). It
uses the scripts below, and turns the worker and the scheduler on. Pick it as
the application's definition to use it as it is, or deploy with:

```bash
dnocs application deploy --definition .devetek/laravel.yml
```

## What each script does

| Script                 | When it runs                                   | What it does                                                                                                                                                                                          |
| ---------------------- | ---------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `scripts/build.sh`     | Build step                                     | `composer install --no-dev`, downloads FrankenPHP if it is missing, `npm ci`, `npm run build`, and checks that `public/build/manifest.json` exists. It needs no `.env`, no `APP_KEY` and no database. |
| `scripts/release.sh`   | Once per deploy, before the new version starts | Stops with a clear error if `APP_KEY` is missing, then `storage:link`, `migrate --force --isolated` (skip with `DPANEL_RUN_MIGRATIONS=false`) and `optimize`. Needs the runtime variables.            |
| `scripts/start.sh`     | The web process                                | Starts Octane with FrankenPHP on `$PORT` (falls back to `APP_PORT`, then `8000`).                                                                                                                     |
| `scripts/worker.sh`    | Queue worker process                           | `php artisan queue:work --tries=3 --max-time=3600 --sleep=3`.                                                                                                                                         |
| `scripts/scheduler.sh` | Every minute                                   | `php artisan schedule:run`.                                                                                                                                                                           |

### Older setups with only a build and a run step

If your application was created before the release step existed, it runs only
`scripts/build.sh` and `scripts/start.sh`. Add this build variable so the build
also runs the release step:

```dotenv
DPANEL_RELEASE_IN_BUILD=true
```

This is a legacy mode: the release then runs without your runtime variables,
and when no `APP_KEY` is given the build creates a local `.env` with a new key,
like older versions of this script did. Move to a separate release step when
you can.

### Start script options

| Variable                     | Default                 | Meaning                                                                                                                                                                                                                                                                                                                                                           |
| ---------------------------- | ----------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `PORT`                       | `APP_PORT`, then `8000` | Port to listen on.                                                                                                                                                                                                                                                                                                                                                |
| `APP_HOST`                   | `0.0.0.0`               | Address to listen on.                                                                                                                                                                                                                                                                                                                                             |
| `OCTANE_WORKERS`             | `auto`                  | Number of Octane workers.                                                                                                                                                                                                                                                                                                                                         |
| `OCTANE_MAX_REQUESTS`        | `500`                   | Restart a worker after this many requests.                                                                                                                                                                                                                                                                                                                        |
| `OCTANE_DISABLE_CADDY_ADMIN` | `false`                 | Optional. `true` starts FrankenPHP with `config/caddyfiles/frankenphp.admin-off.Caddyfile`, which turns off Caddy's admin port 2019. dPanel's gateway no longer uses that port, so you do not need it; it is harmless to keep. Use it only when something else on the server uses port 2019, and then restart the service instead of `php artisan octane:reload`. |
| `OCTANE_CADDYFILE`           | none                    | Path to your own Caddyfile.                                                                                                                                                                                                                                                                                                                                       |

## Queue worker and scheduler

The app uses the **database** queue driver by default, so it works without
Redis. To use Redis instead, set `QUEUE_CONNECTION=redis` (and the `REDIS_*`
variables).

- **Worker:** on dPanel, turn on the **worker** process (`processes` in the
  definition). Elsewhere, run `scripts/worker.sh` as a second, long-running
  process next to the web process. Without it, queued jobs wait in the `jobs`
  table forever.
- **Scheduler:** on dPanel, turn on the **scheduler** process (type
  `schedule`, every minute). Elsewhere, run `php artisan schedule:run` (or
  `scripts/scheduler.sh`) every minute, for example from cron:

    ```cron
    * * * * * cd /path/to/app && php artisan schedule:run >> /dev/null 2>&1
    ```

    Or keep `php artisan schedule:work` running as one process.

The scheduled tasks live in `routes/console.php`:

- every minute: log `scheduler alive`;
- hourly: `model:prune` removes demo pings older than a day;
- daily: `queue:prune-failed` removes failed jobs older than a week.

After each deploy, run `php artisan reload` (or `php artisan queue:restart`)
so workers pick up the new code.

**Try it:** register an account, open **Queue & scheduler** in the sidebar
(`/background-demo`), click **Queue a ping job**, and refresh.
The ping appears once the worker has processed it, and the log shows
`RecordPing job processed`.

## Run it locally

```bash
composer install
npm ci
cp .env.example .env
php artisan key:generate
touch database/database.sqlite
php artisan migrate
composer run dev     # web server, queue worker, logs and Vite together
```

Then open <http://localhost:8000>.

To try the production scripts locally:

```bash
./scripts/build.sh
./scripts/release.sh
APP_PORT=9001 ./scripts/start.sh
```

Run the tests with `php artisan test`.

## Troubleshooting

### "No application encryption key has been specified" or the release says `APP_KEY is not set`

dPanel creates `APP_KEY` for Laravel applications and gives it to every
deploy. If you still see this, the application is not marked as Laravel (it
was created before the preset): set its framework to Laravel and deploy again,
or set your own `APP_KEY` as a secret Runtime variable
(`php artisan key:generate --show`, the whole value including `base64:`).
Keep the same key forever: changing it logs everyone out and makes encrypted
data unreadable.

### "Vite manifest not found at public/build/manifest.json"

The frontend was not built. Check the build log for `npm` errors, and make sure
Node.js 20.19+ or 22.12+ is installed. If a `public/hot` file was committed,
delete it: it makes Laravel look for the Vite dev server.

### Uploaded files return 404

`public/storage` must link to `storage/app/public`. The release step runs
`php artisan storage:link --force`; run it again if the link is missing.

### "419 Page Expired" when submitting a form

The session or CSRF token is not kept between requests. Check that:

- `APP_URL` matches the address in the browser, including `https://`;
- the sessions table exists (the release step migrates it) when
  `SESSION_DRIVER=database`;
- `APP_KEY` did not change between deploys.

### Links or assets use `http://` behind HTTPS

The load balancer ends HTTPS and forwards plain HTTP. `bootstrap/app.php`
trusts the proxy's `X-Forwarded-*` headers with `trustProxies(at: '*')`, so
Laravel sees the original `https://`. Copy that line if you use these scripts in
your own project, and set `APP_URL` with `https://`.

### Where are the logs?

`LOG_CHANNEL=stderr` sends application logs to the process output, so they
appear in the dPanel log view (and in `journalctl -u <service>` on the server),
not in `storage/logs/laravel.log`. PHP errors also go to stderr.

### Jobs stay queued

The worker is not running. Turn on the **worker** process (it runs
`scripts/worker.sh`) and check its log. Failed jobs are listed with `php artisan queue:failed`.

### Config changes do not apply

The release step caches the configuration (`php artisan optimize`). Change the
Runtime variables and deploy again, so the release step rebuilds the cache.
