---
phase: 35-skeleton-loading-and-hero-transitions
plan: "01"
subsystem: hero-transitions
tags: [hero-transitions, app-tools, swiftui, platform-boundary, unit-tests]
requires: []
provides:
  - "Scoped Sendable hero transition IDs (GalleryHeroScope, GalleryHeroID, ReaderHeroID) and @Environment entries in AppTools"
  - "Main-actor HeroMountedSourceRegistry tracking mounted sources and preview return-page fallback"
  - "Platform-neutral platformMatchedTransitionSource and platformHeroNavigationTransition modifiers with macOS no-op and cross-fade/automatic fallback"
  - "Parallel unit tests in HeroTransitionIDsTests covering scope uniqueness and mounted/updated-page resolution"
affects:
  - "35-09"
  - "35-10"
  - "35-11"
tech-stack:
  added: []
  patterns:
    - "Value-type GalleryHeroID and ReaderHeroID in AppTools carry transition origins in TCA state without storing non-Sendable Namespace.ID"
    - "AnyNavigationTransition with explicit ZoomNavigationTransition, CrossFadeNavigationTransition, and AutomaticNavigationTransition preserves destination view identity when sources mount/unmount or Reduce Motion toggles"
    - "Viewport visibility tracking via .onScrollVisibilityChange(threshold: 0.01), .onGeometryChange(for:), and .onChange(of:) without SwiftUI lifecycle modifiers"
key-files:
  created:
    - "AppPackage/Sources/AppTools/HeroTransitionIDs.swift"
    - "AppPackage/Sources/AppTools/HeroMountedSourceRegistry.swift"
    - "AppPackage/Sources/AppTools/View+PlatformTransition.swift"
    - "AppPackage/Tests/AppToolsTests/HeroTransitionIDsTests.swift"
  modified: []
decisions:
  - "Constrained clipShape on platformMatchedTransitionSource to RoundedRectangle? after verifying in iPhoneOS27.3.sdk SwiftUI.swiftinterface that MatchedTransitionSourceConfiguration.clipShape only accepts RoundedRectangle."
  - "Used AnyNavigationTransition in PlatformHeroNavigationTransitionModifier instead of @ViewBuilder branches so presented destination views keep structural identity if a source unmounts during presentation."
  - "Did not add @Environment(\\.accessibilityReduceMotion) inside AppTools in Plan 35-01; callers pass isZoomEnabled: Bool so ReduceMotionGatingSourceTests remains untouched in Wave 1."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 01: Hero Transitions Vocabulary and Platform Wrappers Summary

## One-Liner

Added scoped `Sendable` hero transition identifiers (`GalleryHeroScope`, `GalleryHeroID`, `ReaderHeroID`), `HeroMountedSourceRegistry`, `View+PlatformTransition` wrappers, and parallel `HeroTransitionIDsTests` in `AppTools`.

## Changes Made

### Task 1: `HeroTransitionIDs` and `HeroMountedSourceRegistry`
- **`AppPackage/Sources/AppTools/HeroTransitionIDs.swift`**:
  - Added `GalleryHeroScope` (`homeCarousel(slot:)`, `homeFrontPage`, `homeToplist(Int)`, `galleryList(String)`, `searchResults`, `detailSearch`, `favorites`, `downloads`, `history`, `recentGallery`), `GalleryHeroID`, and `ReaderHeroID` (`headerCover(gid:)`, `listCover(scope:gid:)`, `previewPage(gid:page:)`), all `Hashable` and `Sendable`.
  - Added `@Entry` environment values `galleryHeroNamespace`, `readerHeroNamespace`, and `heroMountedRegistry`.
- **`AppPackage/Sources/AppTools/HeroMountedSourceRegistry.swift`**:
  - Added `@Observable @MainActor public final class HeroMountedSourceRegistry` tracking mounted `GalleryHeroID` and `ReaderHeroID` entries.
  - Implemented `resolvedGallerySourceID(_:)` (returns ID only while mounted) and `resolvedReaderSourceID(origin:currentPage:)` (prefers mounted updated `.previewPage(gid:page:)` when returning from a preview-originated reader session, falls back to mounted `origin`, or returns `nil` when unmounted).

### Task 2: `View+PlatformTransition` and Parallel Unit Tests
- **`AppPackage/Sources/AppTools/View+PlatformTransition.swift`**:
  - Added generic `platformMatchedTransitionSource(id:in:clipShape:)` plus `GalleryHeroID` and `ReaderHeroID` overloads with `tracksVisibility: Bool = true` that register viewport visibility into `HeroMountedSourceRegistry` using `.onScrollVisibilityChange(threshold: 0.01)`, `.onGeometryChange`, and `.onChange(of: id)` (zero `.onAppear`/`.onDisappear`/`.task` modifiers).
  - Added `platformHeroNavigationTransition(sourceID:in:isZoomEnabled:prefersCrossFadeWhenDisabled:)` wrapping `.navigationTransition` with `AnyNavigationTransition` across `.zoom(sourceID:in:)`, `.crossFade`, and `.automatic` on `#if !os(macOS)` and compiling as a no-op on `#if os(macOS)`.
  - Verified against `iPhoneOS27.3.sdk`, `XROS27.3.sdk`, and `MacOSX27.3.sdk` `SwiftUI.swiftinterface` headers that `MatchedTransitionSourceConfiguration.clipShape` only accepts `RoundedRectangle` and that `AnyNavigationTransition`, `ZoomNavigationTransition`, and `CrossFadeNavigationTransition` match `#if !os(macOS)`.
- **`AppPackage/Tests/AppToolsTests/HeroTransitionIDsTests.swift`**:
  - Added parallel Swift Testing suite covering `GalleryHeroID` scope uniqueness across simultaneous surfaces, `ReaderHeroID` origin/page distinction, `HeroMountedSourceRegistry` gallery mounting/resolution, updated preview return-page targeting, origin fallback when updated page is unmounted, and `nil` fallback when unmounted.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`**: Passed (exit 0 across dependency allowlist, pins, test plans, string catalogs, script tests `43`/`202`/`52`/`115`/`483`/`616`, cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild` / `swift test` / `public_api_check.py` (which requires an `xcodebuild` DerivedData folder) and `platform_build_check.py` for iOS, macOS, and visionOS were not executed locally and must run on the build host.
