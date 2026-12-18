---
phase: 23-reader-improvements
plan: "01"
type: execute
subsystem: reading-history
tags: [reader, history, reducer, tca, swift-testing, cross-platform]
requires: []
provides:
  - ReadingReducer.recordGalleryOpen(_:at:) guarded by isValidGID
  - Single-seam history recording in ReadingReducer.Action.onPresented sharing one openDate with sessionStartDate
  - ReadingHistoryOpenTests covering fresh open, stale bump, preserved readingProgress and isWebtoon, invalid gid / empty token guards, and local manifest sources
  - GalleryReadingHistoryTests and DownloadsReducerReadingDismissTests coverage across direct cover, inline preview thumbnail, Previews grid thumbnail, and Downloads opens
affects: [23-02]
actuals:
  tokens: 0
  tasks: 3
  commits: 3
key-files:
  created:
    - AppPackage/Tests/ReadingFeatureTests/ReadingHistoryOpenTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryReadingHistoryTests.swift
    - .planning/phases/23-reader-improvements/23-01-SUMMARY.md
  modified:
    - AppPackage/Sources/ReadingFeature/ReadingReducer+Session.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsReducerReadingDismissTests.swift
key-decisions:
  - "Recorded gallery opens solely inside ReadingReducer.Action.onPresented so all five reader presentation sites share one convergence seam without altering GalleryHistory+Operations.swift or PreviewsReducer.swift"
  - "Captured date.now once as openDate in ReadingReducer.Action.onPresented and passed it to both recordGalleryOpen and sessionStartDate so timestamp semantics stay single-shot"
  - "Updated .planning/config.json locally to target platform=iOS Simulator,name=EhPanda iPhone Air,OS=27.3 without committing it, because .planning/config.json is ignored by .gitignore line 17"
requirements-completed: [READER-01]
coverage:
  - id: T1-pre-fix-trace
    description: "Pre-fix and post-fix trace across fresh and stale galleries for cover tap, inline preview thumbnail, Previews grid thumbnail, and Downloads open (vs Read button baseline)"
    requirement: READER-01
    verification:
      - kind: reducer-trace
        ref: "EhPanda iPhone Air (iOS 27.3) simulator offline reducer runs (.capture/phase-23/23-01-red.log and 23-02-ios-tests.log)"
        status: pass
    human_judgment: true
  - id: T2-record-gallery-open
    description: "ReadingReducer.Action.onPresented records valid gallery opens once per presentation, bumping stale entries while preserving readingProgress and isWebtoon, and rejecting invalid gid or new tokenless entries"
    requirement: READER-01
    verification:
      - kind: unit-test
        ref: "ReadingFeatureTests/ReadingHistoryOpenTests (4 passed)"
        status: pass
    human_judgment: false
  - id: T3-entry-point-integration
    description: "Direct cover open, inline preview thumbnail open, Previews grid thumbnail open, and Downloads open all record/bump the gallery immediately on presentation and preserve selected/saved page"
    requirement: READER-01
    verification:
      - kind: integration-test
        ref: "GalleryFeatureTests/GalleryReadingHistoryTests (3 passed), DownloadsFeatureTests/DownloadsReducerReadingDismissTests (2 passed)"
        status: pass
    human_judgment: false
completed: 2026-12-18
status: complete
---

# Phase 23 Plan 01: Record Gallery Opens on Reader Presentation

**All thumbnail-initiated and direct reader opens now record the gallery in `@Shared(.galleryHistory)` immediately on presentation through the single convergence seam `ReadingReducer.Action.onPresented`.**

## Pre-Fix and Post-Fix Trace

**Environment caveat:** Both the pre-fix and post-fix traces ran on the `EhPanda iPhone Air` (iOS 27.3) simulator via offline reducer tests using bundled/synthetic fixtures rather than on a physical device, because the physical device was unavailable for this run. Physical-device verification remains for the owner's device check.

Before editing any production Swift code, running the new test suites against unmodified sources confirmed that `GalleryReducer.handleOnPresented` -> `.saveGalleryHistory` was the only caller of `recordGalleryOpen(gid:token:date:)`:

