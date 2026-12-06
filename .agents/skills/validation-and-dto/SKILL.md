---
name: validation-and-dto
description: Adds request validation with Hyperf Validation and structures request/response DTOs. Use when accepting user input, adding FormRequest classes, defining validation rules, or standardizing API errors.
---

# Validation & DTOs

Consult the installed docs (locate with `.agents/skills/hyperf-app-development/scripts/docs-path.sh`): `validation.md`, `request.md`, `response.md`, `di.md`.

Hyperf's validation component is optional and is not installed in the base skeleton. Add it deliberately:

```sh
composer require hyperf/validation
```

Then complete the two required registrations described in `validation.md`:

- Add `Hyperf\Validation\Middleware\ValidationMiddleware::class` to the `http` array in `config/autoload/middlewares.php`. Without it, `FormRequest` validation does not run.
- Add `Hyperf\Validation\ValidationExceptionHandler::class` to the `http` array in `config/autoload/exceptions.php` so failures return a `422` JSON response.
- Publish language files when you need translated messages: `php bin/hyperf.php vendor:publish hyperf/translation` and `php bin/hyperf.php vendor:publish hyperf/validation`.

## Form Requests

Generate a request class:

```sh
php bin/hyperf.php gen:request StorePostRequest
```

```php
<?php

declare(strict_types=1);

namespace App\Request;

use Hyperf\Validation\Request\FormRequest;

class StorePostRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'title' => 'required|string|max:120',
            'body' => 'nullable|string|max:20000',
            'published' => 'sometimes|boolean',
        ];
    }

    public function messages(): array
    {
        return [
            'title.required' => 'A title is required.',
        ];
    }

    public function attributes(): array
    {
        return [
            'title' => 'post title',
        ];
    }
}
```

- Type-hint the request class in the controller action. Hyperf validates it before the action runs.
- Read only validated data inside the action with `$request->validated()`.
- Use `sometimes` for optional fields and `nullable` when `null` is meaningful.
- Keep authorization separate from validation.

## Manual Validation

Inject `Hyperf\Validation\Contract\ValidatorFactoryInterface` when validation is conditional or not tied to a request class:

```php
$validator = $this->validationFactory->make(
    $data,
    ['email' => 'required|email', 'age' => 'required|integer|min:18'],
    [],
    ['email' => 'email address'],
);

if ($validator->fails()) {
    return ['errors' => $validator->errors()->all()];
}
```

## DTOs

- Put request DTOs in `app/Dto/Request/` and response DTOs in `app/Dto/Response/` when the project uses DTOs.
- Prefer `readonly` classes with typed, non-nullable properties for validated input.
- Build DTOs from `$request->validated()`, not from the raw request.
- Do not pass raw arrays deep into domain code; pass the DTO or explicit typed arguments.
- Implement `Hyperf\Contract\Arrayable` on response DTOs when you need a stable JSON shape.
- Keep one error envelope across the API. The validation exception handler returns `422`; custom handlers should match its shape.

## Testing Validation

- Test the happy path and at least one failure path per rule set.
- Use `assertStatus(422)` and `assertJsonValidationErrors()` from the testing response.
- Assert against the public API shape, not the internal validator object.
