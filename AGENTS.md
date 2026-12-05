# Hyperf Application Agent Guide

This repository is a Hyperf 3.2 application skeleton for PHP 8.2+. Hyperf is a PHP coroutine framework that runs on Swoole or Swow. Most application objects are singletons shared by all coroutines in a worker, and every request runs in its own coroutine.

## Project Layout

| Path | Purpose |
| --- | --- |
| `app/Controller/` | HTTP controllers. Keep them thin. |
| `app/Service/` | Domain services. Add when business logic outgrows a controller. |
| `app/Model/` | Database models. |
| `app/Middleware/` | HTTP middleware. |
| `app/Exception/Handler/` | Exception handlers. |
| `app/Listener/` | Event listeners. |
| `app/Job/` | Async queue jobs (when `hyperf/async-queue` is installed). |
| `app/Task/` | Crontab callbacks and Task workers (when installed). |
| `config/routes.php` | HTTP routes. |
| `config/autoload/` | Component configuration (`server.php`, `databases.php`, `middlewares.php`, `exceptions.php`, ...). |
| `test/` | PHPUnit tests running through `co-phpunit`; `test/HttpTestCase.php` wraps the testing client. |
| `.agents/skills/` | Task-focused playbooks. Read the relevant one before coding. |

## Commands

- Install dependencies: `composer install`
- Start the server: `php bin/hyperf.php start`
- Run tests: `composer test`
- Static analysis: `composer analyse`
- Fix code style: `composer cs-fix`
- Generate code: `php bin/hyperf.php gen:controller FooController`, `gen:model`, `gen:middleware`, `gen:migration`, `gen:job`, `gen:listener`, `gen:process`, `gen:command`; `gen:request` requires `hyperf/validation`
- Migrate: `php bin/hyperf.php migrate` (`migrate:rollback`, `migrate:fresh`)
- Publish component config: `php bin/hyperf.php vendor:publish hyperf/<component>`

## Non-Negotiable Rules

1. **Use the installed version's docs and source.** Before using a framework API, read the matching guide via `.agents/skills/writing-hyperf-apps/scripts/docs-path.sh` and inspect `vendor/hyperf/<component>/src`. The Chinese docs (`docs/zh-cn`) are the primary reference; set `HYPERF_DOCS_LANG=en` when an English guide is preferred. Never guess from Laravel or another PHP framework.
2. **Match existing code.** Read sibling controllers, services, tests, and config files first; add new patterns only when they clearly fit.
3. **Never store request state on singletons.** Controllers, services, and most framework objects are shared by coroutines. Keep request data in local variables or `Hyperf\Context\Context`.
4. **Never block a coroutine.** Use coroutine-safe clients (`hyperf/guzzle`, Redis, Db), `Hyperf\Coroutine\Coroutine::sleep()`, and explicit timeouts. Move truly blocking extensions to a Task worker.
5. **Resolve dependencies through the container.** Prefer constructor injection; use `#[Inject]` only for properties that cannot be constructor-injected.
6. **Validate at the boundary.** Use `FormRequest` or a validator; never trust request input.
7. **Verify behavior changes with tests.** Add or update a test under `test/Cases`, run `composer test`, then run `composer analyse` and `composer cs-fix`.
8. **Keep production safe.** Disable Xdebug, enable CLI OPcache, size workers to CPU, cap `max_request`, and never run 100% tracing with an unreachable collector.

## Optional Components

The skeleton installs a minimal set. `hyperf/validation`, `hyperf/redis`, `hyperf/async-queue`, `hyperf/crontab`, `hyperf/task`, and `hyperf/lock` are optional; install and configure them as the relevant skill describes.

## Skills

Load the skill that matches the task:

- `writing-hyperf-apps` — docs resolution, project structure, controllers, services, responses, code style.
- `routing-and-middleware` — routes, annotations, groups, middleware, exception handlers.
- `dependency-injection-and-config` — DI, annotations, config, environment, lifecycle.
- `database-and-models` — Db, query builder, models, migrations, pagination, pools.
- `validation-and-dto` — FormRequest, validators, DTOs, error responses.
- `coroutines-and-concurrency` — coroutine safety, Context, Parallel/WaitGroup, pools.
- `async-queue-and-scheduling` — jobs, consumers, crontab, Task workers, events.
- `cache-and-redis` — PSR-16 cache, cache annotations, Redis, locks.
- `testing-hyperf-apps` — co-phpunit, HTTP tests, database assertions, mocks.
- `deployment-and-performance` — workers, OPcache, tracing, memory, production checklist.
