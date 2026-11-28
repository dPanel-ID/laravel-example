<?php

namespace Tests\Feature;

use App\Jobs\RecordPing;
use App\Models\Ping;
use App\Models\User;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Queue;
use Inertia\Testing\AssertableInertia;
use Tests\TestCase;

class BackgroundDemoTest extends TestCase
{
    use RefreshDatabase;

    public function test_guests_are_redirected_to_the_login_page()
    {
        $this->get(route('background-demo'))->assertRedirect(route('login'));
        $this->post(route('background-demo.ping'))->assertRedirect(route('login'));
    }

    public function test_the_page_lists_recent_pings()
    {
        Ping::create(['source' => 'web', 'requested_at' => now()]);

        $this->actingAs(User::factory()->create())
            ->get(route('background-demo'))
            ->assertOk()
            ->assertInertia(fn (AssertableInertia $page) => $page
                ->component('background-demo')
                ->has('pings', 1));
    }

    public function test_users_who_have_not_confirmed_their_email_can_use_the_demo()
    {
        $user = User::factory()->unverified()->create();

        $this->actingAs($user)->get(route('background-demo'))->assertOk();
        $this->actingAs($user)->post(route('background-demo.ping'))->assertRedirect(route('background-demo'));
    }

    public function test_the_button_queues_a_record_ping_job()
    {
        Queue::fake();

        $this->actingAs(User::factory()->create())
            ->post(route('background-demo.ping'))
            ->assertRedirect(route('background-demo'));

        Queue::assertPushed(RecordPing::class, fn (RecordPing $job) => $job->source === 'web');
    }

    public function test_the_job_writes_a_ping_row()
    {
        (new RecordPing('test', now()))->handle();

        $this->assertDatabaseHas('pings', ['source' => 'test']);
    }

    public function test_old_pings_are_pruned()
    {
        $old = Ping::create(['source' => 'web', 'requested_at' => now()]);
        $old->forceFill(['created_at' => now()->subDays(2)])->save();
        Ping::create(['source' => 'web', 'requested_at' => now()]);

        $this->artisan('model:prune', ['--model' => [Ping::class]])->assertSuccessful();

        $this->assertSame(1, Ping::count());
    }

    public function test_the_scheduled_tasks_are_registered()
    {
        $events = collect(app(Schedule::class)->events());

        $this->assertTrue($events->contains(fn ($event) => $event->description === 'scheduler-heartbeat'));
        $this->assertTrue($events->contains(fn ($event) => str_contains($event->command ?? '', 'model:prune')));
    }
}
