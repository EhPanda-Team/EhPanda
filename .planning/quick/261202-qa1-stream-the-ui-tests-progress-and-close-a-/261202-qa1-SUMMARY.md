---
quick_id: 261202-qa1
status: complete
date: 2026-12-02
description: Stream the UI tests progress, read the runner's processor, and close a cancelled run's result bundle
commits:
  - a809a5e9d docs(261202-qa1) pre-dispatch plan
  - f6bee471a ci(ui-tests): stream the progress lines and close a cancelled run's bundle
key-files:
  modified:
    - .github/workflows/ui-tests.yml
    - actions-tool/tests/test_workflows.py
---

# Summary

## What changed

- `.github/workflows/ui-tests.yml`, "Run the UI tests": xcodebuild runs with `NSUnbufferedIO=YES`, so the job
  log gets each suite and test line as xcodebuild prints it rather than in 4 KB blocks. The `result` output is
  written before xcodebuild starts. The runner line adds the processor's idle share (`top -l 2 -n 0 -s 1`) and
  how many seconds its readings took.
- New step "Stop a cancelled run" (`if: always()`, 10 minutes): `pkill -INT -x xcodebuild`, then wait for it to
  end, so the report and the upload get a closed result bundle. The job's limit is 340 minutes, so with the
  simulator's 60, the run's 255 and this step's 10 the job keeps a quarter of an hour.
- `actions-tool/tests/test_workflows.py`: the progress test asserts the unbuffered run and the new runner
  readings; `test_a_cancelled_run_closes_its_result_bundle_for_the_report` checks the new step's place,
  condition and commands, and that the result path is written before the run.

## Verification

- `python3 -m unittest actions-tool/tests/test_workflows.py`: 94 tests, OK.
- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: OK.
- Local, the iPad plan's xctestrun (log copy off) on a fresh `hosted-simulator.sh` iPad, three clones,
  `DeepLinkPadUITests` and `ReadingOrientationUITests`, through the workflow's `tee | progress` pipeline:
  - As before: every line was logged at the run's end, 6 minutes after it began.
  - With `NSUnbufferedIO=YES`: each suite start and test result was logged as it happened (11:43:56, 11:45:17,
    11:45:37, 11:46:17, 11:47:56 in a run that ended at 11:48:01); all three tests run passed.
  - With `NSUnbufferedIO=YES` and an interrupt 20 seconds after the first result: xcodebuild ended 9 seconds
    later with status 75 and "TEST EXECUTE INTERRUPTED"; the bundle had its `Info.plist`, `xcresulttool get
    test-results summary` and `tests` read it (the running test failed "Testing was canceled"), and
    `Scripts/ui-tests/report.py` listed the failed test and the ones not run.
- Over one 307-second run with three clones, the simulators' processes used 1182 CPU seconds and the host's 461;
  `simdiskimaged` (300 s), the app (121 s), `testmanagerd` (74 s) and `diagnosticd` (67 s) used the most.

## Open

- What cancels the hosted iPhone job is still not known; the cancel left no reason. The next hosted run's
  streamed lines and runner lines will show what was running and how long the readings took when it happens.
- Whether "Stop a cancelled run" runs after that cancel: `always()` steps run after a cancel of the run, not
  after the runner is lost.
- `NSUnbufferedIO` and the `top` reading are verified locally, not yet on the hosted runner.
- The hosted runner is a 3-core, 7 GB virtual Mac running two clones; the tests took 2 to 27 times as long as
  locally, and the four iPad failures were timing. Fewer workers or a larger runner is the owner's decision.
