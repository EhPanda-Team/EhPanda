---
phase: 35-skeleton-loading-and-hero-transitions
plan: "06"
subsystem: skeleton-loading
tags: [skeleton-loading, home-feature, history-reducer, swiftui, adaptive-layout, unit-tests]
requires:
  - "35-02"
  - "35-03"
provides:
  - "Cross-platform Home initial-load skeleton (HomeSkeletonView, HomeFrontPageWallSkeleton, HomeToplistsRowsSkeleton, HomeSkeletonMetrics)"
  - "Initial-load-only HomeSkeletonView gating in HomePrimaryNavigationView and per-section empty-loading skeletons in CoverWallSection and ToplistsSection"
  - "Non-destructive HistoryReducer.fetchGalleries refresh preserving existing rows until fetchGalleriesDone"
  - "Explicit isOpeningReader separation across FrontPageView, PopularView, WatchedView, ToplistsView, and HistoryView"
  - "Parallel unit tests in HomeSkeletonAndHistoryRefreshTests and updated ToplistsSectionSliceTests"
affects:
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "HomeSkeletonMetrics derives Front Page wall column counts and Toplists 1-vs-2 column threshold dynamically from live container width"
    - "SkeletonContainer and skeletonOverlay centralize shimmer timing and Reduce Motion gating in AppComponents with zero new accessibilityReduceMotion reads in HomeFeature"
key-files:
  created:
    - "AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift"
    - "AppPackage/Tests/HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests.swift"
  modified:
    - "AppPackage/Sources/HomeFeature/HomeNavigationView.swift"
    - "AppPackage/Sources/HomeFeature/HomeSectionsView.swift"
    - "AppPackage/Sources/HomeFeature/HomeView+Sections.swift"
    - "AppPackage/Sources/HomeFeature/History/HistoryReducer.swift"
    - "AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift"
    - "AppPackage/Sources/HomeFeature/Popular/PopularView.swift"
    - "AppPackage/Sources/HomeFeature/Watched/WatchedView.swift"
    - "AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift"
    - "AppPackage/Sources/HomeFeature/History/HistoryView.swift"
    - "AppPackage/Tests/HomeFeatureTests/ToplistsSectionSliceTests.swift"
decisions:
  - "Kept HomeSectionsView.frontPage visible when visibleFrontPageGalleries.isEmpty && frontPageLoadingState == .loading so CoverWallSection renders HomeFrontPageWallSkeleton whenever another Home section settles first."
  - "Replaced ToplistsSection's retired dummy placeholderGalleries assertions in ToplistsSectionSliceTests with showsColumnSkeleton assertions so HomeFeatureTests stays aligned with LOAD-01."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 06: Home and Browse List Initial-Load Skeletons Summary

**Implemented cross-platform Home initial-load and per-section skeletons with live adaptive column sizing, fixed `HistoryReducer` destructive refresh, and separated `isOpeningReader` across all five `HomeFeature` browse lists.**

## Changes Made

### Task 1: `HomeSkeletonView`, `HomeNavigationView`, `HomeSectionsView`, and `HomeView+Sections`
- **`AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift`**:
  - Added `HomeSkeletonMetrics` computing live container-width-driven Front Page column counts (`frontPageColumnCount(forWidth:isMac:isVision:isRich:coverWidth:)`) and Toplists two-column width gating (`usesTwoToplistColumns(viewportWidth:rankingCoverWidth:isMac:)`).
  - Added `HomeSkeletonView` wrapped in a single `SkeletonContainer` with `.platformScrollEdgeEffect(.soft, for: .top)` and `.onGeometryChange(for: CGSize.self, of: \.size)`:
    - Popular carousel skeleton sized via `HomeSlideshowSizing` with peeking `0.6`-opacity neighbor cards and compact vs. regular inner layouts.
    - Front Page 2-row wall skeleton (`HomeFrontPageWallSkeleton`) matching iOS/iPadOS/visionOS `HomeFrontPageCell` and macOS `132.5 pt` `GalleryThumbnailCell` columns.
    - Toplists ranked-row skeleton (`HomeToplistsRowsSkeleton`) with `@GalleryCoverMetrics(.homeRanking)` / `.compact`, hairline dividers, 3 compact rows at `70%` width on iPhone, and 1- or 2-column regular grids on iPad/macOS/visionOS.
    - Matched `More` destination card placeholders on non-macOS platforms sized via `HomeDestinationCard.width(in:isAccessibilitySize:)`.
