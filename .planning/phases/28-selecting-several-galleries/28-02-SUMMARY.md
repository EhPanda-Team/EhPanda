---
phase: 28-selecting-several-galleries
plan: "02"
subsystem: downloads
tags: [downloads, selection, batch-actions, tca, toast, macos, ios]

requires:
  - phase: 24-gallery-list-row-actions
    provides: "The toast and diagnostics form that a refused row action already uses"
provides:
  - "DownloadClient.pause and DownloadClient.resume, which check the status inside the download actor"
  - "pauseDownloads, resumeDownloads and a delete result that names deleted and failed downloads in DownloadsReducer"
  - "The eight Downloads strings of the phase"
affects: [28-04, 28-07, 28-08, 28-09]

tech-stack:
  added: []
  patterns:
    - "A batch calls the client once per download, one after another, and ends in one done action that carries its failures"
    - "A batch pause or delete takes the queued downloads first and the active one last, so no selected download is started on the way"

key-files:
  created:
    - AppPackage/Tests/DownloadsFeatureTests/DownloadExplicitPauseResumeTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsBatchActionTests.swift
  modified:
    - AppPackage/Sources/DownloadClient/DownloadClient.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+PublicAPI.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+WholesaleAbsenceEvidence.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
    - AppPackage/Sources/DownloadsFeature/AppError+ActionFailureToast.swift
    - AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Tests/AppFeatureTests/UITestStubTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadManifestSSOTInvariantTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsSelectionTests.swift

key-decisions:
  - "The batch failure toast keeps the standard error title, its message is the count, and a tap opens the diagnostics of the first failure (action, reason, and the gallery ID only when a single download failed)"
  - "DownloadsView changed too, although the plan did not list it, so that a tap on the toast opens those diagnostics on iOS and in the error window on macOS"
  - "Batch analytics: paused for the active download, resumed for a paused one, retried for a failed one; pausing a queued download reports nothing"
  - "One download deleted from the selection gets the singular of the batch confirmation; the row's own delete keeps its dialog"

requirements-completed: []

coverage:
  - id: D1
    description: "Explicit pause and resume: neither can do the other's work, whatever the status became in between"
    requirement: "SELECT-06"
    verification:
      - kind: unit
        ref: "AppPackage/Tests/DownloadsFeatureTests/DownloadExplicitPauseResumeTests.swift"
        status: pass
    human_judgment: false
  - id: D2
    description: "Batch pause and resume act only on the downloads they apply to, and pause starts no selected download"
    requirement: "SELECT-06"
    verification:
      - kind: unit
        ref: "AppPackage/Tests/DownloadsFeatureTests/DownloadsBatchActionTests.swift"
        status: pass
    human_judgment: false
  - id: D3
    description: "Batch delete with a confirmation that states the count, keeping the failed downloads selected"
    requirement: "SELECT-05"
    verification:
      - kind: unit
        ref: "AppPackage/Tests/DownloadsFeatureTests/DownloadsBatchActionTests.swift, DownloadsSelectionTests.swift"
        status: pass
    human_judgment: true
    rationale: "The confirmation has not been seen on screen, and the live check of the row's own dialog was not run"
  - id: D4
    description: "One persistent toast per failed batch, which opens diagnostics"
    requirement: "SELECT-05"
    verification:
      - kind: unit
        ref: "AppPackage/Tests/DownloadsFeatureTests/DownloadsBatchActionTests.swift"
        status: pass
    human_judgment: true
    rationale: "The toast and the diagnostics it opens have not been seen on screen"

completed: 2026-12-31
status: complete
---

# Phase 28 Plan 02: Batch Pause, Resume and Delete Summary

**Downloads has a pause that only pauses, a resume that only resumes, and batch actions that report their failures once. This is the logic half of SELECT-05 and SELECT-06; plans 28-04 and 28-07 build the views, so both requirements stay pending.**

## Task Commits

1. **Task 1: Explicit pause and resume in the download client** - `712477762` (feat)
2. **Task 2: Batch pause, resume and delete with one result each** - `04c7549b2` (feat)

