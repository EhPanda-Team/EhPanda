---
phase: 35-skeleton-loading-and-hero-transitions
plan: "09"
subsystem: hero-transitions
tags: [hero-transitions, navigation, swiftui, tca, reduce-motion, unit-tests]
requires:
  - "35-01"
  - "35-03"
  - "35-06"
  - "35-07"
  - "35-08"
provides:
  - "Root @Namespace galleryHeroNamespace and HeroMountedSourceRegistry ownership in TabBarView"
  - "Scoped GalleryHeroID matched transition sources across GalleryList, HomeFeature sections, DownloadsFeature, and SearchRootView"
  - "Pure Sendable/Equatable heroOrigin: GalleryHeroID? routing in TCA states/actions with nil deep-link/clipboard origin"
  - "Destination zoom transitions on GalleryView (push) and GallerySheetView (iPad modal sheet) with Reduce Motion and unmounted fallback"
  - "Parallel routing tests in GalleryHeroTransitionRoutingTests and updated ReduceMotionGatingSourceTests"
affects:
  - "35-10"
  - "35-11"
requirements-completed:
  - HERO-01
  - HERO-02
  - HERO-04
tech-stack:
  added: []
  patterns:
    - "Companion hero-origin actions (galleryHeroTapped, openHeroGalleryDetail, pushHeroGalleryDetail, pushHeroGallery) preserve existing single-argument routing actions while threading scoped GalleryHeroID? through TCA"
    - "CardSlideSection attaches platformMatchedTransitionSource exclusively to middleBlockIDs so cloned infinite-carousel slides never collide"
    - "GallerySheetView gates platformHeroNavigationTransition behind allowsHeroTransition so iPhone Duo HomePaneSheet stays on its pane-opposite edge slide"
key-files:
  created:
    - "AppPackage/Sources/GalleryListComponents/GalleryList+NoticeOverlay.swift"
    - "AppPackage/Sources/HomeFeature/HomeView+MiscSection.swift"
    - "AppPackage/Tests/AppFeatureTests/GalleryHeroTransitionRoutingTests.swift"
  modified:
    - "AppPackage/Sources/GalleryListComponents/GalleryList.swift"
    - "AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift"
    - "AppPackage/Sources/HomeFeature/HomeView+Sections.swift"
    - "AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift"
    - "AppPackage/Sources/HomeFeature/HomeSectionsView.swift"
    - "AppPackage/Sources/HomeFeature/HomeReducer.swift"
    - "AppPackage/Sources/HomeFeature/HomeReducer+Body.swift"
    - "AppPackage/Sources/HomeFeature/HomeSheetReducer.swift"
    - "AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift"
    - "AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift"
    - "AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift"
    - "AppPackage/Sources/HomeFeature/Popular/PopularView.swift"
    - "AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift"
    - "AppPackage/Sources/HomeFeature/Watched/WatchedView.swift"
    - "AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift"
    - "AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift"
    - "AppPackage/Sources/HomeFeature/History/HistoryReducer.swift"
    - "AppPackage/Sources/HomeFeature/History/HistoryView.swift"
    - "AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift"
    - "AppPackage/Sources/FavoritesFeature/FavoritesView.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView.swift"
    - "AppPackage/Sources/SearchFeature/SearchRootReducer.swift"
    - "AppPackage/Sources/SearchFeature/SearchRootView.swift"
    - "AppPackage/Sources/SearchFeature/SearchReducer.swift"
    - "AppPackage/Sources/SearchFeature/SearchView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryReducer.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryNavigation.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySheetView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift"
    - "AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift"
    - "AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift"
    - "AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift"
    - "AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift"
    - "AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift"
decisions:
  - "Extracted NoticeClearingLayout/NoticeBottomReporter from GalleryList.swift into GalleryList+NoticeOverlay.swift, MiscGridSection/MiscGridItem from HomeView+Sections.swift into HomeView+MiscSection.swift, and readingFlushEffects from AppReducer.swift into TabBarReducer.swift so every source file stays below the 1000-line SwiftLint limit."
  - "Added companion hero-origin action cases alongside existing single-argument routing cases so existing TCA routing and capture-route test suites remain intact while browsing taps propagate scoped GalleryHeroID values."
  - "Gated GallerySheetView's zoom transition via allowsHeroTransition (enabled only in TabBarView) so iPhone Duo HomePaneSheet keeps its pane-opposite edge slide."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 09: Gallery Cover Hero Transitions Wiring Summary

**Wired Journey 1 Hero Transitions (gallery card, row, or tile to Gallery Detail) across browsing lists, Home sections, Downloads, Search, iPad modal GallerySheetView, and pushed GalleryView on iOS, iPadOS, and visionOS with macOS no-op, off-screen fallback, and Reduce Motion fallback.**

## Changes Made

