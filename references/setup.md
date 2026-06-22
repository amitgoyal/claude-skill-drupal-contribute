# One-time Setup for Drupal Core Contribution

## 1. DDEV

Install DDEV (macOS):
```bash
brew install ddev/ddev/ddev
```
Docs: https://ddev.readthedocs.io/en/stable/

## 2. Clone Drupal Core

```bash
mkdir -p ~/Sites
cd ~/Sites
git clone https://git.drupalcode.org/project/drupal.git drupal_core
cd drupal_core
composer install
```

## 3. Set Up DDEV for the Repo

Inside `~/Sites/drupal_core`:
```bash
ddev config --project-type=drupal --php-version=8.5 --project-name=drupal-core
ddev start
ddev composer install   # installs inside container if needed
```

Verify DDEV is running:
```bash
ddev status
# Should show: web OK, db OK
# PHP 8.5, MariaDB 10.11
# URL: https://drupal-core.ddev.site
```

## 4. Install a Drupal site in DDEV (needed for kernel tests)

```bash
ddev drush site:install --account-pass=admin -y
```

## 5. SSH Key for git.drupal.org

### Generate a key (if needed)
```bash
ssh-keygen -t ed25519 -C "your@email.com"
# saves to ~/.ssh/id_ed25519
```

### Add to SSH agent
```bash
ssh-add ~/.ssh/id_ed25519
```

### Register on Drupal.org GitLab
1. Copy your public key: `cat ~/.ssh/id_ed25519.pub`
2. Go to https://git.drupalcode.org/-/user_settings/ssh_keys
3. Click **Add new key** → paste → Save

### Verify
```bash
ssh -T git@git.drupal.org
# Expected: "Welcome to GitLab, @yourusername!"
```

If SSH offers the wrong key, debug with:
```bash
ssh -v git@git.drupal.org 2>&1 | grep "Offering\|identity"
```

## 6. Drupal.org Account

Create an account at https://www.drupal.org/user/register

Your Drupal.org username is your GitLab username at `git.drupalcode.org`. Push access to issue forks is granted per-issue via the **"Get push access"** button on each issue page.

## 7. Claude Code Plugins Required

### Playwright MCP
Used to read Drupal.org issue pages and GitLab MR diffs (WebFetch is unreliable for these).

Check it's available: in Claude Code, if you can use `browser_navigate`, Playwright is installed.

Install via Claude Code settings if missing — search for "Playwright" in the MCP plugins list.

## 8. Verify Everything

Run this checklist before starting work on an issue:

```bash
# 1. DDEV running
ddev status

# 2. Composer deps installed
ls ~/Sites/drupal_core/vendor/bin/phpunit

# 3. SSH auth working
ssh -T git@git.drupal.org

# 4. Quick test run
ddev exec "SIMPLETEST_DB='mysql://db:db@db/db' \
  SIMPLETEST_BASE_URL='https://drupal-core.ddev.site' \
  php vendor/bin/phpunit -c core/phpunit.xml.dist \
  core/modules/block/tests/src/Kernel/BlockViewBuilderTest.php \
  --filter testBasicRendering"
# Should output: OK (1 test, 1 assertion)
```
