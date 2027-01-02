---
phase: 35-skeleton-loading-and-hero-transitions
plan: "08"
subsystem: skeleton-loading
tags: [skeleton-loading, gallery-feature, swiftui, inspector, accessibility, unit-tests]
requires:
  - "35-02"
  - "35-03"
provides:
  - "Warm-entry and cold-entry Gallery Detail skeletons (GalleryDetailLoadingMode, GalleryHeaderSkeletonView, GalleryDetailBodySkeletonView, MacGalleryHeroHeaderSkeletonView, MacGalleryDetailBodySkeletonView)"
  - "Secondary Gallery skeletons (CommentsInspectorSkeletonView, GalleryInfoInspectorSkeletonView, ArchivesSkeletonView, TorrentsSkeletonView, FolderManagerSkeletonView)"
  - "Matched 8:11 per-slot PreviewThumbnail skeleton and separated GallerySearchView isOpeningReader overlay"
  - "Parallel unit tests in GalleryDetailSkeletonGatingTests"
affects:
  - "35-09"
  - "35-10"
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "GalleryDetailLoadingMode.resolve separates warm-entry body-only skeletons from cold-entry full-page skeletons and prevents skeleton flash on loaded refreshes"
    - "PreviewsSection.macColumnCount(isInspectorPresented:) keeps live 5-column vs 6-column Direction A preview grid parity between real content and skeletons"
key-files:
  created:
    - "AppPackage/Sources/GalleryFeature/Skeletons/GalleryDetailSkeletonView.swift"
    - "AppPackage/Sources/GalleryFeature/Skeletons/GallerySecondarySkeletonViews.swift"
    - "AppPackage/Tests/GalleryFeatureTests/GalleryDetailSkeletonGatingTests.swift"
  modified:
    - "AppPackage/Sources/GalleryFeature/GalleryView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryHeroSupport.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+PreviewsSection.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryInspector.swift"
    - "AppPackage/Sources/GalleryFeature/Components/PreviewThumbnail.swift"
    - "AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift"
    - "AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift"
    - "AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift"
    - "AppPackage/Sources/GalleryFeature/FolderManager/FolderManagerView.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift"
decisions:
  - "Updated GalleryHeroHelper.displayTitle to preserve gallery.title and gallery.jpnTitle when galleryDetail.title is empty so warm-entry headers never blank out before detail arrives."
  - "Added isDetailLoading to MacGalleryHeroHeader to skeletonize languagePill and statsRail while disabling detail-dependent Rate and Find Similar pills until galleryDetail arrives."
  - "Passed suppressesAccessibilityContainer: true in PreviewThumbnail's SkeletonContainer so each preview button keeps its single accessibilityPreviewPage label."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 08: Gallery Detail and Secondary Skeleton Views Summary

**Implemented warm-entry and cold-entry Gallery Detail skeletons across iOS, iPadOS, macOS, and visionOS, trailing 4-tab inspector skeletons, secondary Gallery skeletons, and separate `isOpeningReader` gating in `GallerySearchView`.**

## Changes Made

### Task 1: `GalleryDetailSkeletonView` and `GalleryView` Warm/Cold Entry
- **`AppPackage/Sources/GalleryFeature/Skeletons/GalleryDetailSkeletonView.swift`**:
  - Added `GalleryDetailLoadingMode` (`none`, `warmBodyOnly`, `coldFullPage`) with `resolve(gallery:galleryDetail:loadingState:)`.
  - Added iOS/iPadOS `GalleryHeaderSkeletonView` (mirroring `HeaderSection` with `@GalleryCoverMetrics(.hero)` cover, title/uploader bars, `HeaderActionsLayout` category pill + 3 action circles, and `isAccessibilitySize` stacked layout) and `GalleryDetailBodySkeletonView` (5-column Description strip, 2 equal `44 pt` Action pills, Tags namespace+chip rows, horizontal `8:11` Previews strip, and `CommentCardMetrics` card placeholders).
  - Added macOS/visionOS `MacGalleryHeroHeaderSkeletonView`, `MacStatsRailSkeletonView`, `MacActionPillRailSkeletonView`, and `MacGalleryDetailBodySkeletonView(isInspectorPresented:)` (inset Tags card with `72 pt` macOS / `76 pt` visionOS namespace column and 5-col vs 6-col adaptive Previews grid).
