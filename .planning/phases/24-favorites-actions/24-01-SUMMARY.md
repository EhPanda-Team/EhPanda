---
phase: 24-favorites-actions
plan: "01"
type: execute
subsystem: favorites-networking-client
tags: [favorites, networking, parser, tca, sharing, swift-testing, cross-platform]
requires: []
provides:
  - Parser.parseModifyFavoritesResponse(doc:) and Parser.parseAddFavoriteResponse(doc:) HTML response validators
  - ModifyFavoritesAction, ModifyFavoritesRequest (batch-ready POST favorites.php), hardened FavorGalleryRequest (attempts 1 + HTML verification), and delegating UnfavorGalleryRequest
  - FavoritesClient module (AppPackage/Sources/FavoritesClient/) with Swift 6 Sendable typed-throws batch and single-item APIs plus DependencyKey (.live, .noop, .unimplemented, .failing)
  - FavoriteMark, session-scoped @Shared(.favoriteMarks), and Gallery.applying(favoriteMarks:user:) pure overlay helper in AppModels
  - Atomic @Shared(.favoriteMarks) clearing on sign-out in SettingReducer
  - Parallelizable FavoritesClientTests target registered in FeatureTests.xctestplan plus SettingReducerTests logout coverage
affects: [24-02, 24-03, 24-04, 24-05]
actuals:
  tasks: 3
  commits: 3
key-files:
  created:
    - AppPackage/Sources/FavoritesClient/.swiftlint.yml
    - AppPackage/Sources/FavoritesClient/FavoritesClient.swift
    - AppPackage/Sources/AppModels/Gallery/FavoriteMark.swift
    - AppPackage/Tests/ParserFeatureTests/Other/FavoritesResponseParserTests.swift
    - AppPackage/Tests/FavoritesClientTests/.swiftlint.yml
    - AppPackage/Tests/FavoritesClientTests/FavoritesClientTests.swift
    - .planning/phases/24-favorites-actions/24-01-SUMMARY.md
  modified:
    - AppPackage/Package.swift
    - AppPackage/Tests/FeatureTests.xctestplan
    - AppPackage/Sources/ParserFeature/Parser+Favorite.swift
    - AppPackage/Sources/NetworkingFeature/Request+Account.swift
    - AppPackage/Sources/AppModels/Gallery/Gallery.swift
    - AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift
    - AppPackage/Sources/SettingFeature/SettingReducer.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift
    - AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift
key-decisions:
  - "Kept UnfavorGalleryRequest publicly intact and delegated it directly to ModifyFavoritesRequest(.delete) so existing GalleryFeature callers continue compiling cleanly until Plan 24-02 migrates them to FavoritesClient"
  - "Used ordered [URLQueryItem] encoding via formURLEncodedString() and attempts: 1 with requireSuccessStatus and HTML response validation on every favorites write request so partial failures are never replayed or silently accepted"
  - "Stored session favorite marks in memory only via InMemoryKey (@Shared(.favoriteMarks)) and applied them purely through Gallery.applying(favoriteMarks:user:) without adding persisted favorite fields to GalleryHistoryEntry or DownloadManifest"
  - "Compared FavorGalleryRequest URLs via URLComponents (scheme, host, path, Set(queryItems)) in FavoritesClientTests because URLUtil.addFavorite builds its query parameters from a dictionary whose iteration order varies across runs"
requirements-completed: [FAV-06, FAV-07, FAV-08, FAV-10]
completed: 2026-12-19
status: complete
---

# Phase 24 Plan 01: Write-Safe Favorites Networking, FavoritesClient, and Session Overlay

**Implemented the non-UI favorites foundation: HTML response validators, single-attempt batch-ready `ModifyFavoritesRequest` and hardened `FavorGalleryRequest`, the dedicated `FavoritesClient` dependency module, session-scoped `@Shared(.favoriteMarks)` with `Gallery.applying(favoriteMarks:user:)`, logout clearing in `SettingReducer`, and full unit, lint, and cross-platform build verification.**

## Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `2c9f32794` | `feat(24-01): add favorites write validators and ModifyFavoritesRequest` |
| Task 2 | `c60faac9d` | `feat(24-01): add FavoritesClient, session favoriteMarks, and logout clearing` |
| Task 3 | `d2f886a20` | `test(24-01): add FavoritesClientTests and logout favoriteMarks coverage` |

All commits are local-only and GPG-signed (`G`); nothing was pushed.

## Changes Delivered

### Task 1: Favorites HTML Validators and Write-Safe Requests (`2c9f32794`)

- Added `Parser.parseModifyFavoritesResponse(doc:)` and `Parser.parseAddFavoriteResponse(doc:)` in `AppPackage/Sources/ParserFeature/Parser+Favorite.swift`.
  - `parseModifyFavoritesResponse(doc:)` accepts populated Favorites management pages (`#favform` + `#favsel`) and empty Favorites pages carrying all 10 `.fp` category boxes (`favorites.php?favcat=`), never assumes the modified gallery appears on page 1, and rejects login walls, `kokomade.jpg`, IP ban pages, `<div class="d">` error boxes, unrelated site pages, and empty HTML.
  - `parseAddFavoriteResponse(doc:)` accepts completion popup scripts (`window.close` or `window.opener`) when no form or `#nb` navigation bar is present, and rejects re-rendered add forms, login walls, `kokomade.jpg`, `"Key missing"` / `"Gallery not found"`, error boxes, unrelated pages, and empty HTML.
