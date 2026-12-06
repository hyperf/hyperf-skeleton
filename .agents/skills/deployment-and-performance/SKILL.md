---
name: deployment-and-performance
description: Prepares Hyperf services for production with correct worker, OPcache, pool, memory, tracing, logging, and deployment settings. Use when tuning performance, deploying, or diagnosing memory and throughput issues.
---

# Deployment & Performance

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `quick-start/overview.md`, `config.md`, `coroutine-server.md`, `memory.md`, `pool.md`, `logger.md`, `exception-handler.md`.

Hyperf runs as a long-lived CLI process. PHP-FPM tuning advice does not apply: there is no per-request bootstrap, but worker memory, connection pools, and leaks now matter.

## PHP Runtime

- Run PHP with `opcache.enable_cli=1`. Hyperf boots from the CLI, so CLI OPcache is the one that matters.
- After deploying immutable code, set `opcache.validate_timestamps=0` and restart workers so new code is loaded.
- Disable Xdebug in production. Keep JIT off unless you have measured a win for this workload.
- Set a realistic `memory_limit`; a worker that exhausts memory is killed, dropping in-flight requests.
- Use a PHP build with the Swoole/Swow version the project targets; record it in the image.

## Server Configuration

`config/autoload/server.php` controls the runtime:

- `worker_num`: start at one worker per CPU core. I/O-bound services sometimes benefit from more; measure.
- `max_request`: recycle workers periodically (the skeleton uses `100000`) to bound slow leaks.
- `max_coroutine`: cap concurrency so a single worker cannot spawn unbounded coroutines.
- `task_worker_num`: only when using `hyperf/task`; size it for blocking work, not for ordinary I/O.
- `open_tcp_nodelay`, socket buffers, and `package_max_length`: tune for request/response size, not by habit.
- `mode`: the skeleton uses `SWOOLE_BASE`. Evaluate `SWOOLE_PROCESS` for higher connection counts and test under load.
- Enable HTTP/2 only when clients need it; it changes connection behavior and should be load-tested.

## Connection Pools

- Db and Redis pools are per-worker. Pool size × workers must fit the upstream limit, with headroom.
- Leave room for migrations, admin tools, and other services when sizing MySQL `max_connections`.
- A saturated pool appears as latency; set `wait_timeout` so requests fail fast instead of piling up.
- Do not hold connections across slow operations or coroutine sleeps.

## Tracing, Logging & Middleware

- Tracing exporters can dominate request cost. A tracer configured for 100% sampling with an unreachable collector can grow worker memory until OOM and cut throughput substantially; disable it, lower the sampling rate, or ensure the collector is reachable and bounded.
- Keep global middleware minimal. Every middleware runs on every request; measure tracing, CORS, and logging middleware before enabling them globally.
- Log at `warning` or higher in production. Avoid per-request info logs.
- Log to stderr or a rotating channel; never write unbounded daily files inside the container.
- Do not leak stack traces or SQL in production error responses.

## Deployment Steps

1. Install production dependencies: `composer install --no-dev --optimize-autoloader`.
2. Clear the compiled container if the deployment does not do it: `rm -rf runtime/container`.
3. Start or gracefully restart workers: `php bin/hyperf.php start` (use your process supervisor or container orchestrator).
4. Verify with a lightweight health endpoint that does not query every dependency.
5. Watch worker memory, CPU, coroutine count, pool wait time, and p95/p99 latency after rollout.

- Restart workers after changing annotations, routes, or config; compiled metadata lives in `runtime/container`.
- Run multiple instances behind a load balancer for zero-downtime deploys.
- Pin the PHP, Swoole, and Hyperf versions in the image; upgrade deliberately and re-run the test suite.

## Capacity Testing

- Use a load generator on a separate machine. Running it on the application host measures contention, not capacity.
- Test the real payloads and query mix, not only a static endpoint.
- Record requests per second, p95/p99 latency, error rate, worker CPU, worker memory, and pool saturation together.
- Test failure modes: database slow or down, Redis down, tracing collector down, and a saturated pool.
- Re-run the same scenario after every major version or config change.

## Common Pitfalls

- Singleton state leaking between requests (request data stored on a controller or service property).
- Blocking calls in coroutines (`sleep`, synchronous HTTP, unhooked extensions).
- Unbounded coroutine fan-out per request.
- Tracing or debug middleware left enabled in production.
- Pool sizes that exceed the database's connection limit during a rolling deploy.
- Relying on `runtime/container` from a previous release after changing annotations.
