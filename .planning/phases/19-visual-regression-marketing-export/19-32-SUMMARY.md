---
phase: 19-visual-regression-marketing-export
plan: "32"
subsystem: testing
tags: [visual-regression, retain-then-delete, run-directory, snapshot-matrix, python]

requires:
  - phase: 19-27
    provides: "`snapshot_variation.py` and the unrecorded class it reads"
provides:
  - "`snapshot_matrix.py` holds `key_path`, `path_key` and `classes(sources)`; `snapshot_results.py` holds `UNRECORDED`, `ResultsError`, `recorded_lines` and `unrecorded_lines` with their own tests; `test_environment.py` holds the pinned-SDK test"
  - "`snapshot_variation.py` reads local run directories only (`results.jsonl` plus pictures at their baseline paths); the assembled-set branch and `--artifacts-a` and `--artifacts-b` are gone, and each side's flaky keys come from its own `results.jsonl`"
  - "`snapshot_precheck.py`, `snapshot_variation.py`, `test_snapshot_variation.py` and `snapshot_results.py` name no approved-baseline script, so 19-39 to 19-41 can delete those scripts without breaking a kept file"
affects: [19-33, 19-38, 19-39, 19-40, 19-41, 19-44]

actuals:
  tasks: 3
  commits: 3

plan_head_before: 31037fad08ceab530b7a6c1a94f5a1abc5f16590
plan_head_after: f90a8956b49e2121a71f3d1dac5337e82b7a4585

key-files:
  created:
    - Scripts/visual/snapshot_results.py
    - Scripts/visual/test_snapshot_results.py
  modified:
    - Scripts/visual/snapshot_matrix.py
    - Scripts/visual/test_snapshot_matrix.py
    - Scripts/visual/snapshot_precheck.py
    - Scripts/visual/snapshot_variation.py
    - Scripts/visual/test_snapshot_variation.py
    - Scripts/visual/test_environment.py

key-decisions:
  - "Both result readers raise `ResultsError` for a missing `results.jsonl`, a line that is not JSON, and a line that is not an object with a string `key`, naming the file and line number (T-19-68). The originals returned an empty result for a missing file and let `unrecorded_lines` raise a bare JSON error."
  - "`read_side` no longer checks that a key is both recorded and unrecorded: the two readers cannot overlap on one run directory, so the check was unreachable once the assembled-set branch (where `unrecorded.json` could overlap `fingerprints.json`) was gone."
  - "`snapshot_results.lines(directory)` is public, so `snapshot_variation.flaky_keys` reads the same validated lines instead of parsing the file again."

requirements-completed: [VIS-18-01, CAP-17-03]
status: complete
---

# Phase 19 Plan 32: Retain the reused helpers, run directories only Summary

**Every helper the advisory report and the acceptance pass reuse now lives in a kept file with its own tests (`key_path`, `path_key` and the class scanner in `snapshot_matrix.py`, the run-directory readers in `snapshot_results.py`, the pinned-SDK test in `test_environment.py`), and `snapshot_variation.py` reads only local run directories, so the approved-baseline scripts can be deleted later without touching a kept file.**

## Accomplishments

- **Task 1, the tracer** (`2ec197658`): `key_path` and `path_key` moved into `snapshot_matrix.py` with unchanged behaviour (built on `Coordinate`, so the key and the path have one definition); new tests for the round trip over every coordinate of the inventory, the Swift samples, malformed keys and paths outside the layout. `snapshot_precheck.py` calls them and its docstring describes the set layout without naming a script.
- **Task 2, the readers and the variation tool** (`da8390298`): `snapshot_results.py` and `test_snapshot_results.py` (12 tests: digests per key, missing digest, blank lines, malformed line with file and line number, a line that is not a result, missing file, last unrecorded line per key, recorded before or after a timeout, nothing written). `snapshot_variation.py` is rewritten for run directories; its tests build every fixture as a run directory and cover pairs, the unrecorded class, missing keys exit 1, a key with two digests, a missing or malformed `results.jsonl`, report counts, flaky keys from each side's own file and the removed `--artifacts-*` options.
- **Task 3, the scanner and the SDK test** (`f90a8956b`): `classes(sources=SOURCES)` in `snapshot_matrix.py` with a fixture-tree test and a cross-check that the real classes cover the inventory once, tracers excluded; the pinned-SDK test added to `test_environment.py` (the gate's copy stays until its file is deleted).

## Checks run

- `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'`: 555 tests, OK (with the machine under heavy load the run took 291 s).
- Per-suite runs at each task: matrix 13 then 15 tests, precheck 17, results 12, variation 19, environment 32, all OK.
- `python3 Scripts/visual/snapshot_matrix.py --totals`: 134 scenarios, 19,296 coordinates, 18,936 expected, 360 not applicable, as before.
- The phase's extended pattern finds nothing (count 0) in `snapshot_precheck.py`, `snapshot_variation.py`, `test_snapshot_variation.py`, `snapshot_results.py`, `test_snapshot_results.py`, `snapshot_matrix.py`, `test_snapshot_matrix.py` and `test_environment.py`; `--artifacts-a` and `--artifacts-b` appear only in the one test that asserts they are rejected. No em dash or absolute home path in the files written.
- No picture, fingerprint or baseline is written or stored; the comparison code (`VariationComparisonTests`, `HostedWindowCapture.compare`), the inventory and the capture are untouched.
- Every commit is signed (`G`) with `+08:00` author and committer dates.

## Deviations from Plan

- The plan's Task 2 says to write the results tests first and see them fail; the module and its tests were written in the same step and then run green, so no RED run was recorded for `test_snapshot_results.py`.
- The plan's Task 1 asks to carry over the fetch tests' key and path cases; the fetch and publish tests had none for these two functions, so the cases are new.

## Out of scope, noted

- `Scripts/visual/README.md` (line about the run-to-run variation) still describes the assembled sets and `--artifacts-a`/`--artifacts-b`; it is not in this plan's file list and is for the plan that rewrites the README.
- `snapshot_publish.py`, `snapshot_shard.py` and the gate test still hold their own copies of the moved helpers until 19-39 to 19-41 delete them.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-68 is mitigated: malformed or hand-edited `results.jsonl` lines raise `ResultsError` naming file and line (tested), a key recorded with two digests raises `VariationError` (tested), and the tools write nothing into the repository.

## Self-Check: PASSED

Commits `2ec197658`, `da8390298` and `f90a8956b` are in the branch history, signed, with +08:00 dates; the created files exist.
