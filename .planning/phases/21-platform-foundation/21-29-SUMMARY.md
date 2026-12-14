---
phase: 21-platform-foundation
plan: "29"
type: execute
subsystem: ci
tags: [github-actions, platforms, hosted-run, branch-rulesets, marketplace]
requires:
  - phase: 21-platform-foundation
    provides: the whole app green on macOS and visionOS (21-26), the uikit_boundary rule (21-27), the advisory report (21-28)
provides:
  - the Platforms workflow (Build macOS, Build visionOS) and its shape test
  - the first hosted run of the phase branch, the D-21 observation and option C (every pull request builds)
  - the signed marketplace check, run on GitHub with the owner's approval
  - the owner's required checks (Build macOS, Build visionOS) on the develop and main rulesets, read back
  - the hosted UI tests run of the head commit, green after three test fixes

affects: []
actuals:
  tokens: 0
  tasks: 8
  commits: 6
key-files:
  created:
    - .github/workflows/platforms.yml
    - actions-tool/tests/test_platforms_workflow.py
  modified:
    - Scripts/visual/README.md
    - EhPandaUITests/ReaderLiveTextTapUITests.swift
    - EhPandaUITests/LandscapePaneUITests.swift

key-decisions:
  - "Both Platforms jobs keep their 90 minute timeout: the first hosted runs took 16 and 17 minutes"
  - "Option C (owner's answer 2026-12-14): neither Platforms job has a condition, so a pull request from a branch of this repository builds twice and no copy of a required check is skipped (see Option C)"
  - "The two UI tests that failed on the hosted runner read their frames from one snapshot (or wait for the page) instead of looking each frame up once: the failures were test timing, not a change in the app"
  - "No simulator is deleted: they stay as the documented defaults that Scripts/visual/README.md names, and one is booted"

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "Both Platforms jobs are green on the hosted runner for the pushed commit"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "Platforms run 49176561624 (push): Build macOS success in 16m17s, Build visionOS success in 17m03s"
        status: pass
    human_judgment: false
  - id: D2
    description: "The hosted Test, Lint and UI tests runs of the commit match the 21-01 baseline"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "Head 40d73bb5c: Test 49230490740 success (54m27s); Lint 49230490756 success (28m42s); UI tests 49230489507 (workflow_dispatch) success, all five jobs. iPhone shards 53 + 66 + 34 tests = 132 passed, 21 skipped, 0 failed (the 21-01 baseline); iPad 19 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D3
    description: "The signed marketplace archive and export run on GitHub"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "AltStore PAL upload run 49176853830 on the phase branch, submit off: success; Verify marketplace build and Export .ipa file both success"
        status: pass
    human_judgment: false
  - id: D4
    description: "Build macOS and Build visionOS are required checks on the develop and main rulesets, and a pull request build of this repository passes them"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "Rulesets 27032783 (develop branch) and 822192 (main branch), read with gh api on 2026-12-14: active, required_status_checks Build macOS and Build visionOS. Pull request #487 head 40d73bb5c: Build macOS and Build visionOS pass in the push run 49230490728 and the pull_request run 49230498232"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-14
status: complete
---

# Phase 21 Plan 29: The Platforms workflow, the first hosted run and the hand-over

**Both Platforms jobs are green on the hosted runner for every push and pull request run, Test, Lint and the UI tests run pass on the head commit `40d73bb5c`, the signed marketplace run succeeded, and the owner has made `Build macOS` and `Build visionOS` required checks on the `develop` and `main` rulesets (2026-12-14). Option C is in effect: every pull request builds. Three UI test timing fixes were needed on the way; the simulators are not deleted.**

## Accomplishments

