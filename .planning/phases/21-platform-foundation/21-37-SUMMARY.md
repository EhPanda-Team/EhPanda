---
phase: 21-platform-foundation
plan: "37"
type: execute
subsystem: ci
tags: [workflows, required-checks, dependencies, platforms, persist-credentials, T-21-56, T-21-59, T-21-63]
requires:
  - phase: 21-platform-foundation
    provides: the macOS bundle without the four iOS-only keys (21-36)
provides:
  - the Start the required checks job of dependencies.yml, which dispatches platforms.yml on the dependency branch
  - RequiredChecksDispatchTests, which pin the job and the job names of the dispatched workflow against the rulesets' contexts
  - both Platforms checkouts without a persisted token, pinned by a test
affects: [21-38]
actuals:
  tokens: 0
  tasks: 2
  commits: 3

key-files:
  modified:
    - .github/workflows/dependencies.yml
    - actions-tool/tests/test_workflows.py
    - .github/workflows/platforms.yml
    - actions-tool/tests/test_platforms_workflow.py

key-decisions:
  - "The job id is RequiredChecks, its name Start the required checks; it needs `dependencies` and reads the operation and the branch from the job's outputs, which come from the create-pull-request step"
  - "The one explanatory comment of the checkout setting sits on the first checkout of platforms.yml; the second carries only the setting"

requirements-completed: [PLAT-02]
coverage:
  - id: D1
    description: "A dependency pull request that the workflow creates or updates gets Build macOS and Build visionOS runs on its head commit without a new secret (T-21-56)"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "test_workflows.RequiredChecksDispatchTests (10 tests); both rulesets' required contexts equal the job names of platforms.yml (gh api, read-only)"
        status: pass
      - kind: other
        ref: "hosted follow-up: the first dependency run that shows Start the required checks dispatching Platforms on update-dependencies"
        status: deferred
    human_judgment: false
  - id: D2
    description: "The dispatch job holds only actions: write, checks nothing out, runs no repository code and takes the branch through env (T-21-59)"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "test_workflows.RequiredChecksDispatchTests (permissions, no uses, no interpreter, no expression in the script, env)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Neither Platforms job leaves a token in its checkout, and a test fails if one does (T-21-63)"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "test_platforms_workflow.PlatformsWorkflowTests.test_each_checkout_keeps_no_token (errored before the change, passes after)"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 37: The dependency pull request starts the required checks

## Outcome

`dependencies.yml` has a second job, `RequiredChecks` (`Start the required checks`, `ubuntu-latest`, 10 minutes). The
`dependencies` job now exports `operation` and `branch` (the create-pull-request step's `pull-request-operation` and
`pull-request-branch`). The new job needs it, runs only when the operation is `created` or `updated`, holds
`permissions: actions: write` and nothing else, checks nothing out and uses no action. Its one step sets `GH_TOKEN` and
`BRANCH` in `env`, stops when `BRANCH` is empty, and runs `gh workflow run platforms.yml --repo "$GITHUB_REPOSITORY" --ref
"$BRANCH"`. The workflow-level `contents: write` and `pull-requests: write` stay and reach only the first job. A comment
above the job gives the reason. `ALLOWED_ACTIONS` is unchanged and no secret is named.

`platforms.yml`: both `actions/checkout@v7` steps carry `with: persist-credentials: false`, with one comment on the
first.

Tests: `RequiredChecksDispatchTests` (10 tests; `REQUIRED_CHECKS = {"Build macOS", "Build visionOS"}`) pin the name, runner,
timeout, the exact permissions, that neither the `dependencies` job nor the workflow grants `actions`, the `needs` and the
condition, no checkout and no `uses`, no interpreter in the script, the branch through `env` with no `${{` in the script,
the `--ref "$BRANCH"` dispatch, `workflow_dispatch` on every dispatched workflow, the job names of the dispatched
workflow, no secret, and the comment. `test_each_checkout_keeps_no_token` pins the checkout setting per Platforms job.

## Verification

| Check | Result |
|---|---|
| `test_workflows.py` before the job (new class added first) | 1 error (the job is missing), as required |
| `test_workflows.py` after | 176 tests OK (was 166), `RequiredChecksDispatchTests` ran |
| mutation: delete `workflow_dispatch:` from platforms.yml | `test_workflows.py` fails (1 failure); file restored |
| ruleset check: `gh api` required contexts of rulesets 27032783 and 822192 against the job names of platforms.yml | equal for both (exit 0) |
| `test_platforms_workflow.py` before the setting | 2 errors, as required |
| `test_platforms_workflow.py -v` after | 16 tests OK, none skipped |
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | 158 tests OK, 0 failures |
| `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` | 602 tests, 3 failures, all `test_asc.CertificateFailureTests` (SSL handshake failure from this machine's network, the same on the base): environmental |
| `public_api_check.py --platform ios` on the existing dd-ios products | exit 0, 0 findings (no Swift file changed; the products are those of 21-36) |
| acceptance: `grep -c 'gh workflow run platforms.yml'` | 1 (was 0) |
| acceptance: `grep -c 'actions: write'` in dependencies.yml | 1 (was 0) |
| acceptance: `grep -cE '^  workflow_dispatch:'` in platforms.yml | 1 |
| acceptance: `grep -c 'persist-credentials: false'` in platforms.yml | 2 (was 0) |

No xcodebuild, simulator or test run on a device ran, so the shared-machine lock was not needed. No shared Swift module
changed, so nothing here needs a macOS or visionOS build.

## Hosted follow-up

The first real proof is the next dependency run that reads this change: the weekly schedule reads `main`'s copy, or a
manual dispatch of `dependencies.yml` once it is on the default branch. It must show `Start the required checks`
dispatching Platforms on `update-dependencies`, and the pull request must then show `Build macOS` and `Build visionOS`.
A run that dispatches from a branch other than the default also needs `platforms.yml` to carry `workflow_dispatch` there,
which it already does.

## Deviations

1. The plan's acceptance count for `actions: write` is 1, so the comment above the job says "the permission to dispatch"
   instead of quoting the line.
2. The checkout comment appears once, as the plan says ("one comment"), on the first checkout.
3. The public API guard was run on the existing iOS products of 21-36 and not after a new iOS build, because the plan
   runs no xcodebuild and changes no Swift.
4. `gsd-tools` state update was not run; STATE.md and ROADMAP.md are untouched.

## Self-Check: PASSED

- Both code commits are signed with a +0800 date; the hook scan of `origin/develop..HEAD` is empty.
- Every line this plan adds is free of em dashes and of the banned terms.
