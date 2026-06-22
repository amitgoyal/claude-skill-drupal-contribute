# drupal-contribute — Claude Code Skill

A [Claude Code](https://claude.ai/code) skill for contributing to Drupal core and contributed module issues on drupal.org.

## What it does

This skill guides Claude through the full Drupal contribution workflow:

- Reads an issue page and its MR diff via the Playwright MCP tool
- Determines whether an issue can be moved to **RTBC** (Reviewed & Tested by the Community)
- Writes or reviews code changes to address open feedback
- Validates coding standards (PHPCS) inside DDEV
- Runs PHPUnit tests inside DDEV
- Commits and pushes to the issue fork branch

## Scope

Works on Drupal issues in **Active**, **Needs work**, or **Needs review** status — both core and contributed modules. Issues already at RTBC, Fixed, or Postponed are skipped.

## Prerequisites

| Requirement | Purpose |
|---|---|
| [DDEV](https://ddev.readthedocs.io/) | PHP 8.5 + MariaDB for running tests |
| Drupal core repo cloned at `~/Sites/drupal_core` | Working directory |
| Composer dependencies installed | `vendor/bin/phpunit`, `vendor/bin/phpcs` |
| [Playwright MCP plugin](https://github.com/microsoft/playwright-mcp) | Read drupal.org issue pages and GitLab diffs |
| SSH key on git.drupalcode.org | Push to issue forks |
| Drupal.org account | Get push access to issue forks |

See [`references/setup.md`](references/setup.md) for step-by-step installation.

## Installation

1. Copy this skill directory into your Claude Code skills folder:
   ```
   ~/.claude/skills/drupal-contribute/
   ```

2. Update the environment section in `SKILL.md` with your local paths and Drupal.org username.

3. Invoke it in Claude Code:
   ```
   /drupal-contribute
   ```

## Usage

Paste a drupal.org issue URL into Claude Code after invoking the skill:

```
/drupal-contribute

Please review https://www.drupal.org/project/drupal/issues/3586760
and its MR https://git.drupalcode.org/project/drupal/-/merge_requests/15567/diffs
for RTBC.
```

Claude will read the issue and MR, assess RTBC readiness, and either mark it RTBC or make the necessary changes to move it toward that goal.

## Files

```
SKILL.md                          — Main skill instructions for Claude
README.md                         — This file
references/
  setup.md                        — One-time setup guide
  troubleshooting.md              — SSH, DDEV, PHPCS common issues
  drupal-test-patterns.md         — PHPUnit test patterns for Drupal
scripts/
  run-tests.sh                    — Run PHPUnit tests in DDEV
  check-cs.sh                     — Run PHPCS/PHPCBF in DDEV
```

## Contributing

Issues and pull requests welcome. The skill is designed to be extended with additional reference patterns as new contribution scenarios arise.
