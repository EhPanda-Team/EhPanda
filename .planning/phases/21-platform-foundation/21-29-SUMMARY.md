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

affects: []
actuals:
  tokens: 0
  tasks: 8
  commits: 3
key-files:
  created:
    - .github/workflows/platforms.yml
    - actions-tool/tests/test_platforms_workflow.py
  modified:
    - Scripts/visual/README.md

key-decisions:
  - "Both Platforms jobs keep their 90 minute timeout: the first hosted runs took 16 and 17 minutes"
  - "Option C (owner's answer 2026-12-14): neither Platforms job has a condition, so a pull request from a branch of this repository builds twice and no copy of a required check is skipped (see Option C)"
  - "No simulator is deleted: they stay as the documented defaults that Scripts/visual/README.md names, and one is booted"

requirements-completed: []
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
        ref: "Test 49176561554 success; Lint 49176561555 success; UI tests 49176597365 failure on one shard that never started its tests (a runner-side step failure), the other four jobs pass with the baseline counts"
        status: partial
    human_judgment: true
    rationale: "UI tests shard 'iphone 2 of 3' needs a rerun to complete the hosted row; the rerun is requested (run 49176597365 attempt 2)"
  - id: D3
    description: "The signed marketplace archive and export run on GitHub"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "AltStore PAL upload run 49176853830 on the phase branch, submit off: success; Verify marketplace build and Export .ipa file both success"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-14
status: partial
---

# Phase 21 Plan 29: The Platforms workflow, the first hosted run and the hand-over

**Both Platforms jobs are green on the hosted runner (16 and 17 minutes), Test and Lint pass, and the signed marketplace run succeeded. The owner chose option C, so every pull request now builds; its first run on this pull request is pending. One UI tests shard failed to start for a runner-side reason and its rerun is requested; the ruleset edit waits for the option-C run, and the simulators are not deleted.**

## Accomplishments

