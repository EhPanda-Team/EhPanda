---
quick_id: 261205-rxw
status: complete
commits:
  - 1ac614312
  - 90dcd9abd
  - e07df4642
  - 2532af4c9
---

# Quick 261205-rxw: rerun a feature test whose runner never started

One rerun in `test.yml`, only for a failed test whose every failure is a test-runner-start message. Real failures
still fail the run. Runs that lose the hosted runner's connection to the server are out of scope.

## Changes

- **Port** (`1ac614312`): `Scripts/ui-tests/lifecycle_rerun.py`, `test_lifecycle_rerun.py` and the one fixture
  parameter of `test_report.py` (`case(..., messages=)`) are the content of quick 261205-qbq's classifier commit, file
  for file (same blobs for the two new files).
- **Class** (`90dcd9abd`): the classifier takes a `FailureClass`. `lifecycle` is the default and behaves as before
  (its 44-test suite with the report's passes unchanged); `runner-start` is new. `--check-rerun <selection>` reads
  the rerun's own `test-results tests` document and exits 0 only when every selected test is a passed case of the
  same bundle and id there, printing the step-summary section. `test_runner_start_rerun.py` (30 tests).
- **Workflow** (`e07df4642`): `test.yml` runs `xcodebuild clean test` into its own derived data path. When it fails,
  the helper selects from the result bundle; for 1 to 3 tests, `xcodebuild test-without-building` with the same
  arguments plus `-only-testing:` runs them into `FeatureTests-rerun.xcresult`; `--check-rerun` decides the pass. Pass:
  `::warning::` and a summary section. Fail, a selected test the rerun does not report, an unreadable rerun bundle:
  the job fails. More than 3: `::error::` and an infra line, fail. Both bundles are uploaded (the rerun's as
  `feature-test-rerun-results`). The rules' unit tests run before the build. `FeatureTestRerunTests` (9 tests) in
  `actions-tool/tests/test_workflows.py` cover the header, the helper's patterns against the header, no other retry
  flag, the two invocations, the pass and fail paths, infra and the uploads.

## Decisions

- **One classifier.** The helper keeps S1's path and name and gains the class, so a branch that has S1's file and
  this one touch one file. The alternative, a second helper, would leave two classifiers. Merging the two branches
  will report an add/add conflict in `lifecycle_rerun.py`: keep this branch's file, which holds S1's behavior (its
  tests pass against it). `test_lifecycle_rerun.py` and `test_report.py` merge without conflict.
- **Messages** come from the Xcode 27.2 `XCTHarness` binary (`strings`): `The test runner hung before establishing
  connection.`, `The test runner exited with code %ld before establishing connection.` and `Failed to establish
  communication with the test runner`. The first is the line run 47469603202 printed. Out on purpose: `The test runner
  crashed before establishing connection: ...` (a crash report; the code under test can cause it), `failed to load the
  test bundle`, `Lost connection to the test runner`, `timed out while preparing to run tests`.
- **Call parentheses.** With real `xcodebuild`, `-only-testing:Target/Suite/test()` runs an XCTest and a Swift Testing
  test, while the same names without `()` ran only the XCTest (`2532af4c9`). The runner-start class passes the
  identifier as the result bundle names it; the lifecycle class keeps dropping them (its UI tests are XCTest only).
- Parallel testing stays on in both attempts (no `-parallel-testing-enabled`, no worker cap).

## Verification

- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: 74 tests OK.
- `python3 -m unittest discover -s actions-tool/tests`: 561 tests, 3 failures, all in `test_asc.CertificateFailureTests`
  (an SSL handshake failure in this environment); the same 3 fail on an unmodified develop checkout. The rest pass,
  including the 134 of `test_workflows.py`.
- `actionlint .github/workflows/test.yml`, with shellcheck: clean.
- The Run step's shell, extracted and run against stub `xcodebuild` and `xcrun` and the real helper: first attempt
  passes (one call); rerun passes (two calls, warning, summary, exit 0); rerun fails (exit 65); rerun exits 0 but ran
  nothing (exit 65); a real failure (no rerun); one real failure beside a runner-start one (no rerun); four runner-start
  failures (infra, one call).
- Real `xcodebuild` on the iPhone Air simulator: `build-for-testing` with the scheme, `FeatureTests` plan and an
  explicit derived data path, then `test-without-building` with the same arguments and `-only-testing:` for
  `VisualSnapshotTests/RenderedContentInspectionTests/<run 47469603202's test>()` and
  `AppModelsTests/AnyHashableBoxTests/contextSupportsLiteralValues()` (the names the helper printed from a result document
  naming them as runner-start failures), into its own result bundle: both ran and passed, and `--check-rerun` read the
  real bundle (exit 0, both named). The same selection against the bundle of a run that used the names without `()`
  exits 1 ("not run in the rerun"), so a name that matches nothing cannot pass.

## Not verified

- No hosted run, and no real result bundle of a runner-start failure (none can be made on demand); the helper's input for
  one was built from the shape of existing bundles. The failure text is assumed to be the bare message, as the system
  messages in existing bundles are (`Test crashed with signal term.`); the console form wraps it as `<test> encountered
  an error (<message>)`. If the bundle differs, nothing is selected and the job fails as before.
- The hosted runner's Xcode and simulator are not this machine's (the workflow's destination is `iPhone Air, OS=27.0`).
