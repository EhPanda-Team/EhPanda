---
phase: 32-mac-distribution
plan: "01"
type: execute
subsystem: macos-updater-and-release-build
tags: [macos, sparkle, updater-client, mac-commands, general-settings, localization, xcconfig]
requires: []
provides:
  - Release-safe .popover(isPresented:) Binding(optional) bridges across all five macOS popover sites
  - Release-clean SearchFeature/RecentlyViewedFrameLog.swift with Foundation and Synchronization scoped to DEBUG
  - Config/Mac.xcconfig compile-time channel stamp (github), hardened runtime, and timestamped codesign flags
  - App/Info-macOS.plist Sparkle keys and LSMinimumSystemVersion enforced by Scripts/lint/bundle_keys.py
  - Pure-Swift UpdaterClient (@DependencyClient) with UpdaterConfiguration.isValid and macOS-only Sparkle 2.10.1 live implementation
  - EhPanda > Check for Updates... menu command and macOS-only Settings > General Updates section with 6-locale copy
  - Parallel unit tests in UpdaterClientTests, SettingFeatureTests/GeneralSettingTests, and AppFeatureTests/MacCommandsTests
affects: [32-02, 32-03, 32-04]
actuals:
  tasks: 4
  commits: 4
  plan_head_before: cbe0bbd59
  plan_head_after: 3ca3c18b6
tech-stack:
  added: []
  patterns:
    - "SwiftUI Binding($optional) / Binding(store) over .popover(isPresented:) avoids Release cross-module opaque return type descriptors from .popover(item:)"
    - "Pure-Swift UpdaterConfiguration.isValid(feedURL:publicEDKey:isTesting:) and UpdaterClient keep Sparkle symbols strictly inside UpdaterClient/Platform/ under #if os(macOS)"
    - "MacUpdaterController (@Observable @MainActor) bridges UpdaterClient.canCheckForUpdatesStream() to SwiftUI MacCommands without view lifecycle modifiers"
key-files:
  created:
    - Config/Mac.xcconfig
    - AppPackage/Tests/UpdaterClientTests/.swiftlint.yml
    - AppPackage/Tests/UpdaterClientTests/UpdaterClientTests.swift
    - AppPackage/Tests/SettingFeatureTests/GeneralSettingTests.swift
  modified:
    - App/Info-macOS.plist
    - Config/Flavor.xcconfig
    - AppPackage/Package.swift
    - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
    - AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift
    - AppPackage/Sources/FiltersFeature/FiltersView.swift
    - AppPackage/Sources/QuickSearchFeature/NewSavedSearchView.swift
    - AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift
    - AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift
    - AppPackage/Sources/SearchFeature/RecentlyViewedFrameLog.swift
    - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
    - AppPackage/Sources/Resources/ResourceStringSymbols.swift
    - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingReducer.swift
    - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Sources/UpdaterClient/UpdaterClient.swift
    - AppPackage/Sources/UpdaterClient/Platform/UpdaterClient+MacLive.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift
    - AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift
    - AppPackage/Tests/FeatureTests.xctestplan
    - AppPackage/Tests/FeatureTests-macOS.xctestplan
    - Scripts/lint/bundle_keys.py
    - Scripts/lint/test_bundle_keys.py
key-decisions:
  - "Used Binding(store) / Binding($readingSettingStore) over .popover(isPresented:) to satisfy SwiftLint binding_initializer while eliminating .popover(item:) opaque return type references"
  - "Refreshed automatic update preference via SettingReducer.macScreenInitializationEffect(for: .general) -> GeneralSettingReducer.Action.refreshAutomaticUpdates instead of view lifecycle modifiers"
  - "Kept MacUpdaterController internal on AppLaunch with public canCheckForUpdates and checkForUpdates() forwarders so AppFeature public API stays free of UpdaterClient types"
requirements-completed: []
coverage:
  - id: T1
    description: "Fix macOS Release .popover(item:) linker sites and SearchFeature/RecentlyViewedFrameLog.swift Release unused import warning"
    requirement: MACDIST-03
    verification:
      - kind: lint
        ref: "Scripts/lint/lint_check.py --swiftlint all (0 violations); macOS Release xcodebuild verification deferred to build host"
        status: pending_xcode
    human_judgment: false
  - id: T2
    description: "Config/Mac.xcconfig, Config/Flavor.xcconfig, App/Info-macOS.plist, bundle_keys.py, UpdaterClient, and UpdaterClientTests"
    requirement: MACDIST-05
    verification:
      - kind: script
        ref: "Scripts/lint/fast_check.sh (passed; 31 tests in test_bundle_keys.py passed)"
        status: pass
    human_judgment: false
  - id: T3
    description: "Approved 6-locale strings, MacCommands Check for Updates..., and macOS-only Settings > General Updates section"
    requirement: MACDIST-03
    verification:
      - kind: script
        ref: "Scripts/catalog/check_catalogs.py (0 problems in 26 catalogs, 1367 keys)"
        status: pass
    human_judgment: false
  - id: T4
    description: "GeneralSettingTests and MacCommandsTests updater unit coverage; Mac mini xcodebuild/test matrix ready"
    requirement: MACDIST-03
    verification:
      - kind: lint
        ref: "Scripts/lint/fast_check.sh and Scripts/lint/lint_check.py --swiftlint all passed; Xcode build/test commands pending on Mac mini"
        status: pending_xcode
    human_judgment: false
completed: 2027-01-01
status: implemented_pending_xcode_build
---

# Phase 32 Plan 01: Release Linker Fix, UpdaterClient, and macOS Update UI Summary

