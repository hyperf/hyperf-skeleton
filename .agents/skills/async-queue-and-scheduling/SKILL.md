---
name: async-queue-and-scheduling
description: Adds Hyperf async queue jobs, consumers, crontab tasks, Task workers, and event listeners. Use when work should run outside the request, on a schedule, or in a separate process.
---

# Async Queue, Scheduling & Events

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `async-queue.md`, `crontab.md`, `task.md`, `event.md`, `process.md`.

None of the queue, crontab, or task components are installed in the base skeleton. Add only the components the application needs.

## Async Queue

```sh
composer require hyperf/async-queue
```

Configure `config/autoload/async_queue.php` (driver, Redis pool, `processes`, `concurrent.limit`, retry settings). Enable consumer processes either with the config `enable` flag or by registering `Hyperf\AsyncQueue\Process\ConsumerProcess` in `config/autoload/processes.php`.

A job is a small, serializable class:

```php
<?php

declare(strict_types=1);

namespace App\Job;

use Hyperf\AsyncQueue\Job;

class SendWelcomeEmail extends Job
{
    public function __construct(public int $userId)
    {
    }

    public function handle(): void
    {
        // Load what you need from the database inside handle().
    }
}
```

Push it through the driver:

```php
use Hyperf\AsyncQueue\Driver\DriverFactory;

$driver = $this->driverFactory->get('default');
$driver->push(new SendWelcomeEmail($userId), delay: 0);
```

- Constructor arguments are serialized into Redis. Pass scalar IDs, not objects that carry I/O (PDO, Redis, request).
- Load fresh state inside `handle()`; the database may have changed since the job was queued.
- Keep jobs idempotent: retries and duplicate delivery are possible.
- Set `maxAttempts` and implement `fail(Throwable $e)` for exhausted jobs that need cleanup or alerting.
- Keep jobs small; chain them instead of building one long-running job.
- Test `handle()` directly and test the decision to push separately.

## Crontab

```sh
composer require hyperf/crontab
```

Register `Hyperf\Crontab\Process\CrontabDispatcherProcess` in `config/autoload/processes.php` and enable the scheduler in `config/autoload/crontab.php`.

Define tasks with the annotation:

```php
use Hyperf\Crontab\Annotation\Crontab;

#[Crontab(name: 'CloseExpiredOrders', rule: '* * * * *', callback: 'execute', memo: 'Close expired orders')]
class CloseExpiredOrdersTask
{
    public function execute(): void
    {
        // Small, re-runnable unit of work.
    }
}
```

- Rules are standard crontab fields; a six-field rule adds seconds at the front.
- In annotation rules, escape slashes: `*\/5 * * * * *` means every five seconds.
- Use `singleton: true` when a run must not overlap itself.
- `onOneServer: true` requires a shared mutex backend; verify the configured mutex pool before relying on it.
- Scheduled callbacks should be short. Push heavy work into the async queue.
- Make scheduled work idempotent and safe to run after a restart or a missed window.

## Task Workers

```sh
composer require hyperf/task
```

Add `task_worker_num` and the Task callbacks to `config/autoload/server.php`. Task workers exist to run blocking code that cannot be hooked by the coroutine runtime.

```php
use Hyperf\Task\Annotation\Task;

class LegacyImageTask
{
    #[Task]
    public function resize(string $path): string
    {
        // Blocking extension or library call.
        return $path;
    }
}
```

- Keep task payloads small and serializable; do not return objects that carry I/O.
- Set `task_worker_num` deliberately; too few workers become a bottleneck, too many waste memory.
- Do not use Task workers for ordinary coroutine-safe I/O.

## Events & Listeners

- Define a plain event class in `app/Event/`.
- Implement `Hyperf\Event\Contract\ListenerInterface` in `app/Listener/` and register it in `config/autoload/listeners.php` or with `#[Hyperf\Event\Annotation\Listener]`.
- Dispatch with `Psr\EventDispatcher\EventDispatcherInterface::dispatch(new UserRegistered($user))`.
- Do not inject `EventDispatcherInterface` into a listener; dispatch from the service or command that owns the action.
- Listeners run in the request coroutine by default. For slow side effects, dispatch an async job instead.
- Use `priority` on `#[Listener]` when order matters; higher numbers run first.
