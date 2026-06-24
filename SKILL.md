---
name: drupal-contribute
description: This skill should be used when the user wants to "contribute to a Drupal issue", "work on a Drupal core issue", "review a Drupal issue", "add a patch to Drupal", "write a test for a Drupal issue", "set up an issue fork", "push to a Drupal MR", or mentions a drupal.org issue URL or merge request URL. Guides the full contribution workflow: reading the issue, checking out the MR branch, writing code/tests, checking coding standards, running tests, and pushing to the issue fork.
version: 0.3.0
---

# Drupal Core Issue Contribution

This skill guides end-to-end contribution to Drupal core and contributed module issues: reading an issue and its MR diff, deciding RTBC readiness, writing or reviewing code, validating coding standards, running tests in DDEV, and pushing the result.

## Scope

Only work on issues in these statuses:
- **Active**
- **Needs work**
- **Needs review**

Ignore issues marked RTBC, Fixed, Postponed, Closed, or Duplicate — they do not need contribution work.

This applies to both **Drupal core** and **contributed modules** on drupal.org.

## Prerequisites

Before using this skill, ensure the following are in place. See `references/setup.md` for detailed installation steps.

| Requirement | Purpose | Check |
|---|---|---|
| **DDEV** | Runs PHP 8.5 + MariaDB for tests | `ddev status` |
| **Drupal core repo** cloned at `~/Sites/drupal_core` | Working directory | `ls ~/Sites/drupal_core/core` |
| **DDEV project started** (`drupal-core`) | PHPUnit needs DB | `ddev start` |
| **`ddev/ddev-selenium-standalone-chrome` addon** | FunctionalJavascript tests need WebDriver | `ddev describe \| grep selenium` |
| **Playwright MCP plugin** | Read drupal.org issues, GitLab MR diffs, and automate browser validation on DDEV site | Available in MCP tools |
| **SSH key on Drupal.org GitLab** | Push to issue forks | `ssh -T git@git.drupal.org` → "Welcome to GitLab, @username" |
| **Drupal.org account** | Get push access to issue forks | https://www.drupal.org/user |
| **composer dependencies installed** | `vendor/bin/phpunit` and `vendor/bin/phpcs` must exist | `ls vendor/bin/phpunit` |

### Quick setup check

```bash
ddev status                          # DDEV running?
ddev describe | grep selenium        # selenium-chrome addon active?
ssh -T git@git.drupal.org            # SSH auth working?
ls vendor/bin/phpunit                # composer installed?
```

If the selenium addon is missing:
```bash
ddev add-on get ddev/ddev-selenium-standalone-chrome
ddev restart
ddev exec "mkdir -p sites/simpletest/browser_output && chmod 777 sites/simpletest"
```

If any other checks fail, see `references/setup.md`.

## Approval Gates

**Before any of the following actions, present the exact details and wait for explicit user confirmation:**

- **`git commit`** — show the proposed commit message and `git diff --stat`
- **`git push`** — show the remote, branch name, and what is being pushed
- **Posting a comment or changing issue status on drupal.org** — show the exact comment text and status value

Never commit, push, or post without user approval first.

## Environment

Customize these to match your local setup:

- Drupal core repo: `~/Sites/drupal_core`
- DDEV project name: `drupal-core` (PHP 8.5, MariaDB 10.11, URL: `https://drupal-core.ddev.site`)
- Drupal.org username: your `@username`
- Git SSH host: `git@git.drupal.org`

## Step 1: Read the Issue and MR

Use the Playwright browser tool to access both URLs (WebFetch is unreliable).

```
Issue:       https://www.drupal.org/project/drupal/issues/ISSUE_ID
MR diff:     https://git.drupalcode.org/project/drupal/-/merge_requests/MR_ID/diffs
```

Read the full issue page including all comments to understand:
- The problem being fixed
- Files changed in the MR
- Open reviewer threads (unresolved threads are blockers for RTBC)
- Whether a Change Record is needed for API changes

## Step 2: Determine RTBC Readiness

An issue can be moved to **RTBC** when ALL of the following are true:

- [ ] There is an MR with code that correctly addresses the issue
- [ ] CI pipeline passes (green on all databases)
- [ ] No open reviewer threads on the MR
- [ ] Any required Change Records exist and are correctly formatted (for API/behaviour changes — see Step 7.5)
- [ ] Test coverage exists for the fix
- [ ] Coding standards pass (PHPCS clean)
- [ ] Tests pass locally (fetch the branch, run the relevant test class in DDEV — see Step 3 and Step 6)
- [ ] Functionality validated locally (see Step 6b)

