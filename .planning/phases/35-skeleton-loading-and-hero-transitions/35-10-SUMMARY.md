---
phase: 35-skeleton-loading-and-hero-transitions
plan: "10"
subsystem: hero-transitions
tags: [hero-transitions, reader, navigation, swiftui, tca, reduce-motion, unit-tests]
requires:
  - "35-01"
  - "35-09"
provides:
  - "Platform-isolated ReaderZoomDismissGuard preserving CloseSwipeGesture and zoomed panning while retaining programmatic zoom-out dismissal"
  - "ReaderHeroID.headerCover sources on HeaderSection and MacGalleryHeroHeader with Read-button fallback when scrolled off-screen"
  - "ReaderHeroID.previewPage sources on PreviewsSection and PreviewsView with updated finalPage return targeting"
  - "ReaderHeroID.listCover sources on GalleryDetailCell, GalleryThumbnailCell, GalleryList, GalleryGridTile, DownloadListRow, DownloadGalleryItem, GalleryReadingReducer, GalleryReadingPresentation, and DownloadsView"
  - "Parallel unit tests in ReaderHeroTransitionTests and updated ReduceMotionGatingSourceTests"
affects:
  - "35-11"
requirements-completed:
  - HERO-01
  - HERO-03
  - HERO-04
tech-stack:
  added: []
  patterns:
    - "HeaderSection and MacGalleryHeroHeader alternate ReaderHeroID.headerCover ownership between cover and Read button via scroll visibility so at most one active matchedTransitionSource exists in readerHeroNamespace"
    - "GalleryReadingReducer adds companion openHero(_:scope:) action alongside open(_:) and clears heroOrigin on cancelOpening, openDone(.failure), macOS window routing, and .reader(.dismiss) while GalleryReadingPresentation retains activeHeroOrigin until fullScreenCover onDismiss"
    - "GalleryGridTile and DownloadGalleryItem exclude readerHeroID from contextMenu preview and accessibilityRepresentation copies to prevent duplicate matchedTransitionSource registrations"
key-files:
  created:
    - "AppPackage/Sources/ReadingFeature/Platform/ReaderZoomDismissGuard.swift"
    - "AppPackage/Tests/GalleryFeatureTests/ReaderHeroTransitionTests.swift"
    - ".planning/phases/35-skeleton-loading-and-hero-transitions/35-10-SUMMARY.md"
  modified:
    - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+PreviewsSection.swift"
    - "AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryReading/GalleryReadingReducer.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift"
    - "AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift"
    - "AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift"
    - "AppPackage/Sources/GalleryListComponents/GalleryList.swift"
    - "AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift"
    - "AppPackage/Sources/FavoritesFeature/FavoritesView.swift"
    - "AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift"
    - "AppPackage/Sources/HomeFeature/Popular/PopularView.swift"
    - "AppPackage/Sources/HomeFeature/Watched/WatchedView.swift"
    - "AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift"
    - "AppPackage/Sources/HomeFeature/History/HistoryView.swift"
    - "AppPackage/Sources/SearchFeature/SearchView.swift"
    - "AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift"
decisions:
  - "Added companion GalleryReadingReducer.Action.openHero(_:scope:) rather than altering open(_:) so existing single-argument reading action tests stay intact."
  - "Shared TabBarView's HeroMountedSourceRegistry across GalleryReadingPresentation and DownloadsView (falling back to a local registry only when nil) instead of overwriting heroMountedRegistry, so outer GalleryHeroID cell sources and inner ReaderHeroID cover sources both stay registered."
  - "Added readerZoomDismissGuard() with interactiveDismissDisabled(true) and a public UIKit presented-controller isModalInPresentation guard so CloseSwipeGesture keeps touch-drag ownership while programmatic dismissal zooms out cleanly."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 10: Reader Hero Transitions Wiring Summary

**Wired Reader Hero Transitions (Gallery Detail header cover/Read button, inline/full preview thumbnails, and list/Downloads covers to `ReadingView`) with updated `finalPage` return targeting, off-screen fallback, Reduce Motion crossfade/system fallback, and platform-isolated `CloseSwipeGesture` coexistence.**

## Changes Made

### Task 1: Platform-Isolated `ReaderZoomDismissGuard`
- **`AppPackage/Sources/ReadingFeature/Platform/ReaderZoomDismissGuard.swift`**:
  - Added `readerZoomDismissGuard()` under `#if os(iOS)` combining `.interactiveDismissDisabled(true)` with a `UIViewControllerRepresentable` probe that sets `isModalInPresentation = true` on the presenting cover controller when `preferredTransition != nil`, using public UIKit APIs only, and a no-op `#else` twin for macOS and visionOS.