- **`AppPackage/Sources/HomeFeature/HomeNavigationView.swift`**:
  - Added `HomePrimaryNavigationView.showsInitialSkeleton(popularLoadingState:popularIsEmpty:hasOtherSections:)` and replaced the initial `LoadingView()` overlay with `.skeletonOverlay(isShowing: showsInitialSkeleton) { HomeSkeletonView() }`.
  - Updated `revealsSections` so partial sections render immediately if Front Page or Toplists settle before Popular, while manual reload (`Command-R`, toolbar Reload) keeps loaded sections mounted.
- **`AppPackage/Sources/HomeFeature/HomeSectionsView.swift` & `AppPackage/Sources/HomeFeature/HomeView+Sections.swift`**:
  - Removed `Gallery.mockGalleries(count: 25)`, `Gallery.mockGalleries(count: 14)`, and `"......"` `placeholderGalleries` dummy strings.
  - Wired `CoverWallSection` and `ToplistsSection` to render `HomeFrontPageWallSkeleton` and `HomeToplistsRowsSkeleton` only when empty/nil and loading, while keeping failed/filtered-empty columns hidden.

### Task 2: `HistoryReducer` Refresh Fix and Browse List `isOpeningReader` Separation
- **`AppPackage/Sources/HomeFeature/History/HistoryReducer.swift`**:
  - Retained existing `state.galleries` and `state.fetchedCount` across `.fetchGalleries` when `!galleryHistory.isEmpty`, updating both only upon `.fetchGalleriesDone(.success)` (while keeping `.clearHistoryGalleries` and empty-history `.failed(.notFound)` behavior intact).
- **`AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift`**, **`PopularView.swift`**, **`WatchedView.swift`**, **`ToplistsView.swift`**, **`HistoryView.swift`**:
  - Passed `loadingState` and `isOpeningReader: store.reading.isOpening` separately to `GalleryList` so opening the reader never triggers skeleton placeholders.

### Task 3: Parallel Unit Tests
- **`AppPackage/Tests/HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests.swift`**:
  - Added `@Suite(.isolatedAppStorage)` tests covering `HistoryReducer` non-destructive refresh, `.clearHistoryGalleries` reset, `HomePrimaryNavigationView.showsInitialSkeleton` gating, and `HomeSkeletonMetrics` dynamic column scaling across iPhone, iPad, macOS, and visionOS widths.
- **`AppPackage/Tests/HomeFeatureTests/ToplistsSectionSliceTests.swift`**:
  - Updated assertions from retired `"......"` dummy galleries to `ToplistsSection.showsColumnSkeleton(index:in:isLoading:)`.

## Deviations from Plan

- Updated `AppPackage/Sources/HomeFeature/HomeSectionsView.swift` (listed in `read_first` of Task 1) so `CoverWallSection` renders when `visibleFrontPageGalleries.isEmpty && frontPageLoadingState == .loading`.
- Updated `AppPackage/Tests/HomeFeatureTests/ToplistsSectionSliceTests.swift` because its existing assertions expected `"......"` dummy galleries from the retired `ToplistsSection.placeholderGalleries`.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`**: Passed (exit 0).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild`, `swift test`, `public_api_check.py`, `platform_build_check.py` (`macos`, `visionos`), and `HomeFeatureTests` were not run locally.
