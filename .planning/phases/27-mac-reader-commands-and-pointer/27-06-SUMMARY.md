---
phase: 27-mac-reader-commands-and-pointer
plan: "06"
subsystem: macos-commands-and-focus
tags: [macos, commands, focused-values, keyboard-shortcuts, menu-bar, clipboard]
requires: [27-02, 27-05]
provides:
  - "`MacCommands` (`EhPandaApp`) providing File (`Open Gallery from Clipboard` `⇧⌘O`, `Save Page…` `⌘S`, `Close Reader` / `Close Window` `⌘W`), Edit (`Find…` `⌘F`), View (`⌘1`-`⌘4`, `Reload` `⌘R`, plus system Sidebar `⌃⌘S` and Full Screen `⌃⌘F`), and Gallery (`Read` `⌘↩`, `Download` `⌘D`, `Add/Remove Favorites` `⇧⌘L`, `Open in Browser` `⇧⌘B`, `Copy Link` `⇧⌘C`)"
  - "`MacFocusedValues` (`macMainWindowContext`, `macReaderWindowContext`) strictly scoped to the key window and active sidebar destination so inactive tabs and auxiliary windows (`Settings`, `Login`, `ErrorInfo`, `NewDawn`) never hijack or enable inapplicable commands"
  - "`PresentationReducer.openGalleryFromClipboard` bypassing `clipboardChangeCount`, bringing the main window forward, dismissing any Stage 1 in-window reader overlay, and pushing `GalleryDetail-Mac` or showing the `'EhPanda can only open gallery links.'` toast"
  - "Focused `.searchFocused` toolbar find targeting across all 10 searchable main-window views (`macFindFocusable()`) and removal of duplicate macOS local `⌘R` shortcuts"
  - "`MacCommandsTests` covering tab shortcuts, active-tab isolation, reload/find eligibility, clipboard URL routing, Stage 1 `⌘W` protection, and reader/detail Gallery commands"
affects: [27-07, 27-08]
tech-stack:
  added: []
  patterns:
    - "`@FocusedValue` + `.focusedSceneValue` separating `MacMainWindowContext` and `MacReaderWindowContext` cleanly without `AppKit` imports in shared UI code (`MacWindowActions` isolated in `AppFeature/Platform/MacWindowClose+AppKit.swift`)"
    - "Deterministic `Int` trigger counters (`macFindTriggerID`, `macOpenDownloadMenuRequestID`, `macOpenFavoriteMenuRequestID`) for programmatic focus and anchored macOS menu popovers"
key-files:
  created:
    - .planning/phases/27-mac-reader-commands-and-pointer/27-06-SUMMARY.md
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift
    - AppPackage/Sources/AppFeature/Platform/MacWindowClose+AppKit.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacFocusedValues.swift
    - AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift
  modified:
    - App/EhPandaApp.swift
    - AppPackage/Package.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacReaderWindowRootView.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
    - AppPackage/Sources/AppModels/Support/AppError+Context.swift
    - AppPackage/Sources/AppTools/View+PlatformToolbar.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryFeature/GalleryFavoriteStatus.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Sources/GalleryFeature/GalleryView.swift
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
    - AppPackage/Sources/HomeFeature/History/HistoryView.swift
    - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/SearchFeature/SearchRootView.swift
    - AppPackage/Sources/SearchFeature/SearchView.swift
key-decisions:
  - "Keep `AppReducer+MacCommands.swift` as a dedicated extension file with a unified `ActiveMacDestination` projection so `AppReducer.State` command eligibility, reload routing, find eligibility, and active-tab isolation stay unit-testable without SwiftUI views."
  - "Route `⌘W` centrally through `MacCommands` (`CommandGroup(replacing: .saveItem)`) with `MacWindowActions.closeAttachedSheetIfKey()` and Stage 1 `closeInWindowReader()` priority, replacing the hidden `⌘W` button in `MacWindowBridge.swift`."
  - "Gate `⌘F` focus delivery via `EnvironmentValues.isMacTabActive` per sidebar `Tab` alongside `macFindTriggerID` so inactive mounted tabs never steal toolbar search focus."
  - "Deferred `Check for Updates…` to Phase 32 (`MACDIST-03`)."
requirements-completed: [MAC-07, MAC-08, MAC-11]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 06: macOS Menu Bar Commands & Focused Values Summary

**Implemented the complete macOS menu bar `Commands` architecture, key-window `@FocusedValue` / `.focusedSceneValue` context publishing, explicit clipboard gallery opening (`⇧⌘O`), active-tab-isolated `Gallery` and `Reload` routing, `⌘F` search focus wiring, and safe `⌘W` reader/window dismissal.**

