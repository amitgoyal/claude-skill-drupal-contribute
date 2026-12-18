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

### `vendor/bin/drush` not found, or "500 ServiceCircularReferenceException" after switching branches
`drush` isn't installed by default in this repo. Add it to core-recommended, reinstall, and **commit the composer change locally on `main`** (never push — it's local dev tooling, not an upstream contribution) so it doesn't show up as a dirty diff on every future `/drupal-contribute` run:
```bash
composer require drush/drush:^14 --no-update
ddev composer update drush/drush
git add composer.json composer.lock composer/Metapackage/CoreRecommended/composer.json
git commit -m "Add drush for local Drupal core contribution tooling."
```
(See SKILL.md Prerequisites → "One-time local repo setup" — this is a one-time fix per clone, not a per-issue step.)

Then use it for cache-clear (fixes the circular-reference 500 that shows up after checking out a different branch on an already-bootstrapped site) and one-time login links:
```bash
ddev exec "vendor/bin/drush cr"
ddev exec "vendor/bin/drush uli"
```
Call `vendor/bin/drush` directly — it's a shell script, not a PHP file, so `php vendor/bin/drush` fails. Without drush, fall back to `ddev mysql -e "TRUNCATE cache_container; TRUNCATE cache_bootstrap; TRUNCATE cache_discovery; TRUNCATE cache_config; TRUNCATE cache_default;"` for cache-clear and a manual `user_pass_reset_url()` PHP one-liner for login (see SKILL.md Step 6b).

### Tests fail only locally (backtrace / environment-specific assertions)
Symptom seen: `package_manager` `FailureMarkerTest::testGetMessageWithThrowable` fails because the expected backtrace contains `testGetMessageWithThrowable(true)` but the actual one shows `testGetMessageWithThrowable()` with no args. Cause: the DDEV `php.ini` has `zend.exception_ignore_args=1`, which strips args from exception backtraces; CI runs with it off. Check with `ddev exec "php -r 'echo ini_get(\"zend.exception_ignore_args\");'"`.

Always confirm a failure is environmental before blaming the MR: restore `main`'s version of the source file (`git checkout main -- path/to/Source.php`), run the same test, then restore the MR's file (`git checkout HEAD -- path/to/Source.php`). Identical failure on `main`'s code = not the MR's problem. Mention it in the review comment only if it affects what you could verify locally.

### PHPUnit shows no `OK` when grepping
The result line is wrapped in ANSI colour codes, so `grep '^OK'` finds nothing even on a pass. Use `| tail -4` instead.

### `ddev config` fails with "unable to configure project ... database type does not match the current actual database"
Happens when `.ddev/` already has on-disk DB data at one MariaDB version but the config command defaults to a newer one. Pass the version explicitly (check the error message for what's actually on disk, commonly `mariadb:10.11`):
```bash
ddev config --project-type=drupal --php-version=8.5 --project-name=drupal-core --database=mariadb:10.11
```

---

## PHPCS / Coding Standards Issues

### PHPCS not finding Drupal standard
The standard is bundled with `drupal/coder`. Run from repo root:
```bash
ddev exec "php vendor/bin/phpcs --standard=Drupal,DrupalPractice core/path/to/file.php"
```

### "ERROR: the 'Drupal' coding standard is not installed" after a fresh `composer install`
`composer install` sometimes fails to set phpcs's `installed_paths` config (look for "Failed to set PHP CodeSniffer installed_paths Config" in its output). Set it manually — Drupal's standard depends on Slevomat and VariableAnalysis sniffs too, so register all three together or you'll just trade this error for "Referenced sniff SlevomatCodingStandard... does not exist":
```bash
ddev exec "php vendor/bin/phpcs --config-set installed_paths vendor/drupal/coder/coder_sniffer,vendor/slevomat/coding-standard,vendor/sirbrillig/phpcs-variable-analysis"
ddev exec "php vendor/bin/phpcs -i"   # should list Drupal and DrupalPractice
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

## CI Pipeline Issues

### Deciding whether a red pipeline actually blocks RTBC
See the "Triaging a failed pipeline" note in SKILL.md Step 2. Short version: check `.gitlab-ci.yml` for `allow_failure: exit_codes: 100` (the next-PHP-major unit test lane uses this), check whether the failing test touches the changed files, and treat FunctionalJavascript/Selenium errors (`MoveTargetOutOfBounds`, timeouts) as flaky-by-default if unrelated to the diff.

### Pipeline is "success" but no DB tests ran
Fresh issue-fork pipelines often leave every DB bridge job (`MySQL`, `PostgreSQL`, `SQLite`, `MariaDB`) at `manual`, so Kernel/Functional tests never executed. List non-manual bridges via the API (see SKILL.md Step 2) before trusting a green pipeline, and say so in the review comment.

### Pipeline red because of one FunctionalJavascript job
Direct jobs like `PHPUnit Functional Javascript 3/3` fail with `MoveTargetOutOfBounds` on unrelated modules (e.g. `field_ui` `ManageFieldsTest::testAddField`) when the diff only touches something else. Confirm: same job passed on the previous pipeline, diff does not touch that module. Then retry that single job (below), and re-check the pipeline status via the API after it finishes.

### Retrying a single CI job
No need to re-run the whole pipeline for one flaky job. Open the failed job page on `git.drupalcode.org/issue/drupal-ISSUEID/-/jobs/JOB_ID` and click **Retry**. Requires push access on the fork (see Step 8) — without it, the Retry button/link isn't available. Wait for the retried job to reach "Passed"/"Failed" (poll the job page every 60-120s; these jobs can take several minutes) before re-checking overall pipeline status on the MR page.

---

## Git Workflow Issues

### Accidentally working on main instead of the issue branch
Stash only the specific files, without `--include-untracked` — that flag sweeps up `.ddev/`, `vendor/`, etc. if the local exclude setup (SKILL.md Prerequisites) isn't in place yet, and can stash away your working DDEV config:
```bash
git stash push -m "my changes" -- file1.php file2.php new-file.php
git checkout -b BRANCH_NAME drupal-ISSUEID/BRANCH_NAME
git stash pop
```
If `new-file.php` is untracked and needs to move with the stash, add it explicitly by name — `git stash push` includes named untracked paths even without `--include-untracked`. Only reach for `--include-untracked`/`-u` if you've confirmed (`git status`) there's nothing in local tooling dirs that would get caught.

### Fetching the issue fork fails with SSH
Use HTTPS for fetching only, then switch back to SSH for pushing:
```bash
git remote set-url drupal-ISSUEID https://git.drupalcode.org/issue/drupal-ISSUEID.git
git fetch drupal-ISSUEID
git remote set-url drupal-ISSUEID git@git.drupal.org:issue/drupal-ISSUEID.git
```

---

## Drupal.org Form / CKEditor Issues

### Never programmatically write into a CKEditor field
When filling the comment or CR description field via Playwright, only use `browser_type`/`fill`-style input. Do not use `browser_evaluate` to set `innerText`/`innerHTML` directly on the CKEditor contenteditable element — CKEditor keeps its own internal document model in sync with real input events, and a raw DOM write can silently desync it (the visible text changes but the saved value doesn't, or vice versa) with no error shown. If a field needs correcting, clear it and retype through the normal input path.
