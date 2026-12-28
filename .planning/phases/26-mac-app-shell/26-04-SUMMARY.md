---
phase: 26-mac-app-shell
plan: "04"
type: execute
subsystem: macos-app-shell-and-routing
tags: [macos, app-shell, sidebar, navigation, deep-links, quit-confirmation]
requires: ["26-02"]
provides:
  - "Single-instance macOS main Window (1280x800), non-resizable FirstLaunch gate (640x660) -> main handoff, Settings scene, and standalone Login/ErrorInfo/NewDawn Window scenes in App/EhPandaApp.swift"
  - "macOS NSApplicationDelegate quit confirmation alert when active downloads exist and Dock reopen window activation in App/AppDelegate.swift"
  - "TabBarView .sidebarAdaptable sidebar with Home, Search (role: .search), Browse TabSection (Front Page, Popular, Watched, Toplists, History), Library TabSection (Favorites, Downloads), and no Settings item"
  - "Push-only macOS gallery routing in WindowSizeClasses, PresentationReducer, AppReducer, and MacBrowseReducer"
  - "MacWindowBridge SwiftUI window-request bridge and window root views for Wave 3 SettingFeature hookup"
  - "MacRoutingReducerTests covering WindowSizeClasses, PresentationReducer push delegates, all 9 sidebar column stacks, and MacWindowRequest lifecycle"
affects: [26-07]
actuals:
  tasks: 4
  commits: 3
  plan_head_before: abd92cf38
  plan_head_after: 09cb8bc02
tech-stack:
  added: []
  patterns:
    - "MacBrowseReducer isolates the 5 Browse sidebar column stacks (FrontPage, Popular, Watched, Toplists, History) inside AppFeature without modifying HomeFeature reducer logic"
    - "PresentationReducer uses usesMacWindowRouting (default true on macOS, injectable in tests) to emit pushDeepLinkGallery/openErrorInfoWindow/openNewDawnWindow delegates instead of presenting sheets"
key-files:
  created:
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
    - AppPackage/Tests/AppFeatureTests/MacRoutingReducerTests.swift
  modified:
    - App/EhPandaApp.swift
    - App/AppDelegate.swift
    - AppPackage/Sources/AppModels/Support/TabBarItemType.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
    - AppPackage/Sources/AppFeature/DataFlow/WindowSizeClasses.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift
    - AppPackage/Sources/AppFeature/Resources/Localizable.xcstrings
decisions:
  - "Cherry-picked 26-05 prerequisite visibility commit 6d3c1298a (from 8f1d61863) onto feat/26-04 so HomeFeature's 5 Browse views are public for TabSection(.browse) without editing 26-05 files directly"
  - "Used single-instance Window scenes for ErrorInfo (error-info) and NewDawn (new-dawn) backed by AppReducer activeMacErrorInfo/activeMacNewDawn because ErrorInfo is Hashable/Equatable without Codable"
  - "Moved cross-surface favorites forwarding extension from AppReducer.swift to TabBarReducer.swift alongside MacBrowseReducer to keep AppReducer.swift under SwiftLint's 1000-line limit"
requirements-completed: [MAC-01, MAC-02, MAC-03, MAC-04, MAC-10, MAC-14]
coverage:
  - id: T1
    description: "Push-only gallery routing and macOS window requests in AppReducer, PresentationReducer, WindowSizeClasses, and MacBrowseReducer"
    requirement: MAC-02, MAC-03, MAC-14
    verification:
      - kind: unit
        ref: "AppFeatureTests + AppModelsTests (507 tests, 924 executions, incl. 14 MacRoutingReducerTests executions)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos"
        status: pass
    human_judgment: false
  - id: T2
    description: "macOS .sidebarAdaptable TabBarView, MacWindowBridge, FirstLaunch -> main handoff, and 6-locale AppFeature catalog strings"
    requirement: MAC-02, MAC-04
    verification:
      - kind: catalog-check
        ref: "Scripts/catalog/check_catalogs.py (0 problems in 26 catalogs, 1255 keys)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos"
        status: pass
    human_judgment: false
  - id: T3
    description: "macOS scenes in App/EhPandaApp.swift and active-download quit confirmation in App/AppDelegate.swift"
    requirement: MAC-01, MAC-04, MAC-10
    verification:
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
      - kind: lint
        ref: "Scripts/lint/lint_check.py --swiftlint all (0 violations)"
        status: pass
    human_judgment: false
  - id: T4
    description: "MacRoutingReducerTests and iOS Simulator regression verification"
    requirement: MAC-03, MAC-14
    verification:
      - kind: unit
        ref: "FeatureTests (AppFeatureTests + AppModelsTests: 507 tests, 924 executions, 0 failed)"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 26 Plan 04: macOS App Shell, Sidebar Navigation & Routing Summary

**Implemented the native macOS multi-scene application shell, `.sidebarAdaptable` sidebar hierarchy, push-only gallery and deep-link routing, `FirstLaunch` -> `main` window handoff, and active-download quit confirmation.**

## Accomplishments

