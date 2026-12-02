---
quick_id: 261202-nu4
status: complete
date: 2026-12-02
description: Stop the UI tests app logging into xcodebuild and keep a stopped run's evidence
commits:
  - 5853730b0 docs(261202-nu4) pre-dispatch plan
  - 315d0336c ci(ui-tests): stop the app's log copy and keep a stopped run's evidence
key-files:
  modified:
    - .github/workflows/ui-tests.yml
    - actions-tool/tests/test_workflows.py
---

# Summary

## What changed

- `.github/workflows/ui-tests.yml`, "Create the simulator": every test target of the plan's xctestrun gets
  `UITargetAppEnvironmentVariables.OS_ACTIVITY_DT_MODE = NO`, so xcodebuild no longer copies the app's log, and
  XCTest's lines for each element it reads, to the app's standard error.
- "Run the UI tests": xcodebuild's output is teed to `xcodebuild-<n>.log`; the job log gets a UTC-timed line for
  each suite start and each test result, and every minute the runner's load, free memory, swap used, free disk and
  three largest processes (also kept in `runner.log`). Tests run with `-test-timeouts-enabled YES`, a default
  allowance of 600 seconds and a maximum of 1200 (what `NativeVisualPolicyUITests` asks for). The step's limit
  is 255 minutes, so with the simulator step's 60 the job's 330 leave a quarter of an hour.
- "Upload the logs and results" runs on `always()` and uploads `runner.log` too.
- `actions-tool/tests/test_workflows.py`: four new `UITestsWorkflowTests` tests (the app's log copy, the job
  log's progress and runner lines, the time limits against every `executionTimeAllowance` in the UI tests and the
  step limits against the job's, the upload's condition and paths).

## Verification

- `python3 -m unittest test_workflows` in `actions-tool/tests`: 93 tests, OK.
- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: OK.
- The step's shell, run under `bash -e` and `bash -eo pipefail` with a stand-in xcodebuild that fails: timed
  suite, test and runner lines, status 65 kept, the lost-run path ran attempt 2, and the step ended at once.
- The `plutil` loop run on copies of both built xctestruns sets `NO` on their one test target.
- Local, CI-style (build-for-testing, test-without-building, fresh `hosted-simulator.sh` simulators, deleted
  after), Xcode 27.2, iOS 27.2, on a shared Mac with load averages between 10 and 900:
  - iPhone plan as built, two workers: 129 passed, 21 skipped, 0 failed in 2661 s; app launches wrote a median
    0.8 MB and up to 49 MB to xcodebuild's terminal, about 680 MB in all.
  - With `OS_ACTIVITY_DT_MODE=NO`: a launch wrote 753 bytes; the environment held
    `IDE_DISABLED_OS_ACTIVITY_DT_MODE=1` and no `OS_ACTIVITY_DT_MODE`. The timeout flags were accepted.
  - `ReportFormUITests` with xcodebuild held stopped 80% of the time: 530 s of tests as built, 288 s with `NO`.
  - `testFailedOffersRetryTheSitesPageAndCancel` failed "The failed retry raised no alert." in 1 of 5 iterations
    as built and 2 of 6 with `NO`, so not because of it. One iteration with `NO` failed "Details after tapping it
    has no keyboard focus." at a load average near 900; as built it did not fail that way in 6 runs.

## Open

- Whether the hosted iPhone run now finishes, and what cancels it, needs a hosted run: the runner lines and
  the last test lines before a cancel will show it.
- The retry alert of the report form can be lost when a send fails at once (the stub answers 503 immediately,
  while the previous alert is still closing).
