---
phase: 19-visual-regression-marketing-export
plan: "42"
subsystem: testing
tags: [snapshot-runner, capture-slices, oq-7, serial-capture]

requires:
  - phase: 19-41
    provides: "the shard plan, runner chain and aggregator already deleted"
provides:
  - "`run-snapshot-local.sh --scenarios --themes --shift --root` and the `EHPANDA_SNAPSHOT_THEMES` filter"
  - "the OQ-7 decision (`serial`) applied above the `PARALLEL` line, in `SnapshotMatrixCase`'s doc comment and in the script header"
  - "the per-test allowance (300 s default, 600 s maximum) in `run-snapshot-local.sh`"
  - "the gate-only re-run path (`EHPANDA_SNAPSHOT_KEEP_CAPTURED`, `keepCaptured`) removed"
affects: [19-43, 19-45]

actuals:
  tasks: 3
  commits: 3

plan_head_before: 8bbefb2d1
plan_head_after: a25eb8579

key-files:
  modified:
    - Scripts/visual/run-snapshot-local.sh
    - Scripts/visual/test_run_snapshot_local.py
    - AppPackage/Tests/VisualSnapshotTests/Matrix/SnapshotMatrixCase.swift
    - AppPackage/Sources/VisualSnapshotSupport/SnapshotResultWriter.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/StepBudget.swift
    - .planning/phases/19-visual-regression-marketing-export/19-CONTEXT.md

key-decisions:
  - "OQ-7 is `serial`, the owner's decision of 2026-11-30 (see below); `--workers N` still runs the capture on N clones."
  - "`--root` is resolved to an absolute directory before the script changes into its own checkout; only the capture `xcodebuild` runs there, the iPad turn stays in the script's checkout."
  - "`--shift` with an empty value is a usage error (exit 2), like an empty `--scenarios`."

requirements-completed: []
status: complete
---

# Phase 19 Plan 42: The local runner captures a slice of either tree, serially by the owner's approval Summary

**`run-snapshot-local.sh` now captures one scenario, one theme, a shifted scenario or another commit's tree, runs the capture one simulator at a time under the owner's recorded approval, carries the per-test allowance, and no longer has the gate's re-run path.**

## OQ-7 decision

- Answer: `serial`
- Date: 2026-11-30
- The owner's words: "One at a time"
- Recorded in `19-CONTEXT.md` (OQ-7, resolved) and committed alone (`9c14ca050`) before any serialization was written.
- Scope: the advisory and acceptance capture invocations only (`xcodebuild test -testPlan SnapshotMatrix` in `run-snapshot-local.sh`). Every other test stays parallel; the iPad turn keeps its own approval of 2026-11-22.
- Written in three places: the comment block directly above `PARALLEL=(-parallel-testing-enabled NO)` in `Scripts/visual/run-snapshot-local.sh` (a test asserts the placement, the date, the quote and the scope), the doc comment of `SnapshotMatrixCase`, and the script header.
- The README places named in the research (F9) are not in this plan's file list: `Scripts/visual/README.md` is left to 19-45.

## Accomplishments

- **Task 1** (`021e6ed29`): `--scenarios` and `--themes`, the `EHPANDA_SNAPSHOT_THEMES` filter and tests; one scenario in one theme captured in parallel (`--workers 2`) before the decision.
- **Task 2** (`9c14ca050`): the OQ-7 checkpoint, resolved by the owner and recorded alone in `19-CONTEXT.md`.
- **Task 3** (`a25eb8579`): tests first (nine failed and one errored before the script changed), then `--root DIR` (needs `EhPanda.xcodeproj` and `AppPackage/Tests/SnapshotMatrix.xctestplan`, else exit 2), `--shift SCENARIO` (`TEST_RUNNER_EHPANDA_SNAPSHOT_SHIFT`), `-test-timeouts-enabled YES -default-test-execution-time-allowance 300 -maximum-test-execution-time-allowance 600` on the capture, the approval comment, the `SnapshotMatrixCase` doc comment, and the removal of `keepCaptured`, its environment read and its skip block. Comments at `lineReason`, `SnapshotResultWriter` and `StepBudget` now name the kept readers (`snapshot_variation.py`, `snapshot_results.py`) and `run-snapshot-local.sh`. The header says no workflow selects the measuring mode (`actions-tool/tests/test_workflows.py`).

## Checks run

| Check | Result |
|-------|--------|
| `python3 -m unittest discover -s Scripts/visual -p 'test_run_snapshot_local.py'` | 33 tests, OK (before the script change: 9 failures and 1 error, as intended) |
| Task 3 automated verify: deleted-name grep over the four files | 0 (was 10) |
| Task 3 automated verify: `--root` and `--shift` cases in the script | 2 |
| `VisualSnapshotTests/HostedWindowCaptureTests` on `EhPanda iPhone Air (phase19)` (FeatureTests plan) | TEST SUCCEEDED (compare mode never writes the references, V-21) |
| `swiftlint lint --strict` on `AppPackage/Tests/VisualSnapshotTests` and `AppPackage/Sources/VisualSnapshotSupport` | Found 0 violations (V-24) |
| `grep -c -- '-parallel-testing-enabled NO' Scripts/visual/run-snapshot-local.sh` | 2 (the iPad turn and the default) |
| Task 2 automated verify (OQ-7 resolved line) | 1 |
| `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` | 421 tests, OK |
| `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` | 269 tests, OK |

## Deviations from Plan

None.

## Out of scope, noted

- `Scripts/visual/README.md` still describes the earlier capture setting; 19-45 owns it.
- No real capture was run after Task 3: the stubbed runner tests cover the options, and `HostedWindowCaptureTests` covers compare mode. The real one-scenario capture was Task 1's.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-81 is mitigated: the serial default rests on the owner's recorded words, written above the exact line.

## Self-Check: PASSED

Commits `021e6ed29`, `9c14ca050` and `a25eb8579` are in the branch history, signed (`G`), with +08:00 dates.
