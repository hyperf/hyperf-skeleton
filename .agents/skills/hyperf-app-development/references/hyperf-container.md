# Hyperf Container & Dependency Injection

Adapted from the `hyperf-container` skill in [hyperf/skills](https://github.com/hyperf/skills/blob/main/hyperf-container/SKILL.md) (MIT), updated for Hyperf 3.2 and this skeleton.

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `di.md`, `annotation.md`, `aop.md`, `lifecycle.md`.

## Core Model

Hyperf implements PSR-11. The container auto-wires classes by reflection and resolves constructor dependencies.

- **Constructor injection first.** It keeps dependencies explicit and testable.
- **Program to interfaces.** Bind interfaces to implementations in `config/autoload/dependencies.php`.
- **Services are long-lived singletons per worker.** Never store request-scoped state (user, request, tenant) on their properties; use local variables or `Hyperf\Context\Context`.
- **Lazy creation.** A service is instantiated on first use, then reused.
- **Do not use `new` for services in request code.** It bypasses DI, AOP, and test doubles.

## Get the Container

```php
use Hyperf\Context\ApplicationContext;

$container = ApplicationContext::getContainer();
$service = $container->get(UserService::class);
$exists = $container->has(UserService::class);
```

Prefer injecting `Psr\Container\ContainerInterface` over the static helper. Use `ApplicationContext::getContainer()` only outside the container lifecycle, such as scripts or legacy helpers.

`di()` is not a built-in Hyperf function. Do not assume it exists; if the project defines one, verify its behavior first.

## Injection Patterns

### Constructor Injection (Preferred)

```php
class UserService
{
    public function __construct(private UserRepository $users)
    {
    }
}
```

- Type-hint every constructor parameter.
- Keep constructors free of heavy I/O; load data when the method runs, not when the service is built.
- If a class needs many collaborators, it likely has too many responsibilities.

### Method Injection

Framework entry points (controllers, middleware, listeners) can receive services as method parameters:

```php
public function index(RequestInterface $request, UserService $users): array
{
    return ['data' => $users->list()];
}
```

### Property Injection with `#[Inject]`

Use `Hyperf\Di\Annotation\Inject` only when constructor injection is impossible, such as framework base classes:

```php
use Hyperf\Di\Annotation\Inject;

#[Inject]
protected UserService $users;

#[Inject(required: false)]
protected ?AuditLogger $audit = null;

#[Inject(lazy: true)]
protected ReportService $reports;
```

- `required: false` injects `null` when the dependency is missing.
- `lazy: true` injects a proxy and defers construction until first use.
- On PHP 8, `#[Inject]` is an attribute, not the old `@Inject` docblock.

## Service Registration

### Auto-Discovery

Classes under the `App\` namespace are scanned and registered automatically. Most services need no explicit registration.

### Interface Binding

Bind an interface to an implementation in `config/autoload/dependencies.php`:

```php
return [
    UserRepositoryInterface::class => UserRepository::class,
];
```

Container-managed classes are singletons by default. Do not look for a separate singleton binding; use the normal binding and keep the service stateless.

### Factory Binding

Use a factory when construction needs configuration, runtime values, or an external client:

```php
class OrderServiceFactory
{
    public function __invoke(ContainerInterface $container, array $parameters = []): OrderServiceInterface
    {
        $config = $container->get(ConfigInterface::class);

        return new OrderService(
            $container->get(OrderRepository::class),
            (int) $config->get('app.order_timeout', 30),
        );
    }
}
```

```php
return [
    OrderServiceInterface::class => OrderServiceFactory::class,
];
```

- Bind the interface to the factory, not the concrete class, when the factory controls construction.
- The factory's return type must satisfy the bound interface.

### Boot-Time Registration

For manual registration that depends on application boot state, listen to `Hyperf\Framework\Event\BootApplication` with `Hyperf\Event\Contract\ListenerInterface`:

```php
use Hyperf\Event\Annotation\Listener;
use Hyperf\Event\Contract\ListenerInterface;
use Hyperf\Framework\Event\BootApplication;

#[Listener]
class ServiceRegisterListener implements ListenerInterface
{
    public function __construct(private ContainerInterface $container)
    {
    }

    public function listen(): array
    {
        return [BootApplication::class];
    }

    public function process(object $event): void
    {
        $this->container->set(CustomService::class, new CustomService(...));
    }
}
```

Prefer bindings in `dependencies.php`; use a boot listener only when registration genuinely depends on boot-time state.

## Injection Methods Compared

| Method | Use when |
| --- | --- |
| Constructor injection | Default for application services. |
| Factory binding | Construction is complex or depends on config/runtime values. |
| Boot listener | Registration must happen once at application boot. |
| Method injection | Framework entry points receive the service as a parameter. |
| Property `#[Inject]` | A base class cannot accept constructor arguments; last resort. |
| Container `get()` | Dynamic or legacy code; avoid in domain logic. |

## Circular Dependencies

- Prefer refactoring: extract the shared dependency into a third service.
- If unavoidable, defer resolution with `#[Inject(lazy: true)]` or resolve inside a method at call time.
- Do not inject the container everywhere to hide a cycle; it makes the dependency graph harder to reason about and to test.

## Best Practices

- Keep services stateless and free of request-scoped properties.
- Depend on interfaces for collaborators that may be replaced or mocked.
- Avoid heavy work in constructors.
- Do not call the container from static methods.
- Keep constructor dependency counts small; split responsibilities instead.
- Resolve concrete classes by type, not by string IDs, unless integrating a legacy component.

## Debugging

- `$container->has(Foo::class)` before `get()` when resolution may be optional.
- Class not found: check PSR-4 namespace/path and run `composer dump-autoload`.
- Unresolvable dependency: every constructor parameter needs a resolvable type or a binding in `dependencies.php`.
- Circular dependency: inspect constructor signatures for the cycle; refactor or use lazy injection.
- Do not cache the container in a static property; resolve through injection or `ApplicationContext` at the boundary.