| Entry path | Fresh gallery before fix | Stale gallery before fix (buried behind newer gid) | Token on presentation | After fix |
| --- | --- | --- | --- | --- |
| List/grid cover tap (`GalleryReadingReducer`) | Not inserted (FAIL: empty history on `.onPresented`) | Stayed buried at index 1 with old `lastOpenDate` (FAIL) | Non-empty (`tok42`) | Inserted / bumped to index 0 with updated `lastOpenDate`; saved `readingProgress == 6` preserved (PASS) |
| Inline preview thumbnail (`GalleryView` -> `GalleryReducer`) | Inserted only via `updateReadingProgress` (if detail not already recorded) | Stayed buried at index 1 with old `lastOpenDate` (FAIL; `updateReadingProgress` updates in place) | Non-empty (`tok42`) | Bumped to index 0 with updated `lastOpenDate`; selected `readingProgress == 5` preserved (PASS) |
| Previews grid thumbnail (`PreviewsView` -> `PreviewsReducer`) | Inserted only via `updateReadingProgress` | Stayed buried at index 1 with old `lastOpenDate` (FAIL; `updateReadingProgress` updates in place) | Non-empty (`tok42`) | Bumped to index 0 with updated `lastOpenDate`; selected `readingProgress == 8` preserved (PASS) |
| Downloads open (`DownloadsReducer`) | Not inserted (FAIL via `ReadingReducer.onPresented` local source) | Stayed buried at index 1 with old `lastOpenDate` (FAIL) | Non-empty (`tok42`) | Bumped to index 0 with updated `lastOpenDate`; saved `readingProgress == 4` preserved (PASS) |
| Read button baseline (`GalleryView` -> `GalleryReducer`) | Recorded when Gallery Detail presented via `.saveGalleryHistory` | Stayed buried after detail open unless detail re-presented | Non-empty | Bumped on `.onPresented` identically to other entry points |

## Outcome

- **Task 1 (local config, uncommitted):** Updated `workflow.test_command` in `.planning/config.json` from the stale simulator ID to `platform=iOS Simulator,name=EhPanda iPhone Air,OS=27.3` (no raw simulator ID). Not committed because `.planning/config.json` is listed in `.gitignore` line 17.
- **Task 2 (`0973fe186`):** Added `ReadingHistoryOpenTests.swift` (verified RED first: 3 of 4 new tests failed before the fix; the invalid-gid/tokenless guard test passed as expected), added `recordGalleryOpen(_:at:)` guarded by `state.gallery.id.isValidGID` in `AppPackage/Sources/ReadingFeature/ReadingReducer+Session.swift`, and called it inside `case .onPresented` in `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift` using a single captured `openDate = date.now` shared with `state.sessionStartDate`.
- **Task 3 (`94fefe98d`):** Added `AppPackage/Tests/GalleryFeatureTests/GalleryReadingHistoryTests.swift` and `openReadingRecordsStaleDownloadedGalleryAtFrontOfHistory` in `AppPackage/Tests/DownloadsFeatureTests/DownloadsReducerReadingDismissTests.swift` covering direct cover, inline preview thumbnail, Previews grid thumbnail, and Downloads opens.

## Verification

- **RED phase (before production edits):** `ReadingHistoryOpenTests` (3 failed, 1 guard passed), `GalleryReadingHistoryTests` (3 failed), `DownloadsReducerReadingDismissTests/openReadingRecordsStaleDownloadedGalleryAtFrontOfHistory` (failed; existing dismiss test passed).
- **Post-`23-01` targeted iOS tests:** Ran `ReadingFeatureTests`, `GalleryFeatureTests` (`GalleryReadingHistoryTests`, `GalleryReadingReducerTests`, `GalleryReadingProgressTests`), `DownloadsFeatureTests` (`DownloadsReducerReadingDismissTests`, `ReadingReducerFlushTests`), and `FavoritesFeatureTests/ReadingEntryTests` on `EhPanda iPhone Air` (iOS 27.3) -> 390 passed (`** TEST SUCCEEDED **`).
- **Combined post-`23-02` verification (after renaming `t0`/`t1`/`t2` test constants to `initialDate`/`middleDate`/`laterDate` for SwiftLint `identifier_name`):**
  - iOS tests (`ReadingFeatureTests`, `GalleryFeatureTests`, `DownloadsFeatureTests`, `FavoritesFeatureTests/ReadingEntryTests`, `VisualSnapshotTests/ReaderListPositionTests`) on `EhPanda iPhone Air` (iOS 27.3): 1600 passed, 0 repository warnings (`** TEST SUCCEEDED **`).
  - `python3 Scripts/lint/platform_build_check.py --platform macos --scheme ReadingFeature`: exit 0 (0 warnings/errors, 0 AppKit public API leaks).
  - `python3 Scripts/lint/platform_build_check.py --platform visionos --scheme ReadingFeature`: exit 0 (0 warnings/errors, 0 UIKit public API leaks).
  - `python3 Scripts/lint/lint_check.py`: exit 0 (all test plans built, SwiftLint clean across all modules, 0 app-storage isolation breaks, public API and Info.plist checks clean).
- **Prohibitions check:** `git diff` on `AppPackage/Sources/AppModels/Persistent/GalleryHistory+Operations.swift` and `AppPackage/Sources/GalleryFeature/Previews/PreviewsReducer.swift` is empty.
- Reused existing local derived data and package checkouts to preserve disk space; no push was performed.
