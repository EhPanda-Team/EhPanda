---
phase: 19-visual-regression-marketing-export
plan: "35"
subsystem: testing
tags: [xctestplan, ui-tests, github-actions, nightly, ipad]

requires:
  - phase: 19-27
    provides: "the iPad plan and the nightly workflow with its accounting"
provides:
  - "`UITests-iPad.xctestplan` selects all ten `NativeVisualPolicyUITests` methods, so the iPad leg runs them and `report.py --expect` fails the job if one does not run"
  - "`RepositoryTests.test_the_ipad_plan_selects_every_native_visual_policy_test`: a policy test missing from the iPad plan fails the repository tests"
  - "`ui-tests.yml` comments say the policy tests run here on both devices, nightly and non-blocking, and name the pinned toolchain and simulators without the gate"
affects: [19-46]

actuals:
  tasks: 2
  commits: 2

plan_head_before: 032bde947
plan_head_after: 5bc8bb158

key-files:
  modified:
    - UITests-iPad.xctestplan
    - Scripts/ui-tests/test_report.py
    - .github/workflows/ui-tests.yml

key-decisions:
  - "No serial flag, cap or `.serialized` is added: the iPad plan keeps `parallelizable: true` and the run passed no `-parallel-testing-enabled`."
  - "Workflow change is comments only (three comments); triggers, legs, accounting, timeouts and the single infrastructure retry are untouched."

requirements-completed: [VIS-18-01, CAP-17-06]
status: complete
---

# Phase 19 Plan 35: The policy tests on the nightly, both devices Summary

**The ten native visual policy tests are now selected by name in the iPad plan, guarded by a repository test, and ran 10 of 10 on the iPad through the plan; the nightly's comments no longer name the gate.**

## Accomplishments

- **Task 1** (`01640658e`): the selection test was written first and failed (ten methods in the source, none in the plan). The ten `NativeVisualPolicyUITests/<method>()` entries were then added in source order between the `LandscapePaneUITests` and `ReadingOrientationUITests` entries; nothing else in the plan changed. The iPhone leg already runs the whole `UITests` plan.
- **Task 2** (`5bc8bb158`): three comments in `.github/workflows/ui-tests.yml` (header on where the policy tests run, header on the simulators, the `DEVELOPER_DIR` comment). The diff has no non-comment line.

## Checks run

- `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`: red before the plan edit (1 failure, the new test), then `Ran 22 tests`, `OK`.
- iPad plan selects 10 `NativeVisualPolicyUITests/` entries.
- `xcodebuild test -testPlan UITests-iPad -only-testing:EhPandaUITests/NativeVisualPolicyUITests -collect-test-diagnostics never` on `EhPanda iPad Pro 11-inch (M5) (phase19)` (iOS 27.2, Large), no parallel flag: `TEST SUCCEEDED`, result summary `Passed 10 10`, 0 skipped, 0 failed. Per test: AtLarge 1m28s, AX1 1m22s, AX3 50s, AX5 58s, LiveTextSizeRoute 3m45s, LiveTextSizeReachesLarge 2m19s, Search 4m55s, SettingMarks 2m43s, ReaderToolbar 44s, Dialog 1m01s.
- `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'`: `Ran 293 tests`, `OK`.
- `grep -c -i -E 'screenshot check|snapshot-gate' ui-tests.yml`: 0 (was 3). Non-comment changed lines in the workflow diff: 0.
- No em dash, middle dot or absolute home path in the files written. Run output stays under `.capture/agent-work/phase19-35` (ignored).

## Deviations from Plan

- Another project's `xcodebuild` was running on the machine; as instructed it was not waited for or touched. This project had no concurrent `xcodebuild`.
- The nightly's hosted behaviour (the iPad job's `--expect` accounting and the iOS 27.0 pin) is not run locally; the hosted proof is 19-46's.

**Total deviations:** 0 against the plan; 1 note.

## State tooling

`gsd-tools state advance-plan` refused (`plan_position_unreadable`) and `state update-progress` skipped (milestone mismatch) in this worktree, as expected; STATE.md and ROADMAP.md were not edited by hand. `state record-metric`, `state record-session` and `roadmap update-plan-progress` ran.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-72 is mitigated by the repository test and by `report.py --expect` on the iPad job.

## Self-Check: PASSED

Commits `01640658e` and `5bc8bb158` are in the branch history, signed (`G`) with +08:00 author and committer dates; the files exist; V-9 and V-10 were re-run.
