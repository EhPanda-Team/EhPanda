---
phase: 26-mac-app-shell
plan: "07"
subsystem: macos-settings-and-standalone-windows
tags: [macos, settings, navigation-split-view, finder, windows, swiftui, tca, swift-testing]
requires: ["26-02", "26-03", "26-04"]
provides:
  - "Native macOS Settings NavigationSplitView (240 pt sidebar) + .formStyle(.grouped) detail NavigationStack in SettingView and SettingReducer"
  - "Hidden iOS-only settings on macOS (App Icon, Privacy Mask, Allow Cellular Downloads, Automatic Layout)"
  - "Finder reveals for Downloads and Logs via ApplicationClient.openDownloadsDirectory() and openLogDirectory() with 6-locale strings"
  - "Standalone macOS window chrome for Login (480x600, symbol-only globe Website button, no Cancel button), ErrorInfo (520x460, no Close button, Esc dismissal), and NewDawn (480x540, full-bleed sky + Esc dismissal) wired through MacWindowBridge"
  - "MacSettingsTests covering macOS sidebar switching, Log directory reveal, nested Account pushes, and standalone Login window lifecycle"
affects: ["26-08"]
tech-stack:
  added: []
  patterns:
    - "Dedicated per-section macOS root states on SettingReducer.State (macAccount, macGeneral, macAppearance, macReading, macLaboratory, macAbout) paired with shared path stack so nested pushes keep the parent sidebar row selected"
    - "Testable usesMacWindowRouting flag on SettingReducer.State (default true on macOS) routing Login requests to @Presents standaloneLogin and Delegate window requests instead of pushing onto path"
key-files:
  created:
    - AppPackage/Tests/SettingFeatureTests/MacSettingsTests.swift
  modified:
    - AppPackage/Sources/SettingFeature/SettingView.swift
    - AppPackage/Sources/SettingFeature/SettingReducer.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift
    - AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift
    - AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift
    - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift
    - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
    - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsReducer.swift
    - AppPackage/Sources/SettingFeature/Components/AboutView.swift
    - AppPackage/Sources/SettingFeature/Login/LoginView.swift
    - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
    - AppPackage/Sources/AppComponents/ErrorInfoView.swift
    - AppPackage/Sources/AppComponents/NewDawnView.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
key-decisions:
  - "Scoped dedicated macOS root stores on SettingReducer.State while reusing path for nested Account and General pushes so sidebar selection remains stable across pushes and clears cleanly on section switches"
  - "Used SettingReducer.Delegate (.openLoginWindow, .dismissLoginWindow, .openErrorInfoWindow) observed by MacWindowBridge alongside macLoginWindowRequestID so repeated Login window opens work cleanly even when standaloneLogin is already initialized"
requirements-completed: [MAC-04, MAC-12, MAC-13]
completed: 2026-12-28
status: complete
---

# Phase 26 Plan 07: macOS Settings Scene & Standalone Windows Summary

**Implemented the native macOS `NavigationSplitView` Settings window (`⌘,`), hid iOS-only settings, wired Finder reveals for Downloads and Logs, connected standalone `Login`/`ErrorInfo`/`NewDawn` windows end to end, and added `MacSettingsTests`.**

## Accomplishments

