---
name: testing-hyperf-apps
description: Writes Hyperf feature and unit tests with co-phpunit, the testing client, HTTP assertions, database assertions, and mocks. Use when adding tests or verifying behavior changes.
---

# Testing Hyperf Applications

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `testing.md`, `coroutine.md`, `db/quick-start.md`.

Hyperf tests run through `co-phpunit` because the framework needs coroutine context. The skeleton already wires this up:

```sh
composer test
# equivalent to: co-phpunit --prepend test/bootstrap.php --colors=always
```

Run a subset with PHPUnit filtering:

```sh
vendor/bin/co-phpunit --prepend test/bootstrap.php --filter PostTest
```

## Test Types

- `Hyperf\Testing\TestCase` boots a fresh container per test and provides HTTP helpers, container helpers, database assertions, and Mockery integration.
- `HyperfTest\HttpTestCase` in the skeleton is a thin wrapper around `Hyperf\Testing\Client` for legacy-style tests.
- `Hyperf\Testing\Client` (`make(Client::class)`) simulates a request without starting the HTTP server and returns a normalized array (`code`, `data`) in the docs examples.

Prefer `Hyperf\Testing\TestCase` for new tests:

```php
<?php

declare(strict_types=1);

namespace HyperfTest\Cases;

use Hyperf\Testing\TestCase;

/**
 * @internal
 * @coversNothing
 */
class PostTest extends TestCase
{
    public function testShowPost(): void
    {
        $this->get('/posts/1')
            ->assertOk()
            ->assertJsonPath('data.id', 1);
    }
}
```

## HTTP Assertions

`Hyperf\Testing\TestCase` provides `get`, `post`, `put`, `patch`, `delete`, `json`, and `file`. Responses support:

- `assertStatus()`, `assertOk()`, `assertSuccessful()`, `assertServerError()`
- `assertSee()`, `assertSeeText()`, `assertDontSee()`
- `assertJson()`, `assertExactJson()`, `assertJsonPath()`, `assertJsonStructure()`, `assertJsonCount()`
- `assertJsonValidationErrors()`, `assertJsonMissingValidationErrors()`

Test the public HTTP contract: status, headers that matter, and the JSON envelope. Do not assert on internal implementation details.

## Database Tests

- `assertDatabaseHas($table, $data)` and `assertDatabaseMissing($table, $data)` are available on the testing TestCase.
- Point tests at a dedicated test database. Never run tests against production.
- Seed or insert the minimum fixtures a test needs; keep tests independent.
- When testing writes, assert both the response and the persisted row.
- Clean up data you create, or run each test against a freshly migrated schema.

## Mocks & Test Doubles

```php
$this->mock(PaymentClient::class, function ($mock) {
    $mock->shouldReceive('charge')->once()->andReturn(true);
});
```

- `mock()`, `partialMock()`, `spy()`, and `instance()` are provided by `Hyperf\Testing\TestCase`.
- Prefer constructor injection in production code so mocks can be bound through the container.
- Do not mock the class under test; mock its collaborators.
- The base TestCase closes Mockery after each test; do not manage it manually.

## What to Test

- Controllers and routes: happy path, validation failure, not-found, authorization failure.
- Services: branching logic and edge cases, with collaborators mocked.
- Jobs and listeners: call `handle()` directly and assert side effects.
- Scheduled callbacks: call the method directly; do not test the scheduler itself.

Do not test framework behavior (routing internals, container resolution, ORM mechanics). Test the application's behavior.
