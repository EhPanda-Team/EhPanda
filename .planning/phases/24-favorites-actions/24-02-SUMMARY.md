---
phase: 24-favorites-actions
plan: "02"
type: execute
subsystem: gallery-detail-favorites-ui
tags: [favorites, localization, swiftui, accessibility, tca, sharing, cross-platform]
requires:
  - phase: 24-01
    provides: FavoritesClient, FavoriteMark, @Shared(.favoriteMarks), Gallery.applying(favoriteMarks:user:)
provides:
  - 6-locale Phase 24 favorites strings across Resources, GalleryFeature, and DownloadsFeature catalogs
  - Context.favoritesFailure and AppAlertState.favoritesFailure persistent diagnostic error toasts
  - FavoriteCategoryPickerSheet shared VoiceOver category picker sheet (recorded in SCROLL-EDGE-INVENTORY.md)
  - CheckedMenuAction, DisabledCheckedMenuLabel, GalleryFavoritesCategoryMenuItems, GalleryFavoritesMenuSection, and GalleryFavoritesAccessibilityActions in AppComponents
  - Gallery Detail filled-heart native Menu(..., primaryAction:) backed by FavoritesClient with single-flight gating, @Shared(.favoriteMarks) sync, diagnostic error toast -> ErrorInfoView, VoiceOver category picker + focus restoration, and Reduce Motion gating
  - Unit tests (FavoritesComponentsTests, GalleryDetailFavoritesTests, GalleryFavoriteStateTests) and hosted UIKit accessibility/spacing tests (HeaderSectionFavoriteAccessibilityTests, HeaderSectionActionSpacingTests)
affects: [24-03, 24-04, 24-05]
actuals:
  tasks: 3
  commits: 4
key-files:
  created:
    - AppPackage/Sources/AppComponents/FavoriteCategoryPickerSheet.swift
    - AppPackage/Sources/AppComponents/GalleryFavoritesMenu.swift
    - AppPackage/Tests/AppComponentsTests/FavoritesComponentsTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryDetailFavoritesTests.swift
    - AppPackage/Tests/HostedViewTests/HeaderSectionFavoriteAccessibilityTests.swift
    - .planning/phases/24-favorites-actions/24-02-SUMMARY.md
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
    - AppPackage/Sources/Resources/ResourceStringSymbols.swift
    - AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/AppModels/Support/AppError+Context.swift
    - AppPackage/Sources/AppComponents/AppAlertState.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Fetch.swift
    - AppPackage/Sources/GalleryFeature/GalleryView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/GalleryFavoriteStateTests.swift
    - AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
key-decisions:
  - "Applied optional accessibilityValue on Gallery Detail's filled heart via a conditional ViewModifier instead of passing an empty string so SwiftLint's accessibility_empty_string rule stays satisfied while leaving unknown categories without an accessibilityValue"
  - "Added .allowsHitTesting(isFavorited) on the overlaid filled-heart Menu so an unfavorited heart never intercepts touches while fading or resting at opacity 0"
  - "Added .isolatedAppStorage on FavoritesComponentsTests and isolated InMemoryStorage in GalleryFavoriteStateTests and GalleryDetailFavoritesTests so parallel suites remain deterministic without cross-test contamination"
  - "Matched Result<Void, AppError> reducer outputs with predicate closures in GalleryDetailFavoritesTests to avoid a Swift 6.4 IRGen key-path crash while asserting exact success/failure and favIndex payloads"
  - "Recorded FavoriteCategoryPickerSheet in SCROLL-EDGE-INVENTORY.md alongside its native soft top scroll-edge modifier"
requirements-completed: [FAV-01, FAV-02, FAV-03, FAV-07, FAV-08, FAV-10]
design-updated: "2026-12-19"
completed: 2026-12-19
status: complete
---

# Phase 24 Plan 02: Shared Favorites UI Components, 6-Locale Copy, and Gallery Detail Filled-Heart Menu

**Implemented the 6-locale Phase 24 string catalog updates, shared `AppComponents` favorites picker/menu/accessibility/error-toast primitives, and Gallery Detail's filled-heart 10-category menu backed by `FavoritesClient`, built from the primary design (`Updated 2026-12-19`).**

## Commits