- **`AppPackage/Sources/GalleryFeature/GalleryView.swift`**, **`GalleryHeroSupport.swift`**, **`GalleryView+MacHeroHeader.swift`**, **`GalleryView+PreviewsSection.swift`**:
  - Replaced `.revealed(store.galleryDetail != nil)` + `LoadingView()` overlay with `GalleryDetailLoadingMode.resolve` so warm entry keeps known cover, title, uploader, and category immediately with body skeletons underneath, cold entry skeletonizes the header too, and loaded refreshes never revert to skeletons.
  - Preserved known `gallery.title` / `gallery.jpnTitle` in `GalleryHeroHelper.displayTitle` when `galleryDetail.title` is empty.
  - Added `isDetailLoading` to `MacGalleryHeroHeader` to show `MacStatsRailSkeletonView` and a language pill placeholder while disabling `ratePill` and `findSimilarPill` until detail loads.
  - Shared `PreviewsSection.macColumnCount(isInspectorPresented:)` between live `PreviewsSection` and `MacGalleryDetailBodySkeletonView`.

### Task 2: Secondary Gallery Skeletons, Inspector Tabs, and `GallerySearchView`
- **`AppPackage/Sources/GalleryFeature/Skeletons/GallerySecondarySkeletonViews.swift`**:
  - Added `CommentsInspectorSkeletonView`, `GalleryInfoInspectorSkeletonView`, `ArchivesSkeletonView`, `TorrentsSkeletonView`, and `FolderManagerSkeletonView`, all wrapped in `SkeletonContainer`.
- **`AppPackage/Sources/GalleryFeature/GalleryInspector.swift`**, **`CommentsView.swift`**, **`ArchivesView.swift`**, **`TorrentsView.swift`**, **`FolderManagerView.swift`**:
  - Updated `GalleryInspectorView` to render `GalleryInfoInspectorSkeletonView` while `isLoading` is `true` and pass `isDetailLoading: isLoading` into `ArchivesView` and `TorrentsView`.
  - Updated `CommentsView` with `.skeletonOverlay(isShowing: Self.showsSkeleton(...))`, `ArchivesView` with `ArchivesSkeletonView` across detail-loading, macOS/visionOS, and iOS/iPadOS paths, `TorrentsView` with `.skeletonOverlay`, and `FolderManagerView` with `FolderManagerSkeletonView`.
  - Left `ReportFormView` untouched with its delayed `LoadingView` spinner.
- **`AppPackage/Sources/GalleryFeature/Components/PreviewThumbnail.swift`**:
  - Rendered an `8:11` (`Defaults.ImageSize.previewAspect`) `SkeletonBlock(.rect(cornerRadius: GalleryCover.cornerRadius, style: .continuous))` inside `SkeletonContainer(suppressesAccessibilityContainer: true)` when `url == nil`.
- **`AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift`**:
  - Passed `loadingState: store.loadingState` and `isOpeningReader: store.reading.isOpening` separately to `GalleryList`.

### Task 3: `GalleryDetailSkeletonGatingTests`
- **`AppPackage/Tests/GalleryFeatureTests/GalleryDetailSkeletonGatingTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` unit tests covering warm-entry vs cold-entry resolution, loaded-refresh non-flash, idle/error non-skeleton states, warm-entry title fallback, `PreviewsSection.macColumnCount`, and secondary surface skeleton gating (`CommentsView`, `ArchivesView`, `TorrentsView`, `FolderManagerView`).

## Deviations from Plan

None.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`** (with `/opt/homebrew/bin` in `PATH`): Passed (`Fast lint passed`, script test suites `43`, `202`, `52`, `115`, `483`, `616` all OK, string catalogs, cookie audit, Ruff, ShellCheck, shfmt, and actionlint clean).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild`, `swift test`, `public_api_check.py --platform ... --derived-data ...`, `platform_build_check.py` (macOS/visionOS), and `GalleryFeatureTests` were not run locally.
