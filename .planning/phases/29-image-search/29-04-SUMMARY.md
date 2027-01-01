---
phase: 29-image-search
plan: "04"
type: execute
subsystem: image-search-results-and-mac-commands
tags: [image-search, swiftui, tca, gallery-list, search, macos-commands, accessibility]
requires:
  - phase: 29-image-search
    plan: "03"
provides:
  - Generalized GalleryList with scrollable header slot, header-clearing overlays, custom empty state, and loginAction
  - ImageSearchHeader and ImageSearchNoHitsView for Stage 2 image search results
  - SearchRootReducer/SearchRootView image search toolbar entry and sheet push flow
  - SearchReducer/SearchView dual-source .keyword and .image results mode with neutral chrome, pagination, refresh, filtering, and in-place re-search
  - macOS Edit > Search by Image... (Shift-Command-I), Command-F disablement in .image mode, and Command-R reload parity
  - Parallel unit and hosted AX5 tests in SearchImageResultsTests, MacImageSearchCommandsTests, and ImageSearchResultsAccessibilityTests
  - Early Mac mini Swift 6.4 visibility/import compile fixes across Waves 1-3 files
affects: [phase-29-complete]
actuals:
  tasks: 3
  plan_head_before: 33d0a0e9e
tech-stack:
  added: []
  patterns:
    - "GalleryList generalizes its optional scrollable header and custom empty view behind Header == EmptyView, CustomEmpty == EmptyView convenience init so existing callers stay source-compatible"
    - "SearchReducer keeps Stage 2 paging and pull-to-refresh inside GalleryClient.fetchImageSearchGalleries/fetchMoreImageSearchGalleries without retaining or re-uploading source image bytes"
    - "SearchView swaps keyword .searchable / Save Search for ImageSearchHeader and neutral .imageSearchResultsTitle while preserving SiteListFilter, SiteListSkip, and GalleryFavoritesReducer parity"
key-files:
  created:
    - AppPackage/Sources/GalleryListComponents/GalleryListFavoriteActions.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchHeader.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchNoHitsView.swift
    - AppPackage/Tests/SearchFeatureTests/SearchImageResultsTests.swift
    - AppPackage/Tests/AppFeatureTests/MacImageSearchCommandsTests.swift
    - AppPackage/Tests/HostedViewTests/ImageSearchResultsAccessibilityTests.swift
  modified:
    - AppPackage/Sources/AppModels/Models/ImageSearch.swift
    - AppPackage/Sources/ImageSearchClient/ImageSearchClient.swift
    - AppPackage/Sources/ImageSearchClient/ImageSearchUploadHostResolver.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchReducer.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/SearchFeature/SearchPath.swift
    - AppPackage/Sources/SearchFeature/SearchRootReducer.swift
    - AppPackage/Sources/SearchFeature/SearchRootView.swift
    - AppPackage/Sources/SearchFeature/SearchReducer.swift
    - AppPackage/Sources/SearchFeature/SearchView.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacFocusedValues.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift
key-decisions:
  - "Moved GalleryListFavoriteActions into its own file (AppPackage/Sources/GalleryListComponents/GalleryListFavoriteActions.swift) so GalleryList.swift remains under the 1000-line SwiftLint error limit"
  - "Marked SearchSource @CasePathable with public import CasePaths in ImageSearch.swift, removed unused public import AppTools, imported AppTools in ImageSearchClient.swift, resolved UploadHostDiscoveryRequest inside ImageSearchUploadHostResolver.init body rather than a public default-argument expression, and used public import ImageSearchClient in ImageSearchReducer.swift for Swift 6.4 strict import visibility"
  - "Used SFSymbol.photoBadgeMagnifyingglass in ImageSearchNoHitsView because photoBadgeQuestionmark is unavailable in SFSafeSymbols 7.0.0"
requirements-completed: [ISEARCH-02, ISEARCH-06, ISEARCH-07, ISEARCH-08, ISEARCH-09]
completed: 2027-01-01
status: complete
---

# Phase 29 Plan 04: Stage 2 Image Search Results, GalleryList Header, and macOS Commands Summary

**Completed Phase 29 end-to-end by generalizing `GalleryList`, adding `ImageSearchHeader` and `ImageSearchNoHitsView`, wiring `.image` results mode across `SearchRootReducer`, `SearchRootView`, `SearchReducer`, `SearchView`, and macOS menu bar commands, resolving Waves 1-3 Swift 6.4 visibility/import compile issues, and adding unit plus hosted AX5 tests.**

## Accomplishments

- **Early Mac mini Waves 1-3 compile fixes:**
  - `AppPackage/Sources/AppModels/Models/ImageSearch.swift`: changed `public import AppTools` to `import AppTools` to satisfy `#UnusedImportAccess`, and added `public import CasePaths` with `@CasePathable` on `SearchSource`.
  - `AppPackage/Sources/ImageSearchClient/ImageSearchClient.swift`: added `import AppTools` for `Defaults`.
  - `AppPackage/Sources/ImageSearchClient/ImageSearchUploadHostResolver.swift`: avoided exposing `internal` `UploadHostDiscoveryRequest` inside a `public` default-argument expression by defaulting `discoverUploadHost` inside the `init` body.
  - `AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchReducer.swift`: changed `import ImageSearchClient` to `public import ImageSearchClient` where `PreparedImageSearch` is exposed on public actions.