### Task 1: Scoped `GalleryHeroID` Source Modifiers Across Browsing Surfaces
- **`AppPackage/Sources/GalleryListComponents/GalleryList.swift`**, **`GalleryList+NoticeOverlay.swift`**, **`GalleryGridTile.swift`**:
  - Added optional `heroScope: GalleryHeroScope? = nil` to `GalleryList` (both initializers), `DetailList`, `GridList`, and `GalleryGridTile`, attaching `.platformMatchedTransitionSource(...)` with `.rect(cornerRadius: 10, style: .continuous)` on list rows and `.rect(cornerRadius: 15, style: .continuous)` on grid tiles.
  - Passed unique scopes from `FrontPageView` (`.galleryList("frontPage")`), `PopularView` (`.galleryList("popular")`), `WatchedView` (`.galleryList("watched")`), `ToplistsView` (`.galleryList("toplists:\(store.type.rawValue)")`), `HistoryView` (`.history`), `FavoritesView` (`.favorites`), `SearchView` (`.searchResults`), and `GallerySearchView` (`.detailSearch`).
- **`AppPackage/Sources/HomeFeature/HomeView+Sections.swift`**, **`HomeView+MiscSection.swift`**, **`HomeGalleryInformation.swift`**, **`HomeSectionsView.swift`**:
  - `CardSlideSection` attaches `.platformMatchedTransitionSource` exclusively when `middleBlockIDs.contains(id)` with `.homeCarousel(slot: logicalIndex(of: id))` so cloned infinite-loop slides never collide in `@Namespace`.
  - `CoverWallSection` (`HomeFrontPageWall`, `VerticalCoverStack`) attaches `.homeFrontPage` sources and `ToplistsSection` (`regularWidthCell`, `VerticalToplistsStack`) attaches `.homeToplist(type.categoryIndex)` sources.
- **`AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift`**, **`DownloadsView.swift`**:
  - Attached `.downloads` sources to both `DownloadGalleryItem` row (outside `.accessibilityRepresentation`) and grid tiles.
- **`AppPackage/Sources/SearchFeature/SearchRootView.swift`**:
  - Attached `.recentGallery` sources to `GalleryHistoryCell` items in `HistoryGalleriesSection`.

### Task 2: TCA `heroOrigin` Routing and Destination Zoom Transitions
- **`AppPackage/Sources/GalleryFeature/GalleryReducer.swift`**, **`GallerySheetReducer.swift`**, **`GalleryNavigation.swift`**:
  - Added `public var heroOrigin: GalleryHeroID?` (defaulting to `nil`) to `GalleryReducer.State` and forwarded `heroOrigin` from `GallerySheetReducer.State` while keeping `GalleryPath.State.routeKey` as `"gallery:\(state.gid)"`.
- **`AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift`**, **`GallerySheetView.swift`**, **`GalleryView.swift`**:
  - `TabBarView` owns `@Namespace private var galleryHeroNamespace` and `@State private var heroMountedRegistry = HeroMountedSourceRegistry()` and injects them across all tabs and the iPad `GallerySheetView`.
  - `GallerySheetView` (when `allowsHeroTransition` is true, preserving `GallerySheetSizingBridge` and leaving `HomePaneSheet` unchanged) and pushed `GalleryView` (`usesPushHeroTransition == true`) resolve mounted origins via `heroMountedRegistry?.resolvedGallerySourceID(store.heroOrigin)` and apply `.platformHeroNavigationTransition(sourceID: resolvedSource, in: galleryHeroNamespace, isZoomEnabled: !reduceMotion && resolvedSource != nil)`.
- **`HomeReducer`**, **`HomeSheetReducer`**, **`FavoritesReducer`**, **`DownloadsReducer`**, **`SearchRootReducer`**, **`SearchReducer`**, **`GallerySearchReducer`**, **`PresentationReducer`**, **`AppReducer`**, **`TabBarReducer`**, and Home sub-list reducers:
  - Threaded `GalleryHeroID` from browsing taps to `GalleryReducer.State` / `GallerySheetReducer.State` while leaving deep links, clipboard links, and comment links with `heroOrigin == nil`.

### Task 3: Tests and Reduce Motion Source Inventory
- **`AppPackage/Tests/AppFeatureTests/GalleryHeroTransitionRoutingTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` tests verifying scoped `heroOrigin` propagation across Favorites, Downloads, Search, SearchRoot, Home carousel, Home Front Page, and Home Toplists on compact push and regular modal sheet presentation, `nil` origin on deep-link/clipboard opens, and `StackState.appendGuardingDuplicate` deduplication.
- **`AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`**:
  - Updated pinned inventory (`expectedEnvironmentReadTotal` = 48, `expectedGateMentionTotal` = 136) for the `accessibilityReduceMotion` read in `GallerySheetView.swift` and zoom gate in `GalleryView.swift`.

## Deviations from Plan

- Extracted small helper structs/methods (`GalleryList+NoticeOverlay.swift`, `HomeView+MiscSection.swift`, and moving `readingFlushEffects` into `TabBarReducer.swift`) to keep `GalleryList.swift`, `HomeView+Sections.swift`, and `AppReducer.swift` under SwiftLint's 1000-line `file_length` limit.

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`** (with `/opt/homebrew/bin` in `PATH`): Passed (`Fast lint passed`, all script unittest suites `43`, `202`, `52`, `115`, `483`, `616` OK, string catalogs, cookie audit, Ruff, ShellCheck, shfmt, and actionlint clean).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild`, `swift test`, `public_api_check.py --platform ... --derived-data ...`, `platform_build_check.py` (macOS/visionOS), `AppFeatureTests`, `AppToolsTests`, and `GalleryFeatureTests` were not run locally.
