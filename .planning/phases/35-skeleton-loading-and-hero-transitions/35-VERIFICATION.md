---
phase: 35-skeleton-loading-and-hero-transitions
verified: 2027-01-02T07:01:51Z
status: human_needed
commit: 52dd652f1
score: "5/5 requirements code-complete and automated-verified (LOAD-01, HERO-01..HERO-04); 11/11 plans executed; live motion, Reduce Motion toggle, macOS/visionOS visual/runtime checks, and baseline approval pending"
covered_files:
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-01-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-01-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-02-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-02-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-03-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-03-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-04-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-04-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-05-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-05-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-06-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-06-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-07-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-07-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-08-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-08-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-09-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-09-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-10-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-10-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-11-PLAN.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-11-SUMMARY.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-RESEARCH.md
  - .planning/phases/35-skeleton-loading-and-hero-transitions/35-UI-SPEC.md
  - AppPackage/Sources/AppComponents/Skeleton/SkeletonBlock.swift
  - AppPackage/Sources/AppComponents/Skeleton/SkeletonContainer.swift
  - AppPackage/Sources/AppComponents/Skeleton/SkeletonStyle.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift
  - AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift
  - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
  - AppPackage/Sources/AppTools/HeroMountedSourceRegistry.swift
  - AppPackage/Sources/AppTools/HeroTransitionIDs.swift
  - AppPackage/Sources/AppTools/View+PlatformTransition.swift
  - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
  - AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift
  - AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift
  - AppPackage/Sources/GalleryFeature/Components/PreviewThumbnail.swift
  - AppPackage/Sources/GalleryFeature/FolderManager/FolderManagerView.swift
  - AppPackage/Sources/GalleryFeature/GalleryHeroSupport.swift
  - AppPackage/Sources/GalleryFeature/GalleryInspector.swift
  - AppPackage/Sources/GalleryFeature/GalleryNavigation.swift
  - AppPackage/Sources/GalleryFeature/GalleryReading/GalleryReadingReducer.swift
  - AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
  - AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySheetView.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+PreviewsSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView.swift
  - AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift
  - AppPackage/Sources/GalleryFeature/Skeletons/GalleryDetailSkeletonView.swift
  - AppPackage/Sources/GalleryFeature/Skeletons/GallerySecondarySkeletonViews.swift
  - AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
  - AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList+NoticeOverlay.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/GalleryListComponents/Skeletons/GalleryDetailCellSkeleton.swift
  - AppPackage/Sources/GalleryListComponents/Skeletons/GalleryListSkeleton.swift
  - AppPackage/Sources/GalleryListComponents/Skeletons/GalleryThumbnailCellSkeleton.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
  - AppPackage/Sources/HomeFeature/History/HistoryReducer.swift
  - AppPackage/Sources/HomeFeature/History/HistoryView.swift
  - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
  - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
  - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
  - AppPackage/Sources/HomeFeature/HomeReducer.swift
  - AppPackage/Sources/HomeFeature/HomeSectionsView.swift
  - AppPackage/Sources/HomeFeature/HomeSheetReducer.swift
  - AppPackage/Sources/HomeFeature/HomeView+MiscSection.swift
  - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
  - AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
  - AppPackage/Sources/ReadingFeature/Platform/ReaderZoomDismissGuard.swift
  - AppPackage/Sources/ReadingFeature/ReadingView+LiveText.swift
  - AppPackage/Sources/ReadingFeature/ReadingView.swift
  - AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/ReadingFeature/Support/LiveTextHandler.swift
  - AppPackage/Sources/ReadingFeature/Support/LiveTextScanCapsuleView.swift
  - AppPackage/Sources/SearchFeature/SearchReducer.swift
  - AppPackage/Sources/SearchFeature/SearchRootReducer.swift
  - AppPackage/Sources/SearchFeature/SearchRootView.swift
  - AppPackage/Sources/SearchFeature/SearchView.swift
  - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
  - AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
  - AppPackage/Sources/SettingFeature/Skeletons/SettingSkeletonViews.swift
  - AppPackage/Tests/AppComponentsTests/SkeletonPrimitivesTests.swift
  - AppPackage/Tests/AppFeatureTests/GalleryHeroTransitionRoutingTests.swift
  - AppPackage/Tests/AppToolsTests/HeroTransitionIDsTests.swift
  - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsSkeletonHydrateTests.swift
  - AppPackage/Tests/FavoritesFeatureTests/FavoritesSkeletonRefreshTests.swift
  - AppPackage/Tests/GalleryFeatureTests/GalleryDetailSkeletonGatingTests.swift
  - AppPackage/Tests/GalleryFeatureTests/ReaderHeroTransitionTests.swift
  - AppPackage/Tests/GalleryListComponentsTests/GalleryListSkeletonGatingTests.swift
  - AppPackage/Tests/HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests.swift
  - AppPackage/Tests/HomeFeatureTests/ToplistsSectionSliceTests.swift
  - AppPackage/Tests/HostedViewTests/SkeletonAccessibilityAndGatingTests.swift
  - AppPackage/Tests/ReadingFeatureTests/LiveTextScanFeedbackTests.swift
  - AppPackage/Tests/SearchFeatureTests/SearchSkeletonRefreshTests.swift
  - AppPackage/Tests/SettingFeatureTests/SettingSkeletonGatingTests.swift
  - AppPackage/Tests/SettingFeatureTests/VisionSettingSplitViewTests.swift
  - AppPackage/Tests/SettingFeatureTests/VisionSettingsExclusionsTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingStepTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/SnapshotMatrixCase.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/FrontPageViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/GalleryViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/HomeViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/PopularViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/PreviewsViewSnapshot.swift
  - EhPandaUITests/SkeletonAndHeroTransitionUITests.swift