- Task 1 (`18c0780b8`): `.github/workflows/platforms.yml` with the jobs `Build macOS` and `Build visionOS`, `actions-tool/tests/test_platforms_workflow.py` and the README rows.
- Task 2 (owner's answer, 2026-12-14): push the phase branch: yes; open a pull request into `develop` after the push: yes; run the signed marketplace check now.
- Tasks 3 to 5, 7: the first hosted run, the D-21 observation, the check-name hand-over and the signed marketplace record, below.
- Task 6 (the ruleset edit) is the owner's and is pending (see "Option C" and "Rulesets"); Task 8 is not done (see "Simulators").
- Option C (owner's answer 2026-12-14): the commit of the Platforms condition removal, below.

## Task 2 facts

- Pushed branch `gsd/phase-21-platform-foundation`, commit `18c0780b8e5dbdbdc15dbcd612b59d4e02c796c8`.
- Push runs of that commit: Platforms 49176561624, Lint 49176561555, Test 49176561554. UI tests dispatched: run 49176597365.
- Pull request #487 into `develop`, opened 2026-12-13T23:06Z, while the push run was building.
- Signed marketplace check: `AltStore PAL upload` (`marketplace-upload.yml`) dispatched on the phase branch with submit off: run 49176853830.
- No `gh` or `git` call of this plan was refused. `gh` prints an access hint on stderr when a run or a check is still pending; reading works with the default `gh`. The branch-protection endpoint answered 403 (not needed: the rulesets endpoint is readable).

## First hosted run

Commit `18c0780b8`, every run on the hosted `xcode-27` runner with Xcode 27.2 (27B52).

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

### The failed UI tests shard

`iphone 2 of 3` failed in its step "Turn Spotlight indexing off" after 10 seconds; every later step was skipped, so no test of the shard ran. The log shows `mdutil -a -i off` printing `Error: unexpected indexing state. kMDConfigSearchLevelTransitioning` for the volume `/System/Volumes/Preboot`, which the step's own rule treats as a failure because the text is not "not supported" (`.github/workflows/ui-tests.yml`, lines 103 to 118). The two other iPhone shards and the iPad job ran the same step and passed. This phase does not touch `ui-tests.yml` (`git diff origin/develop..HEAD -- .github/workflows` lists only `platforms.yml`), and the failure is a runner state (a volume still changing its indexing state), not a test. Nothing was fixed or rerun: a rerun is a hosted write, and widening the step's tolerated errors is a change to the nightly workflow outside this plan. A rerun of the failed job (run 49176597365 attempt 2) is requested; its result closes the hosted iPhone row.

## Hosted parity

The hosted rows of the 21-26 parity table:

| Run | Baseline (21-01) | Hosted, commit `18c0780b8` | Status vs baseline |
|---|---|---|---|
| Test on the pushed branch (FeatureTests, iPhone Air, parallel testing off) | local: 2691 passed, 145 skipped, 0 failed; 2705 passed after 21-26 | success: 2704 passed, 145 skipped, 10 expected failures, 0 failed (result bundle of the run, `xcresulttool` summary) | same or better; hosted 2704 + 145 + 10 against local 2705 + 145 + 9, one test counted differently (below) |
| Lint on the pushed branch | `lint_check.py` pass | success in 24m49s | same |
| UI tests, iPhone (3 shards) | 132 passed, 21 skipped, 0 failed | shard 1: 34 passed, 19 skipped; shard 3: 34 passed, 0 skipped; shard 2 never started its tests (runner step failure above); no failed test. The two finished shards plus the missing shard make up 132 only if shard 2 holds 64 passed and 2 skipped, which is not measured | **incomplete**: no regression seen; rerun requested (run 49176597365 attempt 2) |
| UI tests, iPad | 19 passed, 0 failed | 19 passed, 0 failed, 0 skipped | same |
| Signed marketplace archive and export | local unsigned shape only | success on GitHub (below) | proven |

The one-test difference of the Test row is identified: the same 2859 test cases ran on both sides with 0 failed. `SettingFeatureTests/SettingReducerTests/defaultProfileCreationUsesOriginatingHostAfterSharedHostChanges()` passed locally and was counted as an expected failure on the hosted runner, because its `store.skipInFlightEffects(strict: false)` at `SettingReducerTests.swift:46` recorded "Skipped assertions" when the offline profile request effect was still in flight on the slower runner (the test's own comment says this depends on scheduling). So hosted is 2704 passed + 145 skipped + 10 expected failures against local 2705 + 145 + 9: timing-dependent, not a regression. Evidence: hosted Test run 49176561554 artifact `feature-test-results`, local bundle `.capture/phase-21/21-26/feature-iphone.xcresult`.

No hosted test failed, so no new failure against the baseline appears; the baseline's matrix errors belong to the local snapshot matrix, which no hosted run executes.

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
- Pending: the first option-C run on this pull request (a push run and a `pull_request` run, each with a running `Build macOS` and `Build visionOS`). The plan stays `partial` until it is green.

## Rulesets

The names to require on the `develop` and `main` rulesets are exactly `Build macOS` and `Build visionOS`. They go on both rulesets after the first green option-C run on this pull request. The owner edits rulesets; no plan does (D-05). Status: **pending the owner's edit**. Until then, the checks are **not required**.

Read with `gh api repos/EhPanda-Team/EhPanda/rulesets` (allowed, no hint lines) and each ruleset by id, on 2026-12-14:

| Ruleset | Id | Enforcement | Target | Rules |
|---|---|---|---|---|
| develop branch | 27032783 | active | `refs/heads/develop` | deletion, non_fast_forward, required_signatures, pull_request (1 approving review, code owner review, last push approval, thread resolution) |
| main branch | 822192 | active | `refs/heads/main` | deletion, non_fast_forward, pull_request (same parameters), required_signatures |

Neither ruleset has a `required_status_checks` rule today. No ruleset was edited by this plan.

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
3. **Tasks 3 to 8: records** - this summary and the STATE update (docs)

## Deviations from Plan

- Task 8 was not run (see "Simulators"). Task 6 stays open for the owner.
- The UI tests row of the hosted parity is incomplete because of the runner-side shard failure; no code was changed for it.

## Issues Encountered

- UI tests shard `iphone 2 of 3`: `mdutil` state error on a runner volume, described above.
- The readings of the pull request checks could not see the merge gate (no required check exists yet); option C removes the need to see it.

## Needs the owner

1. The ruleset edit: add `Build macOS` and `Build visionOS` to the `develop` and `main` rulesets after the first green option-C run on this pull request.
2. Nothing else: the rerun of the failed UI tests job is requested (run 49176597365 attempt 2), and the four simulators stay as the documented defaults.
