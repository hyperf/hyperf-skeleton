# Hyperf Application Agent Guide

This repository is a Hyperf 3.2 application skeleton for PHP 8.2+. Hyperf is a PHP coroutine framework that runs on Swoole or Swow. Most application objects are singletons shared by all coroutines in a worker, and every request runs in its own coroutine.

## Start Here

For any application task, load `.agents/skills/hyperf-app-development/SKILL.md` first. It contains the shared rules, core controller/service patterns, and a routing table for reference playbooks. Read only the reference file the task needs; do not preload the whole directory.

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
| `config/autoload/` | Component configuration. |
| `test/` | PHPUnit tests running through `co-phpunit`. |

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

1. **Use the installed version's docs and source.** Check the `hyperf/framework` version in `composer.json` (or `composer show hyperf/framework`), then read the matching docs: Chinese is primary at `https://hyperf.wiki/<major.minor>/#/zh-cn` (English at `#/en`), or a local `hyperf-src/docs/zh-cn` checkout when available. Inspect `vendor/hyperf/<component>/src` when the docs are ambiguous. Never guess from Laravel or another PHP framework.
2. **Match existing code.** Read sibling controllers, services, tests, and config files first; add new patterns only when they clearly fit.
3. **Never store request state on singletons.** Keep request data in local variables or `Hyperf\Context\Context`.
4. **Never block a coroutine.** Use coroutine-safe clients, `Hyperf\Coroutine\Coroutine::sleep()`, and explicit timeouts. Move truly blocking extensions to a Task worker.
5. **Resolve dependencies through the container.** Prefer constructor injection; use `#[Inject]` only for properties that cannot be constructor-injected.
6. **Validate at the boundary.** Use a `FormRequest` or validator; never trust request input.
7. **Verify behavior changes.** Add or update a test under `test/Cases`, run `composer test`, then `composer analyse` and `composer cs-fix`.
8. **Keep production safe.** Disable Xdebug, enable CLI OPcache, size workers to CPU, cap `max_request`, and never run 100% tracing with an unreachable collector.

## Optional Components

The skeleton installs a minimal set. `hyperf/validation`, `hyperf/redis`, `hyperf/async-queue`, `hyperf/crontab`, `hyperf/task`, and `hyperf/lock` are optional; install and configure them as the relevant reference describes.

## Skills

- Main entry: `.agents/skills/hyperf-app-development/SKILL.md` — shared rules, core patterns, and the routing table.
- Specialized playbooks live in `.agents/skills/hyperf-app-development/references/` and are read on demand. They are not registered as separate skills and are never loaded automatically.