- **macOS Settings layout (`MAC-04`):** Updated `SettingView`, `SettingReducer`, and `SettingReducer+Body` with a `240 pt` `NavigationSplitView` sidebar listing `Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, and `About`, paired with a `.formStyle(.grouped)` detail `NavigationStack` so nested pushes (`MyTags`, `EhSetting`, `BlockedUsers`, `FilterRules`, `AppActivityLogs`) keep their parent sidebar item highlighted. Switching sidebar items clears stale nested stack items and initializes target section state (`Account`, `General`, `About`).
- **Platform-specific setting visibility (`MAC-13`):** Hid `App Icon` and `Privacy Mask` (with its App Switcher footer) on macOS in `AppearanceSettingView`, hid `Allow Cellular Downloads` (and its Network section) on macOS in `DownloadSettingView`, and hid the orientation-based `Automatic Layout` section on macOS in `ReadingSettingView`. Updated `AccountSettingView` Website picker to `.menu` and added `.navigationSubtitle(version)` on macOS in `AboutView`.
- **Finder reveals (`MAC-12`):** Added 6-locale strings (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) for `show_downloads_folder_in_finder` and `show_logs_in_finder` in `SettingFeature/Resources/Localizable.xcstrings`. Wired `"Show Downloads Folder in Finder"` in `DownloadSettingView` to `ApplicationClient.openDownloadsDirectory()`, wired `"Show Logs in Finder"` in `GeneralSettingView` to `ApplicationClient.openLogDirectory()`, and updated `AppActivityLogsReducer.navigateToFileApp` and `AppActivityLogsView` toolbar button to use `openLogDirectory()` and `.showLogsInFinder`.
- **Standalone macOS windows (`MAC-04`):** Exposed `LoginWindowView` in `LoginView.swift` (symbol-only `globe` Website toolbar button disabled when Bypass SNI Filtering is on, `.plain` text field style inside glass containers on macOS, Return advancing `Username -> Password -> submit`, sheets anchored inside the Login window), omitted the sheet Close toolbar button and added `Esc` dismissal in `ErrorInfoView`, added `Esc` dismissal in `NewDawnView`, and connected `MacLoginWindowRootView` and `MacWindowBridge` to `SettingReducer.standaloneLogin` and `SettingReducer.Delegate`.
- **Tests:** Created `AppPackage/Tests/SettingFeatureTests/MacSettingsTests.swift` covering macOS sidebar switching, `AppActivityLogsReducer` log directory reveal, standalone `Login` window open/failure/success dismissal flow, nested Account pushes, and error-info window delegation.

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-2 | `fbabc987f` | `feat(settings): add macOS sidebar layout, Finder reveals, and platform filtering` |
| Task 3 | `83bf9cc2b` | `feat(macos): finish standalone Login, ErrorInfo, and NewDawn window chrome` |
| Task 4 | `d7af65bf4` | `test(settings): add MacSettingsTests for sidebar routing and Finder reveals` |

All commits are local GPG-signed commits (`G`, `+08:00`) with zero `Co-authored-by` trailers; nothing was pushed.

## Verification

- `python3 Scripts/catalog/check_catalogs.py`: `0 problems in 26 catalogs, 1261 keys`.
- `Scripts/lint/fast_check.sh`: passed (dependency allowlist, string catalogs, 43 + 201 + 52 + 115 + 483 + 608 script tests, cookie audit, lint suppression check, Ruff, ShellCheck, shfmt, actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: `SwiftLint: no violation.`
- `python3 Scripts/lint/platform_build_check.py --platform macos`: exited `0` (0 warnings/errors on `AppFeature` and `EhPanda`, `public_api_check.py` clean, `bundle_keys.py` passed).
- `python3 Scripts/lint/platform_build_check.py --platform visionos`: exited `0` (0 warnings/errors on `AppFeature` and `EhPanda`, `public_api_check.py` clean, `bundle_keys.py` passed).
- `xcodebuild test` (`FeatureTests` on temporary iOS 27.3 simulator `EhPanda 26-07 iPhone Air`, deleted after verification):
  - `AppComponentsTests`: `10` passed, `0` failed, `0` skipped
  - `SettingFeatureTests`: `262` passed, `1` pre-existing expected failure, `0` failed, `0` skipped (incl. `4/4` in `MacSettingsTests`)
  - `AppFeatureTests`: `245` passed, `0` failed, `0` skipped
  - Total: `517` passed, `1` expected failure, `0` failed, `0` skipped (`769` total test executions).

## Deviations from Plan

- Kept `AppPackage/Sources/SettingFeature/SettingPath.swift` unchanged because all required `SettingPath` cases and `onPresentedAction` mappings were already present.

## Cleanup

- Deleted temporary iOS 27.3 simulator `EhPanda 26-07 iPhone Air`, derived data `$HOME/Fork/EhPanda/.airbuild/derived/ehp-26-07`, and job logs `$HOME/Fork/EhPanda/.airbuild/jobs/26-07`.

---
*Phase: 26-mac-app-shell*
*Completed: 2026-12-28*