If all criteria are met, mark it RTBC and post a brief review comment (with user approval per the Approval Gates above).

If the issue has **no MR**, create one:
- Check out the issue fork branch (or create one)
- Write the fix
- Push and post the MR link as a comment

If the MR has issues (failing CI, open threads, missing tests, CS violations), address them.

## Step 3: Set Up the Issue Fork Branch

This step applies to all workflows — whether writing new code or reviewing an existing MR for RTBC. Always fetch and check out the branch locally before running tests or validating functionality.

```bash
# Add the issue fork remote (SSH)
git remote add drupal-ISSUEID git@git.drupal.org:issue/drupal-ISSUEID.git

# Fetch (use HTTPS if SSH fails, then switch back to SSH)
git remote set-url drupal-ISSUEID https://git.drupalcode.org/issue/drupal-ISSUEID.git
git fetch drupal-ISSUEID
git remote set-url drupal-ISSUEID git@git.drupal.org:issue/drupal-ISSUEID.git

# Check out the MR branch
git checkout -b BRANCH_NAME drupal-ISSUEID/BRANCH_NAME
```

The branch name is shown on the issue page under the "Issue fork" section.
Always build on top of the existing MR branch — never from `main`.

## Step 4: Make Changes

For **test-only additions**: add a test plugin (if needed) and a test method.
For **bug fixes**: edit the relevant source file.
For **new MRs**: implement the fix described in the issue.

Key paths for common areas:
- Block source: `core/modules/block/src/`
- Block tests: `core/modules/block/tests/src/`
- Block test plugins: `core/modules/block/tests/modules/block_test/src/Plugin/Block/`

## Step 5: Check Coding Standards

Run PHPCS inside DDEV before committing:

```bash
ddev exec "php vendor/bin/phpcs --standard=Drupal,DrupalPractice PATH_TO_CHANGED_FILE"
```

Fix any violations before proceeding. To auto-fix what's fixable:

```bash
ddev exec "php vendor/bin/phpcbf --standard=Drupal,DrupalPractice PATH_TO_CHANGED_FILE"
```

## Step 6: Run Tests

Always run tests inside DDEV (local PHP 8.5 is required — do not run phpunit directly outside DDEV).

**Run the full test class:**
```bash
ddev exec "php vendor/bin/phpunit -c core/phpunit.xml.dist PATH_TO_TEST_FILE"
```

**Run a single test method:**
```bash
ddev exec "php vendor/bin/phpunit -c core/phpunit.xml.dist PATH_TO_TEST_FILE --filter methodName"
```

Note: do not use `--verbose` — it is not valid in PHPUnit 12.

When running via `ddev exec`, environment variables (`SIMPLETEST_DB`, `SIMPLETEST_BASE_URL`, `MINK_DRIVER_ARGS_WEBDRIVER`, etc.) are set automatically by the DDEV config — no need to pass them manually.

### FunctionalJavascript tests

FunctionalJavascript tests require the selenium-chrome addon (see Prerequisites). Once active, run them the same way as other tests — no extra flags needed.

Ensure the browser output directory exists before the first run:
```bash
ddev exec "mkdir -p sites/simpletest/browser_output && chmod 777 sites/simpletest"
```

All tests must pass before committing or marking RTBC.

## Step 6b: Validate Functionality Locally

In addition to running the automated test suite, validate the actual behavior in the DDEV site using Playwright MCP — wherever possible, do this automatically rather than manually.

**Always do this for fixes involving UI, JavaScript, or UX behavior.**

General approach:
1. Ensure the issue branch is checked out locally (Step 3)
2. Use Playwright MCP to navigate to the relevant route on `https://drupal-core.ddev.site`
3. Reproduce the scenario described in the issue
4. Assert the expected behavior programmatically (element visibility, error messages, etc.)

Example for a JS fix on a form:
- Navigate to the test form route (e.g. `/form-test/details-contains-required-fields`)
- Submit the form empty
- Assert collapsed `details` elements open and required field errors are visible

For fixes that have no meaningful UI surface (e.g. pure API or backend logic), automated tests alone are sufficient.

## Step 7: Commit

> **Critical:** Always run `git status` before committing and verify that every new file
> is staged. New files are **untracked** by default — `git diff` will not show them.
> A missing file causes CI to fail even though tests pass locally (the file exists
> locally but was never pushed). Stage new files explicitly:
> ```bash
> git add path/to/new/file.php
> git status   # confirm it shows under "Changes to be committed"
> ```