**Resolved all five macOS `.popover(item:)` Release linker sites and the `RecentlyViewedFrameLog.swift` Release unused-import warning, finalized `Config/Mac.xcconfig`, `App/Info-macOS.plist`, `bundle_keys.py`, and `UpdaterClient` + `UpdaterClientTests`, and added the macOS-only `Check for Updates…` command, Settings > General `Updates` section, 6-locale strings, and unit tests.**

## Accomplishments

- Replaced all five `.popover(item:)` calls (`QuickSearchView.swift`, `NewSavedSearchView.swift`, `FiltersView.swift`, `DateSeekPickerView.swift`, and `MacReaderChrome.swift`) with `Binding(store)` / `Binding($readingSettingStore)` over `.popover(isPresented:)` so Release builds avoid cross-module opaque return type metadata for `View.popover(item:...)` while conforming to SwiftLint `binding_initializer`.
- Moved `public import Foundation` and `import Synchronization` inside `#if DEBUG` in `AppPackage/Sources/SearchFeature/RecentlyViewedFrameLog.swift` to eliminate the Release unused-import warning while keeping the `DEBUG` API unchanged.
- Created `Config/Mac.xcconfig` (stamping `EHPANDA_DISTRIBUTION_CHANNEL = github`, `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES`, `OTHER_CODE_SIGN_FLAGS = --timestamp $(inherited)`), added default `SPARKLE_PUBLIC_ED_KEY =` in `Config/Flavor.xcconfig`, and populated `App/Info-macOS.plist` (`LSMinimumSystemVersion`, `SUFeedURL`, `SUPublicEDKey`, `SUEnableAutomaticChecks`, `SUEnableInstallerLauncherService`) while keeping `App/Info.plist` free of Sparkle keys.
- Updated `Scripts/lint/bundle_keys.py` and `Scripts/lint/test_bundle_keys.py` to enforce macOS-only Sparkle/version keys and reject Sparkle keys on iOS and visionOS.
- Completed `UpdaterClient` (`isConfigured`, `checkForUpdates`, `canCheckForUpdates`, `canCheckForUpdatesStream`, `automaticallyChecksForUpdates`, `setAutomaticallyChecksForUpdates`, and pure-Swift `UpdaterConfiguration.isValid`) with `import Sparkle` isolated in `UpdaterClient/Platform/UpdaterClient+MacLive.swift`, added `MacUpdaterController` on `AppLaunch`, and added `UpdaterClientTests` (`parallelizable: true` in both `FeatureTests.xctestplan` and `FeatureTests-macOS.xctestplan`).
- Added all approved 6-language strings (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) to `Resources/Resources/Localizable.xcstrings` (+ `ResourceStringSymbols.swift`) and `SettingFeature/Resources/Localizable.xcstrings`, wired `EhPanda > Check for Updates…` in `MacCommands.swift`, and added the `#if os(macOS)` `Updates` section in `GeneralSettingView.swift` backed by `GeneralSettingReducer` and `SettingReducer`.
- Added parallel Swift Testing unit tests in `AppPackage/Tests/SettingFeatureTests/GeneralSettingTests.swift` and `AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift`.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `32ec51873` | `fix(macOS): bridge popover(item:) to isPresented and scope frame-log imports to DEBUG` |
| Task 2 | `401a7380c` | `feat(macOS): configure Sparkle bundle keys, Mac xcconfig, UpdaterClient, and tests` |
| Task 3 | `eca913622` | `feat(macOS): add Check for Updates menu command, General Updates section, and 6-locale copy` |
| Task 4 | `3ca3c18b6` | `test(macOS): add GeneralSettingTests and MacCommandsTests updater coverage` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

Local checks run after final code edits (with Homebrew Python 3.15 in `PATH`; `xcodebuild` and `swift test` were intentionally not run locally per host policy):

- `Scripts/lint/fast_check.sh`: passed (0 errors; `check_repo.py`, `check_catalogs.py` reporting 0 problems across 26 catalogs / 1367 keys, 1506 Python script tests across 6 suites including 31 tests in `test_bundle_keys.py`, cookie audit, ruff, shellcheck, shfmt, and actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).

Pending on the Mac mini build host:

- `python3 Scripts/lint/platform_build_check.py --platform macos`
- `python3 Scripts/lint/platform_build_check.py --platform visionos`
- `xcodebuild build -scheme EhPanda -configuration Release -destination 'generic/platform=macOS' -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO`
- `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination 'platform=macOS' -only-testing:UpdaterClientTests -only-testing:SettingFeatureTests -only-testing:AppFeatureTests -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO`

## Deviations from Plan

- `GeneralSettingView` refreshes `automaticallyChecksForUpdates` via `SettingReducer.macScreenInitializationEffect(for: .general)` sending `.macGeneral(.refreshAutomaticUpdates)` rather than a SwiftUI `.onAppear` modifier, because SwiftLint `lifecycle_modifiers` bans `.onAppear` in views.
- Local execution omitted `xcodebuild` and `swift test` per local host policy; Xcode compilation, linking, and Swift test execution are queued for the Mac mini build host.

## Next Phase Readiness

- Mac mini verification of Release macOS linking, `platform_build_check.py` (macOS + visionOS), and `FeatureTests-macOS` (`UpdaterClientTests`, `SettingFeatureTests`, `AppFeatureTests`) can run immediately on `feat/phase-32-mac-distribution`.
- Ready for Plan `32-02` (packaging, DMG/zip tooling, appcast generation, and CI workflow) once Mac mini build/test verification passes.
