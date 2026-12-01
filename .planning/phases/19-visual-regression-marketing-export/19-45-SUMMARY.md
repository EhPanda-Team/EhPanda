---
phase: 19-visual-regression-marketing-export
plan: "45"
subsystem: docs
tags: [readme, agents-md, advisory-report, acceptance-pass, pr-checks]

requires:
  - phase: 19-42
    provides: "the serial capture setting (OQ-7) and the runner options"
  - phase: 19-43
    provides: "the advisory driver"
  - phase: 19-44
    provides: "the acceptance pass tools and the Japanese rehearsal"
provides:
  - "`## Visual review of UI changes` in AGENTS.md: the D-36 rule, one line, pointing at the README's Advisory report section"
  - "`Scripts/visual/README.md` rewritten for the amended phase: PR checks, nightly policy tests, advisory report, report, acceptance pass for a new language; the gate, baseline and candidate sections are gone; no hard wraps"
  - "the `v1-absence-guard` marker and the amended V-1 search"
affects: [19-46, 19-47]

actuals:
  tasks: 3
  commits: 3

plan_head_before: baee85311
plan_head_after: d4ac1dd55

key-files:
  modified:
    - AGENTS.md
    - Scripts/visual/README.md
    - Scripts/visual/test_run_snapshot_local.py
    - Scripts/visual/test_snapshot_report.py
    - .planning/phases/19-visual-regression-marketing-export/19-45-PLAN.md
    - .planning/phases/19-visual-regression-marketing-export/19-VALIDATION.md

key-decisions:
  - "The default slice is 393 coordinates per side today (computed from the inventory), so the README says 393, not D-35's `about 391`."
  - "The acceptance checklist says to add `<locale>-xSmall` too when the language is to join advisory slices, because `snapshot_matrix.configurations()` lists three sizes per locale."
  - "Serial capture is described exactly as 19-42's OQ-7 answer: `serial`, 2026-11-30, \"One at a time\", scoped to the advisory and acceptance capture invocations."

requirements-completed: []
status: complete
---

# Phase 19 Plan 45: The D-36 rule and the README for the amended phase Summary

**AGENTS.md now carries the UI-verification rule where every agent reads it, and `Scripts/visual/README.md` documents what runs now (PR checks, nightly policy tests, the advisory report, the acceptance pass for a new language) with no trace of the gate, in one-line paragraphs.**

## Accomplishments

- **Task 1** (`4c6713043`): `## Visual review of UI changes` between Scroll-edge policy and Project structure, one paragraph on one line (4 lines added, 0 deleted). The README's `# Advisory report` section: what is compared, the passes and noise floor, the default slice, every option (`--groups`, `--scenarios`, `--all`, `--base`, `--add`, `--with-picks`, `--shift`, `--phone`, `--pad`, `--workers`, `--out`), the output layout, how to read the classes and the test-target warning, and the rule in the same words as AGENTS.md.
- **Task 2** (`254b323f7`): the intro, CI table and the Test plans paragraph rewritten; Snapshot gate, Baseline and Candidates and approval deleted; new `# PR checks` and `# Nightly policy tests`; `# Report` rewritten for the advisory and flagged-only modes; baseline, `drift`, `run-shard.sh` and host-log wording removed from the matrix section; two gate mentions in Rendering environment reworded.
- **Task 3** (`d4ac1dd55`): `# Acceptance pass for a new language`; `# Local runs` with `--root`, `--scenarios`, `--themes`, `--shift`, `--workers`, the 300 s and 600 s allowance and the serial setting; every hard wrap joined (a word-for-word comparison before and after was identical; list, fence and table counts unchanged).

## Checks run

