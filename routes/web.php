<?php

use App\Http\Controllers\BackgroundDemoController;
use Illuminate\Support\Facades\Route;

Route::inertia('/', 'welcome')->name('home');

Route::middleware(['auth', 'verified'])->group(function () {
    Route::inertia('dashboard', 'dashboard')->name('dashboard');
});

// Queue and scheduler demo (see App\Jobs\RecordPing and routes/console.php).
// Signed-in users can try it before confirming their email address: a fresh
// deploy usually has no mail server yet, so the confirmation email only
// reaches the application log.
Route::middleware('auth')->group(function () {
    Route::get('background-demo', [BackgroundDemoController::class, 'show'])
        ->name('background-demo');
    Route::post('background-demo/ping', [BackgroundDemoController::class, 'store'])
        ->middleware('throttle:10,1')
        ->name('background-demo.ping');
});

require __DIR__.'/settings.php';
