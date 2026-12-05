---
name: writing-hyperf-apps
description: Builds and refactors Hyperf 3.2 application code using version-matched documentation and idiomatic coroutine-safe PHP. Use when adding controllers, services, commands, routes, or any backend feature.
---

# Writing Hyperf Applications

## 1. Consult the Installed Version's Docs

Hyperf changes APIs between minor versions. Before using or changing framework behavior:

```sh
.agents/skills/writing-hyperf-apps/scripts/docs-path.sh
```

The script prints a local `docs/zh-cn` directory when a Hyperf source checkout is available (set `HYPERF_DOCS` to point at one), otherwise the matching `https://hyperf.wiki/<major.minor>/#/zh-cn` URL. The Chinese docs are the primary reference; set `HYPERF_DOCS_LANG=en` to use the English guides instead. Read the guide for the topic you are changing, and inspect `vendor/hyperf/<component>/src` when the docs are ambiguous.

Do not rely on Laravel knowledge. Hyperf reuses Laravel-style APIs in places, but its container, annotations, server lifecycle, and coroutine model are different.

## 2. Project Structure

| Path | Purpose |
| --- | --- |
| `app/Controller/` | HTTP controllers, one class per resource or use case. |
| `app/Service/` | Domain services and reusable business operations. |
| `app/Model/` | Database models. |
| `app/Middleware/` | HTTP middleware. |
| `app/Exception/Handler/` | Exception handlers. |
| `app/Listener/` | Event listeners. |
| `app/Job/` | Async queue jobs. |
| `app/Task/` | Crontab callbacks and Task workers. |
| `app/Dto/` | Request and response DTOs, when the project uses them. |
| `config/routes.php` | Explicit HTTP routes. |
| `config/autoload/` | Component configuration. |
| `test/Cases/` | Feature and unit tests. |

Keep files in the established folders. Do not add a repository, manager, or factory layer unless the project already uses it or the abstraction has an immediate, concrete purpose.

## 3. Controllers Stay Thin

A controller should read the request, validate input, delegate to a service or model, and return a response.

- Inject `Hyperf\HttpServer\Contract\RequestInterface` and `ResponseInterface` through method parameters or the constructor.
- Do not keep request data on controller properties: controllers are singletons shared by coroutines.
- Return arrays for JSON responses, or use `$response->json($data)` when you need explicit control.
- Put multi-step business logic in `app/Service/`; put cross-cutting behavior in middleware or listeners.
- Use clear action names. For REST resources, `index`, `store`, `show`, `update`, and `destroy` are a good default.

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

## 4. Services and Responses

- Services are ordinary container-managed classes. Prefer constructor injection.
- A service method should accept plain values or DTOs, not the raw request object, unless it genuinely needs request metadata.
- Return arrays, DTOs implementing `Hyperf\Contract\Arrayable`, or domain objects that serialize cleanly.
- Keep one JSON envelope across the app (for example `{"data": ..., "message": ...}`) and shape errors in one exception handler.
- Do not call `env()` in domain code; configuration belongs in `config/autoload/` and is read with `config()`.

## 5. Code Style

- Every PHP file starts with `declare(strict_types=1);`.
- Use typed properties, parameter types, and return types.
- Follow PSR-12 and the repository's `.php-cs-fixer.php` rules; run `composer cs-fix`.
- Prefer early returns and shallow nesting.
- Comments explain non-obvious *why*, never narrate the code.
- Do not import classes you do not reference.

## 6. Verification

- Add a feature test under `test/Cases` for behavior changes.
- Run `composer test`, then `composer analyse` and `composer cs-fix`.
- Restart the server after changing annotations, routes, or config (`php bin/hyperf.php start`); annotation metadata is compiled into `runtime/container`.
- For manual checks, prefer the testing client over `var_dump()` in a long-running worker.
