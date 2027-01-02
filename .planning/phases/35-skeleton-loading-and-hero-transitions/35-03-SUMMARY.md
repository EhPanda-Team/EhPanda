---
phase: 35-skeleton-loading-and-hero-transitions
plan: "03"
subsystem: skeleton-loading
tags: [skeleton-loading, gallery-list-components, swiftui, adaptive-grid, accessibility, unit-tests]
requires:
  - "35-02"
provides:
  - "Matched-layout row and grid cell skeletons (GalleryDetailCellSkeleton, GalleryThumbnailCellSkeleton)"
  - "Live adaptive-column list and grid skeleton view (GalleryListSkeleton) and GalleryListSkeletonMetrics"
  - "Initial-load-only skeleton gating (GalleryListLoadingPresentation) and separated isOpeningReader overlay in GalleryList"
  - "Parallel unit tests in GalleryListSkeletonGatingTests"
affects:
  - "35-07"
  - "35-09"
  - "35-10"
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "GalleryListSkeleton derives adaptive grid columns directly from GalleryGridLayout on iOS/iPadOS/visionOS and GridItem(.adaptive(minimum: 132, maximum: 170)) on macOS"
    - "GalleryListLoadingPresentation separates initial empty-list skeleton gating from populated refresh and reader-opening states"
key-files:
  created:
    - "AppPackage/Sources/GalleryListComponents/Skeletons/GalleryDetailCellSkeleton.swift"
    - "AppPackage/Sources/GalleryListComponents/Skeletons/GalleryThumbnailCellSkeleton.swift"
    - "AppPackage/Sources/GalleryListComponents/Skeletons/GalleryListSkeleton.swift"
    - "AppPackage/Tests/GalleryListComponentsTests/GalleryListSkeletonGatingTests.swift"
  modified:
    - "AppPackage/Sources/GalleryListComponents/GalleryList.swift"
decisions:
  - "Placed SkeletonContainer(suppressesAccessibilityContainer: index > 0) per row in List skeleton mode so inset-grouped List row insets/separators remain authentic while VoiceOver announces Loading once and header/notice rows stay live above the skeleton rows."
  - "Swapped GalleryListSkeleton and DetailList/GridList via SkeletonSwapView instead of layering an extra List in an overlay, keeping UIScrollView count at 1 for GalleryListErrorViewTests."
  - "Placed GalleryListLoadingPresentation outside the generic GalleryList struct and trimmed redundant VStack/argument wrapping in GalleryList.swift to stay under the 1000-line SwiftLint file_length limit."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 03: GalleryList Skeleton Components and Gating Summary

**Implemented matched-layout row and live-adaptive-grid gallery list skeletons in `GalleryListComponents` and upgraded `GalleryList` to initial-load-only skeleton gating with explicit `isOpeningReader` separation.**

## Changes Made

### Task 1: `GalleryDetailCellSkeleton` and `GalleryThumbnailCellSkeleton`
- **`AppPackage/Sources/GalleryListComponents/Skeletons/GalleryDetailCellSkeleton.swift`**:
  - Mirrors `GalleryDetailCell` cover geometry (`SkeletonCover(style: .standard)` via `@GalleryCoverMetrics(.standard)`), insets, vertical padding, optional tag pills (`showsTags`), rating/page-count row, category pill/date row, and `.onGeometryChange` `< 550 pt` accessibility stacking breakpoint at AX1 to AX5.
- **`AppPackage/Sources/GalleryListComponents/Skeletons/GalleryThumbnailCellSkeleton.swift`**:
  - Mirrors `GalleryThumbnailCell` `5:7` cover (`15 pt` continuous rounded rectangle), scaled `.callout` title bars, optional tag chips, page-count/language row (adaptive stacking above `.large`), accessibility-size category pill, and optional rating bar (`showsRating`).

### Task 2: `GalleryListSkeleton` and `GalleryList` Gating
- **`AppPackage/Sources/GalleryListComponents/Skeletons/GalleryListSkeleton.swift`**:
  - Added `GalleryListSkeleton<Header: View>` (plus `EmptyView` convenience initializer) reusable by `GalleryList` and `DownloadsView`.
  - Added `GalleryListSkeletonMetrics` with `macColumnCount(forWidth:)` and `gridPlaceholderCount(forColumnCount:minimumRows:)` computing balanced multi-row tile counts (`>= 6`, `<= 28`, exact multiples of live column count).
  - Row mode renders inset-grouped `List` rows with live `header`/`notice` above `SkeletonContainer(suppressesAccessibilityContainer: index > 0)` rows; grid mode renders `ScrollView` + `SkeletonContainer` + `LazyVGrid` using `GalleryGridLayout.columns(...)` (iOS/iPadOS/visionOS) and `GridItem(.adaptive(minimum: 132, maximum: 170), spacing: 8)` (macOS), both with `.platformScrollEdgeEffect(.soft, for: .top)`.
  - Added `GalleryListLoadingPresentation` with `showsSkeletons(galleriesIsEmpty:loadingState:)` and `showsOpeningOverlay(isOpeningReader:)`.
- **`AppPackage/Sources/GalleryListComponents/GalleryList.swift`**:
  - Added `isOpeningReader: Bool = false` to both public initializers while preserving source compatibility for callers.
  - Replaced the blanket `loadingState == .loading` `LoadingView()` overlay with `SkeletonSwapView` showing `GalleryListSkeleton` only when `galleries.isEmpty && loadingState == .loading`, preserving `showsHeader` and `notice` above skeletons and keeping populated lists visible during refresh, live filtering, and pagination.
  - Restricted the `LoadingView()` glass pill overlay strictly to `isOpeningReader == true`.

### Task 3: `GalleryListSkeletonGatingTests`
- **`AppPackage/Tests/GalleryListComponentsTests/GalleryListSkeletonGatingTests.swift`**:
  - Added parallel `@MainActor @Suite(.isolatedAppStorage)` tests verifying initial-load-only skeleton gating, populated refresh non-flash, `isOpeningReader` overlay independence, and balanced placeholder counts across iPhone compact/AX1/AX5, iPad portrait/landscape, visionOS split/full, and macOS window widths.

## Deviations from Plan

None.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`** (with `/opt/homebrew/bin` in `PATH`): Passed (`Fast lint passed`, script test suites `43`, `202`, `52`, `115`, `483`, `616` all OK, string catalogs, Ruff, ShellCheck, shfmt, and actionlint clean).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild`, `swift test`, `public_api_check.py`, `platform_build_check.py` (macOS/visionOS), `GalleryListComponentsTests`, and `HostedViewTests/GalleryListErrorViewTests` were not run locally.
