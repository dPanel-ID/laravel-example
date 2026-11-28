<?php

namespace App\Http\Controllers;

use App\Jobs\RecordPing;
use App\Models\Ping;
use Illuminate\Http\RedirectResponse;
use Inertia\Inertia;
use Inertia\Response;

class BackgroundDemoController extends Controller
{
    /**
     * Show the latest pings written by the queue worker.
     */
    public function show(): Response
    {
        return Inertia::render('background-demo', [
            'queueConnection' => config('queue.default'),
            'pings' => Ping::query()
                ->latest('id')
                ->limit(10)
                ->get(['id', 'source', 'requested_at', 'created_at']),
        ]);
    }

    /**
     * Queue a RecordPing job. The page shows the new row once a worker runs it.
     */
    public function store(): RedirectResponse
    {
        RecordPing::dispatch('web', now());

        return to_route('background-demo')
            ->with('status', 'Job queued. Refresh in a few seconds to see it processed by the worker.');
    }
}
