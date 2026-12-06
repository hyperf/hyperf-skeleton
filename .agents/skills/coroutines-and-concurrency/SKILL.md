---
name: coroutines-and-concurrency
description: Writes coroutine-safe Hyperf code using Context, Parallel, WaitGroup, channels, timeouts, and Task workers. Use when handling shared state, parallel calls, blocking APIs, or concurrency bugs.
---

# Coroutines & Concurrency

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `coroutine.md`, `coroutine-server.md`, `task.md`, `di.md`.

## The Core Model

Every HTTP request runs in its own coroutine inside a long-lived worker. Coroutines share process memory and are scheduled cooperatively: the runtime can switch to another coroutine only at coroutine-aware I/O points.

Two rules follow:

1. **Never block the coroutine.** A blocking call stalls every coroutine in that worker.
2. **Never share mutable per-request state through singletons.** Use local variables or coroutine context.

## Blocking Calls to Avoid

- `sleep()`, `usleep()`, long `for` loops, and heavy CPU work.
- `file_get_contents()`, synchronous `curl`, and raw sockets that are not hooked.
- Synchronous extensions and clients that the runtime cannot hook (for example, some MongoDB drivers).
- Nested blocking calls inside an otherwise coroutine-safe client.

Replace them with:

- `Hyperf\Coroutine\Coroutine::sleep()` for delays.
- `hyperf/guzzle` (`Hyperf\Guzzle\ClientFactory`) for HTTP calls, with explicit timeouts.
- `Hyperf\Redis\Redis` and `Db` for storage.
- A Task worker (`hyperf/task`) for libraries that cannot be hooked.

## Coroutine Context

Use `Hyperf\Context\Context` for request-scoped values. Context is isolated per coroutine and released when the coroutine ends.

```php
use Hyperf\Context\Context;

Context::set('tenant_id', $tenantId);

$tenantId = Context::get('tenant_id', 0);
$hasTenant = Context::has('tenant_id');
```

- Do not use `global`, `static`, or singleton properties for request state.
- Context is not a cache. Do not store large payloads or objects that need explicit cleanup.
- Framework request/response proxies already use Context; inject `RequestInterface`/`ResponseInterface` instead of caching them yourself.

## Concurrency Primitives

```php
use Hyperf\Coroutine\Coroutine;
use Hyperf\Coroutine\Exception\ParallelExecutionException;
use Hyperf\Coroutine\Parallel;
use Hyperf\Coroutine\WaitGroup;

try {
    $parallel = new Parallel(5); // at most five child coroutines at once
    $parallel->add(fn () => $userClient->load($id));
    $parallel->add(fn () => $orderClient->summary($id));
    $results = $parallel->wait();
} catch (ParallelExecutionException $e) {
    // Inspect $e->getResults() and $e->getThrowables().
}

$wg = new WaitGroup();
$wg->add(2);
$wg->done();
$wg->wait();
```

- `go()` / `co()` / `Coroutine::create()` start a coroutine; `Coroutine::id()` identifies it.
- `WaitGroup` and `Parallel` block only the current coroutine, not the worker.
- `Parallel` accepts a concurrency limit in its constructor; use it to protect downstream services.
- `Swoole\Coroutine\Channel` is for producer/consumer handoff; always bound the channel and handle closure.
- `defer()` runs at the end of the current coroutine, LIFO. Use it for releasing resources.
- Do not spawn unbounded coroutines per request. Bound fan-out and use a queue or pool for large workloads.

## Timeouts & Failure

- Set timeouts on every HTTP, Redis, and DB call; a missing timeout becomes a stuck coroutine.
- Handle exceptions inside child coroutines; an uncaught exception must not take down a worker.
- Prefer `Parallel` with a bounded concurrency limit over a loop of `go()` calls.
- Log failures with enough context (request ID, upstream, status) to diagnose them.

## Pools

- Db and Redis clients are pooled; acquire and release within the same coroutine scope.
- Do not store raw connections on singletons or in Context.
- Size pools from worker count: `max_connections` × workers must fit the upstream limit.
- A saturated pool shows up as latency, not errors; monitor wait time and pool usage.

## CPU-Bound Work

Coroutines do not create CPU parallelism. For CPU-heavy work, use a Task worker, a dedicated process, or an external service. Do not run large computations inside a request coroutine.
