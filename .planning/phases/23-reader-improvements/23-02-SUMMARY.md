---
phase: 23-reader-improvements
plan: "02"
type: execute
subsystem: vertical-reader-animation
tags: [reader, animation, vertical-strip, swiftui, scroll-geometry, swift-testing, cross-platform]
requires:
  - 23-01
provides:
  - StripAnimationVisibility pure helper (visibilityThreshold = 0.5, edgeProximityTolerance = 4, maxConcurrentPages = 3)
  - StripAnimationVisibilityTests unit suite covering edge promotion, partial clipping, mid-gallery and tall pages, concurrency cap, and zero-height guards
  - Defaulted activePageID and animatablePagesChangeAction parameters on AdvancedList wired via ScrollView-level onScrollTargetVisibilityChange and onScrollGeometryChange
  - View-local verticalAnimatablePages state in ReadingView driving HorizontalImageStack(isActive:) for vertical mode only
affects: []
actuals:
  tokens: 0
  tasks: 2
  commits: 3
key-files:
  created:
    - AppPackage/Sources/ReadingFeature/Support/StripAnimationVisibility.swift
    - AppPackage/Tests/ReadingFeatureTests/StripAnimationVisibilityTests.swift
    - .planning/phases/23-reader-improvements/23-02-SUMMARY.md
  modified:
    - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
key-decisions:
  - "Defaulted optional firstPage, lastPage, and activePage parameters to nil on StripAnimationVisibility.animatablePages(pageSpans:...) so non-defaulted parameter count stays at 4 (satisfying SwiftLint function_parameter_count <= 5 without disabling a rule or changing parameter labels)"
  - "Used ScrollView-level onScrollTargetVisibilityChange and onScrollGeometryChange(for: ScrollEdges.self, ...) instead of per-page onGeometryChange to avoid resize duplicate-value cycles and per-frame scroll churn"
  - "Kept verticalAnimatablePages strictly in view-local @State on ReadingView and left ReadingReducer.State, ReaderPosition, .scrollPosition(.center), positionedID, and AboveScreenHeightLock untouched"
requirements-completed: [READER-02]
coverage:
  - id: T1-strip-animation-visibility
    description: "Pure StripAnimationVisibility helper computes animatablePages with 50% visibility threshold, 4 pt edge tolerance, max 3 concurrent pages (active -> edge -> nearest visible), and zero-height guards"
    requirement: READER-02
    verification:
      - kind: unit-test
        ref: "ReadingFeatureTests/StripAnimationVisibilityTests (10 passed)"
        status: pass
    human_judgment: false
  - id: T2-advanced-list-and-reading-view
    description: "AdvancedList and ReadingView wire verticalAnimatablePages with defaulted initializer parameters, leaving horizontal modes strictly index == activeStackIndex and vertical list geometry invariants untouched"
    requirement: READER-02
    verification:
      - kind: integration-test
        ref: "VisualSnapshotTests/ReaderListPositionTests (19 passed, untouched), ReadingFeatureTests"
        status: pass
    human_judgment: false
completed: 2026-12-18
status: complete
---

# Phase 23 Plan 02: Animate Visible Edge Pages in Vertical Reader

**Short animated pages at the top and bottom edges of the vertical reader strip now animate concurrently alongside the active page (capped at 3) without altering current-page semantics, resume, slider, progress persistence, or vertical scroll-position invariants.**

## Outcome

- **Task 1 (`5e144cdc2`):** Added `AppPackage/Sources/ReadingFeature/Support/StripAnimationVisibility.swift` (pure `CoreGraphics` + `SwiftUI` `ScrollGeometry`, zero UIKit/AppKit imports or types) and `AppPackage/Tests/ReadingFeatureTests/StripAnimationVisibilityTests.swift`. Followed TDD strictly: all 10 unit tests compiled and failed against the initial stub, then passed after implementing `visibleFraction`, `edges`, and both `animatablePages` overloads.
- **Task 2 (`1185a66db`):**
  - Updated `AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift` with defaulted `activePageID: Int? = nil` and `animatablePagesChangeAction: ((Set<Int>) -> Void)? = nil` parameters and ScrollView-level `.onScrollTargetVisibilityChange` / `.onScrollGeometryChange(for: StripAnimationVisibility.ScrollEdges.self, ...)` plus `.onChange(of: activePageID)` and fallback update when `activePageID == nil`. Deduplicated callbacks via `reportedAnimatablePages`. Left `.scrollPosition($position, anchor: .center)`, `positionedID`, `AboveScreenHeightLock`, `tryScrollTo`, and the width `.onScrollGeometryChange` completely untouched, and added no per-page `onGeometryChange`.
  - Updated `AppPackage/Sources/ReadingFeature/ReadingView.swift` with view-local `@State private var verticalAnimatablePages = Set<Int>()`, extracted `activeStackIndex(for:)`, wired `activePageID` and `animatablePagesChangeAction` into `AdvancedList`, reset `verticalAnimatablePages = []` on `store.position.placement.generation` change, and set `isActive` in `imageStack(index:)` to `index == activeStackIndex || verticalAnimatablePages.contains(index)` for `.vertical` mode while keeping horizontal modes strictly `index == activeStackIndex`.

## Verification

- **RED phase:** `ReadingFeatureTests/StripAnimationVisibilityTests` on `EhPanda iPhone Air` (iOS 27.3) against the stub -> 10 failed (`** TEST FAILED **`).
- **Combined iOS tests (covering `23-01` and `23-02`):** `ReadingFeatureTests` (including `StripAnimationVisibilityTests`: 10 passed, `ReadingHistoryOpenTests`: 4 passed), `GalleryFeatureTests`, `DownloadsFeatureTests`, `FavoritesFeatureTests/ReadingEntryTests` (4 passed), and `VisualSnapshotTests/ReaderListPositionTests` (19 passed, file untouched) on `EhPanda iPhone Air` (iOS 27.3) -> 1600 passed, 0 repository warnings (`** TEST SUCCEEDED **`).
- **Cross-platform builds (reusing existing local derived data and package checkouts):**
  - `python3 Scripts/lint/platform_build_check.py --platform macos --scheme ReadingFeature`: exit 0 (0 warnings/errors, 0 AppKit public API leaks).
  - `python3 Scripts/lint/platform_build_check.py --platform visionos --scheme ReadingFeature`: exit 0 (0 warnings/errors, 0 UIKit public API leaks).
- **Full lint gate:** `python3 Scripts/lint/lint_check.py` (with `--cloned-packages`, temporary build folder removed after exit) -> exit 0 (all test plans built, SwiftLint clean across every module, 0 app-storage isolation breaks, public API and Info.plist checks clean).
- **Prohibitions check:** `git diff` on `AppPackage/Sources/ReadingFeature/Support/ReaderPosition.swift`, `AppPackage/Sources/ReadingFeature/ReadingReducer.swift`, and `AppPackage/Tests/VisualSnapshotTests/ReaderListPositionTests.swift` is empty.
- No push was performed.
