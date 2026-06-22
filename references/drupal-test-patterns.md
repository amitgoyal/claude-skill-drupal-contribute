# Drupal Core Test Patterns

## Kernel Test Anatomy

Kernel tests in Drupal core extend `KernelTestBase` and can bootstrap a minimal Drupal environment with a real database.

### Minimal kernel test structure

```php
<?php

declare(strict_types=1);

namespace Drupal\Tests\mymodule\Kernel;

use Drupal\KernelTests\KernelTestBase;
use PHPUnit\Framework\Attributes\Group;

#[Group('mymodule')]
class MyTest extends KernelTestBase {

  protected static $modules = ['mymodule', 'system', 'user'];

  protected function setUp(): void {
    parent::setUp();
    // Bootstrap needed services here.
  }

  public function testSomething(): void {
    // Assertions.
  }

}
```

### Block kernel test structure

Block kernel tests additionally need a theme installed and block storage:

```php
protected static $modules = ['block', 'block_test', 'system', 'user'];

protected function setUp(): void {
  parent::setUp();
  $this->container->get('theme_installer')->install(['stark']);
  $this->controller = $this->container
    ->get('entity_type.manager')
    ->getStorage('block');
  $this->renderer = $this->container->get('renderer');
}
```

---

## Block Test Plugin Pattern

Test block plugins live in:
`core/modules/block/tests/modules/block_test/src/Plugin/Block/`

They are auto-discovered because `block_test` is declared in `$modules`.

### Minimal test block plugin

```php
<?php

declare(strict_types=1);

namespace Drupal\block_test\Plugin\Block;

use Drupal\Core\Block\Attribute\Block;
use Drupal\Core\Block\BlockBase;
use Drupal\Core\StringTranslation\TranslatableMarkup;

#[Block(
  id: "test_my_thing",
  admin_label: new TranslatableMarkup("Test my thing block"),
)]
class TestMyThingBlock extends BlockBase {

  public function build() {
    return [
      '#markup' => \Drupal::keyValue('block_test')->get('content'),
    ];
  }

}
```

### Passing data into test plugins

Use `\Drupal::keyValue('block_test')` as a simple key-value store — set values in the test, read them in the plugin:

```php
// In the test:
\Drupal::keyValue('block_test')->set('content', 'Hello world');
\Drupal::keyValue('block_test')->set('attributes', ['class' => ['my-class']]);

// In the plugin's build():
return [
  '#markup' => \Drupal::keyValue('block_test')->get('content'),
  '#attributes' => \Drupal::keyValue('block_test')->get('attributes') ?? [],
];
```

---

## Creating and Rendering a Block in Tests

```php
// Create and save a block entity using a specific plugin.
$entity = $this->controller->create([
  'id'     => 'test_block_unique_id',
  'theme'  => 'stark',
  'plugin' => 'test_my_thing',   // plugin id from #[Block(id: "...")]
]);
$entity->save();

// Build and render the block.
$builder = \Drupal::entityTypeManager()->getViewBuilder('block');
$output = $builder->view($entity, 'block');
$rendered = (string) $this->renderer->renderRoot($output);

// Assert on rendered HTML.
$this->assertStringContainsString('Hello world', $rendered);
```

---

## Common Assertions for Block Tests

```php
// HTML content present
$this->assertStringContainsString('expected text', $rendered);

// CSS class on wrapper div
$this->assertStringContainsString('my-class', $rendered);

// HTML attribute
$this->assertStringContainsString('data-foo="bar"', $rendered);

// Full render is empty string
$this->assertSame('', (string) $this->renderer->renderRoot($output));

// Render array has expected cache keys
$this->assertSame(['entity_view', 'block', 'test_block'], $build['#cache']['keys']);
```

---

## Existing Test Plugins in block_test Module

| Plugin ID | Class | What it does |
|-----------|-------|--------------|
| `test_cache` | `TestCacheBlock` | Returns `#markup` from keyValue, configurable cache contexts/max-age |
| `test_html` | `TestHtmlBlock` | Returns `#children`, `#attributes`, `#wrapper_attributes` from keyValue |
| `test_empty` | `TestEmptyBlock` | Returns an empty array |
| `test_cache_optional` | `TestCacheOptionalBlock` | Implements `CacheOptionalInterface` |
| `test_attributes_without_type` | `TestAttributesWithoutTypeBlock` | Returns plain array with `#attributes` and no `#type`/`#theme` (BC test) |

---

## PHPCS Conventions for Test Files

- `declare(strict_types=1);` is required
- Use `#[Group('module_name')]` attribute instead of `@group` annotation
- Use `#[RunTestsInSeparateProcesses]` when tests use static state (e.g. HTML IDs)
- Doc comment on test methods should describe the scenario being tested, not just the method name
- Method names: `testSomethingSpecific()` — use the issue number or scenario in the name when relevant