- Task 1 (`18c0780b8`): `.github/workflows/platforms.yml` with the jobs `Build macOS` and `Build visionOS`, `actions-tool/tests/test_platforms_workflow.py` and the README rows.
- Task 2 (owner's answer, 2026-12-14): push the phase branch: yes; open a pull request into `develop` after the push: yes; run the signed marketplace check now.
- Tasks 3 to 5, 7: the first hosted run, the D-21 observation, the check-name hand-over and the signed marketplace record, below.
- Task 6: the owner applied the ruleset edit on 2026-12-14 and the rulesets were read back (see "Rulesets"). Task 8 is not done (see "Simulators").
- Option C (owner's answer 2026-12-14): the commit of the Platforms condition removal, and its first green runs on pull request #487 (see "Option C").
- Task 3 follow-up: three test-only commits (`3fcdbb386`, `8af64f656`, `40d73bb5c`) fixed the UI test failures the hosted runs showed, and the UI tests run of the head commit is green (see "UI tests history").

## Task 2 facts

- Pushed branch `gsd/phase-21-platform-foundation`, commit `18c0780b8e5dbdbdc15dbcd612b59d4e02c796c8`.
- Push runs of that commit: Platforms 49176561624, Lint 49176561555, Test 49176561554. UI tests dispatched: run 49176597365.
- Pull request #487 into `develop`, opened 2026-12-13T23:06Z, while the push run was building.
- Signed marketplace check: `AltStore PAL upload` (`marketplace-upload.yml`) dispatched on the phase branch with submit off: run 49176853830.
- No `gh` or `git` call of this plan was refused. `gh` prints an access hint on stderr when a run or a check is still pending; reading works with the default `gh`. The branch-protection endpoint answered 403 (not needed: the rulesets endpoint is readable).

## First hosted run

Commit `18c0780b8` (history; the runs of the head commit are in "Runs on the head commit"), every run on the hosted `xcode-27` runner with Xcode 27.2 (27B52).

| Workflow | Job | Conclusion | Duration | Timeout |
|---|---|---|---|---|
| Platforms (push, 49176561624, 17m07s in all) | Build macOS | success | 16m17s | 90 min |
| Platforms | Build visionOS | success | 17m03s | 90 min |
| Platforms (pull_request, 49176664235) | Build macOS, Build visionOS | skipped (0 s) | 0 s | the job condition of D-20 |
| Test (49176561554) | Test | success | 1h00m42s | job 210 min, step "Run tests" 180 min |
| Lint (49176561555) | Lint | success | 24m49s | none set (the default) |
| UI tests (49176597365, 1h31m44s in all) | build | success | 17m20s | 90 min |
| UI tests | iphone 1 of 3 | success | 1h00m00s | 360 min |
| UI tests | iphone 2 of 3 | **failure** | 10 s | 360 min |
| UI tests | iphone 3 of 3 | success | 1h00m08s | 360 min |
| UI tests | ipad | success | 1h13m58s | 360 min |

- The visionOS SDK check passed: `platform_build_check.py --platform visionos` found `xrsimulator`, built the AppFeature scheme (about 10 minutes) and then the EhPanda scheme (about 6.5 minutes), and ended with "No compiler warning or error in repository code for visionOS." The macOS job passed the same way.
- Timeouts: the longest Platforms job used 19% of its 90 minutes, far from the quarter-of-timeout limit, so the timeout and its test stay (A3 is confirmed by this run).
- Hosted durations of recent successful runs on `develop` for comparison: Test 54 to 84 minutes, Lint 19 to 55 minutes, UI tests (dispatch) about 85 minutes.

### The failed UI tests shard (run 49176597365, attempt 1)

`iphone 2 of 3` failed in its step "Turn Spotlight indexing off" after 10 seconds; every later step was skipped, so no test of the shard ran. The log shows `mdutil -a -i off` printing `Error: unexpected indexing state. kMDConfigSearchLevelTransitioning` for the volume `/System/Volumes/Preboot`, which the step's own rule treats as a failure because the text is not "not supported" (`.github/workflows/ui-tests.yml`, lines 103 to 118). The two other iPhone shards and the iPad job ran the same step and passed. This phase does not touch `ui-tests.yml` (`git diff origin/develop..HEAD -- .github/workflows` lists only `platforms.yml`), and the failure is a runner state (a volume still changing its indexing state), not a test. Nothing was changed in `ui-tests.yml`: widening the step's tolerated errors is a change to the nightly workflow outside this plan. The failed job was rerun (attempt 2): the Spotlight step passed, the shard ran its tests, and it then failed on a real test, `ReaderLiveTextTapUITests.testATapOnAGroupIsTheGroupsAndATapOffItTogglesThePanel` (see "UI tests history").

## UI tests history

Every run is a `workflow_dispatch` of `ui-tests.yml` on the phase branch (the workflow runs from the default branch nightly, so the branch needs a dispatch). Times are UTC.

| Run | Head | Result | What failed | What fixed it |
|---|---|---|---|---|
| 49176597365 (2026-12-13 23:06Z) | `18c0780b8` | build, iphone 1 of 3, iphone 3 of 3, ipad success. `iphone 2 of 3`: attempt 1 failed in its Spotlight step after 10 s (runner-side, above); attempt 2 (rerun) failed | attempt 2: `ReaderLiveTextTapUITests.testATapOnAGroupIsTheGroupsAndATapOffItTogglesThePanel` (51.7 s) failed with "No page is centred on the screen." while the page was still loading on a loaded runner | `3fcdbb386` waits up to 120 s for the reader's page before the tap (the wait ends as soon as the page is found) |
| 49194876161 (2026-12-14 01:55Z) | `3fcdbb386` | build, iphone 1 of 3, iphone 3 of 3, ipad success; `iphone 2 of 3` failed | the same Live Text test again (46.0 s): the test read the page frames in more than one lookup | `8af64f656` reads the Live Text test's page frames from one snapshot |
| 49209721451 (2026-12-14 04:04Z) | `8af64f656` | build and iphone 1, 2 and 3 of 3 success; `ipad` failed | `LandscapePaneUITests.testWideSlideshowRevealsNeighborsAndPreservesSelectionAcrossRotation` (88.4 s): a test timing defect in how the card frames were read | `40d73bb5c` reads the slideshow test's card frames from one snapshot (three local iPad passes of 3) |
| **49230489507** (2026-12-14 06:52Z) | `40d73bb5c` | **success**: build, iphone 1 of 3, 2 of 3, 3 of 3 and ipad all success | none | |

All three fixes change only files under `EhPandaUITests/`; none touches app code or `ui-tests.yml`. The app code of the phase did not change between the failing and the passing run (the commits in between are the three test fixes and one docs commit), and the head's run passes every test, so the failures were test timing on the hosted runner, not a regression of the phase. The passing run is the evidence.

## Hosted parity

The hosted rows of the 21-26 parity table. The Test row was measured on `18c0780b8`; the later Test, Lint and UI tests runs of the head commit `40d73bb5c` are in "Runs on the head commit".

| Run | Baseline (21-01) | Hosted | Status vs baseline |
|---|---|---|---|
| Test on the pushed branch (FeatureTests, iPhone Air, parallel testing off) | local: 2691 passed, 145 skipped, 0 failed; 2705 passed after 21-26 | success: 2704 passed, 145 skipped, 10 expected failures, 0 failed (result bundle of the run, `xcresulttool` summary) | same or better; hosted 2704 + 145 + 10 against local 2705 + 145 + 9, one test counted differently (below) |
| Lint on the pushed branch | `lint_check.py` pass | success in 24m49s | same |
| UI tests, iPhone (3 shards), head `40d73bb5c`, run 49230489507 | 132 passed, 21 skipped, 0 failed | shard 1: 53 tests, 19 skipped, 34 passed; shard 2: 66 tests, 2 skipped, 64 passed; shard 3: 34 tests, 0 skipped, 34 passed; 0 failures. Total 132 passed, 21 skipped, 0 failed (`Executed N tests` lines of each shard's log) | same (the failures on earlier heads are in "UI tests history") |
| UI tests, iPad, head `40d73bb5c`, run 49230489507 | 19 passed, 0 failed | 19 passed, 0 failed, 0 skipped | same |
| Signed marketplace archive and export | local unsigned shape only | success on GitHub (below) | proven |

The one-test difference of the Test row is identified: the same 2859 test cases ran on both sides with 0 failed. `SettingFeatureTests/SettingReducerTests/defaultProfileCreationUsesOriginatingHostAfterSharedHostChanges()` passed locally and was counted as an expected failure on the hosted runner, because its `store.skipInFlightEffects(strict: false)` at `SettingReducerTests.swift:46` recorded "Skipped assertions" when the offline profile request effect was still in flight on the slower runner (the test's own comment says this depends on scheduling). So hosted is 2704 passed + 145 skipped + 10 expected failures against local 2705 + 145 + 9: timing-dependent, not a regression. Evidence: hosted Test run 49176561554 artifact `feature-test-results`, local bundle `.capture/phase-21/21-26/feature-iphone.xcresult`.

No hosted test failed, so no new failure against the baseline appears; the baseline's matrix errors belong to the local snapshot matrix, which no hosted run executes.

## Runs on the head commit

Head `40d73bb5c` of pull request #487, read with `gh pr checks 487` and `gh run view` on 2026-12-14. Every run is on the hosted `xcode-27` runner.

| Workflow | Run | Event | Conclusion | Duration |
|---|---|---|---|---|
| Platforms, `Build macOS` | 49230490728 | push | success | 15m35s |
| Platforms, `Build visionOS` | 49230490728 | push | success | 17m33s |
| Platforms, `Build macOS` | 49230498232 | pull_request | success | 14m33s |
| Platforms, `Build visionOS` | 49230498232 | pull_request | success | 14m52s |
| Lint | 49230490756 | push | success | 28m42s |
| Test | 49230490740 | push | success | 54m27s |
| UI tests | 49230489507 | workflow_dispatch | success | build 17m38s; iphone 1, 2, 3 of 3 about 1h01m to 1h03m each; ipad 1h12m |

Both timeouts stay: the longest Platforms job (17m33s) is 19% of 90 minutes.

## D-21 observation

Pull request: **#487**, `gsd/phase-21-platform-foundation` into `develop`. Head commit `18c0780b8`, which has a push run (49176561624, event `push`) and a skipped run (49176664235, event `pull_request`, conclusion `skipped`). The readings are in `/tmp/ehp-ph21/d21/` (`reading1.*`, then `reading-<timestamp>.txt` and `.json`, each `gh pr checks 487` and `gh pr view 487 --json statusCheckRollup`).

| Reading (2026-12-13 to 2026-12-14) | Push run | `Build macOS` / `Build visionOS` entries |
|---|---|---|
| 23:06:54Z (reading1) | building | push run: pending, IN_PROGRESS (event push). The skipped pull-request entries did not appear yet |
| 23:09:54Z | building | pull_request run: `skipping`, COMPLETED, conclusion SKIPPED. Push run: `pending`, IN_PROGRESS |
| 23:13:05Z | building | the same: skipping next to pending |
| 23:28:24Z | both Build jobs finished | pull_request: skipping, SKIPPED. Push run: `pass`, SUCCESS (16m17s, 17m03s) |
| 23:38:35Z | finished | the same |
| 00:39:29Z | all runs finished | pull_request: skipping, SKIPPED (detailsUrl run 49176664235). Push run: pass, SUCCESS (run 49176561624) |

`gh api repos/.../commits/18c0780b8.../check-runs` lists the same four entries (`filter=latest` and `filter=all` agree): both names twice, one SKIPPED from the pull-request run (created 23:06:53Z) and one from the push run.

What it shows: in every reading the skipped pull-request run is its own entry with state `skipping` and conclusion SKIPPED, never `pass` or SUCCESS, and the push run's entry carried the real state (pending while building, then success). The skipped run never showed either name as passing on its own.

What it does not show: (1) the push run did not fail on this pull request, so the "push run has failed" half of the question was not observed; (2) neither ruleset requires a status check yet (see "Rulesets"), so how the merge gate itself combines a skipped and a pending entry of one name was not observable; the pull request showed `mergeStateStatus` BLOCKED for review reasons only.

## Option C

Plan 21-29 requires exactly one of two ways to hand the check names over; this plan takes option C of the research ("CI gate", point 8): pull requests from a branch of this repository build too, so the `pull_request` run's `Build macOS` and `Build visionOS` are real builds and never a skipped copy.

- The D-21 observation (above) showed the push run deciding the state of each name while the skipped pull-request run stayed listed as skipping. It could not show how the merge gate combines a skipped and a pending entry of one name, because no ruleset requires a check yet, and it never saw the push run fail on a pull request.
- GitHub documents the risk: "A job that is skipped will report its status as Success. It will not prevent a pull request from merging, even if it is a required check" (docs.github.com, pull-requests, reference, status-checks). A skipped copy of a required name could therefore count as passing.
- The owner's answer, 2026-12-14: "option C: yes". Cost accepted: two more builds of about 17 minutes per pull-request update. This replaces D-17's "not built twice" for same-repository pull requests.
- What changed: commit `7e6fb54e3` (`fix(21-29): build pull requests from this repository too (option C)`) removes the job condition from both jobs of `.github/workflows/platforms.yml`, rewrites its header, makes `actions-tool/tests/test_platforms_workflow.py` assert that neither job has an `if:`, and aligns the Platforms rows of `Scripts/visual/README.md`. Triggers (push `**`, dispatch, pull_request), permissions, the job names, the missing path filter, group and skip honoring are unchanged.
- The first option-C runs on this pull request were on `098a02886` (the commit after `7e6fb54e3`): the push run 49187725401 and the `pull_request` run 49187728927 both succeeded (`Build macOS` 14m53s and 15m24s, `Build visionOS` 16m25s and 20m47s). Every later head is green the same way: on `3fcdbb386` (push run 49194872036, pull_request run 49194882139), on `8af64f656` (49209722031, 49209730571) and on the head `40d73bb5c` (push run 49230490728 and `pull_request` run 49230498232, both with `Build macOS` and `Build visionOS` success). `gh pr checks 487` lists each name twice, both `pass`, and no entry is skipped.

## Rulesets

The names required on the `develop` and `main` rulesets are exactly `Build macOS` and `Build visionOS`. **The owner applied the edit on 2026-12-14**, after the first green option-C run on this pull request (the rulesets were updated at 01:30Z, 09:30 +08:00, two minutes after the `pull_request` run 49187728927 finished). The owner edits rulesets; no plan did (D-05).

Read back with `gh api repos/EhPanda-Team/EhPanda/rulesets/<id>` on 2026-12-14 (allowed, no hint lines):

| Ruleset | Id | Enforcement | Target | Rules | Required status checks |
|---|---|---|---|---|---|
| develop branch | 27032783 | active | `refs/heads/develop` | deletion, non_fast_forward, required_signatures, pull_request, required_status_checks | `Build macOS`, `Build visionOS` |
| main branch | 822192 | active | `refs/heads/main` | deletion, non_fast_forward, pull_request, required_signatures, required_status_checks | `Build macOS`, `Build visionOS` |

The checks are now required. Both entries of each name on pull request #487 pass on the head commit (see "Runs on the head commit"). No ruleset was edited by this plan, and nothing in this record changed one.

## Signed marketplace check

Run **49176853830**, `AltStore PAL upload`, event `workflow_dispatch`, branch `gsd/phase-21-platform-foundation`, head `18c0780b8`, `submit` off. It waited for the owner's approval of the `app-marketplace` environment (job started 23:31:11Z), then ended **success** at 23:48:35Z after 17m24s of job time.

| Step | Conclusion |
|---|---|
| Xcode archive | success |
| Verify analytics credentials, Verify crash reporting DSN | success |
| **Verify marketplace build** | **success** |
| **Export .ipa file** | **success** |
| Upload to App Store Connect | success (one build uploaded, not submitted) |
| Wait for the build, Ensure the notarization version, Fill What's New, Attach the build, Submit for notarization | skipped (submit off) |

The signed release path (bundle identifiers, share extension, channel and signature checks) is proven on GitHub.

## Simulators

**None deleted.** The four simulators 21-01 lists (`EhPanda iPhone Air`, `EhPanda iPad Pro 11-inch (M5)`, `EhPanda Visual iPhone Air`, `EhPanda Visual iPad Pro 11-inch (M5)`) each exist exactly once, but Task 8 stops for two reasons found before any delete:

- `Scripts/visual/README.md` tells contributors to use them by name for later work: "the `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` simulators, found by exact name" (the `--device` option), the advisory command with both names, and "Create them once" with `xcrun simctl create` for the two visual simulators.
- `EhPanda iPad Pro 11-inch (M5)` was Booted at the check, so some process may use it; another project's `xcodebuild` was also running on the host.

Every simulator is untouched. The four are kept as the documented defaults that `Scripts/visual/README.md` names (the developer's call).

## Task Commits

1. **Task 1: Platforms workflow, shape test, README** - `18c0780b8` (feat)
2. **Option C: build pull requests from this repository too** - `7e6fb54e3` (fix)
3. **Task 3 follow-up: wait for the reader's page before the Live Text tap** - `3fcdbb386` (test)
4. **Task 3 follow-up: read the Live Text test's page frames from one snapshot** - `8af64f656` (test)
5. **Task 3 follow-up: read the slideshow test's card frames from one snapshot** - `40d73bb5c` (test)
6. **Tasks 3 to 8: records** - this summary and the STATE update (docs)

## Deviations from Plan

- Task 8 was not run (see "Simulators"): the plan's "Simulators deleted" list does not exist, because the four simulators are the documented defaults of `Scripts/visual/README.md`.
- Three test-only commits changed `EhPandaUITests/ReaderLiveTextTapUITests.swift` and `EhPandaUITests/LandscapePaneUITests.swift`, which the plan's `files_modified` does not list. Task 3 asks to fix a failing hosted job's cause locally and prove it; the three fixes follow that rule (see "UI tests history").

## Issues Encountered

- UI tests shard `iphone 2 of 3`: `mdutil` state error on a runner volume, described above (a rerun passed that step).
- Two UI tests failed on the hosted runner for test timing (Live Text tap on the iPhone, slideshow rotation on the iPad); each was fixed in the test and the head is green (see "UI tests history").
- The readings of the pull request checks could not see the merge gate (no required check existed then); option C removes the need to see it.

## Open items

1. Simulators: the four simulators stay as the documented defaults that `Scripts/visual/README.md` names; the owner may still delete them later (Task 8 of the plan).
2. Nothing else for this plan: the rulesets are applied, the hosted runs of the head commit are green and the signed marketplace run succeeded.