| Scope | Commit | Description |
| --- | --- | --- |
| Task 1 | `2276ff606` | `feat(24-02): add 6-locale favorites copy and shared AppComponents pickers` |
| Task 2 | `fd54900f5` | `feat(24-02): add Gallery Detail filled-heart category menu and diagnostic error toast` |
| Task 3 | `4f0387a16` | `test(24-02): add Gallery Detail favorites unit and hosted accessibility tests` |
| Summary | (recorded on commit) | `docs(24-02): record plan 24-02 summary and verification` |

All commits are local-only and GPG-signed (`G`) with UTC+8 timestamps; nothing was pushed.

## Changes Delivered

### Task 1: 6-Locale Catalogs, Diagnostic Error Toasts, and Shared `AppComponents` (`2276ff606`)

- Updated all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) across:
  - `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` and `ResourceStringSymbols.swift`: added `add_to_favorites`, `change_category`, `choose_favorite_category`, `remove_from_favorites`, `favorites.add_failed`, `favorites.change_category_failed`, and `favorites.remove_failed`.
  - `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings`: added `accessibility.change_favorite_category` (and removed the two promoted duplicates in Task 2).
  - `AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings`: updated `move_to_folder` across all 6 locales (`Move to` in English).
- Added `Context.favoritesFailure(gid:action:reason:)` in `AppPackage/Sources/AppModels/Support/AppError+Context.swift` (retaining validated numeric `gid`, `action`, and `reason` only, never tokens, cookies, or URLs).
- Added `FavoriteMutationKind`, `AppAlertState.error(title:_:)`, and `AppAlertState.favoritesFailure(_:gid:error:)` (`autoHide: false`, action-specific title, error reason fallback to `localizedDescription`) in `AppPackage/Sources/AppComponents/AppAlertState.swift`.
- Created `AppPackage/Sources/AppComponents/FavoriteCategoryPickerSheet.swift` (`NavigationStack`, inset-grouped `List`, inline title `Choose Favorite Category`, `.cancellationAction` Close button, `.platformScrollEdgeEffect(.soft, for: .top)`, compact-only `.presentationDetents([.medium, .large])`, `.cellRowHover()` before `.disabled`, wrapping `.body` labels, and `.add` / `.changeDisablingCurrent` / `.changeAllowingRemoval` modes) and recorded it in `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`.
- Created `AppPackage/Sources/AppComponents/GalleryFavoritesMenu.swift` (`CheckedMenuAction`, `DisabledCheckedMenuLabel`, `GalleryFavoritesCategoryMenuItems`, `GalleryFavoritesMenuSection`, and reverse-declared `GalleryFavoritesAccessibilityActions`).
- Added `AppPackage/Tests/AppComponentsTests/FavoritesComponentsTests.swift`.

### Task 2: Gallery Detail `FavoritesClient` Migration, Filled-Heart Menu, and Accessibility (`fd54900f5`)

- Added `.module(.favoritesClient)` to `GalleryFeature`, `GalleryFeatureTests`, and `DownloadsFeatureTests` in `AppPackage/Package.swift` and removed promoted duplicates (`accessibility.add_to_favorites`, `accessibility.remove_from_favorites`) from `GalleryFeature/Resources/Localizable.xcstrings`.
- Migrated `GalleryReducer`, `GalleryReducer+Actions`, and `GalleryReducer+Fetch` to `@Dependency(\.favoritesClient)` with zero remaining `FavorGalleryRequest` / `UnfavorGalleryRequest` references in `GalleryFeature`:
  - Added `@Shared(.favoriteMarks)`, `isFavoriteActionInFlight`, `Destination.errorInfo(ErrorInfo)`, and `Destination.favoriteCategoryPicker(FavoriteCategoryPickerSheet.SelectionBehavior)`.
  - Overlaid `@Shared(.favoriteMarks)` on `State.init` and `onPresented`, and wrote server-confirmed favorite state into `@Shared(.favoriteMarks)` on add, move, remove, and detail fetch.
  - Enforced single-flight gating with no optimistic heart switch; failures leave heart/detail/`@Shared(.favoriteMarks)` unchanged, trigger `.error` haptic, and show the persistent diagnostic error toast opening `ErrorInfoView`.
