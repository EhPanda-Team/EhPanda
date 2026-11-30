---
phase: 19-visual-regression-marketing-export
plan: "40"
subsystem: testing
tags: [baseline-removal, shard-runner, measurement-workflow, deletion]

requires:
  - phase: 19-32
    provides: "the helpers the kept tools reuse, moved into `snapshot_matrix.py`, `snapshot_results.py` and `test_environment.py`"
  - phase: 19-39
    provides: "the gate workflow and its guards removed, so nothing calls these scripts"
provides:
  - "`snapshot_publish.py`, `snapshot_fetch.py`, their two tests and `snapshot-repo-README.md` deleted"
  - "`run-shard.sh` and `test_run_shard.py` deleted with them (moved here from 19-41): the runner's compare mode called `snapshot_fetch.py`"
  - "`snapshot-measure.yml`, `snapshot_measure.py` and `test_snapshot_measure.py` deleted"
affects: [19-41, 19-42, 19-45]

actuals:
  tasks: 2
  commits: 2

plan_head_before: 9878618aa
plan_head_after: 6ade76045

key-files:
  deleted:
    - Scripts/visual/snapshot_publish.py
    - Scripts/visual/test_snapshot_publish.py
    - Scripts/visual/snapshot_fetch.py
    - Scripts/visual/test_snapshot_fetch.py
    - Scripts/visual/snapshot-repo-README.md
    - Scripts/visual/run-shard.sh
    - Scripts/visual/test_run_shard.py
    - .github/workflows/snapshot-measure.yml
    - Scripts/visual/snapshot_measure.py
    - Scripts/visual/test_snapshot_measure.py

key-decisions:
  - "The shard runner and its test were deleted in Task 1 with the fetch script (plan amended in a docs commit first; 19-41 no longer lists them), because deleting the fetch script alone failed `test_run_shard.RunShardTests.test_compare_without_fingerprints_fails_as_no_approved_baseline_yet`."
  - "`test_snapshot_report.py` keeps its `'snapshot_publish'` entry: it is an absence assertion on `snapshot_report.py`'s source, so it is an accepted hit."

requirements-completed: [VIS-18-01, CAP-17-03]
status: complete
---

# Phase 19 Plan 40: The baseline path and the hosted measurement leave the repository Summary

**Nothing kept can publish, fetch or pin a reference set any more: the publish and fetch scripts, the shard runner that called the fetch script, the snapshot repository README, and the gate's hosted measurement workflow and tool are deleted, each script with its test in the same commit.**

## Accomplishments

- **Plan amendment** (`9878618aa`, docs): 19-40 gained `run-shard.sh` and `test_run_shard.py`; 19-41 lost them; the grep verify uses `git grep` so stale `.pyc` files do not count; the `test_snapshot_report.py` entry is recorded as an accepted hit. No other file was orphaned: `hosted-simulator.sh`, `snapshot_infra.py` and `regression-environment.json` are still used by `ui-tests.yml` or kept tools, and `test_run_shard.py` only imported fixtures from `test_snapshot_shard.py` (19-41).
- **Task 1** (`263ddeef9`): seven files removed with `git rm`.
- **Task 2** (`6ade76045`): `snapshot-measure.yml`, `snapshot_measure.py` and `test_snapshot_measure.py` removed. The pre-deletion search found only those three files and `snapshot_shards.py` (a docstring, deleted by 19-41).

## Checks run

| Run | `Scripts/visual` | `actions-tool/tests` |
|-----|------------------|----------------------|
| before Task 1 (real worktree) | 534, OK | 269, OK |
| after Task 1 | 495, OK | 269, OK |
| after Task 2 | 478, OK | 269, OK |

- `snapshot-shards.json is current` printed by the `Scripts/visual` suite each time.
- All ten files are absent. `git grep` for `snapshot_publish|snapshot_fetch|snapshot-repo-README|run-shard` over Scripts, actions-tool, .github, AppPackage, App and EhPandaUITests now lists only `Scripts/visual/README.md` (19-45), the comments in `SnapshotMatrixCase.swift` and `StepBudget.swift` (19-42), the docstrings in `snapshot_shard.py` and `snapshot_shards.py` (19-41), and the absence assertion in `test_snapshot_report.py`. `snapshot[-_]measure` lists only `snapshot_shards.py`.
- Nothing ran `xcodebuild` or touched a simulator. Both commits are signed (`G`) with `+08:00` author and committer dates.

## Deviations from Plan

- Task 1 also deletes `run-shard.sh` and `test_run_shard.py`, by an approved amendment (see above): the plan as written would have left `test_run_shard` failing. The drop from 534 to 495 tests is the publish, fetch and shard-runner tests; 495 to 478 is the measure tests.

## Out of scope, noted

- Remaining mentions of the deleted names: `Scripts/visual/README.md` (19-45), `SnapshotMatrixCase.swift` and `StepBudget.swift` comments (19-42), `snapshot_shard.py` and `snapshot_shards.py` docstrings (19-41).

## State tooling

See the final report for which `gsd-tools` state commands refused or ran.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-79 is mitigated: the search ran before each deletion, and it found the shard runner as a kept dependent, which is why it was deleted in the same commit as what it called.

## Self-Check: PASSED

Commits `9878618aa`, `263ddeef9` and `6ade76045` are in the branch history, signed, with +08:00 dates; the ten files are absent.
