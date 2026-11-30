---
phase: 19-visual-regression-marketing-export
plan: "39"
subsystem: testing
tags: [github-actions, workflows, guards, gate-removal]

requires:
  - phase: 19-32
    provides: "the SDK guard moved out of the gate's tests"
  - phase: 19-35
    provides: "`ui-tests.yml` free of gate wording"
provides:
  - "`snapshot-gate.yml`, `Scripts/visual/test_snapshot_gate.py`, `actions-tool/require-snapshot-gate.sh` and `actions-tool/tests/test_require_snapshot_gate.py` deleted"
  - "`dependencies.yml` no longer dispatches the gate and no longer holds `actions: write`"
  - "`test_workflows.py` carries the guards that outlive the gate: `MeasuringModeTests` (with its mutation guard), `ALLOWED_ACTIONS` with `test_only_the_actions_already_in_use`, `UITestsWorkflowTests.test_every_macos_job_selects_the_pinned_xcode`"
  - "`GateOffTests`, the gate constants and the four 'Snapshot gate off for 3.0' comments removed"
affects: [19-40, 19-41, 19-46]

actuals:
  tasks: 2
  commits: 2

plan_head_before: 363a93f78
plan_head_after: 13671cca6

key-files:
  modified:
    - actions-tool/tests/test_workflows.py
    - .github/workflows/dependencies.yml
    - .github/workflows/lint.yml
    - .github/workflows/deploy.yml
    - .github/workflows/deploy-beta.yml
  deleted:
    - .github/workflows/snapshot-gate.yml
    - Scripts/visual/test_snapshot_gate.py
    - actions-tool/require-snapshot-gate.sh
    - actions-tool/tests/test_require_snapshot_gate.py

key-decisions:
  - "The measuring-mode test reads every `*.yml` under `.github/workflows` (the plan's wording); the gate's old test also read `run-shard.sh`, which a later plan deletes."
  - "The allow-list test checks both directions over all workflows: every `uses:` is listed, and every entry is used at exactly that major."
  - "The pinned-Xcode test resolves `DEVELOPER_DIR` from job `env`, then workflow `env`, for the two macOS jobs of `ui-tests.yml` (`build`, `run`), and asserts that set of jobs so a new macOS job is a visible change."

requirements-completed: [VIS-18-01]
status: complete
---

# Phase 19 Plan 39: The gate leaves CI and the release path Summary

**No workflow captures or compares pictures on a pull request any more: the gate workflow, its release script and their tests are deleted, the weekly dependency job stops dispatching it, and the three guards the gate carried now run from `test_workflows.py`.**

## Accomplishments

- **Task 1** (`f90e0d136`): the three re-homed guards were added and shown to fail under mutation (see below), then `snapshot-gate.yml` and `test_snapshot_gate.py` were removed with `git rm`, the dispatch step and `actions: write` (with their comments) were removed from `dependencies.yml` (`contents: write` and `pull-requests: write` stay), and the `lint.yml` comment keeps its first sentence and says that a listed set of files once left 250 tests of `Scripts/visual` running nowhere. The unused `ast` import went with the old allow-list test.
- **Task 2** (`13671cca6`): `require-snapshot-gate.sh` and its test deleted; `GateOffTests`, `GATE_CHECK`, `GATE_SCRIPT`, `GATE_MENTIONS`, `RELEASE_WORKFLOWS`, `RELEASE_NEEDS` (grep showed only their definitions left) and their comment block removed; `test_the_screenshot_gate_is_off_for_3_0` renamed `test_the_release_job_needs_nothing_and_writes_only_contents` with its structural assertions kept and the gate-name ones dropped; four two-line comments removed from `deploy.yml` (three) and `deploy-beta.yml` (one).

## Checks run

- `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'`: 293 before, 296 after Task 1, 269 after Task 2 (the require script's tests and `GateOffTests` are gone), `OK` each time.
- `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` after Task 1: 534 tests, `OK`, `snapshot-shards.json is current`.
- Mutation guards, each run and reverted: `DEVELOPER_DIR` set to Xcode 27.0 in `ui-tests.yml` fails the pinned-Xcode test; `actions/checkout@v6` in `lint.yml` and `download-artifact@v7` in `ui-tests.yml` fail the allow-list test (both directions); `MODE=measure` appended to `test.yml` fails `test_no_workflow_selects_the_measuring_mode`.
- Plan verify: both gate files absent (`gate`/`require` statuses 1); gate pattern count over the kept workflows and the workflow tests 0 (was 17); `snapshot-gate|screenshot check|actions: write` in `dependencies.yml` and `lint.yml` 0 (was 6); the three re-homed test names found 3.
- No em dash, middle dot or absolute home path in the added lines. Nothing ran `xcodebuild` or touched a simulator.

## Deviations from Plan

None against the plan's actions. One note: a first whole-suite run of `Scripts/visual` was started in parallel with the deletion and failed on the files being removed (538 tests, 1 failure, 3 errors); it was discarded and the suite was rerun cleanly after the commit's edits (534 tests, `OK`).

## Out of scope, noted

- `Scripts/visual/README.md` still names `snapshot-gate.yml` and the gate's tooling; it belongs to the plan that rewrites the README.
- `.github/workflows/snapshot-measure.yml` is not in this plan's file list and is untouched (it does not select the measuring mode; the new guard passes on it).
- The `id: pull-request` of the create-pull-request step in `dependencies.yml` is now unreferenced; the plan says the remaining steps stay unchanged, so it was left.
- The gate stays on `main` until the next release merge carries this removal (19-RESEARCH.md open question 4); no action here.

## State tooling

`state advance-plan` refused (`plan_position_unreadable`) and `state update-progress` skipped (milestone mismatch) in this worktree, as expected; nothing was worked around and STATE.md was not hand-edited. `state record-metric`, `state record-session` and `roadmap update-plan-progress` ran.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-77 is mitigated (the dispatch step went with the workflow in one commit); T-19-78 is mitigated (`actions: write` and its comment removed; the allow-list test keeps new actions visible).

## Self-Check: PASSED

Commits `f90e0d136` and `13671cca6` are in the branch history, signed (`G`), with +08:00 author and committer dates; the four deleted files are absent.
