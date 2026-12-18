---
name: drupal-contribute
description: This skill should be used when the user wants to "contribute to a Drupal issue", "work on a Drupal core issue", "review a Drupal issue", "add a patch to Drupal", "write a test for a Drupal issue", "set up an issue fork", "push to a Drupal MR", or mentions a drupal.org issue URL or merge request URL. Guides the full contribution workflow: reading the issue, checking out the MR branch, writing code/tests, checking coding standards, running tests, and pushing to the issue fork.
version: 0.10.0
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
| **drush** (optional but recommended) | Cache rebuild (`drush cr`) and one-time login links (`drush uli`) for Step 6b | `ls vendor/bin/drush` |
| **`.git/info/exclude` has local tooling paths** | Drupal core ships no `.gitignore` (renamed to `example.gitignore` upstream) — without this, `.ddev/`, `vendor/`, `.idea/` etc. show as untracked and get swept into any `git stash -u` | `git check-ignore -v vendor/` prints a match from `.git/info/exclude` |

### One-time local repo setup (do this once per clone, not per issue)

Because Drupal core has no committed `.gitignore`, local tooling directories (`.ddev/`, `vendor/`, `.idea/`, IDE/browser scratch dirs, Drupal's own `sites/default/settings.php` and `sites/simpletest/`) are untracked, not ignored. Left untracked, they get pulled into `git stash -u` every time Step 3 stashes dirty state before checking out an issue branch — which can stash away your working DDEV config and vendor install, forcing a full DDEV/composer rebuild on the next issue. Add them to the local-only exclude file once, so they never show up in `git status`/`git stash` again:

```bash
cat >> .git/info/exclude <<'EOF'

# Drupal core ships no .gitignore; these are local tooling/build dirs, not repo content.
/.ddev/
/.idea/
/.playwright-mcp/
/vendor/
/sites/default/files/
/sites/default/settings.php
/sites/simpletest/
*.diff
*.patch
*.png
EOF
```

If `drush` needs adding to `vendor/bin`, commit that composer change locally on `main` (never push it — it's local dev tooling, not an upstream contribution) so it stops showing as a dirty diff every session:
```bash
composer require drush/drush:^14 --no-update
ddev composer update drush/drush
git add composer.json composer.lock composer/Metapackage/CoreRecommended/composer.json
git commit -m "Add drush for local Drupal core contribution tooling."
```

### Quick setup check

```bash
ddev status                          # DDEV running?
ddev describe | grep selenium        # selenium-chrome addon active?
ssh -T git@git.drupal.org            # SSH auth working?
ls vendor/bin/phpunit                # composer installed?
ls vendor/bin/drush                  # drush installed?
```

If `vendor/bin/drush` is missing, add it to core-recommended and reinstall:
```bash
composer require drush/drush:^14 --no-update
ddev composer install
```
`vendor/bin/drush` is a shell script, not a PHP file — invoke it directly (`ddev exec "vendor/bin/drush cr"`), not via `php vendor/bin/drush`. Step 6b falls back to manual cache-truncate/PHP-login-link workarounds when drush isn't available.

If the selenium addon is missing:
```bash
ddev add-on get ddev/ddev-selenium-standalone-chrome
ddev restart
ddev exec "mkdir -p sites/simpletest/browser_output && chmod 777 sites/simpletest"
```

If any other checks fail, see `references/setup.md`.

## AI Policy (read before posting anything to drupal.org)

Source: https://www.drupal.org/docs/develop/issues/issue-procedures-and-etiquette/policy-on-the-use-of-ai-when-contributing-to-drupal (last updated 15 Dec 2026 when this was written; re-read it if it has changed). The Drupal.org AI policy plugin for Claude and the "AI Best Practices" project are recommended by the policy.

The assistant's work on this skill IS AI use under that policy. Rules for everything written or pushed on the user's behalf:

1. **Disclose.** Anything significant that the assistant drafted — issue comments, reviews, MR descriptions, issue summaries, Change Records, and any code or tests it wrote — needs a clear, human-written disclosure statement at the end, regardless of how well the user reviewed it. Use the issue/MR template's AI-disclosure section if one exists; otherwise append a line such as:
   `AI-Generated: Yes (Claude helped review the MR and run the tests locally; I checked the results myself before posting.)`
   Minor things (single-line autocomplete, syntax fixes) do not need disclosure. The old "no AI mention anywhere" rule is withdrawn: it put the user in breach when a maintainer asked directly (#3647834, comment #7).
2. **Never deny or hide AI use.** If a maintainer asks "did you use AI?", the draft reply must say yes, name the tool and what it did, and acknowledge any missing disclosure. Never write a false or evasive answer, even to follow an older instruction.
3. **Be the responsible human.** The user must be able to explain every decision and line. Do not post unreviewed output. Show the user the draft and make sure they have actually checked the claims (tests run, diff read) before they submit.
4. **Own words, concise.** No padded or verbose AI prose. Keep comments short; attach long output as a file instead of pasting it.
5. **Independently verified insight only.** Do not post a review that only summarises the thread. Every claim in a review comment must come from something actually run or read (test output, diff, API response). State what was NOT checked (e.g. unread MR threads, manual DB lanes, tests not run).
6. **Consent before adding code to someone else's MR.** Pushing AI-generated code to an existing MR requires first getting the consent of the contributors on the issue. Ask on the issue (draft the comment) before pushing; do not push first.
7. **No drive-by contributions.** Read the whole thread and prior attempts first, follow up on feedback, and never leave an MR with failing automated checks for others to fix. Repeated low-effort contributions get accounts banned.
8. **Verify dependencies and licensing.** Check any new package actually exists, review logic and security implications, and make sure nothing is copied verbatim from non-GPL-compatible sources.
9. **Do not edit others' disclosure lines** (see Step 2). Commit messages: do not add a `Co-Authored-By`/AI trailer unless the user's own instructions say so — the policy's disclosure requirement covers issue summaries, comments and MR descriptions. The user's global `~/.claude/CLAUDE.md` says "no AI attribution in externally visible text". That rule stays in force for the user's other projects, but **for drupal.org content (issue comments, MR descriptions, summaries, CRs) this skill overrides it**, because the Drupal AI policy requires disclosure. Do not edit the global file for this.

## Approval Gates

**Before any of the following actions, present the exact details and wait for explicit user confirmation:**

- **`git commit`** — show the proposed commit message and `git diff --stat`
- **`git push`** — show the remote, branch name, and what is being pushed
- **Posting a comment or changing issue status on drupal.org** — show the exact comment text and status value

Never commit, push, or post without user approval first.

**Drupal.org comments and status changes are never submitted by the assistant — no exception.** Fill in the comment textbox and/or select the status value in the browser, then stop. Do not click Save/Submit on a drupal.org node-edit or comment form, even after the user has approved the text or said "yes, post it" in response to a confirmation question. Approval of the *content* is not the same as authorization to *submit* — the user submits drupal.org-visible actions themselves. This is stricter than the general git commit/push gates above, which the assistant does carry out once approved.

## Environment

Customize these to match your local setup:

- Drupal core repo: `~/Sites/drupal_core`
- DDEV project name: `drupal-core` (PHP 8.5, MariaDB 10.11, URL: `https://drupal-core.ddev.site`)
- Drupal.org username: your `@username`
- Git SSH host: `git@git.drupal.org`

## Step 1: Read the Issue and MR

Use the Playwright browser tool to access both URLs (WebFetch is unreliable).

**Cloudflare "Client Challenge".** drupal.org and git.drupalcode.org often return a page titled "Client Challenge" on first navigation. Do not treat it as a failure — `browser_wait_for` ~5 seconds, then re-read the page (the title changes to the real issue/MR title once the challenge clears).

**Extract with one `browser_evaluate`, not full snapshots.** Issue pages are large; a single DOM query returns status, body, comments, and MR/pipeline links cheaply:
```js
() => { const g=s=>document.querySelector(s)?.innerText;
  const fields=[...document.querySelectorAll('.field-name-field-issue-status, .field-name-field-issue-version, .field-name-field-issue-component, .field-name-field-issue-category, .field-name-field-issue-priority')].map(e=>e.innerText.replace(/\s+/g,' ').slice(0,80));
  const comments=[...document.querySelectorAll('.comment')].map(c=>c.innerText.replace(/\n{2,}/g,'\n').slice(0,2000));
  const links=[...document.querySelectorAll('a[href*="merge_requests"], a[href*="pipelines"]')].map(a=>a.href);
  return {fields:fields.slice(0,5), body:(g('.field-name-body')||'').slice(0,3500), comments, links:[...new Set(links)]}; }
```
(Reading is fine with `browser_evaluate`; never *write* into CKEditor with it — see troubleshooting.) Fetch the MR diff with `curl -sL .../merge_requests/MR_ID.diff` instead of browsing it.

**The issue page may show no MR link.** The DOM query can return `links: []` even when a branch exists. Find the MR via the API instead:
```bash
curl -s "https://git.drupalcode.org/api/v4/projects/project%2Fdrupal/merge_requests?source_branch=BRANCH&state=all"   # MR against core
curl -s "https://git.drupalcode.org/api/v4/projects/issue%2Fdrupal-ISSUEID/merge_requests?state=all"                  # MR inside the fork
curl -s "https://git.drupalcode.org/api/v4/projects/issue%2Fdrupal-ISSUEID/repository/branches"                       # fork branches
```
Check `target_project_id`: if the only MR is inside the fork (source and target are the same fork project, pipeline ref `refs/merge-requests/1/head` on the fork), there is **no MR against core**. That blocks RTBC — ask the author to open one against `project/drupal`. For core MRs the pipeline ref is `refs/merge-requests/N/merge` on `project%2Fdrupal`. The MR page may also bounce to the GitLab home page after the Cloudflare challenge; if so, rely on the API and say that MR threads could not be read.

**Several MRs on one issue.** Authors sometimes open a second MR (wrong base branch) and close the first. Use the MR tied to the issue fork's current pipeline ref and ignore the closed one. The MR may also be based on an older commit of `main` than your local `main` — that is fine if GitLab shows it mergeable.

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

**Multi-branch issues:** some issues (e.g. cross-version fixes like branch-alias/version bugs) get one MR per target branch (main, 12.0.x, 11.x, 11.4.x, etc.), all listed under the issue fork's branch list. Check every MR's pipeline separately — a green pipeline on one branch says nothing about the others.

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

**Reviewer-pushed code keeps the issue at Needs review.** If you add a commit to the MR yourself (e.g. a missing test), do NOT set RTBC — leave the status at Needs review so a different reviewer confirms your change. Say in the comment that you pushed a commit.

**Other contributors' AI-disclosure lines are theirs.** Never suggest removing or editing another contributor's "Generated with the help of an LLM" / AI-disclosure text in an issue summary or MR. Your own disclosure duties are in the AI Policy section. If a maintainer asked for the summary to be in the author's own words, that is the author's to fix; note it in the comment and leave the final call to that maintainer.

**MR hygiene checks (cosmetic, non-blocking — mention as nits).** Confirm the MR title and commit messages cite the correct issue number (a typo like `#3636960` for `#3646960` happens), and that the issue summary has no copy-pasted boilerplate (e.g. a "Proposed resolution" that describes a different issue).

### Triaging a "failed" pipeline before ruling out RTBC

A red pipeline does not automatically mean Needs Work. Check each failed job before deciding.

**Prefer the GitLab REST API over Playwright/browser snapshots for CI triage.** A pipeline or job page's accessibility snapshot can run past 50KB and occasionally hard-fails at ~1MB. `curl` against the API is cheaper, faster, and gives structured data directly:
```bash
# Pipeline status
curl -s "https://git.drupalcode.org/api/v4/projects/PROJECT_PATH_URLENCODED/pipelines/PIPELINE_ID"
# Failed jobs only
curl -s "https://git.drupalcode.org/api/v4/projects/PROJECT_PATH_URLENCODED/pipelines/PIPELINE_ID/jobs?scope[]=failed&per_page=100"
# Child/downstream pipelines triggered by bridge jobs (e.g. "DEFAULT: PHP 8.5 MySQL 8.4")
curl -s "https://git.drupalcode.org/api/v4/projects/PROJECT_PATH_URLENCODED/pipelines/PIPELINE_ID/bridges?per_page=100"
# Full plain-text job log
curl -sL "https://git.drupalcode.org/PROJECT_OR_ISSUE_PATH/-/jobs/JOB_ID/raw"
```
Project path for an issue fork is `issue%2Fdrupal-ISSUEID` (URL-encoded `issue/drupal-ISSUEID`); for drupal core itself it's `project%2Fdrupal`. Reserve Playwright for the issue page and MR pages themselves (reading text, threads, forms) — not for paging through CI job output.

**The `/discussions` REST endpoint requires auth (401 anonymously)**, unlike `/pipelines`, `/jobs`, and `/bridges` which work unauthenticated. Don't waste time retrying it with plain `curl` — use Playwright on the MR page to check for open review threads instead.

1. **Check `.gitlab-ci.yml` for `allow_failure: exit_codes: 100`.** The `PHPUnit Unit (Core)` and `PHPUnit Unit (Component)` jobs run a matrix across PHP versions including the "next PHP major" (currently 8.6). That lane is intentionally non-blocking — the script exits with code 100 on failure, which GitLab is configured to allow. A failure there is only a concern if it's in a file this MR actually touches.
2. **Look at what actually failed, not just the red X.** Open the failed job's log (via the `jobs/JOB_ID/raw` endpoint above) and check whether the failing test/class is anywhere near the changed files. Unrelated failures (routing, entity system, etc. when the diff only touches `CurrentPathStack`) are not this MR's problem.
3. **FunctionalJavascript/Selenium failures are often flaky.** Errors like `WebDriver\Exception\MoveTargetOutOfBounds` are drag-and-drop timing issues, not real regressions. If the failing test is unrelated to the diff, retry just that job (see Step 8) before concluding the pipeline is broken. To justify calling it flaky, check two things: (a) the same job passed on the previous pipeline of the issue fork (`.../pipelines?per_page=5`, then `.../pipelines/ID/jobs`), and (b) the diff does not touch the failing test's module (e.g. a ckeditor5 Kernel-test change cannot break a `field_ui` FunctionalJavascript test).
4. **A plain PHPUnit Functional failure can also be a pre-existing flake, not just JS/Selenium ones.** If a retry reproduces the same failure, don't stop there — check whether the *unmodified target branch* fails the same way. Pull recent pipeline history for that branch on the main `project/drupal` repo (not the issue fork) and find one with the same job name failed:
   ```bash
   curl -s "https://git.drupalcode.org/api/v4/projects/project%2Fdrupal/pipelines?ref=BRANCH&per_page=20"
   # then for any pipeline with status=failed, check its bridges/jobs the same way as above
   ```
   If the same test fails on stock, unmodified commits of that branch, it's a pre-existing core flake — not this MR's problem, regardless of retry count.
5. **Only treat it as a real blocker** if the failure is reproducible after retry AND touches code this MR changed AND does not reproduce on the unmodified target branch, or is in a job with no `allow_failure`.

Once the pipeline is genuinely green (allowed-failure jobs may still show a warning icon — that's fine), proceed with RTBC.

**All database lanes may be `manual`.** On a fresh issue-fork pipeline the `MySQL`/`PostgreSQL`/`SQLite`/`MariaDB` bridge jobs often sit at `manual` — nobody triggered them. Check with:
```bash
curl -s ".../pipelines/ID/bridges?per_page=100" | python3 -c "import sys,json; b=json.load(sys.stdin); print(len(b),'bridges; non-manual:',[(x['name'],x['status']) for x in b if x['status']!='manual'])"
```
If every lane is manual, "pipeline green" only means lint/PHPStan/unit lanes ran — **Kernel and Functional tests never ran in CI**. Treat your local DDEV run as the real evidence, and say so in the review comment (e.g. "The DB test jobs are manual in this pipeline, so the Kernel test has not run in CI"). Someone with push access can trigger one lane (e.g. `MySQL (via PDO): [8.5-ubuntu, mysql-8.4]`) to close the gap. Do not claim "CI passes on all databases" when the lanes never ran.

If the issue has **no MR**, create one:
- Check out the issue fork branch (or create one)
- Write the fix
- Push and post the MR link as a comment

If the MR has issues (failing CI, open threads, missing tests, CS violations), address them.

## Step 3: Set Up the Issue Fork Branch

This step applies to all workflows — whether writing new code or reviewing an existing MR for RTBC. Always fetch and check out the branch locally before running tests or validating functionality.

**Check `git status` first.** With the one-time local exclude setup above in place, `git status` should normally be clean (or show only tracked-file edits you already know about) — local tooling dirs don't appear. If there ARE genuine uncommitted changes to tracked files unrelated to this issue (leftover work from a previous session, a dependency bump, etc.), stash only those before adding the fork remote or checking out the MR branch:
```bash
git stash push -m "pre-ISSUEID-stash"
```
Do **not** pass `-u` — with local tooling dirs excluded, there should be nothing untracked worth sweeping, and `-u` risks catching a stray untracked file you actually want to keep on the issue branch. If `git checkout` aborts with "Please commit your changes or stash them before you switch branches", that is why — the MR branch is based on a different `main` commit than your local one and touches the same tracked files (typically the local drush composer edits). Stash, check out, and remember the matching `git checkout main && git stash pop` at the end (Step 10). Restore with `git stash pop` once done with this issue, resolving any conflicts (generated files like `composer.lock` or metapackage `composer.json` files are often safer to regenerate with `composer update` than to hand-merge).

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

**Diff the MR commit, not against local `main`.** The MR is often based on a newer `main` than your local checkout, so `git diff main...FETCH_HEAD` shows dozens of unrelated commits. Use the MR's own commit(s): `git diff FETCH_HEAD~1 FETCH_HEAD` (or `git diff origin/main...FETCH_HEAD` after `git fetch origin main`), and confirm with `git diff --stat`. This compares git objects only, so local uncommitted edits (the drush tooling changes) are never mixed in.

**Validate without disturbing local edits using a throwaway worktree.** For config/composer-only MRs you do not need to stash or switch branches:
```bash
git worktree add -q /tmp/wt-ISSUEID FETCH_HEAD && (cd /tmp/wt-ISSUEID && composer validate --no-check-publish); git worktree remove --force /tmp/wt-ISSUEID; git worktree prune
```
For `composer.json` changes, `composer validate` reporting no "lock file is not up to date" warning proves the `composer.lock` content-hash is correct. Compare removed `installer-paths` (or similar) entries against the dependency's defaults in `vendor/` (e.g. `vendor/composer/installers/src/Composer/Installers/DrupalInstaller.php`) before calling them redundant. Quote globs in zsh (`--include='*.php'`), unquoted ones abort the command.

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

**Before treating a violation as this MR's problem, check whether it pre-exists on the target branch.** PHPCS runs on the whole file, not just changed lines, so a file with long-standing indentation/style debt can show unrelated errors even when the MR only touched a couple of lines. Compare against the base branch's version of the file:
```bash
git show TARGET_BRANCH:PATH_TO_FILE > /tmp/base_version.php
ddev exec "php vendor/bin/phpcs --standard=Drupal,DrupalPractice" < /tmp/base_version.php
```
(or copy the file into the container and point phpcs at it). If the same errors appear on the unmodified base version, they're pre-existing — not a reason to withhold RTBC — but don't fix them as a drive-by unless the issue is specifically about cleanup. A quicker check than diffing: compare each warning's line number against the MR's diff hunks (`@@ -a,b +c,d @@`) — a warning outside every hunk (file header, untouched methods) is pre-existing.

**PHPStan** (needed whenever the MR touches `core/.phpstan-baseline.php` or adds typed code). Run on just the changed files:
```bash
ddev exec "php vendor/bin/phpstan analyse --configuration=core/phpstan.neon.dist --memory-limit=-1 --no-progress FILE1 FILE2"
```
Expect `[OK] No errors`. When an MR removes baseline entries, confirm the removed entries match exactly the errors that were fixed — no unrelated baseline lines deleted.

## Step 6: Run Tests

Always run tests inside DDEV (local PHP 8.5 is required — do not run phpunit directly outside DDEV).

**Run `ddev status` first.** If Docker is not running (`Cannot connect to the Docker daemon`), tell the user, do not start Docker silently, and fall back to a static review (diff, grep, API/CI data). State in the comment that nothing was run locally. For CSS-only or config-only MRs that is usually acceptable; for PHP changes ask the user to start Docker.

**Count what actually ran in CI.** Fork pipelines sometimes run Kernel/Functional jobs and only the DB bridge lanes are manual; check `jobs?per_page=100` as well as `bridges`. The PHP 8.6 unit lanes are allowed to fail.

**Run the full test class:**
```bash
ddev exec "php vendor/bin/phpunit -c core/phpunit.xml.dist PATH_TO_TEST_FILE"
```

**Run a single test method:**
```bash
ddev exec "php vendor/bin/phpunit -c core/phpunit.xml.dist PATH_TO_TEST_FILE --filter methodName"
```

Note: do not use `--verbose` — it is not valid in PHPUnit 12.

**Always pass `SIMPLETEST_DB` and `SIMPLETEST_BASE_URL` explicitly** — they are not auto-set by DDEV in this project:
```bash
ddev exec "SIMPLETEST_DB='mysql://db:db@db/db' SIMPLETEST_BASE_URL='https://drupal-core.ddev.site' php vendor/bin/phpunit -c core/phpunit.xml.dist PATH_TO_TEST_FILE"
```
Omitting them fails Functional/FunctionalJavascript tests with `Exception: You must provide a SIMPLETEST_BASE_URL environment variable...`. Kernel/Unit tests may not need `SIMPLETEST_BASE_URL` but setting both unconditionally is safe.

### FunctionalJavascript tests

FunctionalJavascript tests require the selenium-chrome addon (see Prerequisites). Once active, run them the same way as other tests — no extra flags needed.

Ensure the browser output directory exists before the first run:
```bash
ddev exec "mkdir -p sites/simpletest/browser_output && chmod 777 sites/simpletest"
```

All tests must pass before committing or marking RTBC.

### Prove the new test actually covers the fix

A test that passes with the fix proves little. Also run it against the pre-fix source and confirm it fails:
```bash
git show BASE_SHA:path/to/Source.php > path/to/Source.php     # BASE_SHA = commit before the MR's fix, e.g. HEAD~1
ddev exec "SIMPLETEST_DB=... php vendor/bin/phpunit -c core/phpunit.xml.dist path/to/Test.php"   # must FAIL on the new assertion
git checkout path/to/Source.php                                 # restore the fix
git status --short                                              # confirm only expected files are modified
```
Use `git checkout main -- path/to/Source.php` the same way to check whether a failing test also fails with `main`'s version of the source (i.e. is environmental/pre-existing rather than caused by the MR), then `git checkout HEAD -- path/to/Source.php` to restore.

**Reading PHPUnit output:** the result line is wrapped in ANSI colour codes, so `grep '^OK'` misses it. Use `| tail -4` (or `| sed 's/\x1b\[[0-9;]*m//g'`) and look for `OK (N tests, M assertions)` or `Tests: N, ..., Failures: M`. Filter the noisy `browser_output` URL lines with `grep -v browser_output` for Functional tests.

**Environment-only failures.** If a failure's message points at something local (e.g. backtrace formatting), reproduce it with `main`'s version of the source before blaming the MR — see troubleshooting "Tests fail only locally".

## Step 6b: Validate Functionality Locally

In addition to running the automated test suite, validate the actual behavior in the DDEV site using Playwright MCP — wherever possible, do this automatically rather than manually.

**Always do this for fixes involving UI, JavaScript, or UX behavior.**

**After switching branches, clear the compiled container cache first.** Checking out a different issue branch on top of an already-bootstrapped site can leave stale `cache_container`/`cache_bootstrap`/`cache_discovery`/`cache_config`/`cache_default` rows, causing a 500 with `ServiceCircularReferenceException` on admin pages. Clear before navigating:
```bash
ddev exec "vendor/bin/drush cr"
```
`vendor/bin/drush` is a shell script — call it directly, not via `php vendor/bin/drush` (that fails, it's not a PHP entry point). If drush isn't installed (see Prerequisites), fall back to a direct truncate:
```bash
ddev mysql -e "TRUNCATE cache_container; TRUNCATE cache_bootstrap; TRUNCATE cache_discovery; TRUNCATE cache_config; TRUNCATE cache_default;"
```

**Logging in.** Generate a one-time login link:
```bash
ddev exec "vendor/bin/drush uli"
```
If drush isn't installed, generate the link directly instead:
```bash
ddev exec "php -r \"
chdir('/var/www/html');
\\\$autoloader = require 'autoload.php';
use Drupal\Core\DrupalKernel;
use Symfony\Component\HttpFoundation\Request;
\\\$request = Request::createFromGlobals();
\\\$kernel = DrupalKernel::createFromRequest(\\\$request, \\\$autoloader, 'prod');
\\\$kernel->boot();
\\\$kernel->preHandle(\\\$request);
\Drupal::setContainer(\\\$kernel->getContainer());
\\\$user = \Drupal\user\Entity\User::load(1);
echo user_pass_reset_url(\\\$user) . PHP_EOL;
\""
```
Either way, navigate Playwright to the printed `/user/reset/...` path and click "Log in" to get an authenticated session as user 1.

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

**Important:** Write commit messages as a normal contributor would, with no AI trailer unless the user asks for one. AI disclosure for the work goes in the issue comment and MR description (see AI Policy), not the commit message.

## Step 7.5: Write a Change Record (CR)

A Change Record is required whenever the patch introduces a **public API change** — new interface methods, changed method signatures, new hooks, removed/renamed classes, or changed behaviour that module developers depend on.

**Scope check: is it actually public API?** Code under `composer/` (drupal/drupal's own build/release tooling, e.g. `Composer::*` helpers used by metapackage generators) or other internal build scripts is not public API — module/theme developers never call it directly. A new or changed method there does not need a CR even if it's a `public static function`. The test is "would a module developer's code call this," not "is the method visibility public."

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
6. **CKEditor silently strips literal `<tag>`-looking text.** Typing something like `<Any>` into the CR description or an issue comment gets parsed as an (invalid) HTML tag and dropped on save — no error shown. Avoid literal angle brackets: use an HTML entity (`&lt;Any&gt;`) or paraphrase (e.g. "the old bracketed label") instead. After saving, re-read the published page and check the text rendered as intended; if not, edit and fix.

## Step 8: Get Push Access and Push

**Present the remote, branch, and a summary of what is being pushed to the user for approval before pushing (see Approval Gates).**

1. On the Drupal.org issue page, click **"Get push access"** — this grants Developer access to the issue fork automatically. This same access is also required to see the **Retry** button on a CI job in the fork (see the CI triage note in Step 2) — get push access before attempting to retry a flaky job, not just before pushing commits.
   - The Retry button for a failed *test* job is not on that job's own page — individual `PHPUnit Functional N/M` job pages have no retry control. Go to the parent pipeline view instead and find the bridge/trigger job that spawned the child pipeline (e.g. `DEFAULT: PHP 8.5 MySQL 8.4`); it has a **"Retry downstream pipeline"** button that reruns the whole child pipeline, including the flaky job.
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

Fill in the comment text and status value on the drupal.org form, then stop — do not click Save.

**If the Playwright browser is not logged in to drupal.org** (the page shows "Log in or register to post comments" and there is no comment form — the usual case, since Playwright runs in its own profile), you cannot fill the form. Do not try to log in. Instead output the final comment text plus the exact status value to select, and tell the user to paste and submit it themselves. Write the comment as short plain prose for pasting, ending with the AI-disclosure line from the AI Policy section, no literal angle brackets, backticks around code names. The user reviews and submits it themselves (see Approval Gates: drupal.org submissions are never carried out by the assistant, regardless of approval given on the text).

Draft a comment describing the contribution (e.g. "Added test coverage addressing comment #N" or "Fixed CS violations"). Include the AI-disclosure line required by the Drupal AI policy (see the AI Policy section) — this applies to drupal.org issue comments, MR descriptions, issue summaries and Change Records the assistant drafted. Keep it human-written and brief. If the user's reply to a maintainer's "did you use AI?" is being drafted, answer honestly (yes, which tool, what it did) and acknowledge any earlier missing disclosure.

State plainly in the comment what was and was not verified (tests run locally, MR threads not read, DB lanes manual, DDEV unavailable, etc.). After the user posts, re-read the thread for maintainer replies and follow up; do not drop the issue.

**Avoid literal angle brackets in the comment text** (see CKEditor note in Step 7.5, rule 6) — same stripping bug applies to issue comments. After the user posts it, verify it rendered correctly and note any fix needed; the user re-edits and resubmits themselves.

## Step 10: Return to `main`

(After a stash in Step 3, order is: `git checkout main`, then `git stash pop`. Verify with `git status --short` that the expected local edits are back and the issue branch is clean. The `drupal-ISSUEID` remote and the local issue branch can stay; they are harmless.)

Once the final action for this issue is taken (comment posted, status changed, or MR pushed — whichever is last), switch the local repo back to `main`:
```bash
git checkout main
```
Leaves the repo in a clean default state for the next issue, and keeps the issue branch checkout from lingering as the working branch across sessions. If Step 3 stashed anything, restore it (`git stash pop`) before or after this switch, as appropriate.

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