**Present the proposed commit message and `git diff --stat` to the user for approval before committing (see Approval Gates).**

Follow the Drupal core commit message convention:

```
type: #ISSUEID Short description.
```

Common types:

| Type | When |
|------|------|
| `fix:` | Bug fix |
| `test:` | Test-only change |
| `task:` | Cleanup / non-bug task |
| `feat:` | New feature |
| `revert:` | Revert a prior commit |

Example:
```
test: #3600644 Add test coverage for BC attribute pull-up without #type or #theme.
```

**Important:** Commit messages and issue comments must not mention AI tools, automated assistants, or code generators. Write them as a normal contributor would.

## Step 7.5: Write a Change Record (CR)

A Change Record is required whenever the patch introduces a **public API change** — new interface methods, changed method signatures, new hooks, removed/renamed classes, or changed behaviour that module developers depend on.

Create it at: `https://www.drupal.org/node/add/changenotice?field_project=3060&field_issue_links=ISSUE_URL`

### Required fields

| Field | Value |
|-------|-------|
| **Title** | Short noun phrase describing what changed, e.g. `setQuery() and getQuery() added to ConditionAggregateInterface` |
| **Project** | Drupal core |
| **Introduced in branch** | The target branch (e.g. `12.0.x`, `11.x`) |
| **Introduced in version** | Leave blank unless the exact release tag is known — do not guess |
| **Issue links** | Link to the issue |
| **Impacts** | Module developers / Theme developers / Site builders (as appropriate) |

### Description format

Follow this exact structure — no more, no less:

```
Brief one-paragraph summary of what changed (which class/interface/method).

METHOD_SIGNATURE_1
METHOD_SIGNATURE_2

Explain why these were added (what problem they solve), keeping it to 1-2 sentences.
Do NOT include internal implementation details (e.g. "to avoid a cast to a concrete class").

**Before**

Describe the old behavior.

**After**

Describe the new behavior.

**What you need to do**

Concrete action for module developers. Be specific about who is affected and who is not.
```

### Key formatting rules (learned from alexpott's corrections)

1. **Method signatures are plain text, not bullet lists.** Do not use `- method()` markdown bullets for listing methods — just list them as plain lines.
2. **Omit internal implementation details.** Only include information relevant to a module developer extending or implementing the API. Details about why the core internals needed the change (e.g. "to avoid a cast", "because __clone() needed it") belong in the issue, not the CR.
3. **Leave "Introduced in version" blank** if you only know the branch. The field is for a specific tag (e.g. `11.5.0`), not a dev branch.
4. **"What you need to do" must be actionable.** State exactly which custom code needs changing and which does not (e.g. "If your class extends ConditionAggregateBase, no change is needed").
5. **Status starts as Draft.** A maintainer will publish it when the issue is committed.

## Step 8: Get Push Access and Push

**Present the remote, branch, and a summary of what is being pushed to the user for approval before pushing (see Approval Gates).**

1. On the Drupal.org issue page, click **"Get push access"** — this grants Developer access to the issue fork automatically.
2. Ensure the remote uses SSH (not HTTPS):
   ```bash
   git remote set-url drupal-ISSUEID git@git.drupal.org:issue/drupal-ISSUEID.git
   ```
3. Push:
   ```bash
   git push drupal-ISSUEID BRANCH_NAME
   ```

## Step 9: Comment on the Issue

**Present the exact comment text and status value to the user for approval before submitting (see Approval Gates).**

Post a comment on the Drupal.org issue page describing the contribution (e.g. "Added test coverage addressing comment #N" or "Fixed CS violations"). Do not mention AI tools or automated assistants in issue comments.

## Troubleshooting

See `references/troubleshooting.md` for:
- SSH key setup and debugging
- Push permission errors
- DDEV/PHPUnit common failures
- PHPCS configuration issues

## Additional Resources

- **`references/setup.md`** — One-time setup: DDEV, Drupal core clone, SSH keys, Playwright MCP
- **`references/troubleshooting.md`** — SSH, push access, test failures, CS errors
- **`references/drupal-test-patterns.md`** — Kernel test patterns, block test plugin examples
- **`scripts/run-tests.sh`** — Convenience wrapper for running tests in DDEV
- **`scripts/check-cs.sh`** — Convenience wrapper for PHPCS + PHPCBF in DDEV