- **Multi-scene macOS entry & quit confirmation (`MAC-01`, `MAC-04`, `MAC-10`):** Updated `App/EhPandaApp.swift` with a single-instance `Window("EhPanda", id: "main")` (`1280x800`), a non-resizable `FirstLaunch` gate (`640x660`) launched conditionally via `.defaultLaunchBehavior` and `.handlesExternalEvents`, a `Settings` scene (`800x720`), and standalone `Window` scenes for `Login` (`480x600`), `ErrorInfo` (`520x460`), and `NewDawn` (`480x540`, `.windowStyle(.hiddenTitleBar)`). Implemented `applicationShouldTerminate(_:)` in `App/AppDelegate.swift` to check `AppLaunch.hasActiveDownloads()` (without initializing `DownloadClient` while locked behind the age wall), show the native `"Downloads in Progress"` `NSAlert` (`"Pause & Quit"` / `"Cancel"`), and call `pauseActiveDownloadsForQuit()` before replying, plus `applicationShouldHandleReopen(_:hasVisibleWindows:)` for Dock window restoration.
- **Sidebar-adaptable navigation & window bridge (`MAC-02`, `MAC-04`):** Extended `AppPackage/Sources/AppModels/Support/TabBarItemType.swift` with `MacSidebarItem` and updated `AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift` to render `.tabViewStyle(.sidebarAdaptable)` with top-level `Home` and `Search` (`Tab(role: .search)`), `TabSection("Browse")` (`Front Page`, `Popular`, `Watched`, `Toplists`, `History`), and `TabSection("Library")` (`Favorites`, `Downloads`), omitting `Settings`. Added `AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift` for `FirstLaunch` -> `main` handoff and `openWindow` routing, plus 6-locale entries in `AppPackage/Sources/AppFeature/Resources/Localizable.xcstrings`.
- **Push-only macOS routing (`MAC-03`, `MAC-14`):** Updated `WindowSizeClasses.swift` (`presentsModally == false` on macOS), `PresentationReducer.swift` (emitting `.delegate(.pushDeepLinkGallery)` / `.openErrorInfoWindow` / `.openNewDawnWindow` instead of sheets), `TabBarReducer.swift` (`MacBrowseReducer` owning the 5 Browse column stacks and reading-flush/favorites forwarding), and `AppReducer.swift` (pushing deep links and clipboard links onto the active sidebar column stack and tracking `pendingMacWindowRequest`).
- **Tests (`MAC-03`, `MAC-14`):** Added `AppPackage/Tests/AppFeatureTests/MacRoutingReducerTests.swift` covering `WindowSizeClasses`, `PresentationReducer` deep-link and clipboard push routing (with reading progress and comment target preservation), `AppReducer` pushes across all 9 `MacSidebarItem` columns, and `MacWindowRequest` lifecycle.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Prereq (26-05) | `6d3c1298a` | `feat(home): expose browse list views publicly for macOS shell` (cherry-picked from `8f1d61863`) |
| Task 1 | `0cf285f0e` | `feat(macos): wire push-only gallery routing and macOS window requests` |
| Tasks 2-3 | `a4972807e` | `feat(macos): add sidebar-adaptable main shell, scenes, and quit confirmation` |
| Task 4 | `09cb8bc02` | `test(app): add MacRoutingReducerTests for macOS push and window routing` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- `Scripts/lint/fast_check.sh`: passed (dependency allowlist, string catalogs `0 problems in 26 catalogs, 1255 keys`, 43 + 201 + 52 + 115 + 483 + 608 script unit tests, cookie audit, Ruff, ShellCheck, shfmt, actionlint).
- `Scripts/lint/lint_check.py --swiftlint all`: `SwiftLint: no violation.`
- `Scripts/lint/platform_build_check.py --platform macos`:
  - `No compiler warning or error in repository code for macOS.`
  - `No public declaration of a shared module names an AppKit type on macOS.` (`public_api_check.py`)
  - `The built Info.plist of macOS has the right iOS-only keys.` (`bundle_keys.py`)
- `Scripts/lint/platform_build_check.py --platform visionos`:
  - `No compiler warning or error in repository code for visionOS.`
  - `No public declaration of a shared module names a UIKit type on visionOS.` (`public_api_check.py`)
  - `The built Info.plist of visionOS has the right iOS-only keys.` (`bundle_keys.py`)
- iOS Simulator unit tests (`FeatureTests` on temporary `EhPanda 26-04 iPhone Air`, iOS 27.3, deleted after run):
  - `AppFeatureTests` + `AppModelsTests`: `507` tests (`924` parameterized executions), `0` failed, `0` skipped (`MacRoutingReducerTests`: `14/14` passed).

## Deviations from Plan

- Coordinated with parallel plan `26-05` to cherry-pick its 5-file public view exposure commit (`8f1d61863` -> `6d3c1298a` on `feat/26-04`) so `AppFeature` could host `FrontPageView`, `PopularView`, `WatchedView`, `ToplistsView`, and `HistoryView` directly in `TabSection(.browse)` while keeping all own commits strictly disjoint in `26-04` files.
- Used single-instance `Window("Error", id: "error-info")` and `Window("New Dawn", id: "new-dawn")` backed by `AppReducer` state (`activeMacErrorInfo`, `activeMacNewDawn`) instead of value-parameterized `WindowGroup(for: ErrorInfo.self)` because `ErrorInfo` does not conform to `Codable`.
- Kept `RootView.swift` untouched because `EhPandaApp` uses `MacMainWindowRootView` and `MacFirstLaunchWindowRootView` on macOS while keeping `RootView` unchanged for iOS and visionOS.

## Next Phase Readiness

- `26-07` can wire `SettingView`'s macOS sidebar layout and connect `LoginView` inside `MacLoginWindowRootView` in `AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift` cleanly.

---
*Phase: 26-mac-app-shell*
*Completed: 2026-12-28*
