---
quick_id: 261205-qbq
status: complete
commits:
  - d63601ad6
  - 1d7bc5e5a
---

# Quick 261205-qbq: lifecycle-only rerun for the hosted UI tests (S1)

Only S1 of the stabilization notes, which the owner approved with the answer "Allow one rerun" (chat msg 7746): one
rerun, only the lifecycle failure class, at most 3 qualifying tests per job, a warning, both bundles reported. No
`-retry-tests-on-failure` or `-test-iterations`.

## Changes

- **Helper** (`d63601ad6`, `Scripts/ui-tests/lifecycle_rerun.py`): reads attempt 1's `test-results tests` JSON and
  xcodebuild log, prints `-only-testing:EhPandaUITests/<Class>/<test>` for the failed tests whose every failure message
  fullmatches the class (terminate, no process ID, activate in the background, `Failed to launch ...`, `Timed out while
  launching ...`, and `Test crashed with signal term.` only with `Restarting after unexpected exit, crash, or test
  timeout` in the log). Exit 0 rerun (1 to 3), 10 a failed test is outside the class or none failed, 11 more than 3
  (infra), 12 unreadable. `--selection-out` writes the chosen tests with their first messages.
- **Report** (same commit, `report.py`): `--rerun`, `--rerun-selection`, `--annotations`. The account stays the first
  attempt's; a first-attempt failure in the selection that passed the rerun is listed under "Passed on its one lifecycle
  rerun" with its first message (counted as passed) and gets a `::warning::` line; one that failed again, was skipped or
  is missing from the rerun is failed. Skip and name accounting is unchanged.
- **Workflow** (`1d7bc5e5a`, `ui-tests.yml`): the lifecycle rerun is an `elif` of the simulator-loss retry's `if`, so at
  most one extra attempt in all. `attempt` takes extra xcodebuild arguments (`"${@:2}"`, the `-only-testing:` list) and
  writes `attempt-rerun.xcresult` / `xcodebuild-rerun.log`; `hosted-simulator.sh settings` runs first. Outputs `first` and
  `rerun=true` tell Report to read both bundles; Report writes the summary, then prints the warning lines to the log, and
  takes the report's status. More than 3 qualifying tests: an `::error::` and an "Infra" line in the summary; the job
  fails with attempt 1's status. The header paragraph is rewritten with the policy, the exact class, the limits and the
  owner's approval. The new files are in the artifact. `Scripts/visual/README.md`'s workflow row follows.
- **Tests**: `test_lifecycle_rerun.py` (23 tests: every listed message, ~35 near misses and unlisted messages, each exit
  branch, the signal-term/log rule, mixed-message tests, the command); `test_report.py` (+10: rerun passed, failed, missing,
  not selected, skips and names unchanged, warning escaping, the command); `test_workflows.py` (+5 and updates: the three
  attempts and the `elif`, the single xcodebuild invocation with its extra arguments and own bundle, Report's two
  bundles, the header policy and class list, the uploads).

## Verification

- `actionlint .github/workflows/ui-tests.yml`: clean (no output; shellcheck is not installed here, so its checks of the
  shell did not run).
- `python3 -m unittest discover -s actions-tool/tests`: 288 tests OK.
- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: 55 tests OK.
- The Run step's attempt logic and the Report step's shell, extracted and run against stub `xcodebuild`/`xcrun` and the
  real helper and report: rerun of one test (call 2 carries `-only-testing:` and `attempt-rerun.xcresult`, exit 0, report
  shows the warning and the section), rerun failing (exit 65, report failed), a test outside the class (no rerun, reason
  printed), 4 qualifying (infra error and summary line, one xcodebuild call), unreadable rerun bundle (warning, failed).
- No xcodebuild was run, as asked.

## Decisions and not verified

- The terminate message is matched as `Failed to terminate <id>:<pid>` optionally followed by `: Failed to terminate <id>:<n>`,
  the form seen in run 47319439408; any other suffix is not in the class. `Failed to launch` and `Timed out while
  launching` accept any text after them on one line, as the notes list them with `...`.
- `-only-testing:` is `EhPandaUITests/<Class>/<test>` without the `()`, as the repository's other callers write it; the
  test target comes from the result's test bundle node. Not run against xcodebuild here.
- The first-message list and the exact `Failure Message` node shape come from existing result files; the real lifecycle
  messages seen were the terminate, activate and signal-term ones, the others are from the notes.
- Report prints warnings to the log via a file (`--annotations`), not stdout, so they are not copied into the summary.
- Not verified on a hosted runner: that the rerun passes the selection, and `hosted-simulator.sh settings` on a
  simulator that xcodebuild left booted (the loss retry does the same).
