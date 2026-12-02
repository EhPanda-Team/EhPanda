---
quick_id: 261202-sr1
status: complete
date: 2026-12-02
description: Run the UI tests workflow on one simulator at a time, as the owner approved
commits:
  - 3abbf59e5 docs(261202-sr1) pre-dispatch plan
  - 6ab133f28 ci(ui-tests): run the UI tests on one simulator at a time
key-files:
  modified:
    - .github/workflows/ui-tests.yml
    - actions-tool/tests/test_workflows.py
---

# Summary

## What changed

- `.github/workflows/ui-tests.yml`:
  - The header now says the tests run one at a time on the one simulator (`-parallel-testing-enabled NO`) in
    this workflow only, why (0% idle, 3 to 4 times the local time, a runner frozen until the job was cancelled),
    and that the owner approved it (AGENTS.md, "Test parallelism"). It replaces "parallel testing stays on".
  - "Run the UI tests" passes `-parallel-testing-enabled NO` to `xcodebuild test-without-building`, for both the
    iPhone and the iPad job. The progress lines match the serial format (`Test Suite 'X' started at`,
    `Test Case '-[X y]' passed (N seconds).`). The retry no longer runs `clear-clones`: a serial run makes none.
  - Limits: the step 275 minutes (was 255), the job 360 (was 340, GitHub's most for a hosted job). With the
    simulator's 60 and the stop step's 10, the job keeps a quarter of an hour for the report and the upload.
- `actions-tool/tests/test_workflows.py`: `test_nothing_caps_parallel_testing` becomes
  `test_the_tests_run_one_at_a_time_as_the_owner_approved` (the switch once, in the run step; the header's reason
  and approval; no worker cap; both UI test plans still parallelizable; no `clear-clones`). The progress test reads
  the serial pattern, and the limits test caps the job at 360 minutes.

## Time limits

- iPhone: the tests' times add up to about 280 minutes with two clones on the hosted runner (69 measured, the rest
  estimated at the measured 3.4 times their local time) and 81 minutes locally. Halving the load should about halve
  each test's time, so one at a time the run should take two to three hours, within the 275 minutes.
- iPad: 19 tests whose times add up to 88 minutes with two clones; well within the limit.
- If a run still hits 275 minutes, the job ends with the report and the upload of what it ran, as before.

## Verification

- `python3 -m unittest actions-tool/tests/test_workflows.py`: 94 tests, OK; with the switch removed the new test
  fails.
- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: OK.
- Local, Xcode 27.2, iOS 27.2, the iPhone xctestrun (log copy off) on a fresh `hosted-simulator.sh` iPhone Air
  (deleted after), `NSUnbufferedIO=YES` and `-parallel-testing-enabled NO`: `DeepLinkSmokeUITests` and
  `VisualCaptureOrientationUITests` passed (3 tests, 42 seconds), on the device itself with no clone in the testing
  set, each line streamed as it came; a skipped test printed `Test Case '-[X y]' skipped (N seconds).`, and its
  result bundle read with `xcresulttool`. The workflow's progress pattern picks the suite and result lines of both
  logs and no `started.` line.

## Open

- The serial run's duration and whether the runner stays responsive are known only from a hosted run.