---

# Phase 35: Skeleton Loading and Hero Transitions Verification Report

**Phase Goal:** Add initial-load skeleton placeholders (promoting `LOAD-01`) and native SwiftUI hero transitions across gallery lists, gallery detail, and reader entry on iOS, iPadOS, macOS, and visionOS.
**Verified:** 2027-01-02T07:01:51Z
**Branch / HEAD:** `feat/phase-35-skeleton-hero` at `52dd652f1` (latest code commit `c73a5e3ce`)
**Primary Design Baseline:** `../ehpanda-design/app/ehpanda-app.pen` (Updated `2027-01-02` per `35-UI-SPEC.md`)
**Status:** `human_needed` (all 11 plans `35-01` through `35-11` are executed and verified by automated unit, hosted accessibility, UI transition, public API, lint, and cross-platform builds plus iOS/iPadOS advisory visual inspection; live 120 Hz tactile zoom-transition motion feel, live Accessibility Reduce Motion toggle transitions, macOS/visionOS live window visual and runtime checks, and owner/product baseline review for `../ehpanda-snapshot` remain human/hardware UAT items).

---

## 1. Automated Verification Evidence

### 1.1 Local Static, Isolation, and Lint Gates (Re-Verified on `52dd652f1`)

| Check | Command | Result | Scope Verified |
|---|---|---|---|
| AppStorage isolation audit | `python3 Scripts/lint/app_storage_isolation.py check` | **PASS** (`exit=0`) | `0 break(s) of the app-storage isolation rule.` (`@Suite(.isolatedAppStorage)` verified across new Phase 35 test suites). |
| Strict SwiftLint across all modules | `python3 Scripts/lint/lint_check.py --swiftlint all` | **PASS** (`exit=0`) | `SwiftLint: no violation.` across all modules and `EhPandaUITests`, zero `// swiftlint:disable` additions. |
| Fast lint & script test suite | `bash Scripts/lint/fast_check.sh` | **PASS** (`exit=0`) | Dependency allowlist, `SwiftLintPlugins` pins, `parallelizable: true` on test plans, string catalogs (`ReadingFeature/Resources/Localizable.xcstrings` 6-locale `live_text.scanning`), `1,511` script unit tests (`43 + 202 + 52 + 115 + 483 + 616`, OK), cookie logging audit, zero lint suppressions, Ruff, ShellCheck, shfmt, and actionlint clean. |

