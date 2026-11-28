<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

/*
|--------------------------------------------------------------------------
| Scheduled tasks
|--------------------------------------------------------------------------
|
| These run when `php artisan schedule:run` is called every minute (or when
| `php artisan schedule:work` runs as a long-lived process).
|
*/

Schedule::call(fn () => Log::info('scheduler alive'))
    ->everyMinute()
    ->name('scheduler-heartbeat')
    ->withoutOverlapping();

// Removes old demo pings (see App\Models\Ping::prunable()).
Schedule::command('model:prune')->hourly();

// Removes failed queue jobs older than a week.
Schedule::command('queue:prune-failed --hours=168')->daily();
