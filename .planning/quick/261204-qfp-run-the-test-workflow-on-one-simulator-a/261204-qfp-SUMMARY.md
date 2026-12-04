---
quick_id: 261204-qfp
status: complete
date: 2026-12-04
description: Run the Test workflow on one simulator at a time, pending the owner's approval
commits:
  - c644e4c49 docs(261204-qfp) pre-dispatch plan
  - 979e5631c ci(test): run the feature tests on one simulator at a time, pending approval
  - 797d70063 ci(ui-tests): log the memory compressor and SimRenderServer every minute
key-files:
  modified:
    - .github/workflows/test.yml
    - .github/workflows/ui-tests.yml
    - actions-tool/tests/test_workflows.py
---

# Summary

## What changed

- `.github/workflows/test.yml`:
  - "Run tests" passes `-parallel-testing-enabled NO` to `xcodebuild clean test`, and nothing else: no worker cap,
    and the FeatureTests plan keeps `parallelizable` on for every target.
  - A header says what the workflow runs, that the tests run one at a time on the one simulator in this workflow's
    run only, and why: with two clones the runner lost clone 2 in run 46906890459 (no connection to its lockdown
    service, three tests failed at 0.000 seconds) and in run 46829626732 (the test runner could not be launched
    again). It ends with the approval line, `# Approval: pending` (line 10 of the file), not yet approved by the
    owner (AGENTS.md, "Test parallelism").
  - Limits, where there were none (GitHub's 360 minutes): "Run tests" 180 minutes, "Upload test results" 15, the
    job 210. The workflow has no progress or health lines and no clone-only logic, so nothing else changed.
- `.github/workflows/ui-tests.yml`: the runner's per-minute line also gives the memory compressor's size
  (`vm_stat`, pages occupied by the compressor), the pages it compressed and decompressed since the previous line
  (the first counted from the step's start), and SimRenderServer's footprint (`footprint`, which counts the graphics
  memory its resident size leaves out), for example `compressor 1775M, compressed +0, decompressed +96,
  SimRenderServer 301M`. No retry and no limit changes.
- `actions-tool/tests/test_workflows.py`: `TestWorkflowSerialRunTests` (4 tests): the switch once, in the run step,
  before the result bundle; no worker cap; every FeatureTests target parallelizable; the header's reason; exactly one
  approval line, in the header, of the form `# Approval: pending` or `# Approval: the owner approved this on
  YYYY-MM-DD`; the limits (the steps' sum under the job's, the job within 360). The UI tests' runner line test also
  checks the compressor and SimRenderServer readings and their place in the line.

## Time estimate and limits

- Locally (Xcode 27.2, a fresh iPhone Air on iOS 27.2, deleted after), the whole FeatureTests plan with the switch:
  733 seconds of testing, 884 with the build; 2306 tests, 2151 passed, 145 skipped, 10 expected failures, none
  failed. Each Swift Testing case started after the previous one ended, and no clone was made. In parallel the plan
  took 447 seconds locally (261202-oxt).
- On the runner with two clones (run 46906890459): 3154 seconds of testing, 18.5 minutes of build before it. The
  XCTest cases of VisualSnapshotTests, which a clone runs one after another, took 2.25 times their local serial
  time (166 cases: 976 s against 433 s; 2.19 times for the 73 that take over a second). With the UI tests, one
  simulator instead of two about halved each test's time on the runner.
- So one at a time: about 25 to 30 minutes of testing (733 s at 2 to 2.25 times), 45 to 50 minutes with the build.
  At the parallel run's whole ratio (7.1 times, including the 17 minutes the lost clone hung), about 90 minutes of
  testing, 110 with the build. The step's 180 minutes are 1.6 times that slow case; the job's 210 leave a quarter of
  an hour beyond the steps' limits.

## Verification

- `python3 -m unittest actions-tool/tests/test_workflows.py`: 98 tests, OK. With the switch removed, the serial run
  test fails; with `# Approval: soon`, the header test fails; with `# Approval: the owner approved this on
  2026-12-05`, all pass. With the SimRenderServer reading removed from `ui-tests.yml`, the runner line test fails.
- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: 22 tests, OK.
- The UI tests' health function, taken from the workflow and run locally with a 2-second pause: each line carries
  the new readings; with a booted simulator SimRenderServer read 301M, without one 0M.

## Open

- The owner's approval for the Test workflow: until then the approval line reads `pending`.
- The serial run's time on the runner is known only from a hosted run.
- The Test workflow's xcodebuild writes into the job log in 4 KB blocks, as the UI tests' did before
  `NSUnbufferedIO`; a run stopped by its limit may lose its last lines in the live log (the result bundle is still
  uploaded). Not changed here.
- The test5 logs named for this task were not on disk; the earlier clone failure cited is run 46829626732, from
  quick task 261202-oxt.
