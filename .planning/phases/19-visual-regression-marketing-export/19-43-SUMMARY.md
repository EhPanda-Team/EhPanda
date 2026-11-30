---
phase: 19-visual-regression-marketing-export
plan: "43"
subsystem: testing
tags: [advisory-report, base-versus-head, noise-floor, python]

requires:
  - phase: 19-38
    provides: "`snapshot_variation.py` pairs, compare and advisory, and `snapshot_report.py --advisory`"
  - phase: 19-42
    provides: "`run-snapshot-local.sh --root --scenarios --themes --shift` and the serial capture setting (OQ-7)"
provides:
  - "`Scripts/visual/snapshot_advisory.py`: the local advisory driver (exports, warm-up, base, head 1, head 2, comparison, report)"
  - "`Scripts/visual/test_snapshot_advisory.py`: 34 tests with stubbed captures"
  - "`19-43-ADVISORY-RUN.md`: the D-36 run over `settings-pages` and V-13's controlled one-point change"
affects: [19-44, 19-45]

actuals:
  tasks: 3
  commits: 4

plan_head_before: 306385dfe
plan_head_after: 656e4eb4b

key-files:
  created:
    - Scripts/visual/snapshot_advisory.py
    - Scripts/visual/test_snapshot_advisory.py
    - .planning/phases/19-visual-regression-marketing-export/19-43-ADVISORY-RUN.md
  modified:
    - .planning/phases/19-visual-regression-marketing-export/19-43-PLAN.md

key-decisions:
  - "The driver builds nothing itself: it exports both revisions with `git archive` (one tree when both are one commit) and calls `run-snapshot-local.sh --root` for every capture, so the OQ-7 serial setting and the runner's one-xcodebuild-at-a-time wait apply unchanged. `--workers` is passed only when given, to every pass alike, and recorded in the header (`serial` otherwise)."
  - "Base lines of an unwanted theme or orientation are dropped by axis after each non-warm-up capture (`results.unfiltered.jsonl` keeps the original), because a base tree without the theme filter captures both themes."
  - "A capture that exits 1 but wrote results is kept (its `error` lines are the report's unrecorded keys); one that wrote none, or only blank lines, exits the driver 1 with no report."
  - "`--with-picks` runs `CatalogTextTests` on the head tree and adds, at `accessibility5` on iPhone portrait dark, the locale most often the widest, the tallest and the right-to-left one; a pick with no test-plan configuration is listed in the header's `skippedPicks` and not captured."
  - "V-13's check counts changed keys plus keys unrecorded in a head pass (and not unrecorded at base), see Deviations."

requirements-completed: []
status: complete
---

# Phase 19 Plan 43: The advisory base-versus-head driver and its first real run Summary

**`snapshot_advisory.py` now takes one local command from two commits to a report: it exports both trees, captures the same slice serially on the same two simulators (warm-up, base, head twice), compares key by key under D-10 and renders the offline report, and a real run over `settings-pages` surfaced the controlled one-point change as exactly the about scenario's keys and nothing else.**

## Accomplishments

