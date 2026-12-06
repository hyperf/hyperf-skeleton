---
name: hyperf-app-development
description: Main entry point for any Hyperf application task. Load this first for shared rules, core controller and service patterns, and a routing table that points to reference playbooks read only when needed.
---

# Hyperf Application Development

Use this skill as the entry point for application work in this repository. It carries the rules and patterns needed for most changes. Read a reference file only when the routing table below says the task needs one.

## How to Use This Skill

1. Identify the task type.
2. Apply the shared rules and core patterns in this skill.
3. If the task touches a specialized area, read only the matching reference file; one is usually enough.
4. For a small, local change, the nearest sibling code plus this skill is sufficient. Do not preload every skill.

## Shared Rules

- **Docs first.** Check the installed `hyperf/framework` version (in `composer.json` or via `composer show hyperf/framework`), then read the matching guide: Chinese docs are primary at `https://hyperf.wiki/<major.minor>/#/zh-cn` (use `#/en` for English), or a local `hyperf-src/docs/zh-cn` checkout when available. Inspect `vendor/hyperf/<component>/src` when the guide is ambiguous. Never guess Hyperf APIs from Laravel or PHP-FPM habits.
- **No request state on singletons.** Controllers, services, and most framework objects are shared by coroutines. Keep request data in local variables or `Hyperf\Context\Context`.
- **No blocking calls in coroutines.** Use coroutine-safe clients, `Hyperf\Coroutine\Coroutine::sleep()`, and explicit timeouts. Move truly blocking extensions to a Task worker.
- **Container-managed dependencies.** Prefer constructor injection; use `#[Inject]` only for properties that cannot be constructor-injected.
- **Validate at the boundary.** Use a `FormRequest` or validator; never trust request input.
- **Verify behavior changes.** Run `composer test`, then `composer analyse` and `composer cs-fix`.
- **Keep production safe.** Enable CLI OPcache, size workers to CPU, cap `max_request`, bound pools, and never run 100% tracing with an unreachable collector.

## Routing Table

| If the task is... | Read |
| --- | --- |
| Add or change routes, controller annotations, middleware, exception handlers | `references/routing-and-middleware.md` |
| Use the DI container, register services or bindings, resolve circular dependencies | `references/hyperf-container.md` |
| Add config or env values, understand lifecycle or AOP | `references/dependency-injection-and-config.md` |
| Query or write the database, add models or migrations, tune pools | `references/database-and-models.md` |
| Accept user input, add FormRequest classes, define DTOs | `references/validation-and-dto.md` |
| Handle shared state, blocking calls, parallel work, or coroutine bugs | `references/coroutines-and-concurrency.md` |
| Add queue jobs, consumers, crontab, Task workers, or events | `references/async-queue-and-scheduling.md` |
| Add cache, Redis-backed features, or locks | `references/cache-and-redis.md` |
| Add or fix tests | `references/testing-hyperf-apps.md` |
| Deploy, tune workers, or diagnose memory and throughput | `references/deployment-and-performance.md` |

If no row matches, stay with this skill and read the relevant documentation page.

The referenced playbooks live in `references/`; they are not separate skills and are never loaded automatically.

## Project Map

| Path | Purpose |
| --- | --- |
| `app/Controller/` | HTTP controllers. |
| `app/Service/` | Domain services and reusable operations. |
| `app/Model/` | Database models. |
| `app/Middleware/` | HTTP middleware. |
| `app/Exception/Handler/` | Exception handlers. |
| `app/Listener/` | Event listeners. |
| `app/Job/` | Async queue jobs. |
| `app/Task/` | Crontab callbacks and Task workers. |
| `config/routes.php` | HTTP routes. |
| `config/autoload/` | Component configuration. |
| `test/Cases/` | Feature and unit tests. |

Keep files in the established folders. Do not add a repository, manager, or factory layer unless the project already uses it or the abstraction has an immediate, concrete purpose.

## Commands

- Start: `php bin/hyperf.php start`
- Test: `composer test`
- Analyse: `composer analyse`
- Style: `composer cs-fix`
- Generate: `php bin/hyperf.php gen:controller`, `gen:model`, `gen:middleware`, `gen:migration`, `gen:job`, `gen:listener`, `gen:process`, `gen:command`
- Migrate: `php bin/hyperf.php migrate` (`migrate:rollback`, `migrate:fresh`)
- Publish config: `php bin/hyperf.php vendor:publish hyperf/<component>`

## Core Patterns

### Controllers Stay Thin

A controller reads the request, validates input, delegates to a service or model, and returns a response.

- Inject `Hyperf\HttpServer\Contract\RequestInterface` and `ResponseInterface` through method parameters or the constructor.
- Do not keep request data on controller properties.
- Return arrays for JSON, or use `$response->json($data)` for explicit control.
- Put multi-step business logic in `app/Service/`.
- For REST resources, `index`, `store`, `show`, `update`, and `destroy` are a good default.

```php
<?php

declare(strict_types=1);

namespace App\Controller;

use App\Service\PostService;
use Hyperf\HttpServer\Annotation\Controller;
use Hyperf\HttpServer\Annotation\GetMapping;

#[Controller(prefix: '/posts')]
class PostController
{
    public function __construct(private PostService $posts)
    {
    }

    #[GetMapping(path: '/{id:\d+}')]
    public function show(int $id): array
    {
        return ['data' => $this->posts->find($id)];
    }
}
```

### Services Own Business Logic

- Services are ordinary container-managed classes; prefer constructor injection.
- Accept plain values or DTOs, not the raw request object, unless the service genuinely needs request metadata.
- Keep one JSON envelope across the app (for example `{"data": ..., "message": ...}`) and shape errors in one exception handler.
- Read configuration with `config()` in domain code; call `env()` only inside `config/autoload/`.

### Code Style

- Every PHP file starts with `declare(strict_types=1);`.
- Use typed properties, parameter types, and return types.
- Follow PSR-12 and the repository's `.php-cs-fixer.php`; run `composer cs-fix`.
- Prefer early returns and shallow nesting; comments explain non-obvious *why*, never narrate the code.

### Verify

- Add a test under `test/Cases` for behavior changes.
- Run `composer test`, then `composer analyse` and `composer cs-fix`.
- Restart the server after changing annotations, routes, or config; metadata is compiled into `runtime/container`.

## Loading Discipline

- Read at most one reference file for a focused task; two only when the task genuinely crosses areas (for example, a new endpoint plus a queued job).
- Do not read `references/deployment-and-performance.md` for ordinary feature work.
- Read the specific documentation page you need; do not paste or preload whole guides.
- If a reference file conflicts with this one, this skill's shared rules win.
