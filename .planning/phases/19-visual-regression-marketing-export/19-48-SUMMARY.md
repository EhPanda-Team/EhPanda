---
phase: 19-visual-regression-marketing-export
plan: "48"
subsystem: live-check
tags: [live-check, hosted-runner, v-19, public-log]

requires:
  - phase: 19-15
    provides: "the live check script, its reporter and the D-22 rule"
provides:
  - "DailyLiveCheckTests rewrites results.json whole and atomically after each page"
  - "run-live-check.sh names one fixed failure class from the result bundle when a run does not finish"
  - "Scripts/live-check/failure_class.py and its tests (25 tests)"
affects: [19-46]

actuals:
  tasks: 3
  commits: 2

key-files:
  created:
    - Scripts/live-check/failure_class.py
    - Scripts/live-check/test_failure_class.py
  modified:
    - AppPackage/Tests/LiveCheckTests/LiveCheckRunner.swift
    - AppPackage/Tests/LiveCheckTests/DailyLiveCheckTests.swift
    - AppPackage/Tests/LiveCheckTests/LiveCheckOfflineTests.swift
    - Scripts/live-check/run-live-check.sh
    - .github/workflows/live-check.yml

key-decisions:
  - "A run that did not finish fails and touches no issue: a partial record is evidence, not a verdict on any page (D-43)."
  - "The failure line is built only from a fixed vocabulary and the page order; no failure message, URL or page text is ever copied (D-22)."
  - "No retry anywhere."

requirements-completed: []
status: partial
---

# 19-48 summary: the live check says why it did not finish

## What was wrong

The scheduled run on `main` (47749053314) ended `** TEST FAILED **` (exit 65) with no `results.json`, and the script
prints nothing but the status line (D-22), so the cause was unknown. Two local runs against the live site passed (46 s,
nine pages `ok`), no code differed from the passing runs, and the same image had shown a runner that never started in
another workflow. The check was healthy and the failure was the runner's, of a kind nobody could name.

## What changed

- `LiveCheckRunner.run` takes a `record` closure, called with the pages read so far after each page. `DailyLiveCheckTests`
  writes each one to `results.json` with `.atomic`, so a crash or the time allowance leaves the pages already read and
  never half a file. A write error is kept and thrown after the final write. An offline test pins ten records of 1 to
  12 pages, each a prefix of the next.
- `run-live-check.sh` runs `xcodebuild` with `-resultBundlePath` in its temporary folder. A status other than 0, or a
  `results.json` that does not hold every page in the check's order, is a run that did not finish. The script then reads
  `xcresulttool get test-results summary` and `get build-results` and prints one line,
  `class=<class> recorded=<n>/12 stopped-in=<page>`, writes it to `failure-class.txt`, exits 1 and never calls the
  reporter. The classes: `no-result-bundle`, `build-failed`, `runner-never-started` (the three runner-start messages of
  `lifecycle_rerun.py`), `test-crashed`, `time-allowance`, `test-failed`, `no-failure-recorded`. `stopped-in` is the
  page after the last one recorded: the pages are read in a fixed order, so it is the page the run was in.
- `live-check.yml` uploads `results.json` and `failure-class.txt`. The result bundle and the log stay in the script's
  temporary folder.

## Verification

| Check | Result |
|-------|--------|
| `python3 -m unittest discover -s Scripts/live-check -p 'test_*.py'` | 52 tests OK (was 27) |
| `LiveCheckTests/LiveCheckOfflineTests`, `LiveCheck` plan, iPhone Air iOS 27.2 | 12 tests, 0 failures, including the new record test |
| The script run end to end with an `xcodebuild` and an `xcrun` of the tests' own, URL-like and title-like text planted in every place the real tools write it | none of it in the output, in `failure-class.txt`, in `results.json` or in the `gh` log |
| No retry | `xcodebuild test` appears once in the script; the test checks for `-retry-tests-on-failure` and `-test-iterations` |

## What only a hosted run can prove

- That `xcresulttool` on the hosted image answers the two commands with the shapes the classifier reads. They are the
  documents `lifecycle_rerun.py` and the UI workflow already read, and local bundles of this check have them, but no
  failed hosted bundle of this check has been read yet.
- That the next hosted failure, if one comes, prints a class other than `no-result-bundle`. A run that passes shows
  nothing new.
- V-19 stays held. The next scheduled run on `main` decides it, and only after develop reaches `main` does `main` run
  this script: `.github/workflows/live-check.yml` is `main`'s copy for scheduled runs. To see it earlier, run Live check
  on the branch that carries this commit (a dispatch or a push to `ci/live-check`; each is a remote action that needs approval first).

## Deviations

None from the plan. Python 3.9 (the system one) runs these tests; the tests do not need a newer one.

## Self-Check: PARTIAL

The two commits are signed with +08:00 dates. V-19 is not green: it is held for the hosted run above.