- **Task 1 (`GalleryList`, `ImageSearchHeader`, `ImageSearchNoHitsView`):**
  - Generalized `GalleryList<Header: View, CustomEmpty: View>` in `AppPackage/Sources/GalleryListComponents/GalleryList.swift` (with `GalleryListFavoriteActions` extracted to `GalleryListFavoriteActions.swift`) to support an optional scrollable header (`DetailList` and `GridList`), top-element-clearing empty/error overlays via `NoticeBottomReporter`, `showsCustomEmpty`, and `loginAction`, while preserving full source compatibility via `GalleryList where Header == EmptyView, CustomEmpty == EmptyView`.
  - Added `AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchHeader.swift` with neutral thumbnail preview (`48x64` iOS/iPadOS/visionOS, `44x58` macOS, hidden from VoiceOver), neutral `.imageSearchResultsTitle`, wrapping option chips (`ViewThatFits`), and trailing `Edit Image Search` button with `44x44` hit target and AX5 vertical reflow.
  - Added `AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchNoHitsView.swift` with `ViewThatFits` + `ScrollView` AX5 fallback, `TitleWidowGuard`, `SFSymbol.photoBadgeMagnifyingglass`, primary `Edit Image Search` + secondary `Choose Photo` actions, and `AccessibilityIdentifiers.imageSearchNoHitsView`.

- **Task 2 (`SearchFeature` and `AppFeature` macOS wiring):**
  - Updated `AppPackage/Sources/SearchFeature/SearchPath.swift` (`routeKey` `"search/image"` for `.image`), `SearchRootReducer.swift` / `SearchRootView.swift` (leading trailing toolbar `ImageSearchButton` with `Shift-Command-I` on `!os(macOS)`, sheet presentation, push on `.delegate(.completed(session))`), and `SearchReducer.swift` / `SearchView.swift` (`.image` results mode hiding `.searchable`, search suggestions, `Save Search`, keyword history emission, and `AnalyticsSignal.searchPerformed`; active `FiltersButton`, `SiteListFilter`, `SiteListSkip`, and `GalleryFavoritesReducer`; cursor pagination and pull-to-refresh via `galleryClient.fetchImageSearchGalleries`/`fetchMoreImageSearchGalleries` without re-upload; empty-list `isImageSearchNoHits` state; in-place re-search).
  - Updated `AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift`, `AppReducer+MacCommands.swift`, `MacFocusedValues.swift`, `MacWindowBridge.swift`, and `MacCommands.swift` to add `Edit > Search by Image...` (`Shift-Command-I`, switching to Search sidebar if needed and presenting `ImageSearchView`), disable `Command-F` in `.image` mode, and keep `Command-R` reload active.

- **Task 3 (Tests):**
  - Added `AppPackage/Tests/SearchFeatureTests/SearchImageResultsTests.swift` (root completion without history, Stage 2 fetch/pagination/refresh with unimplemented analytics and uploader, no-hits handling, filter/skip/favorite parity, and in-place re-search).
  - Added `AppPackage/Tests/AppFeatureTests/MacImageSearchCommandsTests.swift` (`Command-F` disablement, `Shift-Command-I` sidebar switch and presentation, `Command-R` reload).
  - Added `AppPackage/Tests/HostedViewTests/ImageSearchResultsAccessibilityTests.swift` (hosted `large` and `accessibility5` checks for `ImageSearchHeader` and `ImageSearchNoHitsView`).

## Verification

- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).
- `python3 Scripts/lint/app_storage_isolation.py check`: passed (`0 break(s) of the app-storage isolation rule.`).
- `Scripts/lint/fast_check.sh`: passed (exit 0).
- Note: `xcodebuild` / `swift test` were not executed locally per workspace policy; multi-platform compilation and test suites run on the remote build host.

## Deviations from Plan

- Extracted `GalleryListFavoriteActions` from `GalleryList.swift` into `GalleryListFavoriteActions.swift` to stay below SwiftLint's 1000-line file length limit.
- Used `SFSymbol.photoBadgeMagnifyingglass` instead of `photoBadgeQuestionmark` in `ImageSearchNoHitsView` due to symbol availability in `SFSafeSymbols` 7.0.0.
- Bundled the 3 requested Mac mini compile fixes (+ `ImageSearchReducer.swift` import visibility) into this commit ahead of the full Phase 29 remote compile + test pass.

## Next Phase Readiness

- Phase 29 implementation is feature-complete across Waves 1-4 and ready for remote multi-platform `xcodebuild` and test execution.

---
*Phase: 29-image-search*
*Completed: 2027-01-01*
