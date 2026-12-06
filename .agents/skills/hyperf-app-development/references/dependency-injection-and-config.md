# Configuration, Lifecycle & AOP

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `config.md`, `lifecycle.md`, `aop.md`, `di.md`.

## Container Semantics

Container mechanics, injection patterns, service registration, factories, and circular dependencies live in `hyperf-container.md`. Read that reference for DI work.

The essential rule still applies everywhere: Hyperf builds long-lived singleton objects per worker, so never store request-scoped data (user, request, response, tenant, trace ID) on their properties. Use local variables or `Hyperf\Context\Context`.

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