### 1.2 Cross-Platform Automated Gates (Remote Build Host, iOS 27.3 + macOS + visionOS)

Full multi-platform verification ran on `1a21a1a8d` across all shared package targets, hosted accessibility tests, UI tests, public API checks, and platform builds; subsequent visual polish commits `1bfdd542d` and `c73a5e3ce` modified only `AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift`, followed by `52dd652f1` (`35-11-SUMMARY.md`), and were re-verified with targeted tests and full macOS/visionOS builds.

| Commit | Check | Result | Details |
|---|---|---|---|
| `1a21a1a8d` | `FeatureTests` + `HostedViewTests/SkeletonAccessibilityAndGatingTests` (iOS Simulator) | **PASS** (`exit=0`) | `2,226` passed (`3,516` passing runs, `7` pre-existing expectedFailures, `0` failed, `0` skipped), covering all Phase 35 unit suites (`HeroTransitionIDsTests`, `SkeletonPrimitivesTests`, `ReduceMotionGatingSourceTests`, `GalleryListSkeletonGatingTests`, `SettingSkeletonGatingTests`, `LiveTextScanFeedbackTests`, `HomeSkeletonAndHistoryRefreshTests`, `ToplistsSectionSliceTests`, `FavoritesSkeletonRefreshTests`, `SearchSkeletonRefreshTests`, `DownloadsSkeletonHydrateTests`, `GalleryDetailSkeletonGatingTests`, `GalleryHeroTransitionRoutingTests`, `ReaderHeroTransitionTests`, `VisionSettingSplitViewTests`, `VisionSettingsExclusionsTests`) and `HostedViewTests`. |
| `1a21a1a8d` | `EhPandaUITests/SkeletonAndHeroTransitionUITests` (iOS Simulator) | **PASS** (`exit=0`) | `3/3` passed (`0` failures, `0` skipped): warm-entry card-to-Detail and back scroll restoration, Detail/Preview-to-Reader navigation with `CloseSwipeGesture` coexistence, and manual pull-to-refresh non-flash on populated lists. |
| `1a21a1a8d` | `Scripts/lint/public_api_check.py --platform ios` | **PASS** (`exit=0`) | Zero UIKit types exposed in any shared module public API (`AppTools`, `AppComponents`, `GalleryListComponents`, etc.). |
| `1a21a1a8d` | `xcodebuild build -scheme EhPanda -destination "platform=macOS"` | **PASS** (`exit=0`) | Clean compilation across all targets on macOS 27. |
| `1a21a1a8d` | `xcodebuild build -scheme EhPanda -destination "generic/platform=visionOS Simulator"` | **PASS** (`exit=0`) | Clean compilation across all targets on visionOS 27. |
| `c73a5e3ce` / `52dd652f1` | `HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests` (`HomeSkeletonMetrics` & `HistoryReducer`) | **PASS** (`TEST SUCCEEDED`) | Re-verified Home skeleton column/toplist metrics and non-destructive History refresh after `HomeSkeletonView.swift` width-clamp (`1bfdd542d`) and AX5 stacking (`c73a5e3ce`) fixes. |
| `c73a5e3ce` / `52dd652f1` | `Build macOS` & `Build visionOS` | **PASS** (`BUILD SUCCEEDED`) | Re-verified full macOS and visionOS compilation after the final `HomeSkeletonView.swift` changes. |

---

## 2. Advisory Visual Review (`Scripts/visual/snapshot_advisory.py`)