- **Task 1, the tracer** (`b00c6d4b2`): the driver with the default slice (iPhone and iPad `en-large` portrait light, iPhone `de-accessibility5` portrait dark), `--groups`, `--scenarios`, `--all`, `--base`, `--add`, `--with-picks`, `--shift`, `--phone`, `--pad`, `--workers` and `--out` (which must lie inside this repository's `.capture/`). A real one-commit run of `settings-pages-about` against itself exited 0, wrote a report, showed 0 changed keys and 0 noise, and ran the passes `warmup, base, head1, head2`.
- **Task 2** (`a28730aca`): 34 tests, each named for the edge it covers, with the export, git, capture and comparison steps stubbed (no simulator): group selection (17 scenarios for `settings-pages`), empty selection, unknown group or scenario, every coordinate not applicable, malformed `--add`, a slice entry given twice captured once, the fixed order of entries and passes, the warm-up (head tree, first scenario, once per device, never compared), the shift on head passes only, per-side classes and scenarios (a scenario only head has is `added`, only base has is `removed`), base keys of an unwanted theme dropped before pairing, the header fields and the sorted test-target files, zero changes still writing a report, noisy versus changed, a capture that exits 1 with results kept, a pass without results or with blank results exiting 1 with no report, `--out` outside `.capture/` exiting 2, an iPad landscape entry with `--workers` exiting 2, no tracked file changed, no `--measure-heights`, candidate mode only and no `--refs`. Nine deliberate breaks of the driver each failed the tests.
- **Task 3** (`656e4eb4b`, after the plan amendment `f81b86241`): the real run over `settings-pages` against the parent of the `point_value` fix (`572a91394`) with `--shift settings-pages-about`, serial, recorded in `19-43-ADVISORY-RUN.md`.

## Advisory run result (V-13, D-36)

- Counts: `identical-digest` 48, `beyond-tolerance` 1, noise floor 0, noisy 0, added 0, removed 0, unrecorded 4 (two keys in each of the two head passes).
- Changed: `settings-pages-about__en__large__portrait__ipad__light` (810,349 differing bytes, region `pixels:0,0,834x1826`); the difference picture shows every text line doubled with a vertical offset.
- Unrecorded in both head passes, none at base: the two iPhone about keys, with `page-height: needs 1895 pt, committed 1893 pt` and `needs 4332 pt, committed 4321 pt`. The shift makes those pages taller than their committed full-page height, so the capture's own check (D-08) refuses the picture.
- No `settings-pages-reading` key differs, so the `point_value` fix renders the same pixels. The report's warning banner names four test-target files that differ between the commits.
- Amended check: `about-only 1`, `about-count 3`, `reading-unchanged 1`, `warning 1`.

## Checks run

| Check | Result |
|-------|--------|
| `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_advisory.py'` | 34 tests, OK |
| `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` | 455 tests, OK |
| Code lines of the driver naming the measuring option | 0 |
| Task 1 real run (one scenario, one commit) | exit 0, report written, 0 changed, passes `['warmup','base','head1','head2']` |
| Task 3 real run (`settings-pages`, two commits, serial) | exit 0, report written, amended check as above |
| No em dash and no absolute home path in the driver, its tests, the record or this summary | none |

## Deviations from Plan

- **[Plan amendment, orchestrator decision, `f81b86241`] Task 3's count.** The plan's verify counted only `changed` keys and expected 3. The run gave 1 changed and 2 unrecorded (`page-height`), which the plan's own D-34 / D-08 must-have says is an unrecorded line and never a failed run. The verify and `fails_when` now count changed keys plus keys unrecorded in a head pass and not unrecorded at base, still require every such key to be an about key, and still require no `settings-pages-reading` key and a non-empty test-target warning. No such key was unrecorded at base. The run was not repeated and nothing else in the check was loosened.
- **[Process] Task 2's red step.** The driver was written in full for Task 1's commit and its tests afterwards, so the tests were not seen failing before the implementation; the nine deliberate breaks stand in for it.
- **[Scope reading] A selection by `--scenarios` is validated against the checkout's inventory** before anything is exported, so an ID only the base has is refused; group and `--all` selections do list base-only scenarios as `removed`.

## Out of scope, noted

- `Scripts/visual/README.md` still describes the earlier capture setting and the removed gate; 19-45 owns it.
- The runs waited for hours on another project's `xcodebuild` (the runner waits for any running `xcodebuild` on the host); nothing was bypassed.
- The two phase simulators are left in place for the next plans.

## State tooling

See the final report for the state commands that ran or refused.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-82 is mitigated (`--out` must lie under `.capture/`, tested; trees are exports; a test checks that a run changes no tracked file). T-19-83 is mitigated (no upload or push step; the record links a local relative path).

## Self-Check: PASSED

Commits `b00c6d4b2`, `a28730aca`, `f81b86241` and `656e4eb4b` are in the branch history, signed (`G`), with +08:00 dates; the driver, its tests and the record exist.
