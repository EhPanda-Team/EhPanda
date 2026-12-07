---
phase: 19-visual-regression-marketing-export
plan: "38"
subsystem: testing
tags: [visual-regression, advisory-report, noise-floor, python, offline-html]

requires:
  - phase: 19-32
    provides: "`snapshot_variation.py` on run directories, `snapshot_results.py`, `snapshot_matrix.key_path`"
provides:
  - "`snapshot_variation.py pairs` with several directories per side and `one-sided.json` (`added`, `removed`, exit 0)"
  - "`snapshot_variation.py advisory`: the schema 1 advisory document of three passes (header, counts, changed, noisy, added, removed, unrecorded, notApplicable)"
  - "`snapshot_report.py --advisory FILE --out DIR`: an offline page of changed pictures with header, warning banner and lists"
affects: [19-39, 19-40, 19-41, 19-43, 19-44]

actuals:
  tasks: 3
  commits: 4

plan_head_before: 6ebbe752e
plan_head_after: 29ea87b52

key-files:
  created: []
  modified:
    - Scripts/visual/snapshot_variation.py
    - Scripts/visual/test_snapshot_variation.py
    - Scripts/visual/snapshot_report.py
    - Scripts/visual/test_snapshot_report.py
    - Scripts/visual/test_prepare_local_capture.py

key-decisions:
  - "`noisy` means: a key whose change (base against head 1) is `size-differs`, `unreadable` or `beyond-tolerance` and whose head 1 against head 2 comparison is one of those too (the D-10 verdicts decide, not digest inequality), or any head key whose `recorded` line in head 1 or head 2 is `flaky` or has `attempts` above 1. Reasons are `head-passes-differ`, `flaky-in-head1`, `flaky-in-head2`, `attempts-N-in-head1`, `attempts-N-in-head2`. A noisy key leaves `changed` and its class count; a flaky key that did not change is listed as noisy as well (the plan says a flaky head key is listed in `noisy`)."
  - "`counts` holds `identical-digest`, the five outcome classes (the three changed classes count `changed` rows only), `added`, `removed`, `noisy`, `noise-floor` (head pairs that differ with a changed-class verdict), `unrecorded` (summed over the three passes) and `notApplicable`."
  - "An unknown outcome, a `differingBytes` that is not a whole number, a `region` that is not `pixels:x,y,wxh`, a header missing a field, and a missing or malformed input file are infrastructure: exit 1. No picture outcome fails a run."
  - "`notApplicable` reasons come from the `notApplicable` lines of `results.jsonl`, head 1 first, then head 2, then base."
  - "The report keeps the document's order for `changed` (the size order) and sorts every other list itself; an earlier `<out>/img` is removed before copying, so one document always gives the same bytes and files; a key that would put a picture outside `<out>/img` fails with exit 1."

requirements-completed: [CAP-17-02, CAP-17-03]
status: complete
---

# Phase 19 Plan 38: The advisory document and its report Summary

**`snapshot_variation.py` now turns three run passes (base, head 1, head 2) into one deterministic advisory document with a noise floor, one-sided classes and a total order of changed pictures, and `snapshot_report.py` renders only the changed pictures from it as an offline page, all on fixtures with no simulator.**

## Accomplishments

- **Task 1, the tracer** (`d0afcd7cb`): `pairs --a DIR [DIR ...] --b DIR [DIR ...]`; a key in two directories of one side raises `VariationError` naming both. `missing.json` and its exit 1 are replaced by `one-sided.json` (`{"added": [...], "removed": [...]}`) and exit 0, a key the other side lists as unrecorded is still not one-sided. The first `advisory` subcommand and `--advisory FILE --out DIR` carried one changed key and one added key from run directories to `DIR/index.html`, with the base, head and difference pictures copied into `DIR/img/`.
- **Task 2** (`a7cd15d2c`): the advisory builder: `noisy` as a class, `identical-digest`/`identical-pixels`/`within-tolerance` in `counts` only, the total order of `changed` (class, `differingBytes` descending, region area descending, key; every step proven by a case that ties on the earlier ones, with values chosen so a string comparison would order them wrongly), unrecorded keys per pass with `status: reason`, not-applicable keys with their reasons, an empty `changed` still writing a document, integer-only size keys, header validation with sorted warning files, byte-identical output for one input. The old `report` subcommand, `flaky_keys` and `FIELDS` are removed; the module docstring describes `pairs`, `compare` and `advisory`.
- **Task 3** (`126cd9f59`): `snapshot_report.py` rewritten for the advisory document. Header (both commits, dirty flag, simulators, Xcode, slice, passes, workers, noise floor and every count), a warning banner above the header naming the differing test-target files (sorted), changed rows (base, head, difference) under the five axis filters, added and removed rows with their one picture, noisy, unrecorded and not-applicable tables without pictures, and "No changed pictures." for an empty document. `--aggregate`, `--pictures`, `--packet`, `--flags`, the candidate mode, the aggregate import and the code and tests only they used are gone; `AXES`, `STYLE`, `SCRIPT`, `parse_key`, `figure`, `row_html`, `filters_html` and `not_applicable_html` stay, adapted.

