---
name: routing-and-middleware
description: Defines Hyperf HTTP routes, controller annotations, route groups, middleware, and exception handlers. Use when adding endpoints, protecting routes, or shaping error responses.
---

# Routing, Middleware & Exception Handling

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `router.md`, `middleware/middleware.md`, `exception-handler.md`, `request.md`, `response.md`.

## Routes

Prefer explicit routes in `config/routes.php` for application endpoints. Keep ordering stable and group related routes.

```php
Router::get('/posts/{id:\d+}', [PostController::class, 'show']);
Router::post('/posts', [PostController::class, 'store']);

Router::addGroup('/admin', function () {
    Router::get('/users', [AdminUserController::class, 'index'], [
        'middleware' => [AuthMiddleware::class],
    ]);
});
```

- Route parameters must match the controller parameter names and types.
- Constrain parameters with a regex (`{id:\d+}`); validate the value again if the route accepts free-form input.
- `Router::addRoute(['GET', 'POST'], $uri, $handler)` registers multiple methods.
- Closures are fine for tiny endpoints; move anything that grows into a controller.
- Keep routes server-specific: a route only applies to the server it is registered for.

## Controller Annotations

The annotations below live in `Hyperf\HttpServer\Annotation`.

- `#[AutoController]` maps every public method to both `GET` and `POST` at `/{prefix}/{method}`. It is convenient for prototypes but exposes every public method, so avoid it on controllers with internal helpers or sensitive actions.
- `#[Controller]` requires a method annotation from `#[RequestMapping]`, `#[GetMapping]`, `#[PostMapping]`, `#[PutMapping]`, `#[PatchMapping]`, or `#[DeleteMapping]`.
- `prefix` defaults to the controller namespace after `App\Controller\`, converted to snake_case. A method path that starts with `/` ignores the prefix.
- Both annotations accept `server` to target a non-default HTTP server.

```php
<?php

declare(strict_types=1);

namespace App\Controller;

use Hyperf\HttpServer\Annotation\Controller;
use Hyperf\HttpServer\Annotation\GetMapping;

#[Controller(prefix: '/posts')]
class PostController
{
    #[GetMapping(path: '/{id:\d+}')]
    public function show(int $id): array
    {
        return ['data' => ['id' => $id]];
    }
}
```

Annotation metadata is compiled into `runtime/container`; restart the server after changing controllers or routes.

## Middleware

- Global middleware: `config/autoload/middlewares.php`, keyed by server name (`http`). The array order is the execution order.
- Route middleware: pass `['middleware' => [FooMiddleware::class]]` as the third route argument.
- Controller and method middleware: `#[Middleware]` and `#[Middlewares]` from `Hyperf\HttpServer\Annotation`.
- Implement `Psr\Http\Server\MiddlewareInterface`:

```php
public function process(ServerRequestInterface $request, RequestHandlerInterface $handler): ResponseInterface
{
    $response = $handler->handle($request);

    return $response->withHeader('X-Trace-Id', Context::get('trace_id', ''));
}
```

- Per the docs, global middleware runs first, then method-level, then class-level middleware.
- Generate a skeleton with `php bin/hyperf.php gen:middleware Auth/FooMiddleware`.
- Middleware is a singleton shared by coroutines. Do not keep per-request values on properties; use `Hyperf\Context\Context`.
- Keep middleware fast. Tracing, logging, and CORS middleware run on every request; measure them before enabling.

## Exception Handlers

- Register handlers per server in `config/autoload/exceptions.php`.
- Extend `Hyperf\ExceptionHandler\ExceptionHandler`, implement `handle(Throwable $throwable, ResponseInterface $response)` and `isValid(Throwable $throwable): bool`.
- Return one consistent JSON error envelope; never leak stack traces when `APP_ENV` is not development.
- Keep `HttpExceptionHandler` first so framework HTTP exceptions retain their status codes, then add your catch-all handler.
- You can also register a handler with the annotation, imported as an alias:

```php
use Hyperf\ExceptionHandler\Annotation\ExceptionHandler as RegisterHandler;

#[RegisterHandler(server: 'http')]
class AppExceptionHandler extends ExceptionHandler
{
    // ...
}
```

## Pitfalls

- `#[AutoController]` exposes every public method; prefer `#[Controller]` for real endpoints.
- Changes to annotation routes require a server restart; a running worker uses the compiled metadata.
- The skeleton ships without CORS, auth, or validation middleware; add them explicitly.
- Return data or a PSR-7 response instead of `echo`, so middleware can still modify the response.
- Do not register the same URI with conflicting method/annotation combinations; route resolution order matters.
