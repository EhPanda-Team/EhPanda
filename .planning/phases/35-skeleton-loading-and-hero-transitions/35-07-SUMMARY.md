---
phase: 35-skeleton-loading-and-hero-transitions
plan: "07"
subsystem: skeleton-loading
tags: [skeleton-loading, favorites-feature, search-feature, downloads-feature, swiftui, unit-tests]
requires: ["35-02", "35-03"]
provides:
  - "Separated isOpeningReader and initial-load-only GalleryList skeleton wiring on FavoritesView and SearchView"
  - "Initial-hydrate GalleryListSkeleton on DownloadsView matching saved list/grid display mode and live adaptive columns"
  - "Matched-layout DownloadInspectorSkeletonView for initial inspection loading on macOS popover and iOS/iPadOS/visionOS sheet"
  - "Parallel unit test suites in FavoritesSkeletonRefreshTests, SearchSkeletonRefreshTests, and DownloadsSkeletonHydrateTests"
affects:
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "FavoritesView and SearchView pass reading.isOpening via isOpeningReader instead of folding it into GalleryList loadingState"
    - "DownloadsView uses SkeletonSwapView with GalleryListSkeleton gated by DownloadsView.showsInitialSkeleton(loadingState:downloadsIsEmpty:)"
    - "DownloadInspectorSkeletonView wraps platform-matched header and 3 page-group placeholders in SkeletonContainer with zero new accessibilityReduceMotion reads"
key-files:
  created:
    - "AppPackage/Tests/FavoritesFeatureTests/FavoritesSkeletonRefreshTests.swift"
    - "AppPackage/Tests/SearchFeatureTests/SearchSkeletonRefreshTests.swift"
    - "AppPackage/Tests/DownloadsFeatureTests/DownloadsSkeletonHydrateTests.swift"
  modified:
    - "AppPackage/Sources/FavoritesFeature/FavoritesView.swift"
    - "AppPackage/Sources/SearchFeature/SearchView.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift"
decisions:
  - "Used SkeletonSwapView in DownloadsView so initial empty manifest hydration shows GalleryListSkeleton with live adaptive columns while populated lists, progress ticks, and manual refreshes keep rows/tiles mounted."
  - "Kept DownloadInspectorSkeletonView inside DownloadsView+Subviews.swift wrapped in SkeletonContainer so macOS popover (34 x 48 cover) and iOS/iPadOS/visionOS inset-grouped list (@GalleryCoverMetrics(.standard) cover) share the 3 page-group row placeholders."
  - "Verified FavoritesReducer, SearchReducer, and DownloadsReducer preserve existing items during refresh, sort, category switch, and download observation ticks."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 07: Favorites, Search, and Downloads Skeleton Gating Summary

**Separated `isOpeningReader` from `loadingState` on `FavoritesView` and `SearchView`, and replaced `LoadingView()` initial loads in `DownloadsView` and `DownloadInspectorView` with matched-layout initial-load skeletons.**

## Changes Made

### Task 1: `FavoritesView` and `SearchView`
- **`AppPackage/Sources/FavoritesFeature/FavoritesView.swift`**:
  - Passed `loadingState: store.loadingState ?? .idle` and `isOpeningReader: store.reading.isOpening` separately to `GalleryList` so opening the reader never triggers list skeletons.
  - Audited `FavoritesReducer`: `fetchGalleries()`, `selectSortOrder`, and cached `setFavoritesIndex` preserve `rawGalleries[favoritesIndex]` until `.fetchGalleriesDone(.success)`.
- **`AppPackage/Sources/SearchFeature/SearchView.swift`**:
  - Passed `loadingState: store.loadingState` and `isOpeningReader: store.reading.isOpening` separately to `GalleryList`, preserving `ImageSearchHeader` above `GalleryListSkeleton` during Stage 2 initial load and keeping loaded results visible on refresh.

### Task 2: `DownloadsView` and `DownloadInspectorView`
- **`AppPackage/Sources/DownloadsFeature/DownloadsView.swift`**:
  - Added `static func showsInitialSkeleton(loadingState: LoadingState, downloadsIsEmpty: Bool) -> Bool`.
  - Replaced `case .loading where store.downloads.isEmpty: LoadingView()` with `SkeletonSwapView` displaying `GalleryListSkeleton(displayMode: effectiveDisplayMode, showsGridRating: false, showsTags: store.setting.showTagsInList)` strictly during initial empty manifest hydration.
  - Audited `DownloadsReducer`: `refreshDownloads` and `observeDownloadsDone` never set `loadingState = .loading` or clear `downloads`.
- **`AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift`**:
  - Added private `DownloadInspectorSkeletonView` wrapped in `SkeletonContainer` (single `"Loading"` accessibility element, `.allowsHitTesting(false)`) with a platform-matched header (`34 x 48` cover on macOS, `SkeletonCover(style: .standard)` on iOS/iPadOS/visionOS, plus 2 title/progress lines) and 3 page-group row placeholders.
  - Replaced `LoadingView()` in both `macPopoverBody` and `iosBody` when `store.loadingState == .loading && store.inspection == nil`.

### Task 3: Parallel Unit Tests
- **`AppPackage/Tests/FavoritesFeatureTests/FavoritesSkeletonRefreshTests.swift`**:
  - Verifies initial unloaded category starts empty + `.loading`, refresh and sort-order change keep `rawGalleries[favoritesIndex]` populated while `.loading`, and cached category switch stays `.idle` without refetching.
- **`AppPackage/Tests/SearchFeatureTests/SearchSkeletonRefreshTests.swift`**:
  - Verifies initial keyword and Stage 2 image searches start empty + `.loading`, pull-to-refresh preserves loaded rows/results during `.loading`, and starting a new Stage 2 image search resets `galleries` to empty for initial skeletons.
- **`AppPackage/Tests/DownloadsFeatureTests/DownloadsSkeletonHydrateTests.swift`**:
  - Verifies `DownloadsView.showsInitialSkeleton(loadingState:downloadsIsEmpty:)` gates strictly on `.loading && downloadsIsEmpty`, transitions cleanly on empty or populated hydration, and stays `false` across progress ticks, manual refreshes, and live filter edits.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`**: Passed (exit 0 across dependency allowlist, pins, test plans, string catalogs, script tests `43`/`202`/`52`/`115`/`483`/`616`, cookie audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild` / `swift test`, `public_api_check.py` (requires `--platform --derived-data --output`), `platform_build_check.py` (`macos`, `visionos`), `FavoritesFeatureTests`, `SearchFeatureTests`, and `DownloadsFeatureTests`.