- Added `ModifyFavoritesAction` (`.move(Int)`, `.delete`), `ModifyFavoritesRequest`, hardened `FavorGalleryRequest` (with defaulted `note: String = ""`), and delegated `UnfavorGalleryRequest` to `ModifyFavoritesRequest(.delete)` in `AppPackage/Sources/NetworkingFeature/Request+Account.swift`.
  - All favorites writes validate inputs before sending, encode ordered `[URLQueryItem]` fields via `formURLEncodedString()`, execute once (`attempts: 1`), enforce `requireSuccessStatus`, and validate 2xx HTML responses.
- Added `AppPackage/Tests/ParserFeatureTests/Other/FavoritesResponseParserTests.swift` and expanded `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift`.

### Task 2: `FavoritesClient`, `@Shared(.favoriteMarks)`, and Logout Clearing (`c60faac9d`)

- Created `AppPackage/Sources/FavoritesClient/.swiftlint.yml` (`parent_config: ../../../.swiftlint.yml`) and `AppPackage/Sources/FavoritesClient/FavoritesClient.swift` and registered `.favoritesClient` in `AppPackage/Package.swift`.
  - Exposes Swift 6 `Sendable` typed-throws (`async throws(AppError)`) batch-ready `addFavorite`, `moveFavorites`, and `removeFavorites`, single-item helpers `moveFavorite(host:gid:to:)` and `removeFavorite(host:gid:)`, `live`, `live(urlSession:)`, `noop`, `unimplemented`, `failing(_:)`, and `FavoritesClientKey` / `DependencyValues.favoritesClient`.
- Added `FavoriteMark` (`AppPackage/Sources/AppModels/Gallery/FavoriteMark.swift`), `SharedKey.favoriteMarks` (`InMemoryKey<[String: FavoriteMark]>`, default `[:]`, in `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift`), and `Gallery.applying(favoriteMarks:user:)` in `AppPackage/Sources/AppModels/Gallery/Gallery.swift`.
- Added `@Shared(.favoriteMarks)` to `SettingReducer.State` and cleared it in `SettingReducer+Body.swift` on `.account(.onLogoutConfirmButtonTapped)` alongside `@Shared(.user)` and cookies.

### Task 3: `FavoritesClientTests`, Logout Coverage, and Full Gates (`d2f886a20`)

- Registered `FavoritesClientTests` in `AppPackage/Package.swift` (via `.testTarget(module:)`) and `AppPackage/Tests/FeatureTests.xctestplan` (`"parallelizable": true`), and added `AppPackage/Tests/FavoritesClientTests/.swiftlint.yml`.
- Added `AppPackage/Tests/FavoritesClientTests/FavoritesClientTests.swift` covering `FavoritesClient.live(urlSession:)` over a token-isolated `URLProtocol` stub backed by `Synchronization.Mutex`, single-item helpers, `.noop` / `.failing(_:)` / dependency injection, `@Shared(.favoriteMarks)`, and all `Gallery.applying(favoriteMarks:user:)` overlay cases.
- Added `logoutClearsSharedFavoriteMarksAlongsideUserAndCookies` to `AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift`.

## Verification Results

1. **Targeted iOS unit tests (`EhPanda iPhone Air`, iOS 27.3, `FeatureTests` plan):** 180 passed, 0 failed (`** TEST SUCCEEDED **`).
   - `AccountRequestBaselineTests`: 63 passed
   - `FavoritesClientTests`: 12 passed
   - `FavoritesResponseParserTests`: 30 passed
   - `GalleryDetailParserTests`: 15 passed
   - `GalleryFavoriteStateTests`: 7 passed
   - `GalleryStatusFieldsTests`: 6 passed
   - `GalleryStatusParserTests`: 36 passed
   - `SettingReducerTests`: 3 passed
   - `UserFavoriteSlotTests`: 8 passed
2. **App-storage isolation (`python3 Scripts/lint/app_storage_isolation.py check`):** exit 0 (`0 break(s) of the app-storage isolation rule.`).
3. **Test network guard (`python3 Scripts/live-check/test_network_guard.py`):** exit 0 (`Ran 6 tests`, `OK`).
4. **macOS cross-platform build (`Scripts/lint/platform_build_check.py --platform macos --scheme FavoritesClient --scheme AppFeature --scheme EhPanda`):** exit 0 (0 compiler warnings/errors, 0 AppKit public API leaks, valid `Info.plist`).
5. **visionOS cross-platform build (`Scripts/lint/platform_build_check.py --platform visionos --scheme FavoritesClient --scheme AppFeature --scheme EhPanda`):** exit 0 (0 compiler warnings/errors, 0 UIKit public API leaks, valid `Info.plist`).
6. **Full lint gate (`Scripts/lint/lint_check.py`):** exit 0 across all 7 test plans, SwiftLint over every module (including `FavoritesClient` and `FavoritesClientTests`), app-storage isolation, public API guard, and `Info.plist` keys (0 findings).

## Boundary Confirmations

- `GalleryHistoryEntry` and `DownloadManifest` were not modified (`git diff` on `AppPackage/Sources/AppModels/Persistent/GalleryHistoryEntry.swift` and `AppPackage/Sources/AppModels/Download/` is empty).
- No UI views, `.xcstrings` catalogs, or Plans 24-02 through 24-05 files were modified.
- Live signed-in site verification of Move (`FAV-11`) remains gated for Plan 24-05 before Move ships.