- **6-scenario loading run on `1bfdd542d`** (`.capture/advisory/phase-35-loading/report/index.html`, `.capture/advisory/phase-35-loading/advisory.json`):
  - Scenarios: `home-loading`, `front-page-loading`, `popular-loading`, `gallery-detail-loading`, `detail-pages-previews-loading`, `reader-loading` across iPhone `en-large` light, iPad `en-large` light, and iPhone `de-accessibility5` dark (`--base HEAD`, deterministic `skeletonAnimationDisabled`).
  - Counts: `changed = 0`, `noisy = 0`, `identical-digest = 6` (`reader-loading` matches committed `UnloadedPage` baselines identically), `unrecorded = 36` (`12` per pass across `base`/`head1`/`head2` because `../ehpanda-snapshot` still holds pre-Phase-35 spinner page heights for the loading scenarios plus `detail-pages-previews-loading` iPhone `large` `1752 pt` vs committed `1748 pt`), `added = 0`, `removed = 0`, `notApplicable = 0`.
- **Follow-up `home-loading` run on `c73a5e3ce`** (`.capture/advisory/phase-35-home-loading/report/index.html`, `.capture/advisory/phase-35-home-loading/advisory.json`):
  - Counts: `changed = 0`, `noisy = 0`, `identical-digest = 0`, `unrecorded = 9` (`3` per pass across `base`/`head1`/`head2`: iPhone `en-large` `1727 pt` vs committed `934 pt`, iPad `en-large` `2236 pt` vs committed `1298 pt`, iPhone `de-accessibility5` `3031 pt` vs committed `2272 pt`).
- **Visual inspection & cleanup:** Rendered `head1` PNGs across all three slices confirmed matched-layout skeleton geometry, zero horizontal viewport clipping after `1bfdd542d`, clip-free `compactPopularCard` stacked layout at `de-accessibility5` dark after `c73a5e3ce`, AX5 row/grid breakpoints in `front-page-loading`, `popular-loading`, and `gallery-detail-loading`, and intact `UnloadedPage` in `reader-loading`. Temporary `.capture/` artifacts remain local (gitignored), temporary `EhPanda Phase35` simulators were deleted, and `../ehpanda-snapshot` baselines remain intentionally untouched pending owner/product review.

---

## 3. Code & Design Contract Audit (`52dd652f1` vs `35-UI-SPEC.md` & Plans `35-01`..`35-11`)

Audited directly against `AppPackage/Sources/`, `AppPackage/Tests/`, `EhPandaUITests/`, `35-UI-SPEC.md`, and `35-01`..`35-11` PLAN/SUMMARY artifacts:

