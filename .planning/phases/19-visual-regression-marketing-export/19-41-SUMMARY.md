---
phase: 19-visual-regression-marketing-export
plan: "41"
subsystem: testing
tags: [shard-plan, aggregator, deletion]

requires:
  - phase: 19-38
    provides: "the report reads the advisory document, not the deleted aggregate"
  - phase: 19-40
    provides: "the shard runner, the fetch and publish scripts and the measurement tool already deleted"
provides:
  - "`snapshot_shard.py`, `snapshot_aggregate.py` and their two tests deleted"
  - "`snapshot_shards.py`, its test, `snapshot-shards.json` and `snapshot-cost.json` deleted"
affects: [19-42, 19-45]

actuals:
  tasks: 2
  commits: 2

plan_head_before: 1a3e0d2c8
plan_head_after: 6b5a478e4

key-files:
  deleted:
    - Scripts/visual/snapshot_shard.py
    - Scripts/visual/test_snapshot_shard.py
    - Scripts/visual/snapshot_aggregate.py
    - Scripts/visual/test_snapshot_aggregate.py
    - Scripts/visual/snapshot_shards.py
    - Scripts/visual/test_snapshot_shards.py
    - Scripts/visual/snapshot-shards.json
    - Scripts/visual/snapshot-cost.json

key-decisions:
  - "The deletion order followed the import chain (planner and aggregator first, plan and data second); no kept file imported any of the eight, so no step needed a code change."
  - "The Swift test target and the workflows never read the two JSON files: `git grep` found no reference outside the deleted files, `Scripts/visual/README.md` and comments, so no Swift build was needed."

requirements-completed: []
status: complete
---

# Phase 19 Plan 41: The gate's shard plan, runner chain and aggregator are deleted Summary

**The every-PR shard plan is gone as a gate input: the planner, the aggregator, the shard plan with its data and the cost table are deleted, each script with its test, and every kept script directory still passes.**

## Accomplishments

- **Task 1** (`4a06a4532`): `snapshot_shard.py`, `snapshot_aggregate.py` and their tests removed with `git rm`.
- **Task 2** (`6b5a478e4`): `snapshot_shards.py`, its test, `snapshot-shards.json` and `snapshot-cost.json` removed.
- The `--attempt 4` defect is not fixed: it lived in the shard runner and the gate's retry rounds, both deleted, and the advisory runner has no such path.

## Checks run

| Directory | before | after Task 1 | after Task 2 |
|-----------|--------|--------------|--------------|
| `Scripts/visual` | 478, OK | 424, OK | 401, OK |
| `actions-tool/tests` | 269, OK | not run | 269, OK |
| `Scripts/lint` | 24, OK | not run | 24, OK |
| `Scripts/live-check` | 27, OK | not run | 27, OK |
| `Scripts/ui-tests` | 22, OK | not run | 22, OK |
| `Scripts/catalog` | 43, OK | not run | 43, OK |

- Before each deletion `git grep` (not `grep -r`, which matches stale `__pycache__` files) over the whole tree excluding `.planning` found the names only in the files being deleted, `Scripts/visual/README.md` (19-45) and comments in `SnapshotMatrixCase.swift` and `SnapshotResultWriter.swift` (19-42).
- `find Scripts actions-tool -name 'test_*.py'` (ignoring `__pycache__`) still lists six directories, the six that were run.
- The 424 to 401 drop is the shard-plan tests; 478 to 424 is the planner and aggregator tests. The line `snapshot-shards.json is current` is no longer printed.
- Nothing ran `xcodebuild` or touched a simulator. Both commits are signed (`G`) with `+08:00` author and committer dates.

## Deviations from Plan

None.

## Out of scope, noted

- Remaining mentions of the deleted names, all for later plans: `Scripts/visual/README.md` (19-45), comments in `SnapshotMatrixCase.swift` and `SnapshotResultWriter.swift` (19-42). `StepBudget.swift` and `SnapshotMatrixCase.swift` also still mention `run-shard.sh` (a 19-40 name), for 19-42.

## State tooling

`requirements ready-ids` returned no ready id for `VIS-18-01` (other plans of the phase still declare it), so `requirements mark-complete` was not run. See the final report for the state commands that refused or ran.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-80 is mitigated: the search ran before each deletion, and the whole set of script directories passes after the last one.

## Self-Check: PASSED

Commits `4a06a4532` and `6b5a478e4` are in the branch history, signed (`G`), with +08:00 dates; the eight files are absent.
