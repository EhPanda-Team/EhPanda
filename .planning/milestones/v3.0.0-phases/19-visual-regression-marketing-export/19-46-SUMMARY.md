---
phase: 19-visual-regression-marketing-export
plan: "46"
subsystem: verification
tags: [phase-gate, hosted-proof, ui-tests, security-records, validation-map]

requires:
  - phase: 19-36
    provides: "the policy tests on the iPad"
  - phase: 19-37
    provides: "the text-measurement calibration"
  - phase: 19-45
    provides: "the README, the AGENTS.md rule and the amended V-1 search"
provides:
  - "the amended phase gate run locally, one `xcodebuild` at a time, with its results table in 19-VALIDATION.md"
  - "two hosted runs of the nightly UI tests from `ci/ui-tests`, both red, recorded with their evidence"
  - "19-SECURITY.md closed out for the amended phase and the Phase 20 gate record's banner"
  - "the amended Per-Task Verification Map (19-32 to 19-47)"
affects: [19-47]

actuals:
  tasks: 3
  commits: 10

plan_head_before: 03e4fb220
plan_head_after: 13173d34c

key-files:
  modified:
    - .planning/phases/19-visual-regression-marketing-export/19-VALIDATION.md
    - .planning/phases/19-visual-regression-marketing-export/19-SECURITY.md
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-11-GATE.md

key-decisions:
  - "No requirement is marked complete: V-11, the hosted proof, is not met, and CAP-17-02, CAP-17-03 and CAP-17-06 rest on it (see Requirements)."
  - "The local rechecks of the three hosted failures are recorded as rechecks, never as a replacement for the hosted result."

requirements-completed: []
status: partial
---

# Phase 19 Plan 46: The phase gate, the hosted proof and the closing records Summary

**The local gate is green except the live check, which is held. The hosted proof of the nightly's iPad leg is not met: it ran twice from `ci/ui-tests` and ended red both times, so V-11 stays open and is the owner's call. The security, Phase 20 and validation records are closed out.**

## What was done, by task

- **Task 1** (local gate): the six script directories, `FeatureTests` on the iPhone, `UITests` on the iPhone, `UITests-iPad` on the iPad, lint, the Release scan and the V-1 search, recorded in the "Phase gate results (19-46 Task 1 ...)" table of 19-VALIDATION.md (`eb4ad29f0`). The gate was red three times before it was green and the table lists every red run. Seven Rule-1 fixes outside `files_modified`, each found by the gate: `84506995b`, `3f3c0b24a`, `580c85e55`, `fdd78a80b`, `9fe057573`, `f065ec30e`, `503317129` (details in 19-VALIDATION.md note 1).
- **Task 2** (checkpoint, hosted proof): see "Hosted proof" below. Result: not met.
- **Task 3** (records): `6035d646b`. 19-SECURITY.md closes T-19-25, T-19-26 and T-19-27, retires the gate's threats, registers T-19-68 to T-19-88, `accepted_deferred: 0`; `20-11-GATE.md` banner updated; the Per-Task Verification Map has 44 rows (19-35, 19-39, 19-40 and 19-41 have two tasks each, so the plan's count of 46 is a miscount). `nyquist_compliant: true` (every row names a V-row and an automated command; it does not say every row is green); `wave_0_complete` stays `false` because the last Wave 0 box (measurements: no record holds the 144-case pin runtime or a full-page seconds per picture) has no record.
- After Task 3: `13173d34c` records the second hosted run and the local rechecks in 19-VALIDATION.md (map row 19-46-02, two table rows, note 4).

## Hosted proof (Task 2)

| Run | Head | Result |
|-----|------|--------|
| UI tests 46686541388 (2026-12-02) | `eb4ad29f0` | `build` success; `ipad` failure, 10 passed and 9 failed; `iphone` cancelled at 1h19m. The same push started `Test` 46686540699 and `Lint` 46686541697, both failed. Diagnosis (read-only): `.capture/agent-work/phase19-46/ci/diagnosis.md`, summarised in 19-VALIDATION.md note 6. The branch was deleted afterwards. |
| UI tests 47319439408 (2026-12-04), serial, `ci/ui-tests` | `d17606b9f` | `build` success (10:49Z to 11:09Z). `ipad` job 145005547242: failure after 65 minutes, 18 passed, 1 failed (`NativeVisualPolicyUITests/testLiveTextSizeRouteReachesEverySize()`, 274 s, with the runner at load 330 to 475, SimRenderServer 1.5 to 1.7 GB). `iphone` job 145005547236: finished 13:57Z after 2.6 hours: 145 executed, 128 passed, 2 failed, 21 skipped (12 local-only, 9 owned by the `UITests-iPad` plan). Failed: `AccessibilityAuditUITests/testDateSeekSheetAudit` ("Test crashed with signal term") and `AccessibilityAuditUITests/testLaboratorySettingAudit` ("Failed to terminate app.ehpanda"). Runner readings per minute: load 300 to 430, CPU idle 0%, memory free 34 to 53%, swap 0, SimRenderServer up to 1947M. |
| Test 47327495808 (`main`, `5f12d44d7`) and 47327637767 (`develop`, `661b1c8c8`), 2026-12-04 | | both failed at 13:37Z and 13:45Z with "The hosted runner lost communication with the server"; the logs stop mid-build; no test ran. They say nothing about the tests. |

The runs 46686541388 and 47319439408 changed the picture: the serial setting (quick tasks 261202-sr1 and 261204-qfp) took the iPad leg from 9 failures to 1 and the iPhone leg from "cancelled" to a finished run with 2 failures, but neither leg ended green. Nine of the ten policy tests passed on the iPad leg of the second run.

