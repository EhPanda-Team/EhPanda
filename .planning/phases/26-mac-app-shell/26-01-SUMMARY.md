---
phase: 26-mac-app-shell
plan: "01"
subsystem: ui-comments-and-toolbars
tags: [comments, composer, liquid-glass, toolbar, multiplatform, swift-testing, ui-tests]
requires: []
provides:
  - Plain `.trash` toolbar icon in `HistoryView` and plain `.arrowUpArrowDown` toolbar icon in `FavoritesView`
  - Removed `PostCommentView`, `CommentButton`, and `.postComment` sheet destinations across `GalleryFeature`
  - Bottom floating text-only Liquid Glass `CommentComposer` pinned in `CommentsView` over `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])`
  - Inline draft, edit banner, cancel editing, in-flight posting, and posting-warning state in `CommentsReducer`
affects: [26-06]
tech-stack:
  added: []
  patterns:
    - "Inline bottom-pinned Liquid Glass `CommentComposer` via `.safeAreaInset(edge: .bottom)` with `CommentsReducer`-owned `editingCommentID` and `isPostingComment`"
key-files:
  created:
    - AppPackage/Sources/GalleryFeature/Components/CommentComposer.swift
  modified:
    - AppPackage/Sources/HomeFeature/History/HistoryView.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryFeature/Comments/CommentsReducer.swift
    - AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Fetch.swift
    - AppPackage/Sources/GalleryFeature/GalleryView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+CommentCells.swift
    - AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - AppPackage/Tests/GalleryFeatureTests/CommentsReducerTests.swift
    - AppPackage/Tests/GalleryFeatureTests/CommentModerationReducerTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/GallerySnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog.swift
    - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/CommentsViewSnapshot.swift
    - EhPandaUITests/CommentModerationUITests.swift
  deleted:
    - AppPackage/Sources/GalleryFeature/Components/PostCommentView.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/PostCommentViewSnapshot.swift
key-decisions:
  - "Moved `comments-posting-warning` into `CommentsViewSnapshot` and added `comments-composer-editing` so `CommentsSnapshotTests` covers both the posting-warning alert and the inline edit banner."
  - "Updated `ReduceMotionGatingSourceTests` inventory counts to cover `CommentComposer`'s `accessibilityReduceMotion` gate on the edit banner transition."
requirements-completed: [MAC-03]
completed: 2026-12-28
status: complete
---

# Phase 26 Plan 01: Cross-Platform Toolbar Icons and Inline Comment Composer Summary

**Updated History Clear and Favorites Sort Order toolbar icons, removed `PostCommentView` and Gallery Detail's `CommentButton`, and shipped the bottom floating Liquid Glass `CommentComposer` on `CommentsView` across iOS, macOS, and visionOS.**

## Performance

- **Completed:** 2026-12-28T16:55:30+08:00
- **Tasks:** 4
- **Files changed:** 24 (1 created, 21 modified, 2 deleted)

## Accomplishments

- `HistoryView` toolbar Clear uses `.trash` with the confirmation dialog kept on the button; `FavoritesView` toolbar Sort Order uses plain `.arrowUpArrowDown`.
- Deleted `PostCommentView.swift` and removed `CommentButton`, `navigatePostCommentAction`, and all `.postComment` destinations and actions from `GalleryView`, `GalleryView+Subviews`, `GalleryView+CommentCells`, `GalleryReducer`, `GalleryReducer+Actions`, `GalleryReducer+Fetch`, and `CommentsView`.
- Migrated `CommentsReducer` to manage inline `commentContent`, `editingCommentID`, `postCommentFocused`, and `isPostingComment`, including `cancelEditing`, blank-draft guard, draft/edit preservation on failure or `CommentFilter` warning, and draft/focus reset on success.
- Created `CommentComposer` (floating Liquid Glass capsule/card, auto-growing `TextField` up to 5 lines, compact `ViewThatFits` edit banner with Cancel, trailing circular accent `arrow.up` send button with `ProgressView` while posting, and posting-warning `.appAlert`), added 6-locale strings (`comment.composer.placeholder`, `comment.composer.editing`, `comment.composer.send`) in `GalleryFeature/Resources/Localizable.xcstrings`, and pinned `CommentComposer` in `CommentsView` over `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])`.
- Updated `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`, `CommentsReducerTests`, `CommentModerationReducerTests`, `ReduceMotionGatingSourceTests`, `VisualSnapshotTests` (`CommentsViewSnapshot`, `GalleryScenarios`, `GallerySnapshotTests`, `ScenarioCatalog`, `Resources/scenarios.json`), and `CommentModerationUITests`.

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `cd65b9208` | `feat(comments): migrate to inline CommentComposer and update toolbar icons` |

Local GPG-signed commit (`G`, `+08:00`); not pushed.

## Verification

- **iOS Unit Tests (`FeatureTests` filtered to `GalleryFeatureTests`, `HomeFeatureTests`, `FavoritesFeatureTests`, `AppToolsTests`, `VisualSnapshotTests/ScenarioInventoryTests`, `HostedViewTests/CommentAccessibilityActionsTests`):** 546 tests (1,125 parameterized runs), 0 failed, 0 skipped.
- **iOS UI Tests (`EhPandaUITests/CommentModerationUITests`):** 10 tests, 0 failed, 0 skipped.
- **Platform Builds (`platform_build_check.py` for `AppFeature` and `EhPanda`):**
  - macOS: 0 compiler warnings/errors, 0 AppKit public API leaks, Info.plist bundle key check passed.
  - visionOS: 0 compiler warnings/errors, 0 UIKit public API leaks, Info.plist bundle key check passed.
- **SwiftLint 0.65.1:** 0 violations across all Swift targets (`AppPackage/Sources/*`, `AppPackage/Tests/*`, `EhPandaUITests`, `App`, `ShareExtension`, `AppPackage/Package.swift`, `Scripts/visual`).
- **Fast Checks & Inventories:** `check_catalogs.py` 0 problems (26 catalogs, 1,244 keys); `app_storage_isolation.py check` 0 breaks; `snapshot_heights.py check-sources` 158 states read back; `fast_check.sh` passed (all 1,501 script tests + Ruff + ShellCheck + shfmt + actionlint + cookie audit).

## Deviations from Plan

- **Additional files updated for test invariants:** Updated `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift` (pins per-file `accessibilityReduceMotion` totals across `AppPackage/Sources`) and `AppPackage/Tests/VisualSnapshotTests/Matrix/GallerySnapshotTests.swift` (pins 1:1 coverage between `SnapshotMatrixCase` methods and `Resources/scenarios.json`). Neither file overlaps with parallel Plans `26-02` or `26-03`.

## Issues Encountered

- None.

## Next Phase Readiness

- `CommentsView` and `CommentComposer` are ready for Wave 2 (`26-06`) embedding inside the macOS `339 pt` trailing inspector.

---
*Phase: 26-mac-app-shell*
*Completed: 2026-12-28*
