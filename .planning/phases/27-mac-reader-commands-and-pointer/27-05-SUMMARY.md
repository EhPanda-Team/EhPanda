---
phase: 27-mac-reader-commands-and-pointer
plan: "05"
subsystem: macos-reader-window
tags: [macos, reader, windowgroup, overlay, routing, spike]
requires: [27-01, 27-04]
provides:
  - "Unified `AppReducer`-owned `macReaderSessions` (`MacReaderSessionReducer`) fed by all 4 macOS reader openers (`GalleryReducer`, `PreviewsReducer`, `DownloadsReducer`, `GalleryReadingReducer`) via `.delegate(.openMacReader)` while preserving iOS/iPadOS `.platformFullScreenCover`"
  - "Stage 1 (`Reader-InWindow-Mac`) full-window overlay host inside `MacMainWindowRootView.inWindowReaderHost` with `TabBarView` hit-test/accessibility isolation, `⌘W` interception, and deep-link overlay dismissal"
  - "Stage 2 (`Reader-Mac`) separate reader scene (`WindowGroup(id: MacWindowSceneID.reader, for: String.self)`) backed by `MacReaderWindowRootView`, `MacWindowCloseObserver`, and `MacWindowBridge(handlesReaderWindows: true)` after passing all 4 spike gates (`27-05-SPIKE.md`)"
  - "App-level macOS reader flush coverage across `onScenePhaseChange(.background)` and app termination (`AppLaunch.flushReadingProgressForQuit`), plus `MacReaderRoutingTests` and D-29 Reduce Motion audit alignment"
affects: [27-06, 27-07, 27-08]
tech-stack:
  added: []
  patterns:
    - "`MacReaderHostMode` (`.inWindow` / `.standaloneWindow`) with `MacReaderSessionReducer` composed before parent `Reduce` in `AppReducer` so `.onPerformDismiss` flushes reading progress before element removal"
    - "`MacWindowCloseObserver` observing `NSWindow.willCloseNotification` without replacing `NSWindow.delegate`, paired with `MacWindowBridge(handlesReaderWindows: true)` exclusively on `MacMainWindowRootView`"
key-files:
  created:
    - .planning/phases/27-mac-reader-commands-and-pointer/27-05-SPIKE.md
    - .planning/phases/27-mac-reader-commands-and-pointer/27-05-SUMMARY.md
    - AppPackage/Sources/AppFeature/DataFlow/MacReaderSession.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacReaderWindowRootView.swift
    - AppPackage/Sources/AppFeature/View/Mac/Platform/MacWindowCloseObserver.swift
    - AppPackage/Tests/AppFeatureTests/MacReaderRoutingTests.swift
  modified:
    - App/AppDelegate.swift
    - App/EhPandaApp.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift
    - AppPackage/Sources/AppLaunchAutomationClient/AppLaunchAutomation.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryNavigation.swift
    - AppPackage/Sources/GalleryFeature/GalleryReading/GalleryReadingReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Download.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift
    - AppPackage/Sources/GalleryFeature/Previews/PreviewsReducer.swift
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift
    - AppPackage/Sources/HomeFeature/History/HistoryReducer.swift
    - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
    - AppPackage/Sources/HomeFeature/HomeReducer.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingView+Mac.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift
    - AppPackage/Sources/SearchFeature/SearchReducer.swift
    - AppPackage/Sources/SearchFeature/SearchRootReducer.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Sources/SettingFeature/SettingReducer.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsReducerActionTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsReducerReadingDismissTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/GalleryReducerObserveTests.swift
    - AppPackage/Tests/DownloadsFeatureTests/PreviewsReducerDownloadTests.swift
    - AppPackage/Tests/FavoritesFeatureTests/ReadingEntryTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryCaptureRouteTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryReadingHistoryTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryReadingLifecycleTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryReadingProgressTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryReadingReducerTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryReadingSeedTests.swift
key-decisions:
  - "Ship Stage 2 (`Reader-Mac`, `WindowGroup(id: MacWindowSceneID.reader, for: String.self)`) after passing all 4 spike criteria recorded in `27-05-SPIKE.md`, while retaining Stage 1 (`Reader-InWindow-Mac`) overlay support and tests."
  - "Restrict `openWindow(id: MacWindowSceneID.reader, value:)` dispatch to `MacMainWindowRootView`'s `MacWindowBridge` (`handlesReaderWindows = true`) so secondary reader windows never duplicate `WindowGroup(for:)` scenes."
  - "Compose `EmptyReducer().forEach(\\.macReaderSessions, ...)` before `AppReducer`'s parent `Reduce` so `ReadingReducer.Action.onPerformDismiss` flushes reading progress before `finishClosingMacReader` removes the session and refreshes detail progress rings."
  - "Move `ReadingView`'s macOS thumbnail-strip pin animation property and zoom reset helper into `ReadingView.swift` and keep pure `.opacity` transitions ungated across `MacWindowBridge`, `MacReaderChrome`, and `ReadingView+Mac`, aligning with Phase 16 D-29 and `ReduceMotionGatingSourceTests`."
requirements-completed: [MAC-06, MAC-07]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 05: Host Reader in macOS App Architecture Summary

**Unified all 4 macOS reader entry points into `AppReducer`-owned `MacReaderSession` state, built Stage 1 (`Reader-InWindow-Mac`) and Stage 2 (`Reader-Mac`) hosting, verified all 4 Stage 2 `WindowGroup(for: String.self)` spike criteria, and locked Stage 2 (`Reader-Mac`) as the shipping macOS presentation mode.**