| Board / Contract (`35-UI-SPEC.md`) | Plans | Verified Implementation & File Evidence |
|---|---|---|
| `SkeletonPlaceholder`, `Skeleton-Spec` | `35-02` | `AppPackage/Sources/AppComponents/Skeleton/` (`SkeletonStyle.swift`, `SkeletonBlock.swift`, `SkeletonContainer.swift`): `SkeletonSurfacePolicy` resolves `$fill-tertiary` (stepping to `$fill-secondary` under Increase Contrast / Reduce Transparency) on iOS/iPadOS/macOS, translucent `$fill-secondary` glass fills (stepping to `.elevatedSurface` with hairline border) on visionOS, and `1.4 s` RTL-mirrored shimmer sweep. `SkeletonContainer` drives one `TimelineView`, hides the underlying UIKit/SwiftUI subtree, exposes one VoiceOver `"Loading…"` (`.RLocalizable.loading`) overlay node, sets `.allowsHitTesting(false)`, disables ticking under `accessibilityReduceMotion` / `skeletonAnimationDisabled`, and uses `0.2 s` `.easeOut` or `animation: nil` swaps in `SkeletonSwapView` / `skeletonOverlay`. |
| `Loading-List-iPhone`, `Loading-Grid-iPhone`, `Loading-iPad`, `Loading-Grid-Mac` | `35-03`, `35-06`, `35-07` | `GalleryListComponents/Skeletons/` (`GalleryDetailCellSkeleton.swift`, `GalleryThumbnailCellSkeleton.swift`, `GalleryListSkeleton.swift`) and `GalleryList.swift`: `GalleryListLoadingPresentation.showsSkeletons` gates strictly on `galleries.isEmpty && loadingState == .loading`, separates `isOpeningReader` for the glass spinner pill overlay, derives live adaptive columns from `GalleryGridLayout.columns(...)` and macOS `GridItem(.adaptive(minimum: 132, maximum: 170))`, mirrors the `< 550 pt` AX1..AX5 stacking breakpoint, and keeps `header`/`notice` visible above skeletons. |
| `Loading-Home-iPhone`, `Loading-Home-Mac` | `35-06`, `35-11` | `HomeFeature/Skeletons/HomeSkeletonView.swift`, `HomeNavigationView.swift`, `HomeSectionsView.swift`, `HomeView+Sections.swift`, `HistoryReducer.swift`: `HomeSkeletonMetrics` computes live container-width Front Page columns and Toplists 2-column threshold (`1025 pt`); `HomeSkeletonView` renders Popular carousel, Front Page wall (with `minWidth: 0` clamp and `compactPopularCard` accessibility stacking), Toplists rows, and More cards; `Gallery.mockGalleries` and `"......"` dummies are removed; `HistoryReducer.fetchGalleries` preserves existing rows across refresh until `.fetchGalleriesDone(.success)`. |
| `Loading-iPhone`, `Loading-GalleryDetail-iPad`, `Loading-GalleryDetail-Mac` | `35-08` | `GalleryFeature/Skeletons/GalleryDetailSkeletonView.swift`, `GalleryView.swift`, `GalleryHeroSupport.swift`, `GalleryView+MacHeroHeader.swift`, `GalleryView+PreviewsSection.swift`: `GalleryDetailLoadingMode.resolve` distinguishes `.warmBodyOnly` (keeps known cover, title via `displayTitle` fallback, uploader, and category visible while skeletonizing body and Detail-dependent pills) from `.coldFullPage` (skeletonizes header and body) and `.none` (never flashes loaded Details on refresh); `PreviewsSection.macColumnCount(isInspectorPresented:)` aligns real and skeleton preview grids. |
| `Loading-Vision` | `35-02`, `35-03`, `35-06`, `35-07`, `35-08` | `SkeletonSurfacePolicy.appearance(isVisionOS: true, ...)` drives glass fills and opaque-with-border Increase Contrast / Reduce Transparency step-ups across `HomeSkeletonView`, `GalleryListSkeleton`, `MacGalleryHeroHeaderSkeletonView`, `MacGalleryDetailBodySkeletonView`, `GalleryInfoInspectorSkeletonView`, `ArchivesSkeletonView`, `TorrentsSkeletonView`, and `CommentsInspectorSkeletonView`. |
| `Loading-Reader-iPhone` (`UnloadedPage` exception & Live Text scan) | `35-05` | `ReadingFeature/Support/UnloadedPage.swift` stays untouched (page-numbered progress bar and `StripPageLayout` frame preserved across all four platforms). `LiveTextHandler.swift` tracks `scanningPages` with `RunningRecognition.id` guards; `#if !os(visionOS)` `LiveTextScanCapsuleView.swift` displays 6-locale `.liveTextScanning` over `.platformGlassEffect(.regular, in: .capsule)` with Reduce Motion static fallback and `.allowsHitTesting(false)`, wired into `ReadingView.swift` via `ReaderPagesAccessibility.shownPages`. |
| Secondary loading surfaces | `35-04`, `35-07`, `35-08` | `SettingFeature/Skeletons/SettingSkeletonViews.swift` (`MyTagsSkeletonView`, `EhSettingSkeletonView`, `AppActivityLogsSkeletonView`), `DownloadsView.swift` + `DownloadInspectorSkeletonView`, `PreviewThumbnail.swift` (`8:11` per-slot skeleton with `suppressesAccessibilityContainer: true`), `CommentsView.swift`, `ArchivesView.swift`, `TorrentsView.swift`, `GalleryInspector.swift`, and `FolderManagerView.swift`. Modal/action spinners (`ReportFormView`, `AccountImageLimitSection`, `openingReader`) remain intact. |
| Hero Transitions (`HERO-01`..`HERO-04`) + `CloseSwipeGesture` coexistence | `35-01`, `35-09`, `35-10` | `AppTools/` (`HeroTransitionIDs.swift`, `HeroMountedSourceRegistry.swift`, `View+PlatformTransition.swift`) provides `Sendable` `GalleryHeroID` / `ReaderHeroID`, viewport-visibility tracking via `.onScrollVisibilityChange` / `.onGeometryChange`, and `.platformMatchedTransitionSource` / `.platformHeroNavigationTransition` (macOS compile-time no-op). `TabBarView` owns `galleryHeroNamespace` + `heroMountedRegistry`; `CardSlideSection` scopes only `middleBlockIDs`; `GalleryReducer` / `GallerySheetReducer` carry `heroOrigin` (`nil` for deep/clipboard links, `allowsHeroTransition` gated off for `HomePaneSheet`); `HeaderSection`, `MacGalleryHeroHeader`, `PreviewsSection`, `PreviewsView`, `GalleryList`, `GalleryReadingReducer`, and `DownloadsView` wire `readerHeroNamespace` + `ReaderHeroID` with `finalPage` re-targeting and off-screen `nil` fallback; `ReadingFeature/Platform/ReaderZoomDismissGuard.swift` disables UIKit interactive zoom drag-dismiss so `CloseSwipeGesture` and zoomed panning keep touch ownership while programmatic close zooms out cleanly; `ReduceMotionGatingSourceTests` pins all new `accessibilityReduceMotion` reads. |