The work starts from `c40af6455`.

## Accomplishments

- `DownloadClient.pause` acts only on an active or queued download, and `DownloadClient.resume` only on a paused or failed one. Both read the status inside the download actor. A failed download resumes as a retry with the mode its error asks for. A download with a newer version is refused by both. `togglePause` behaves as before.
- The forced refusal of the UI tests covers all three endpoints.
- `pauseDownloads` and `resumeDownloads` replace the batch toggle. The macOS batch menu calls them. Its order and Resume for failed downloads are left to 28-07.
- Batch delete states the count in title, message and action. It calls only active and queued downloads active. Deleted downloads leave the selection and failed ones stay.
- A batch that fails in part or in whole shows one persistent toast with the number that failed, and one error haptic.
- The eight Downloads strings are copied unchanged from `28-STRINGS.json`.

## Finding

Pausing or deleting the active download starts the next queued one at once (`delete(gid:)` ends in `scheduleNextIfNeeded()`). Both batches therefore take the queued downloads first and the active one last. Tests with the real download coordinator cover pause and delete.

## Test Results

Task 1 was tested before its commit: ten suites passed with 120 tests (236 runs with parameters), 0 failed, 1 expected failure.

The final runs tested the tree that `04c7549b2` holds:

| Run | Scope | Result |
| --- | --- | --- |
| iOS (`FeatureTests`, iPhone Air simulator, iOS 27.3) | `DownloadsFeatureTests` and three source checks of `AppToolsTests` (Reduce Motion gating, pointer hover, site filter exclusion) | Build succeeded, 608 passed, 6 expected failures, 0 failed |
| macOS (`FeatureTests-macOS`, unsigned) | `DownloadsFeatureTests` | Build succeeded, 596 passed, 6 expected failures, 0 failed |

The expected failures are the `withKnownIssue` tests of `DownloadsFeatureTests`, six test functions that exist unchanged at `c40af6455`: one each in `DownloadContinuedSessionTests`, `DownloadContinuedSessionBasisTests` and `DownloadOwnershipConvergenceTests`, and three in `DownloadProgressSeriesGuardTests`. This plan adds and removes no known issue. The list is taken from the source.

SwiftLint, the app storage isolation check, `check_repo.py`, `check_catalogs.py` (26 catalogs, 1,348 keys) and the plan's string check passed.

## Deviations from Plan

- `DownloadsView.swift` is not in the plan's file list. It changed so that a tap on the failure toast opens the diagnostics.
- One expectation in `DownloadsSelectionTests` changed with the new delete order. No expectation of a `togglePause` test changed.

## Issues Encountered

The first test builds failed on a missing `import BackgroundProcessingClient` in a new test file (`MemberImportVisibility`). The import was added and the final runs passed.

## Live Comparisons

None. No picture was taken and nothing was compared with a board.

- Board `Downloads-BatchDelete-Confirmation-iPhone` was used for wording and cases only. The several-downloads dialog gets its live check in 28-04 and 28-07, where it can be opened.

## Not Verified

- The plan's human check, deleting one download through its row menu on the iPhone simulator, was not run. The row's dialog code is unchanged.
- The batch confirmation, the failure toast and its diagnostics have not been seen on iOS or macOS. The macOS batch menu was not exercised.
- No visionOS build was run.
- The final runs did not include `AppFeatureTests`, where `UITestStubTests` gained a test. The record of the Task 1 run does not name its suites, so this summary does not claim that test ran.
- The new tests were not seen failing before the code existed.

## Known Limits

- The batch order comes from the statuses the list shows. If the active download finishes by itself during a batch, a selected queued one may start for a moment.
- If deleting a selected queued download fails, it stays queued and can start once the active one is deleted.
- `DownloadsReducer.swift` has 900 lines against a limit of 1,000, and 28-04 and 28-07 add to it.

## Next Phase Readiness

28-04 and 28-07 can show these actions without changing the client.
