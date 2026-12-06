---
name: dependency-injection-and-config
description: Uses Hyperf's DI container, annotations, configuration files, environment variables, and lifecycle correctly. Use when wiring services, injecting dependencies, adding config, or debugging container issues.
---

# Dependency Injection & Configuration

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `di.md`, `annotation.md`, `config.md`, `lifecycle.md`, `aop.md`.

## Container Semantics

- Hyperf builds long-lived singleton objects per worker. A controller, service, or middleware is shared by every coroutine in that worker.
- Never store request-scoped data (user, request, response, tenant, trace ID) on singleton properties. Use local variables or `Hyperf\Context\Context`.
- Constructor injection is the default:

```php
class OrderService
{
    public function __construct(private PaymentClient $payments)
    {
    }
}
```

- Property injection with `#[Inject]` (`Hyperf\Di\Annotation\Inject`) is for properties that cannot be constructor-injected, such as framework base classes:
  - `#[Inject(required: false)]` injects `null` instead of throwing when the dependency is missing.
  - `#[Inject(lazy: true)]` injects a lazy proxy when construction is expensive.
- Bind interfaces to implementations in `config/autoload/dependencies.php`.
- Use `Hyperf\Context\ApplicationContext::getContainer()` only for dynamic resolution. Prefer injection.
- Do not instantiate services with `new` in request code; it bypasses DI, AOP, and test doubles.

## Configuration

- Files in `config/autoload/` are merged under a key named after the file: `config/autoload/cache.php` becomes `config('cache')`. `config/config.php` is merged at the top level.
- Read config with `config('cache.default')`, inject `Hyperf\Contract\ConfigInterface`, or use `#[Value('cache.default')]` from `Hyperf\Config\Annotation\Value`.
- Read environment variables only inside config files:

```php
// config/autoload/example.php
return [
    'name' => env('APP_NAME', 'Hyperf'),
];
```

- `.env` values are strings. `env()` converts `true`, `false`, `empty`, `null`, and quoted strings; cast numbers explicitly.
- Never commit secrets. Keep `.env.example` in sync when adding required variables.
- Configuration is loaded at server start; restart the server after changing it.
- Component configuration is published with `php bin/hyperf.php vendor:publish hyperf/<component>` when the package provides a publish file.

## Lifecycle

- `php bin/hyperf.php start` boots the servers defined in `config/autoload/server.php`; `ON_WORKER_START` callbacks run in every worker.
- Do not perform request work at boot. Use a listener or a process for startup work that must happen once.
- Workers are long-lived. Assume state can survive across requests and plan for worker recycling via `max_request`.
- Use lifecycle listeners from `Hyperf\Framework\Event` when you need to react to server, worker, or request events.

## AOP

- Use `#[Aspect]` only for genuine cross-cutting concerns such as metrics, logging, or caching. Prefer explicit code for business behavior.
- AOP classes and annotations are compiled into `runtime/container`; restart after changes.
- Avoid aspects that wrap every method; they add overhead and make stack traces harder to read.