---

## 4. Requirements Coverage

| Requirement | Plan(s) | Automated & Audit Status | Remaining Human / Runtime UAT |
|---|---|---|---|
| **LOAD-01** | `35-02`..`35-08`, `35-11` | **Verified** in code, unit suites, `HostedViewTests/SkeletonAccessibilityAndGatingTests`, `EhPandaUITests`, iOS/iPadOS advisory PNG inspection (`1bfdd542d`, `c73a5e3ce`), macOS/visionOS builds, and `fast_check.sh` / SwiftLint. | Live Accessibility Reduce Motion toggle check during active shimmer, macOS/visionOS live window visual inspection, and owner/product baseline review for `../ehpanda-snapshot`. |
| **HERO-01** | `35-01`, `35-09`, `35-10`, `35-11` | **Verified** in `AppTools` (`View+PlatformTransition`), `HeroTransitionIDsTests`, `GalleryHeroTransitionRoutingTests`, `ReaderHeroTransitionTests`, `SkeletonAndHeroTransitionUITests` (`3/3`), macOS no-op build, and visionOS build. | Live 120 Hz hero zoom animation smoothness check on iOS/iPadOS and live visionOS navigation inspection. |
| **HERO-02** | `35-09`, `35-11` | **Verified** in `TabBarView`, `GalleryList`, `HomeView+Sections` (`middleBlockIDs`), `DownloadsView`, `SearchRootView`, `GallerySheetView` (`GallerySheetSizingBridge` preserved, `HomePaneSheet` unchanged), `GalleryView`, and `GalleryHeroTransitionRoutingTests`. | Live tactile zoom feel from Home carousel, Front Page wall, Toplists, lists, and iPad `GallerySheetView` dismissal. |
| **HERO-03** | `35-10`, `35-11` | **Verified** in `HeaderSection`, `MacGalleryHeroHeader`, `PreviewsSection`, `PreviewsView`, `GalleryReadingReducer`, `DownloadsView`, `ReaderZoomDismissGuard`, `ReaderHeroTransitionTests`, and `SkeletonAndHeroTransitionUITests` (`CloseSwipeGesture` coexistence test). | Live interactive feel of Reader cover/preview zoom, `finalPage` return targeting across scrolled preview grids, and `CloseSwipeGesture` edge/downward swipe handoff on physical iPhone/iPad. |
| **HERO-04** | `35-01`, `35-09`, `35-10`, `35-11` | **Verified** in `HeroMountedSourceRegistry` (off-screen/removed-item `nil` fallback), `View+PlatformTransition` (`.crossFade`/`.automatic` fallback and `#if os(macOS)` no-op), `ReduceMotionGatingSourceTests`, and `SkeletonAccessibilityAndGatingTests`. | Live verification of off-screen dismissal fallback, Reduce Motion toggle crossfade behavior, and visionOS / macOS runtime transition polish. |