- **`AppPackage/Sources/ReadingFeature/ReadingView.swift`**:
  - Attached `.readerZoomDismissGuard()` onto `ReadingView`'s root content without modifying `CloseSwipeGesture`, `SwipeCloseBubbleView`, `GestureHandler`, or `VisionReaderOrnament`.

### Task 2: Reader Hero Source and Destination Wiring
- **`AppPackage/Sources/GalleryFeature/GalleryView.swift`**, **`GalleryView+HeaderSection.swift`**, **`GalleryView+MacHeroHeader.swift`**, **`GalleryView+PreviewsSection.swift`**:
  - `GalleryView` owns `@Namespace private var readerHeroNamespace` and `@State private var readerMountedRegistry = HeroMountedSourceRegistry()`, tracks `readerHeroOrigin` and live `lastReaderPage` from `store.destination?.reading?.readingProgress`, resolves `resolvedReaderSourceID(origin:currentPage:)`, and applies `.platformHeroNavigationTransition` on `ReadingView` inside `.platformFullScreenCover`.
  - `HeaderSection` (iOS/iPadOS) and `MacGalleryHeroHeader` (visionOS, no-op on macOS) attach `ReaderHeroID.headerCover(gid:)` to the cover while visible and fall back to the Read button/pill when scrolled off-screen.
  - `PreviewsSection` attaches `ReaderHeroID.previewPage(gid:page:)` with `GalleryCover.clipShape` to each preview thumbnail button.
- **`AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift`**:
  - Owns `readerHeroNamespace`, `readerMountedRegistry`, `readerHeroOrigin`, `lastReaderPage`, and `accessibilityReduceMotion`, attaches `ReaderHeroID.previewPage` to each grid thumbnail, and re-targets `ReadingView` dismissal onto `lastReaderPage` when mounted.
- **`AppPackage/Sources/GalleryFeature/GalleryReading/GalleryReadingReducer.swift`**, **`View+GalleryReading.swift`**, **`GalleryDetailCell.swift`**, **`GalleryThumbnailCell.swift`**, **`GalleryList.swift`**, **`GalleryGridTile.swift`**, **`DownloadsView.swift`**, **`DownloadsView+Subviews.swift`**, **`DownloadGalleryItem.swift`**, and browsing list views:
  - Added `heroOrigin: ReaderHeroID?` and `openHero(_:scope:)` to `GalleryReadingReducer`, wired `readerHeroID` onto list and Downloads covers inside `readerHeroNamespace` (distinct from `galleryHeroNamespace`), and attached `.platformHeroNavigationTransition` to `ReadingView` in `GalleryReadingPresentation` and `DownloadsView`.

### Task 3: Unit Tests and Reduce Motion Inventory
- **`AppPackage/Tests/GalleryFeatureTests/ReaderHeroTransitionTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` tests covering `openHero` origin recording, nil-scope `open`, `cancelOpening()` and `.openDone(.failure)` cleanup, `.reader(.dismiss)` cleanup, and `HeroMountedSourceRegistry.resolvedReaderSourceID` re-targeting and off-screen fallback.
- **`AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`**:
  - Updated pinned counts (`expectedEnvironmentReadTotal` = 50, `expectedGateMentionTotal` = 142) for `PreviewsView.swift`, `View+GalleryReading.swift`, `GalleryView.swift`, and `DownloadsView.swift`.

## Deviations from Plan

- Also updated `GalleryGridTile.swift`, `DownloadGalleryItem.swift`, `DownloadsView+Subviews.swift`, and the 8 browsing views (`FavoritesView.swift`, `FrontPageView.swift`, `PopularView.swift`, `WatchedView.swift`, `ToplistsView.swift`, `HistoryView.swift`, `SearchView.swift`, `GallerySearchView.swift`) so `GalleryThumbnailCell`, `DownloadListRow`, and `GalleryReadingReducer.openHero(_:scope:)` receive scoped `ReaderHeroID` / `GalleryHeroScope` values end-to-end.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`**: Passed (`Fast lint passed`).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild`, `swift test`, `public_api_check.py --platform ... --derived-data ...`, `platform_build_check.py` (macOS/visionOS), `AppToolsTests`, `GalleryFeatureTests`, and `ReadingFeatureTests` were not run locally.
