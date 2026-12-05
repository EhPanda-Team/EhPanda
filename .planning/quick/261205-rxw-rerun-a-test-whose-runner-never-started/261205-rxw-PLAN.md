---
quick_id: 261205-rxw
type: quick
files_modified:
  - Scripts/ui-tests/lifecycle_rerun.py
  - Scripts/ui-tests/test_lifecycle_rerun.py
  - Scripts/ui-tests/test_runner_start_rerun.py
  - Scripts/ui-tests/test_report.py
  - .github/workflows/test.yml
  - actions-tool/tests/test_workflows.py
---

# Quick 261205-rxw: rerun a feature test whose runner never started

The feature-test workflow (`test.yml`) gets one rerun, only for a test that failed because its test runner never
started: run 47469603202 failed one test, `testVisionCensusFindsEveryMarkerOnceAndNoticesOmissionAndDuplication()`, with
"The test runner hung before establishing connection." and every other test passed. A real failure still fails the run.
Runs where the hosted runner lost communication with the server are out of scope: the machine is gone.

The rule is the one approved for the UI tests' lifecycle rerun (quick 261205-qbq, branch `ci/ui-tests`), with its own
class of messages.

## Task 1: one classifier for both reruns

Port the classifier of 261205-qbq and its tests unchanged (`lifecycle_rerun.py`, `test_lifecycle_rerun.py`, and the
one fixture parameter of `test_report.py` they take), so the later merge of that branch finds the same content. Then
give the classifier a failure class: `lifecycle` stays the default, `runner-start` is new. Messages come from the
test-runner strings of the Xcode in use (XCTHarness), not from memory:

- `The test runner hung before establishing connection.`
- `The test runner exited with code <n> before establishing connection.`
- `Failed to establish communication with the test runner`

A runner that crashed before connecting (it carries a crash report), a test bundle that does not load, a connection
lost later and a runner that timed out preparing tests are not in the class. `--check-rerun` reads the rerun's own
result document against the selection and passes only when every selected test is a passed case there.

verify: `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`.

## Task 2: the workflow

After `xcodebuild clean test` fails (into its own derived data path), select with the helper (`--class runner-start`);
on 1 to 3 tests run `xcodebuild test-without-building` with `-only-testing:` for exactly those, on the same build
products, into `FeatureTests-rerun.xcresult`, then `--check-rerun`. A pass is a `::warning::` and a summary section; a
failure, an unreported selected test or an unreadable rerun bundle fails the job; more than 3 is infra and fails. No
other retry flag, and parallel testing stays on. Both bundles are uploaded, the rerun's as its own artifact. The header
states the policy, the messages and the limits. The unit tests of the rules run before the build.

## Task 3: the workflow's test

`actions-tool/tests/test_workflows.py`: the header's policy and messages against the helper's patterns, no blanket retry
flag, two `xcodebuild` invocations with the shared arguments, the pass and fail paths, the infra branch, the uploads.

verify: `actionlint .github/workflows/test.yml`, `python3 -m unittest discover -s actions-tool/tests`. The step's shell
is also run against stub `xcodebuild` and `xcrun` and the real helper.