---

## 5. Remaining Human / Visual-Motion UAT Items

1. **Live 120 Hz Hero Transition Motion & `CloseSwipeGesture` Feel (iPhone & iPad):** Exercise card/row/tile -> `GalleryView` / `GallerySheetView`, Gallery Detail cover/Read/Preview -> `ReadingView`, updated `finalPage` return targeting, off-screen item removal fallback, and `CloseSwipeGesture` inward/downward bubble swipe on physical ProMotion iOS/iPadOS hardware.
2. **Live Reduce Motion Toggle Check:** Toggle Settings -> Accessibility -> Motion -> Reduce Motion while viewing loading skeletons and entering/dismissing Detail and Reader to confirm static shimmer and non-zooming crossfade/system transitions feel clean in real time.
3. **macOS & visionOS Live Window Visual Confirmation:** Inspect `HomeSkeletonView`, `GalleryListSkeleton`, `MacGalleryHeroHeaderSkeletonView`, `GalleryInspectorView` tab skeletons, and `Loading-Vision` glass/Increase-Contrast/Reduce-Transparency rendering plus visionOS Hero Transitions in live macOS and visionOS Simulator / Apple Vision Pro windows (`Build macOS` and `Build visionOS` compilation succeeded; visual advisory captures cover iOS/iPadOS).
4. **Optional Baseline Review (`../ehpanda-snapshot`):** Review the local `.capture/advisory/phase-35-loading/` and `.capture/advisory/phase-35-home-loading/` HTML reports when ready to approve updated loading snapshot baselines (kept separate from Phase 35 implementation per `AGENTS.md`).

---

## 6. Verification Metadata

**Verification approach:** Goal-backward verification against `ROADMAP.md` Phase 35 criteria, `35-UI-SPEC.md` (primary design Updated `2027-01-02`), and `35-01-PLAN.md` through `35-11-PLAN.md` `must_haves`.
**Automated gates passed:** Local `app_storage_isolation.py check` (`0` breaks), `lint_check.py --swiftlint all` (`0` violations), and `fast_check.sh` (`1,511` script tests OK, catalogs/Ruff/ShellCheck/shfmt/actionlint clean) directly executed on `52dd652f1`; remote build-host `FeatureTests` + `HostedViewTests` (`2,226` passed, `0` failed), `EhPandaUITests/SkeletonAndHeroTransitionUITests` (`3/3` passed), `public_api_check.py --platform ios` (`exit=0`) on `1a21a1a8d`; remote build-host `HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests`, `Build macOS`, and `Build visionOS` (`BUILD SUCCEEDED`) re-verified on `c73a5e3ce` / `52dd652f1`; advisory visual captures inspected on `1bfdd542d` and `c73a5e3ce`.
**Human UAT open:** Live 120 Hz hero zoom & `CloseSwipeGesture` tactile feel, live Reduce Motion toggle feel, macOS/visionOS live window visual/runtime confirmation, and optional `../ehpanda-snapshot` baseline approval.
