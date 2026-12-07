---
quick_id: 261205-qbq
type: quick
files_modified:
  - Scripts/ui-tests/lifecycle_rerun.py
  - Scripts/ui-tests/test_lifecycle_rerun.py
  - Scripts/ui-tests/report.py
  - Scripts/ui-tests/test_report.py
  - .github/workflows/ui-tests.yml
  - actions-tool/tests/test_workflows.py
  - Scripts/visual/README.md
---

# Quick 261205-qbq: lifecycle-only rerun for the hosted UI tests (S1)

Scope is S1 of the hosted UI-test stabilization notes, which the owner approved with the answer "Allow one rerun" (chat
decision): one rerun, only for the lifecycle failure class, at most 3 qualifying tests per job, shown as a warning, both
result bundles reported. No `-retry-tests-on-failure` or `-test-iterations`, and no other stabilization item.

## Task 1: the helper

`Scripts/ui-tests/lifecycle_rerun.py` reads attempt 1's `xcresulttool get test-results tests` JSON (and its xcodebuild
log) and prints the `-only-testing:` identifiers of the failed tests whose every failure message matches the anchored
class: `Failed to terminate <id>:<pid>`; `Application '<id>' does not have a process ID`; `Failed to activate application
'<id> ...' (current state: Running Background)`; `Failed to launch ...`; `Timed out while launching ...`; and
`Test crashed with signal term.` only when the log has `Restarting after unexpected exit, crash, or test timeout`.
Exit 0 rerun (1 to 3 tests), 10 a failed test is outside the class (or none failed), 11 more than 3 qualify (infra), 12
unreadable. Tests with fixture documents for each branch and each message, in `test_lifecycle_rerun.py`.

verify: `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`.

## Task 2: the workflow

After attempt 1 fails and the simulator-loss retry does not apply (an `elif` of its `if`, so one extra attempt in
all), run the helper; if it selects tests, `hosted-simulator.sh settings "$UDID"` and one more `attempt` with
`-only-testing:` for exactly those tests, into `attempt-rerun.xcresult`. A pass is a `::warning::` and a summary
section; a failure fails the job; more than 3 qualifying tests is said to be infra and fails the job. Rewrite the
header's "Every test runs once" paragraph with the policy and the class list.

## Task 3: the report

`report.py` takes the rerun bundle and the helper's selection (`--rerun`, `--rerun-selection`, `--annotations`): the
account stays the first attempt's, a first-attempt failure that passed its rerun is listed as such with its first
message, and one that failed again or is missing from the rerun is failed. Skips and names keep their accounting.

## Task 4: the tests of the workflow

Update `actions-tool/tests/test_workflows.py` for the changed and new steps, the header and the uploads.

verify: `actionlint`, `python3 -m unittest discover -s actions-tool/tests`, the Scripts/ui-tests tests. No xcodebuild run.
