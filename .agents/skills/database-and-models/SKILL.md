---
name: database-and-models
description: Works with Hyperf's Db connection, query builder, models, migrations, pagination, transactions, and connection pools. Use when reading or writing MySQL, adding models or migrations, or diagnosing pool issues.
---

# Database, Models & Migrations

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `db/quick-start.md`, `db/querybuilder.md`, `db/model.md`, `db/migration.md`, `db/paginator.md`, `db/gen.md`, `db/relationship.md`.

## Configuration & Pools

- Connections live in `config/autoload/databases.php`. Each connection has a `pool` block: `min_connections`, `max_connections`, `connect_timeout`, `wait_timeout`, `heartbeat`, and `max_idle_time`.
- Workers are long-lived. Keep `max_connections` × worker count below the database's `max_connections`, with headroom for migrations and other services.
- Use `Db::connection('name')` for a non-default connection.
- Never create raw PDO connections in request code; use the pooled Db/Model APIs so coroutine switching remains safe.
- If a query can wait, set a sensible `wait_timeout`; a saturated pool should fail fast, not stall every coroutine.

## Query Builder

```php
$users = Db::table('users')
    ->where('status', 1)
    ->orderByDesc('id')
    ->limit(20)
    ->get();

$user = Db::table('users')->where('id', 1)->first();
$page = Db::table('users')->paginate(15);
```

- `get()` returns a `Hyperf\Collection\Collection` of `stdClass`; `Db::select()` returns an array.
- Bind values through the builder. Never interpolate request input into SQL.
- Allow-list user-chosen sort columns and directions.
- Use `chunkById()` for large scans; do not load an unbounded result set into memory.
- Prefer `exists()` / `count()` over loading rows just to check or count.

Transactions:

```php
Db::transaction(function () {
    Db::table('orders')->insert([...]);
    Db::table('stock')->where('id', 1)->decrement('qty');
});
```

- Keep transactions short. Do not perform HTTP calls or sleep inside a transaction.
- Throw to roll back; return normally to commit.

## Models

Generate a model with `php bin/hyperf.php gen:model table_name`. Models extend `Hyperf\DbConnection\Model\Model` by default.

```php
<?php

declare(strict_types=1);

namespace App\Model;

use Hyperf\DbConnection\Model\Model;

class User extends Model
{
    protected ?string $table = 'users';

    protected array $fillable = ['name', 'email'];

    protected array $casts = [
        'id' => 'integer',
        'active' => 'boolean',
    ];
}
```

- Define `$table`, `$fillable`, `$casts`, and `$connection` when they differ from conventions.
- Use mass assignment only with `$fillable`; never pass an unfiltered request array.
- Prefer `Model::query()->find()` and explicit query methods.
- Avoid N+1 queries: eager-load relationships with `with()`; see `db/relationship.md`.
- Keep models focused on persistence and small domain helpers; move multi-step business logic to services.
- Cast JSON columns and dates explicitly so responses stay predictable.

## Migrations

- Create: `php bin/hyperf.php gen:migration create_users_table` (`--table=users`, `--create=users`).
- Implement `up()` and `down()` with `Schema::create`, `Schema::table`, and `Schema::dropIfExists`.
- Run: `php bin/hyperf.php migrate`; roll back with `migrate:rollback`; rebuild with `migrate:fresh`.
- Once a migration has shipped, prefer a new additive migration over editing it. Plan destructive changes and data backfills explicitly.
- Keep migration names unique and timestamps ordered.
- Generate models after schema changes with `gen:model`, or update model properties by hand and run `composer analyse`.

## Testing

- Use `assertDatabaseHas()` and `assertDatabaseMissing()` from `Hyperf\Testing\TestCase`.
- Test against a dedicated test database; never point tests at production.
- Prefer a transaction or a freshly migrated schema per test when tests mutate data.