## Performance

- **Completed:** 2026-12-29T04:28:00+08:00
- **Tasks:** 4
- **Files changed:** 50 (`6` created, `44` modified)

## Accomplishments

- **Task 1 (`AppReducer` session routing across all 4 openers):** Added `explicitStartPage: Int?` to `ReadingReducer.State`, `usesMacWindowRouting` + `.delegate(.openMacReader)` across `GalleryReducer`, `PreviewsReducer`, `DownloadsReducer`, and `GalleryReadingReducer`, navigation forwarding across `GalleryNavigation`, `HomeFeature`, `SearchFeature`, `FavoritesFeature`, `SettingFeature`, and `TabBarReducer`, `MacReaderSessionReducer` + deduplication / flush / ring refresh helpers in `MacReaderSession.swift`, and quit-time flush via `AppLaunch.flushReadingProgressForQuit()`.
- **Task 2 (Stage 1 `Reader-InWindow-Mac`):** Hosted `ReadingView(store:macPresentationMode:.inWindow,onErrorTap:)` inside `MacMainWindowRootView.inWindowReaderHost` with main toolbar hiding, `TabBarView` hit-testing and accessibility isolation, hidden `⌘W` close interception, and automatic progress-flushing overlay dismissal on deep-link / clipboard gallery navigation.
- **Task 3 (Stage 2 `Reader-Mac` spike -> shipped):** Added `MacWindowSceneID.reader` (`WindowGroup(for: String.self)` in `EhPandaApp.swift`), `MacReaderWindowRootView`, and `MacWindowCloseObserver`; resolved duplicate-window spawning by limiting `handlesReaderWindows: true` to `MacMainWindowRootView`'s `MacWindowBridge`; passed all 4 spike criteria under background GUI verification (`27-05-SPIKE.md`).
- **Task 4 (`MacReaderRoutingTests` & D-29 test alignment):** Added `MacReaderRoutingTests` (`8` test cases covering all 4 openers, deduplicated page sync vs position preservation, dismissal flush & detail ring refresh, background multi-session flush, Stage 1 deep-link dismissal, and diagnostic `ErrorInfo` window routing), updated `11` existing local-sheet tests with `usesMacWindowRouting: false`, fixed `forEach` ordering in `AppReducer.body`, and updated `ReduceMotionGatingSourceTests` alongside D-29 opacity/position alignment.

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `fb7ba742b` | `feat(macos): host macOS reader sessions in AppReducer and ship Stage 2 Reader-Mac window` |

Local GPG-signed commits (`G`, `+08:00`); not pushed.

## Verification

- **Full `FeatureTests-macOS` (`xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" ...`):** Passed (`2,989` passed out of `2,998` tests / `4,975` parameterized test runs, `9` expected failures, `0` failed, `0` skipped; `0` failures in `MacReaderRoutingTests`, `ReduceMotionGatingSourceTests`, `GalleryFeatureTests`, `DownloadsFeatureTests`, `ReadingFeatureTests`, and `FavoritesFeatureTests`).
- **Platform Gates (`Scripts/lint/platform_build_check.py`):**
  - macOS (`--platform macos`): exited `0` (`0` compiler warnings/errors, `0` AppKit public API leaks, Info.plist check passed).
  - visionOS (`--platform visionos`): exited `0` (`0` compiler warnings/errors, `0` UIKit public API leaks, Info.plist check passed).
- **SwiftLint (`swiftlint lint --strict --config .swiftlint.yml App AppPackage`):** `0` violations, `0` serious across `1,263` files.
- **Fast Checks, Isolation, and Catalogs:**
  - `Scripts/lint/fast_check.sh`: exited `0` (`43 + 201 + 52 + 115 + 483 + 608 = 1,502` script tests OK, cookie audit, Ruff, ShellCheck, shfmt, actionlint passed).
  - `Scripts/lint/app_storage_isolation.py check`: `0` breaks.
  - `Scripts/catalog/check_catalogs.py`: `0` problems in `26` catalogs, `1,280` keys.

## Deviations from Plan

- Fixed `AppReducer.body` composition order by moving `EmptyReducer().forEach(\.macReaderSessions, ...)` ahead of the parent `Reduce` after `MacReaderRoutingTests` uncovered a TCA `forEach` missing-element issue and eager session removal before `ReadingReducer.onPerformDismiss` could flush progress.
- Aligned D-29 Reduce Motion gating across `MacWindowBridge.swift`, `MacReaderChrome.swift`, `ReadingView.swift`, `ReadingView+Mac.swift`, and `ReduceMotionGatingSourceTests.swift` so full `FeatureTests-macOS` (including `AppToolsTests`) passes cleanly.
- Added `#if DEBUG` `AppLaunchAutomation.launchEnvironment()` in `AppLaunchAutomation.swift`, `UITestAutomation.swift`, and `AppDelegateReducer.swift` so background macOS GUI verification receives `EHPANDA_UITEST_*` arguments via `NSProcessInfo.processInfo.arguments` when launched without Xcode schemes.

## Next Phase Readiness

- Phase 27 Plan `27-06` (`Commands` menu bar & `Reader-Mac` keyboard/action wiring) can bind Menu Bar reader commands directly to `AppReducer.macReaderSessions` and focused reader scenes.

---
*Phase: 27-mac-reader-commands-and-pointer*
*Completed: 2026-12-29*
