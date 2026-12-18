# drupal-contribute — Claude Code Skill

A [Claude Code](https://claude.ai/code) skill for contributing to Drupal core and contributed module issues on drupal.org.

## What it does

This skill guides Claude through the full Drupal contribution workflow:

- Reads an issue page and its MR diff via the Playwright MCP tool (handles the Cloudflare "Client Challenge" page)
- Determines whether an issue can be moved to **RTBC** (Reviewed & Tested by the Community)
- Triages CI through the GitLab REST API: allowed-failure lanes, flaky FunctionalJavascript jobs, and pipelines where every database lane is still `manual` (so Kernel/Functional tests never ran)
- Writes or reviews code changes to address open feedback, including adding missing test coverage
- Validates coding standards (PHPCS) and static analysis (PHPStan) inside DDEV
- Runs PHPUnit tests inside DDEV and confirms new tests fail without the fix
- Drafts review comments and status changes (paste-ready when the browser is not logged in to drupal.org)
- Commits and pushes to the issue fork branch, only after explicit approval

### Guardrails

- **Approval gates:** commit, push, and any drupal.org comment or status change are shown to you first.
- **Never submits on drupal.org:** the skill fills or drafts the comment and status; you submit them yourself.
- **AI disclosure per the Drupal AI policy:** drafted comments, MR descriptions, summaries and Change Records end with a human-written disclosure line; a direct "did you use AI?" is always answered honestly. Commit messages carry no AI trailer. Other contributors' AI-disclosure lines are left untouched. See the "AI Policy" section of SKILL.md.
- **Reviewer-pushed code stays at Needs review:** if the skill adds a commit to the MR, it does not set RTBC itself.

## Scope

Works on Drupal issues in **Active**, **Needs work**, or **Needs review** status — both core and contributed modules. Issues already at RTBC, Fixed, or Postponed are skipped.

## Prerequisites

| Requirement | Purpose |
|---|---|
| [DDEV](https://ddev.readthedocs.io/) | PHP 8.5 + MariaDB for running tests |
| Drupal core repo cloned at `~/Sites/drupal_core` | Working directory |
| Composer dependencies installed | `vendor/bin/phpunit`, `vendor/bin/phpcs` |
| `ddev/ddev-selenium-standalone-chrome` add-on | WebDriver for FunctionalJavascript tests |
| [Playwright MCP plugin](https://github.com/microsoft/playwright-mcp) | Read drupal.org issue pages and GitLab MR pages (it runs logged out, so it cannot post comments or retry CI jobs) |
| SSH key on `git.drupal.org` | Push to issue forks |
| Drupal.org account | Get push access to issue forks (also needed to see the CI **Retry** button) |
| `drush` (optional, recommended) | `drush cr` and `drush uli` for browser validation |
| Local tooling paths in `.git/info/exclude` | Core ships no `.gitignore`; keeps `.ddev/`, `vendor/`, etc. out of `git status` and stashes |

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

Claude will read the issue and MR, assess RTBC readiness, and either recommend RTBC or make the necessary changes to move it toward that goal. A bare issue URL also works:

```
Using /drupal-contribute please review https://www.drupal.org/project/drupal/issues/3647006
```

Typical outcome of a review: a summary of what was verified locally (tests, PHPCS, PHPStan, CI state), any gaps found (missing tests, wrong issue number in the MR, flaky or unrun CI), and a draft comment with the recommended status for you to post.

## Files

```
SKILL.md                          — Main skill instructions for Claude
README.md                         — This file
references/
  setup.md                        — One-time setup guide
  troubleshooting.md              — SSH, push access, DDEV/PHPUnit, PHPCS, CI pipelines, git workflow, drupal.org/CKEditor forms
  drupal-test-patterns.md         — PHPUnit test patterns for Drupal
scripts/
  run-tests.sh                    — Run PHPUnit tests in DDEV
  check-cs.sh                     — Run PHPCS/PHPCBF in DDEV
```

## Contributing

Issues and pull requests welcome. The skill is designed to be extended with additional reference patterns as new contribution scenarios arise.
