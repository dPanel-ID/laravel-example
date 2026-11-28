<?php

namespace App\Jobs;

use App\Models\Ping;
use Carbon\CarbonInterface;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Log;

/**
 * Demo background job: records a ping row and writes a log line.
 *
 * It runs only when a queue worker is running (see scripts/worker.sh).
 */
class RecordPing implements ShouldQueue
{
    use Queueable;

    /**
     * Create a new job instance.
     */
    public function __construct(
        public string $source,
        public CarbonInterface $requestedAt,
    ) {}

    /**
     * Execute the job.
     */
    public function handle(): void
    {
        $ping = Ping::create([
            'source' => $this->source,
            'requested_at' => $this->requestedAt,
        ]);

        Log::info('RecordPing job processed', [
            'ping_id' => $ping->id,
            'source' => $ping->source,
            'waited_ms' => (int) $this->requestedAt->diffInMilliseconds(now()),
        ]);
    }
}