## Local rechecks of the three failed tests (2026-12-04)

Each was run once, with `-only-testing`, Xcode 27.2, iOS 27.2, `-collect-test-diagnostics never`, one `xcodebuild` at a time, started only when `pgrep -x xcodebuild` printed nothing (the Mac was shared; the wait was 7, 2 and 6 one-minute polls). Simulators: `EhPanda iPhone Air (phase19)` and `EhPanda iPad Pro 11-inch (M5) (phase19)`, booted and set to Large first, not erased.

| Test | Plan, simulator | Result | Bundle |
|------|-----------------|--------|--------|
| `AccessibilityAuditUITests/testDateSeekSheetAudit()` | `UITests`, iPhone | passed, 1 of 1, 110 s | `.capture/agent-work/phase19-46/recheck-dateseek.xcresult` |
| `AccessibilityAuditUITests/testLaboratorySettingAudit()` | `UITests`, iPhone | passed, 1 of 1, 63 s | `.capture/agent-work/phase19-46/recheck-labsetting.xcresult` |
| `NativeVisualPolicyUITests/testLiveTextSizeRouteReachesEverySize()` | `UITests-iPad`, iPad | passed, 1 of 1, 295 s | `.capture/agent-work/phase19-46/recheck-livetext-pad.xcresult` |

Meaning: none of the three fails locally, alone, on a free host, so the hosted failures show no defect in the code under test. That is evidence for hosted load (the runner's CPU idle was 0% and the load 300 to 475 while they failed; the iPad failure came with memory pressure), not proof. A single-test pass does not exercise the whole-plan conditions in which they failed, and the hosted failures remain failures.

## Acceptance criteria

| Criterion | Status |
|-----------|--------|
| Task 1: V-5, V-6, V-9 (full iPad plan), V-20 to V-24 green locally and recorded | met |
| Task 1: V-19 green | **not met**: the latest scheduled live check on `main` (46576096907, 2026-12-01) failed in its test step; held, recorded in 19-VALIDATION.md; no workflow was dispatched; the next scheduled run decides |
| Task 1: V-1 prints nothing outside `.planning` and `.capture` | met |
| Task 2: V-11, the iPad leg ran the policy tests and ended green from the branch, or the owner's refusal is recorded | **not met**: ended red twice; no refusal exists |
| Task 2: no other push was made; the remote branch is gone afterwards | **not met at this moment**: `ci/ui-tests` holds `d17606b9f` (`git ls-remote origin ci/ui-tests`); this run was told not to delete it. The plan named one push and one deletion; the second push (`d17606b9f`) is outside what this plan's record shows the owner approving, so the owner must confirm it |
| Task 3: records no longer assume the gate; flags true only where proven | met (`wave_0_complete: false` with its reason) |
| Plan verification: the hosted iPad leg is green or the owner's refusal is recorded | **not met** |

## Deviations from Plan

- **Rule-1 fixes** to seven files outside `files_modified` (listed above), each found by the gate and recorded in 19-VALIDATION.md note 1.
- **A second hosted run** from `ci/ui-tests` at `d17606b9f`, after the quick tasks 261202-sr1 and 261204-qfp changed the UI tests workflow; the plan names one push. It was not made in this run; the sources record it only as run 47319439408.
- **A rerun after a failure.** The plan says a failed test is not rerun to get a pass. The three local rechecks were run once each, on request, as diagnosis; they are not counted as a pass of the hosted proof and V-11 is not changed by them.
- **`requirements-completed` is empty** although the template says to copy the plan's list: V-11 is unmet.

## Open items for the owner

1. **V-11.** Decide how to close it: accept a hosted result with the known load failures, change the workflow again, or move the iPad policy proof off the hosted runner. Not decided here.
2. **The two iPhone failures** (`testDateSeekSheetAudit`, `testLaboratorySettingAudit`) and the iPad `testLiveTextSizeRouteReachesEverySize` are not diagnosed beyond "hosted load"; decide whether hosted stability becomes its own plan.
3. **`ci/ui-tests` is ready to delete** (`git push origin --delete ci/ui-tests`, owner's go-ahead for that deletion); this run did not touch it. The plan's "branch is gone" criterion stays unmet until it is deleted.
4. **The second push** of `d17606b9f` to `ci/ui-tests`: confirm it was authorised.
5. **V-19**: the live check is held; the next scheduled run decides.
6. **`Test` on `main` and `develop`** died with a lost runner connection on 2026-12-04; they need a rerun (a remote action, not taken).
7. **Lint**: the hosted verdict on this phase's lint fixes is unknown while `TallPictureProbeTests` is not confirmed on a hosted runner after `57061a9e2` ("skip the probe's tests where text cannot be read"); this run did not check it.
8. **Wave 0**: the measurements box stays open (no record of the 144-case pin runtime).

## Requirements

VIS-18-01, CAP-17-02, CAP-17-03 and CAP-17-06 are left pending; `requirements mark-complete` was not run.

## Auth gates

None. No push, deletion, dispatch or other remote write was made in this run (reads with `gh` from `/tmp` only).

## Known Stubs

None.

## Threat Flags

None new. T-19-87 holds: this run made no push and no deletion. T-19-88 holds: `wave_0_complete` was not set true without proof.

## Self-Check: PARTIAL

Task 1 and Task 3 commits are in the history, signed (`G`) with +08:00 dates; Task 2's hosted criterion and V-19 are not met, as listed above.
