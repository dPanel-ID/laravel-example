import { Form, Head, usePage } from '@inertiajs/react';
import Heading from '@/components/heading';
import { Button } from '@/components/ui/button';
import { backgroundDemo } from '@/routes';
import { ping as queuePing } from '@/routes/background-demo';

type Ping = {
    id: number;
    source: string;
    requested_at: string;
    created_at: string;
};

type Props = {
    queueConnection: string;
    pings: Ping[];
};

function waitedSeconds(ping: Ping): string {
    const waited =
        (new Date(ping.created_at).getTime() -
            new Date(ping.requested_at).getTime()) /
        1000;

    return `${Math.max(waited, 0).toFixed(1)}s`;
}

export default function BackgroundDemo({ queueConnection, pings }: Props) {
    const { flash } = usePage<{ flash: { status?: string | null } }>().props;

    return (
        <>
            <Head title="Queue and scheduler demo" />
            <div className="flex flex-col gap-6 p-4">
                <Heading
                    title="Queue and scheduler demo"
                    description={`The button queues a RecordPing job on the "${queueConnection}" queue connection. The queue worker (scripts/worker.sh) processes it and adds a row below. The scheduler logs "scheduler alive" every minute.`}
                />

                <Form {...queuePing.form()} options={{ preserveScroll: true }}>
                    {({ processing }) => (
                        <Button type="submit" disabled={processing}>
                            Queue a ping job
                        </Button>
                    )}
                </Form>

                {flash?.status && (
                    <p className="rounded-md border border-sidebar-border/70 px-3 py-2 text-sm">
                        {flash.status}
                    </p>
                )}

                <div>
                    <h2 className="mb-2 font-medium">Latest processed pings</h2>
                    {pings.length === 0 ? (
                        <p className="text-sm text-muted-foreground">
                            No pings yet. If you queued one and nothing shows up
                            after a refresh, the queue worker is not running.
                        </p>
                    ) : (
                        <ul className="divide-y divide-sidebar-border/70 rounded-md border border-sidebar-border/70 text-sm">
                            {pings.map((ping) => (
                                <li
                                    key={ping.id}
                                    className="flex justify-between gap-4 px-3 py-2"
                                >
                                    <span>
                                        #{ping.id} from {ping.source}
                                    </span>
                                    <span className="text-muted-foreground">
                                        {new Date(
                                            ping.created_at,
                                        ).toLocaleString()}{' '}
                                        (waited {waitedSeconds(ping)})
                                    </span>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>
            </div>
        </>
    );
}

BackgroundDemo.layout = {
    breadcrumbs: [
        {
            title: 'Queue & scheduler',
            href: backgroundDemo(),
        },
    ],
};