- Updated `GalleryView` and `GalleryView+HeaderSection`:
  - Wired `.toast(..., onErrorTap: { store.send(.presentErrorInfo($0)) })`, `.sheet(item: $store.destination.errorInfo)`, and `.sheet(item: $store.destination.favoriteCategoryPicker, id: \.self, onDismiss: { favoriteButtonFocused = true })`.
  - Upgraded the filled favorite heart to native `Menu(..., primaryAction: unfavorAction)` with `GalleryFavoritesCategoryMenuItems(..., behavior: .changeAllowingRemoval(currentFavoriteSlot))`, preserving circular Liquid Glass geometry and slot tint, VoiceOver `.isSelected` trait, conditional `accessibilityValue`, signed-in `"Change Favorite Category"` rotor action, and Reduce Motion gating.
- Updated `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift` for the two favorite-heart Reduce Motion gates (+2 predicates, +2 gate mentions).

### Task 3: Unit Tests, Hosted Accessibility/Layout Tests, and Full Gates (`4f0387a16`)

- Updated `AppPackage/Tests/DownloadsFeatureTests/GalleryFavoriteStateTests.swift` with `FavoritesClient.noop` and `@Shared(.favoriteMarks)` assertions.
- Added `AppPackage/Tests/GalleryFeatureTests/GalleryDetailFavoritesTests.swift` (9 tests covering add, move via `POST favorites.php` never `addFavorite`, checked-category removal, plain unfavor, single-flight gating, failure recovery + persistent toast + `ErrorInfoView`, picker presentation/routing, `State.init` overlay, and detail fetch sync).
- Added `AppPackage/Tests/HostedViewTests/HeaderSectionFavoriteAccessibilityTests.swift` (5 hosted UIKit accessibility tests covering unfavorited, favorited known custom/default slot, favorited unknown slot, signed-out disabled state, and `FavoriteCategoryPickerSheet` modes).
- Expanded `AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift` to pin identical circular geometry and 6 pt spacing between unfavorited `Menu` and favorited `Menu(..., primaryAction:)` across phone/iPad widths and Dynamic Type sizes (`.large`, `.accessibility3`).

## Verification Results

1. **String catalog check (`Scripts/catalog/check_catalogs.py`):** exit 0 (`0 problems in 25 catalogs, 1170 keys`).
2. **App-storage isolation (`Scripts/lint/app_storage_isolation.py check`):** exit 0 (`0 break(s) of the app-storage isolation rule.`).
3. **Targeted iOS unit & hosted tests (`EhPanda iPhone Air`, iOS 27.3, `FeatureTests` plan):** 336 tests / 619 executions passed, 0 failed, 0 skipped (`** TEST SUCCEEDED **`).
   - `AppComponentsTests`: `FavoritesComponentsTests` (4 passed), `FirstLineCapMetricsTests` (4 passed)
   - `AppToolsTests`: `PointerHoverAuditTests` (5 passed), `ReduceMotionGatingSourceTests` (5 passed)
   - `DownloadsFeatureTests`: `GalleryFavoriteStateTests` (7 passed)
   - `GalleryFeatureTests`: 289 tests passed across all suites including `GalleryDetailFavoritesTests` (9 passed)
   - `HostedViewTests`: `HeaderSectionFavoriteAccessibilityTests` (5 passed), `HeaderSectionActionSpacingTests` (4 passed / parameterized), `GalleryCopyAccessibilityActionsTests` (10 passed), `HeaderSectionDownloadLabelTests` (3 passed)
4. **macOS cross-platform build (`Scripts/lint/platform_build_check.py --platform macos --scheme AppFeature --scheme EhPanda`):** exit 0 (0 compiler warnings/errors, 0 AppKit public API leaks, valid `Info.plist`).
5. **visionOS cross-platform build (`Scripts/lint/platform_build_check.py --platform visionos --scheme AppFeature --scheme EhPanda`):** exit 0 (0 compiler warnings/errors, 0 UIKit public API leaks, valid `Info.plist`).
6. **Full lint gate (`Scripts/lint/lint_check.py`):** exit 0 across all 7 test plans, SwiftLint over every module, app-storage isolation, public API guard, and `Info.plist` keys (0 findings).