## Performance

- **Completed:** 2026-12-29T06:00:00+08:00
- **Tasks:** 4
- **Files changed:** 34 (`6` created, `28` modified)

## Accomplishments

- **Task 1 (`AppReducer` command routing & clipboard action):** Added `PresentationReducer.Action.openGalleryFromClipboard` (bypassing `clipboardChangeCount` and surfacing `AppError.unsupportedDeepLink` when empty or unrecognized), added `Context.unsupportedLink()`, added `ActiveMacDestination` and pure command-state helpers (`activeMacGalleryState`, `canSelectMacSidebarTab`, `canFocusMainWindowFind`, `canReloadMainWindow(isSignedIn:)`) plus handlers in `AppReducer+MacCommands.swift`, and added deterministic `macOpenDownloadMenuRequestID` / `macOpenFavoriteMenuRequestID` triggers in `GalleryReducer`.
- **Task 2 (`MacFocusedValues`, `MacCommands`, and `EhPandaApp`):** Created `MacFocusedValues.swift`, `MacCommands.swift`, and `AppFeature/Platform/MacWindowClose+AppKit.swift` (isolating `AppKit` window/sheet close helpers behind the `Platform/` boundary), and attached `.commands { MacCommands(launch: appDelegate.launch) }` in `EhPandaApp.swift`.
- **Task 3 (`FocusedSceneValue` publishers, `⌘F`, and `⌘R` deduplication):** Published `macMainWindowContext` from `MacMainWindowRootView` and `macReaderWindowContext` from `MacReaderWindowRootView` (leaving `Settings`, `Login`, `ErrorInfo`, and `NewDawn` unpublished), added `macFindFocusable()` + `isMacTabActive` across `TabBarView` and all 10 searchable views, removed competing macOS local `.keyboardShortcut("r", modifiers: .command)` modifiers across all 7 list/home views, and wired anchored download/favorites popovers in `HeaderSection`.
- **Task 4 (`MacCommandsTests`):** Added 7 unit tests in `MacCommandsTests.swift` covering `⌘1`-`⌘4` and first-launch/modal blocking, active-tab isolation, reload/find eligibility across every destination and loading state, `⇧⌘O` clipboard routing (ignoring `clipboardChangeCount`, dismissing Stage 1 overlay, and error toasts), Stage 1 `⌘W` stack preservation, and detail/reader `Gallery` commands.

## Verification

- **Full `FeatureTests-macOS` (`xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" ...`):** Passed (`2,996` passed out of `3,005` tests / `4,982` parameterized test runs, `9` expected failures, `0` failed, `0` skipped; `7/7` passed in `MacCommandsTests`).
- **Platform Gates (`Scripts/lint/platform_build_check.py`):**
  - macOS (`--platform macos`): exited `0` (`0` compiler warnings/errors, `0` AppKit public API leaks, Info.plist check passed).
  - visionOS (`--platform visionos`): exited `0` (`0` compiler warnings/errors, `0` UIKit public API leaks, Info.plist check passed).
- **SwiftLint (`swiftlint lint --strict --config .swiftlint.yml App AppPackage`):** `0` violations, `0` serious across `1,268` files.
- **Fast Checks, Isolation, and Catalogs:**
  - `Scripts/lint/fast_check.sh`: exited `0` (`43 + 201 + 52 + 115 + 483 + 608 = 1,502` script tests OK, cookie audit, Ruff, ShellCheck, shfmt, actionlint passed).
  - `Scripts/lint/app_storage_isolation.py check`: `0` breaks.
  - `Scripts/catalog/check_catalogs.py`: `0` problems in `26` catalogs, `1,280` keys.

## Deviations from Plan

- Added `FavoritesClient` and `GalleryClient` dependencies to `AppFeature` (and `AppFeatureTests`) in `AppPackage/Package.swift` so reader-window `Gallery > Download` (`⌘D`) and `Gallery > Add/Remove Favorites` (`⇧⌘L`) can act when invoked directly from a standalone `Reader-Mac` window.
- Isolated macOS `AppReducer` command helpers in `AppReducer+MacCommands.swift` to keep `AppReducer.swift` below the 1,000-line SwiftLint `file_length` limit.

## Next Phase Readiness

- Plan `27-07` / `27-08` can exercise all macOS menu bar commands, `⌘1`-`⌘4`, `⌘R`, `⌘F`, `⇧⌘O`, `⌘S`, `⌘W`, and `Gallery` shortcuts against `MacCommands` and `MacFocusedValues`.

---
*Phase: 27-mac-reader-commands-and-pointer*
*Completed: 2026-12-29*
