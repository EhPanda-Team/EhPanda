---
phase: 19-visual-regression-marketing-export
plan: "27"
subsystem: testing
tags: [visual-regression, run-to-run-variation, native-policy, shard-cost, hosted-run]

requires:
  - phase: 19-26
    provides: "the committed full-page heights, the timing ratio per device and the storage projection"
provides:
  - "`snapshot_variation.py` (`pairs`, `compare`, `report`) and `VariationComparisonTests`: two runs of one commit compared key by key through the matrix's own `HostedWindowCapture.compare`, with no tolerance of its own"
  - "`assemble --unrecorded` and the unrecorded class: a run's coordinates that ended as `timeout` or `error` are listed with their reasons, never compared, never dropped, and such a set is never a baseline"
  - "The shard plan at full height: `TARGET_MINUTES` 40, the full-height cost model, 72 single-process shards"
  - "Run A: hosted run 46152492425 of `b71acbd93`, assembled locally as 18,881 pictures and 55 unrecorded coordinates, with its native policy results and measured shard cost"
affects: [19-28, 19-29, 19-12, 19-13]

actuals:
  tasks: 3
  commits: 5

plan_head_before: 35bdd63cefecce6562077bf6ccf5942f26708195
plan_head_after: 70336717f

key-files:
  created:
    - Scripts/visual/snapshot_variation.py
    - Scripts/visual/test_snapshot_variation.py
    - AppPackage/Tests/VisualSnapshotTests/VariationComparisonTests.swift
    - .planning/phases/19-visual-regression-marketing-export/19-27-VARIATION.md
  modified:
    - Scripts/visual/snapshot_publish.py
    - Scripts/visual/test_snapshot_publish.py
    - Scripts/visual/snapshot_shards.py
    - Scripts/visual/test_snapshot_shards.py
    - Scripts/visual/snapshot-cost.json
    - Scripts/visual/snapshot-shards.json
    - Scripts/visual/README.md

key-decisions:
  - "Owner, 2026-11-28, on the cost check: 「先查固定成本（建議）」, then, with the cause measured (two settles at native size before a tall window grows, 1.84 s a picture, by design): 「目標改成 40 分鐘（建議）」."
  - "Owner, 2026-11-28, Task 3: 「推到現有分支並跑 run A（建議）」: `claude/phase19-deferred-0c4fb6` fast-forwarded `497e222ac..b71acbd93`, no force, and one candidate run."
  - "Owner, 2026-11-29, on run A's 55 unrecorded coordinates: 「把沒錄到的列成一類（建議）」: an explicit `--unrecorded` option, strict by default, tests first, local only."
  - "Orchestrator, within the plan: the hand count of 2026-11-18 counted changed pictures, not D-10 verdicts, so the tool stands; the non-picture artifacts were moved aside instead of downloading again; run A is the hosted cost measurement, and the table is corrected after run B has started, since run B runs the same commit."

requirements-completed: []
status: complete
---

# Phase 19 Plan 27: Run-to-run comparison, native policy and shard cost Summary

**Two runs of one commit can now be compared key by key through the matrix's own comparison, and run A exists: hosted run 46152492425 of `b71acbd93`, assembled as 18,881 pictures with 55 coordinates the run could not record, listed as a class of their own. Both native policy jobs failed on one test each, recorded for 19-28. The shard cost at full height is measured: shards run about 40 (iPhone) and 42 (iPad) minutes against the planned 35 and 34, and 15 needed their re-run pass.**

Evidence is in `$W` (`.capture/agent-work/phase19-27` of the worktree, ignored by git); the full record is `19-27-VARIATION.md`.

## Accomplishments

- **Task 1, the comparison tool** (`11ee0eb61`): `snapshot_variation.py pairs`, `compare` and `report` with `VariationComparisonTests`, proven on baseline1 and baseline2 over six scenarios: 821 identical digests and 43 differing pairs (2 identical pixels, 19 within tolerance, 22 beyond). The earlier hand count is reproduced exactly as the pairs differing in more than 9 bytes, so it described changed pictures, not verdicts.
- **Task 2, policy and cost** (`49c86da2b`, `b71acbd93`): the native policy class passed 10 of 10 locally on both phase simulators; the full-height cost projection failed the 30-minute target, the fixed cost was measured by stage, and the owner's 40-minute target was applied with the full-height cost model (72 shards, iPhone about 36 estimated minutes, iPad about 34).
- **Task 3, run A**: the pre-push checks, the owner's go-ahead, the fast-forward push, run 46152492425 (`headSha` `b71acbd93`), its download (7.2 GB), the unrecorded class (`5afbf0514`), the assembled set and the record (`70336717f`).

## Run A

| | iPhone | iPad |
| --- | --- | --- |
| Native policy | failure: `testColdEntryAtAX1` "Test crashed with signal term.", 9 others passed | failure: `testColdEntryAtAX3` "Timed out while evaluating UI query.", 9 others passed |
| Shard attempts timed | 41 | 43 |
| Wall minutes, median (planned estimate) | 40.2 (35.6) | 42.3 (34.1) |

- Statuses (final attempts): recorded 18,878, notApplicable 360, timeout 49, error 9; 44 more recorded only on a second picture attempt; no `page-height` failure.
- Unrecorded after assembly, 55: 48 `settle-timeout:pixels` on the reader's bottom bar or slider (`reader-controls`, `reader-slider-scrub`), 7 `render-server:readChanged` on tall iPad `favorites-grid` and `downloads-grid` pages at accessibility5.
- Losses: 6 jobs cancelled by the runner mid-step and 1 runner lost, all brought back by the gate's retries; 15 attempts stopped at the budget and finished in the re-run pass, none lost a result.

## Verification

- The plan's Task 3 `<verify>`: `fingerprints.json` count 18881; `grep -c "^## Run A"` 1.
- `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'`: 534 tests OK; `snapshot_shards.py --check` passes; the other Python test directories pass.
- Every commit is signed (`G`) with `+08:00` dates.

## Deviations from the plan

1. **Task 1's verify counts** are `6 5 5 3 1 2`, where its `fails_when` names `15 10 5 4 3 2`: the hand count's groups are changed pictures, not D-10 verdicts (orchestrator decision; `19-27-VARIATION.md` "Tracer parity").
2. **The shard cost** (Task 2): the must-have that the committed plan is kept only when the projection fits, and the acceptance that `snapshot-cost.json` and `snapshot-shards.json` stay unchanged, no longer hold by the owner's two decisions.
3. **The download** (Task 3 step 4) took every artifact; `assemble` takes picture artifacts only, so the others were moved to `$W/run-A/other`.
4. **The cost check** (Task 3 step 5) found 15 budget stops, where the plan says to stop: run A is the hosted measurement the plan asks for, and the owner's earlier decision says to correct the table from it; it waits until run B has started.
5. **The complete run A** of the must-have does not exist: 55 coordinates ended unrecorded, so by the owner's decision run A stands with them listed, and `assemble` and `pairs` gained the explicit `--unrecorded` class (`5afbf0514`).

## Next

19-28: run B needs the owner's go-ahead (the same commit, `b71acbd93`, which `origin` holds; `5afbf0514` and `70336717f` are local and stay unpushed until run B has started). Then the A to B comparison with `--unrecorded` sets, the two policy failures, the unrecorded reader and grid states, and the cost table corrected from the measured shard times.

## Self-Check: PASSED

- `19-27-VARIATION.md` holds "## Run A" with the owner's answers, the run ID, both policy results, the counts, the unrecorded coordinates, the assembled count, the shard times against their budgets and the download size.
- The tool change has its own commit and tests (`git show --stat 5afbf0514`).