| Check | Result |
|-------|--------|
| Task 1 verify (section 1, body 1 line, "screen groups" 2, `# Advisory report` 1, em dash 0) | as expected; `git diff --numstat` of AGENTS.md: 4 added, 0 deleted |
| Task 2 verify, amended extended V-1 search (outside `.planning` and `.capture`, marker lines dropped) | 0; removed sections 0; new sections 2 |
| Basic V-1 search with the same filter | prints nothing |
| Marker mutation: marker removed from `test_snapshot_report.py:239` | the search printed that line again; marker restored, search prints nothing |
| Task 3 verify: wrap count (the plan's awk) | 0; acceptance section 1; em dash 0; anchors 7 |
| Middle dot, home path, tool or vendor names in the README and the new AGENTS.md paragraph | none |
| Paths the README names (before "Daily live check") | all resolve, except output files, branch names and `origin/develop` |
| `python3 -m unittest test_run_snapshot_local test_snapshot_report` (in `Scripts/visual`) | 60 tests, OK, after the markers |

Not run: the whole `Scripts/visual`, `Scripts/catalog`, `Scripts/ui-tests` and `actions-tool` suites (this plan changes no code beyond two trailing comments); no simulator or `xcodebuild`.

## Deviations from Plan

- **[Rule 3, blocking, orchestrator ruling D, 2026-12-01] The extended V-1 search printed two lines outside `files_modified`.** Both are tests that assert a removed name is absent: `Scripts/visual/test_run_snapshot_local.py:292` (a regex of deleted names) and `Scripts/visual/test_snapshot_report.py:239` (a tuple of removed-tool names, which the basic V-1 search matches too through `snapshot_publish`). 19-46 runs the extended search and 19-47 shows its empty output to the owner before the repository deletion, so a permanent two-line result would break both. The ruling: add a trailing comment `# v1-absence-guard` to exactly those two lines (no other change to the files), and drop lines carrying the marker from the search. Files changed outside the plan's list: the two test files, `19-45-PLAN.md` (the literal command in Task 2's verify) and `19-VALIDATION.md` (V-1's command, now `... | grep -v 'v1-absence-guard'`, with a note). Any other new match still prints; the mutation check above shows it. Committed with Task 2 (`254b323f7`). Rejected: leaving the two lines unfiltered, deleting the guards, and obfuscating the strings.
- **[Process] Commit order.** The README for Tasks 2 and 3 was written in one pass, then Task 2's commit took the state before the acceptance section, the local-runs rewrite and the joins, and Task 3's commit the rest.

## Findings (all six, with how each was handled)

1. **393, not 391.** The default slice computes to 393 coordinates per side; the README says 393.
2. **xSmall.** `snapshot_matrix.configurations()` lists three sizes per locale while the plan names two test-plan configurations; the checklist says to add `<locale>-xSmall` too when the language is to join advisory slices.
3. **More than "18".** Adding a language makes the `18` in `test_snapshot_matrix.py` 21, and also the `144` coordinates per scenario in the test above it 168; both are in the checklist.
4. **Head is the commit.** The advisory head side is `HEAD`, not the working tree (the dirty flag is only recorded); the README says to commit the change first.
5. **Front Page cell.** Not right-to-left safe yet (19-37): the first right-to-left language will fail its hosted pin. One sentence in the README's acceptance section says so and that the cell needs its fix first (orchestrator ruling).
6. **Class count.** 19-44's note of 21 matrix classes is stale: `snapshot_matrix.classes()` returns 22 today, and the README's command takes the live list.

## Requirements

VIS-18-01, CAP-17-02, CAP-17-03 and CAP-17-06 are left Pending (orchestrator ruling): later plans of this phase (19-46 and 19-47) still declare them, and the hosted proofs of the nightly are 19-46's. `requirements mark-complete` was not run.

## Out of scope, noted

- Wording in the records that still names the gate (`.planning`) is 19-46's.
- The two phase simulators are left in place for 19-46 and 19-47.

## State tooling

See the final report for the state commands that ran or refused.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-86 is mitigated: the rule is in AGENTS.md and in the README procedure, and the verification records must link the report.

## Self-Check: PASSED

Commits `4c6713043`, `254b323f7` and `d4ac1dd55` are in the branch history, signed (`G`), with +08:00 dates; AGENTS.md gained one section only; the README has no hard wrap, em dash, middle dot or home path.
