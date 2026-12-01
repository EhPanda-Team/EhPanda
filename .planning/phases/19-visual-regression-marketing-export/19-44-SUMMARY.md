---
phase: 19-visual-regression-marketing-export
plan: "44"
subsystem: testing
tags: [acceptance-pass, precheck, flagged-only-report, vision, python]

requires:
  - phase: 19-42
    provides: "`run-snapshot-local.sh` options and the serial capture setting (OQ-7)"
  - phase: 19-43
    provides: "the advisory driver and the local `.capture/agent-work` working area"
provides:
  - "`snapshot_precheck.py --run DIR` (repeatable): the pre-check reads a run's recorded pictures; `--set` is gone"
  - "`snapshot_report.py --run DIR... --flags FILE --flagged-only`: a report of the flagged pictures only"
  - "`picture-probe.swift` reads a tall picture in screen-high bands (deviation below)"
  - "`19-44-ACCEPTANCE-REHEARSAL.md`: the D-37 pass rehearsed on Japanese, with the owner's answer"
affects: [19-45, 19-46]

actuals:
  tasks: 3
  commits: 4

plan_head_before: cb4e023af
plan_head_after: 8e33dca9d

key-files:
  created:
    - .planning/phases/19-visual-regression-marketing-export/19-44-ACCEPTANCE-REHEARSAL.md
  modified:
    - Scripts/visual/snapshot_precheck.py
    - Scripts/visual/test_snapshot_precheck.py
    - Scripts/visual/snapshot_report.py
    - Scripts/visual/test_snapshot_report.py
    - Scripts/visual/picture-probe.swift

key-decisions:
  - "The pre-check's input is the run directories (`snapshot_results.recorded_lines` and `snapshot_matrix.key_path`); a key recorded in two runs is an error naming it. Its checks and thresholds are unchanged."
  - "The flagged-only report reuses the report's figures, filters and escaping, shows each flagged picture with its notes and lists the counts by check; an empty flags file renders a nothing-flagged section."
  - "The owner's answer to the Task 3 question is recorded verbatim and as one answer covering all three questions; no per-question answer is written for him."

requirements-completed: []
status: complete
---

# Phase 19 Plan 44: The acceptance pass tools and the Japanese rehearsal Summary

**The pre-check now reads run directories and the report has a flagged-only mode; one pass on Japanese (iPhone and iPad portrait, Large and AX5, light and dark) recorded 1,044 of 1,048 pictures, the machine checks flagged 92, and the owner's answer on the flagged report was "they look good to me."**

## Accomplishments

- **Task 1, the tracer** (`58236f895`): `--run DIR` for the pre-check (`flags.json`, `checks.json` and the probe cache under `--out`; `--set` refused as an unknown option) and the flagged-only report. A real one-scenario capture (`settings-pages-about`, iPhone, `ja-large`) went through both. The new cases were seen failing against the earlier code first.
- **Task 2, the rehearsal** (`888350ab7`): serial capture on the two phase simulators, then the pre-check and the flagged-only report over both run directories. Counts, flags and the report path are in `19-44-ACCEPTANCE-REHEARSAL.md`.
- **Task 3, the owner's review** (`8e33dca9d`): his answer is quoted verbatim in the record's "Owner review" section, and the run directories were deleted.

## Results

| Item | Value |
|------|-------|
| Pictures recorded | 1,044 of 1,048 (iPhone 524 of 524, iPad 520 of 524) |
| Errors | 4, all iPad `app-wide-app-alert` (see below) |
| Timeouts | 0 |
| Not applicable | 24 (12 per device) |
| Flaky (passed on attempt 2) | 1 (iPhone `reader-slider-scrub`, AX5, light) |
| Flagged by the machine checks | 92 (`uniform` 6, `placeholder` 69, `same-in-both-themes` 8, `truncated` 9), each by one check only |
| Owner's answer, 2026-12-01 (16:44 JST) | "they look good to me." (one answer covering his three questions) |
| Suites at the end | pre-check 28 tests, report 27 tests, whole `Scripts/visual` 472 tests, all OK |

## The 4 iPad errors

`app-wide-app-alert` on iPad, at Large and AX5, light and dark. Each recorded `interaction:no-keyboard:never-announced` (the alert's focus never moved; attempt 1 of two of them ended `announced-hidden`). As the plan says, a runner exit 1 with error lines is recorded and not retried, so the runner exit for iPad was 1 and the four coordinates have no picture. They are not among the 92 flags, and the owner's review covered the 1,044 recorded pictures only. They are open as a capture issue of that scenario on iPad (not diagnosed here).

## Deviations from Plan

- **[Rule 1, bug, orchestrator ruling 1, `01942b2b3`] The probe on tall pictures.** The first pre-check run aborted. `picture-probe.swift` reads each picture at twice its size, and the two iPhone AX5 `settings-pages-site-settings` pictures (420 x 44,243 px) exceed the 16,384 px GPU texture limit, so no `flags.json` was written. The plan does not list `picture-probe.swift`; the orchestrator authorized the change as a bug that blocks Task 2, in its own signed commit before the re-run, without a plan amendment, and wider than the crash: the minimum text height is a fraction of the height Vision reads, so on any picture taller than one screen (388 of the 1,044) body text was skipped without an error and the text checks passed on nothing. The fix reads a picture taller than its device's screen in bands no taller than the screen (the request carries an optional `bandHeight`, which `snapshot_precheck.py` passes from the matrix), with a 160 px overlap (above 99 % of the 27,000 lines read, which are at most 72 px tall), each line kept once by the band that owns its box's vertical centre, and boxes mapped back to the whole picture's coordinates; the pixel statistics and gray rectangles stay whole-picture, and a picture no taller than one band, or a request without `bandHeight`, takes the single read as before. No check, threshold or flag rule changed. Evidence: a new test written to fail on the earlier probe (a synthetic picture several screens tall, one line across a band boundary, read once and in place); output byte-identical to the earlier probe for all 656 one-screen pictures of the rehearsal; the per-picture loop over all 1,044 pictures with 0 failures (the earlier probe failed on 2); on the 386 tall pictures it could read, lines went from 12,902 to 14,792, the largest gains being `settings-pages-site-settings` (iPad AX5 light and dark, 0 to 334 and 326 lines; iPhone Large light, 4 to 214). Nothing was re-captured.
- **[Process] Task 1's order.** The implementation was written before its tests; the new tests were then confirmed failing against the earlier pre-check.

## Out of scope, noted

- `Scripts/visual/README.md` still describes the earlier `--set` input of the pre-check ("Agent pre-check"); 19-45 owns it.
- The 4 iPad `app-wide-app-alert` errors are not diagnosed here.
- The two phase simulators are left in place for the next plans (19-45 to 19-47 follow); the plan's simulator cleanup applies only if the chain stops here.

## Cleanup

`rehearsal`, `t1`, `t1-check` and `t1-report` under `.capture/agent-work/phase19-44` were deleted after the owner's answer, with the helper scripts and probe scratch of the pass; the directory itself is gone. Nothing was pushed, attached or committed from the run.

## State tooling

See the final report for the state commands that ran or refused.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-84 is mitigated (the review is the owner's own words, quoted with a date; no agent-written review). T-19-85 is mitigated (the run directories are deleted and checked absent; no upload step).

## Self-Check: PASSED

Commits `58236f895`, `01942b2b3`, `888350ab7` and `8e33dca9d` are in the branch history, signed (`G`), with +08:00 dates; the record and this summary exist; no run directory remains.
