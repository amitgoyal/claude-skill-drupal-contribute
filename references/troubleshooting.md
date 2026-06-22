# Drupal Contribution Troubleshooting

## SSH Key Issues

### Test SSH authentication
```bash
ssh -T git@git.drupal.org
# Expected: "Welcome to GitLab, @yourusername!"
```

### Debug which key is being offered
```bash
ssh -v git@git.drupal.org 2>&1 | grep "Offering\|identity"
```

### Load the correct key
```bash
ssh-add ~/.ssh/id_ed25519
```

### Keys registered on GitLab
Manage at: https://git.drupalcode.org/-/user_settings/ssh_keys

---

## Push Permission Errors

### "You are not allowed to push code to this project"
Two possible causes:

1. **Remote is using HTTPS instead of SSH** — fix:
   ```bash
   git remote set-url drupal-ISSUEID git@git.drupal.org:issue/drupal-ISSUEID.git
   git remote get-url drupal-ISSUEID  # verify it shows git@git.drupal.org
   ```

2. **No push access to the issue fork** — fix:
   - Go to the Drupal.org issue page
   - Click **"Get push access"** button
   - Then retry the push

### GitLab Fork button is disabled on issue forks
This is by design — Drupal.org issue forks are not regular GitLab projects. Access is granted through the Drupal.org issue page only, not via GitLab.

---

## DDEV / PHPUnit Issues

### "Your Composer dependencies require a PHP version >= 8.5.0"
Always run tests inside DDEV, never with local PHP:
```bash
# Wrong — uses local PHP 8.4
php vendor/bin/phpunit ...

# Correct — uses DDEV PHP 8.5
ddev exec "php vendor/bin/phpunit ..."
```

### "There is no database connection"
Always set `SIMPLETEST_DB`:
```bash
ddev exec "SIMPLETEST_DB='mysql://db:db@db/db' SIMPLETEST_BASE_URL='https://drupal-core.ddev.site' php vendor/bin/phpunit -c core/phpunit.xml.dist ..."
```

### "HTML output directory sites/simpletest/browser_output is not a writable directory"
This warning is harmless for kernel tests — ignore it.

### "Class not found" when running tests without -c flag
Always include `-c core/phpunit.xml.dist` — this sets up the autoloader:
```bash
ddev exec "... php vendor/bin/phpunit -c core/phpunit.xml.dist ..."
```

### vendor/bin/phpunit not found
Run `composer install` first:
```bash
ddev exec "composer install"
# or locally with ignore-platform-reqs if needed:
composer install --ignore-platform-reqs
```

---

## PHPCS / Coding Standards Issues

### PHPCS not finding Drupal standard
The standard is bundled with `drupal/coder`. Run from repo root:
```bash
ddev exec "php vendor/bin/phpcs --standard=Drupal,DrupalPractice core/path/to/file.php"
```

### Auto-fix CS violations
```bash
ddev exec "php vendor/bin/phpcbf --standard=Drupal,DrupalPractice core/path/to/file.php"
```
Note: `phpcbf` can fix most whitespace and formatting issues but not all — review remaining errors manually.

### Check multiple files at once
```bash
ddev exec "php vendor/bin/phpcs --standard=Drupal,DrupalPractice \
  core/modules/block/src/BlockViewBuilder.php \
  core/modules/block/tests/src/Kernel/BlockViewBuilderTest.php \
  core/modules/block/tests/modules/block_test/src/Plugin/Block/TestAttributesWithoutTypeBlock.php"
```

---

## Git Workflow Issues

### Accidentally working on main instead of the issue branch
```bash
git stash push --include-untracked -m "my changes" -- file1.php file2.php new-file.php
git checkout -b BRANCH_NAME drupal-ISSUEID/BRANCH_NAME
git stash pop
```

### Fetching the issue fork fails with SSH
Use HTTPS for fetching only, then switch back to SSH for pushing:
```bash
git remote set-url drupal-ISSUEID https://git.drupalcode.org/issue/drupal-ISSUEID.git
git fetch drupal-ISSUEID
git remote set-url drupal-ISSUEID git@git.drupal.org:issue/drupal-ISSUEID.git
```