## Checks run

- `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_variation.py'`: 31 tests, OK. `-p 'test_snapshot_report.py'`: 21 tests, OK.
- `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` after the last commit: 583 tests, OK, `snapshot-shards.json is current`.
- Plan verify counts: `advisory` parser 1, `--advisory` option 1, `report` parser 0, `'noisy'` 2, deleted-tool pattern in `snapshot_report.py` 0, old options in `snapshot_report.py` 0.
- Red runs: Task 1's end-to-end case failed (exit 2 on the unknown `advisory` command and `--advisory`) before the implementation; Task 2's 11 new behaviour cases failed against the Task 1 builder; Task 3's 21 cases failed (20 errors, 2 failures) against the old report before the rewrite. The implementation of the Task 3 report was written before its tests were run, but the tests were run red against the old file (stashed back in) before the first green run.
- No em dash, middle dot or absolute home path in the four files; no line over 120 characters; Python standard library only; nothing ran `xcodebuild` and nothing touched a simulator.
- The comparison (`VariationComparisonTests`, `HostedWindowCapture.compare`) and the D-10 thresholds are untouched; the tools write only the files they are told to (a test lists the run directories before and after).

## Deviations from Plan

- **[Technical, outside the plan's file list] `test_prepare_local_capture.py` expected set.** The whole-suite check of Task 3 failed on `test_public_package_and_xcode_project_have_no_private_sdk_edges`: it expects the Xcode project's local package products to be exactly `AppFeature` and `VisualSnapshotSupport`, and 19-37 linked `CatalogTextSupport` to `HostedViewTests` (its own check ran `test_release.py` only). The failure did not come from this plan (the project file is unchanged here). The expected set now includes `CatalogTextSupport` (commit `29ea87b52`, a separate commit so it can be reverted alone); the test's other assertions (one local package reference, no capture-SDK products) are unchanged.
- **[Interpretation] What "differs" means for `noisy`.** The plan says a key that differs in both comparisons is noisy. A pair with a `within-tolerance` or `identical-pixels` verdict is not a difference by the D-10 comparison, so only the three changed classes count, on both sides. Digest inequality alone would have turned tolerated noise into hidden changes.
- **[Interpretation] Unchanged flaky keys are listed.** The plan lists a flaky or retried head key in `noisy` without requiring a change, so they are listed even when base and head match; the same key stays counted as `identical-digest` where it was. `counts.noisy` is the length of the list.
- **[Interpretation] Sorting inside a document.** `json.dumps(..., sort_keys=True)` orders every mapping; `changed` follows the plan's total order, `slice` and `passes` in the header stay in the driver's order.
- The advisory command has no `--scenarios` option (the plan's command line has none); the driver slices by run directory.

## Out of scope, noted

- `Scripts/visual/README.md` (lines 306 to 324) still describes `snapshot_report.py --aggregate --pictures` and the old `snapshot_variation.py report`, `missing.json` and `--artifacts-a`/`--artifacts-b`; `snapshot_precheck.py` line 27 still names `snapshot_report.py --flags`; `.github/workflows/snapshot-gate.yml` line 885 still calls the report with `--aggregate`. The workflow and the aggregate tool are deleted by 19-39 to 19-41, the README is for the plan that rewrites it; `test_snapshot_gate.py` only asserts the file name.
- `snapshot_variation.py advisory` takes the header as a file and the pair and outcome files of two `pairs`/`compare` runs; 19-43 builds them (the base and head commits, dirty flag, simulators, Xcode, slice, passes, workers, and `testTargetFiles` from the F5.4 step 7 diff).

## State tooling

`state advance-plan` refused (`plan_position_unreadable`) and `state update-progress` skipped (milestone mismatch) in this worktree, as expected; nothing was worked around and STATE.md was not hand-edited. `state record-metric`, `state record-session` and `roadmap update-plan-progress` ran (the progress row now reads 34/43). `requirements ready-ids` reported CAP-17-02 and CAP-17-03 as blocked (later plans of the phase declare them and have no summary yet), so `requirements mark-complete` was not run.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-75 is mitigated (every text through `html.escape`, a test with `<`, `&`, quotes and a nasty file name); T-19-76 is mitigated (pictures copied into `<out>/img/` and referenced relatively, a test rejects any remote `src`, `href` or `url(`, and a key that would leave `<out>/img` fails with exit 1).

## Self-Check: PASSED

Commits `d0afcd7cb`, `a7cd15d2c`, `126cd9f59` and `29ea87b52` are in the branch history, signed (`G`), with +08:00 author and committer dates; the four plan files and the extra test file exist.
