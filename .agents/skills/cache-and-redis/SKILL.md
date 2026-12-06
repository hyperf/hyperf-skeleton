---
name: cache-and-redis
description: Uses Hyperf's PSR-16 cache, cache annotations, Redis clients, pools, and distributed locks. Use when caching query results, adding Redis-backed features, or invalidating data safely.
---

# Cache & Redis

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `cache.md`, `redis.md`, `di.md`, `coroutine.md`.

## Cache

`hyperf/cache` is installed in the skeleton. Its default store uses the Redis driver, so install `hyperf/redis` and configure a Redis connection before relying on it.

Use the PSR-16 interface when you want explicit control:

```php
use Psr\SimpleCache\CacheInterface;

final class PostCache
{
    public function __construct(private CacheInterface $cache)
    {
    }

    public function remember(int $id): array
    {
        $key = "posts:{$id}";
        $cached = $this->cache->get($key);

        if ($cached !== null) {
            return $cached;
        }

        $post = ['id' => $id]; // load from the database
        $this->cache->set($key, $post, 300);

        return $post;
    }
}
```

- Use namespaced keys (`posts:{id}`) and a stable prefix per domain.
- Always set a TTL. Unbounded cache entries become a memory leak.
- Cache only data that is safe to be briefly stale. Never cache request-specific or user-secret data under a shared key.
- Invalidate on write: delete the exact key, or bump a version segment in the key when bulk invalidation is needed.
- Avoid stampedes on hot keys; consider a short lock or the `#[CacheAhead]` annotation.
- Do not cache objects that carry I/O or request context.

Annotation-based caching is also available:

```php
use Hyperf\Cache\Annotation\CacheEvict;
use Hyperf\Cache\Annotation\Cacheable;

#[Cacheable(prefix: 'posts', ttl: 300)]
public function find(int $id): array { /* ... */ }

#[CacheEvict(prefix: 'posts', value: '_#{id}')]
public function update(int $id, array $data): void { /* ... */ }
```

- `Cacheable`, `CachePut`, `CacheEvict`, and `CacheAhead` live in `Hyperf\Cache\Annotation`.
- Keep prefixes unique per service; a shared prefix can collide across applications.
- Annotation caching is AOP-based; restart the server after changing annotations.

## Redis

```sh
composer require hyperf/redis
php bin/hyperf.php vendor:publish hyperf/redis
```

Configure connections and pools in `config/autoload/redis.php`. Inject the client:

```php
use Hyperf\Redis\Redis;

final class PresenceStore
{
    public function __construct(private Redis $redis)
    {
    }

    public function markOnline(int $userId): void
    {
        $this->redis->set("online:{$userId}", '1', ['EX' => 60]);
    }
}
```

- Use `Hyperf\Redis\Redis` (not a raw `\Redis` connection) so calls stay coroutine-safe and pooled.
- Use `RedisFactory` or a proxy class for multiple Redis resources; see `redis.md`.
- Set serializers, prefixes, and timeouts in config, not at call sites.
- Read-modify-write across multiple keys is not atomic. Use `WATCH`/`MULTI`, Lua scripts, or a lock when correctness depends on it.
- Do not hold a Redis connection or a lock across a long-running operation.

## Distributed Locks

- Use a lock when two processes must not perform the same side effect concurrently (payment, inventory, scheduled job).
- Keep the critical section short; always release in `finally`.
- Give every lock a TTL and a unique owner token so a stale lock cannot be deleted by another process.
- Evaluate `hyperf/lock` or the project's existing lock provider before adding a new implementation; verify behavior against the installed version's source.

## Testing

- Use a separate Redis database/prefix for tests and flush only that namespace.
- Test cache invalidation explicitly: write, read, update, read again.
- Do not rely on cache warmth for test correctness.
