---
phase: 33-visionos-app
plan: "02"
type: execute
subsystem: visionos-settings-exclusions
tags: [visionos, settings, appearance, downloads, reading-settings, laboratory, localization]
requires: []
provides:
  - Compile-time native visionOS detection on LaboratoryOptionRow.isVision
  - visionOS exclusions for Theme, App Icon, and Privacy Mask in AppearanceSettingView
  - visionOS cellular toggle exclusion and 6-locale foreground-only footer in DownloadSettingView
  - iOS-only Automatic Layout guard, vertical-window width footer, and visionOS sheet done toolbar in ReadingSettingView
  - visionOS version/copyright header, 640 pt FeedbackSheet sizing, Language external-link arrow, and Logs toolbar polish
  - VisionSettingsExclusionsTests locking VISION-05 and VISION-06 guards
affects: [33-01, 33-04, 33-05]
tech-stack:
  added: []
  patterns:
    - "Compile-time #if os(visionOS) / #if os(iOS) guards keep unsupported Settings rows out of visionOS while leaving iOS, iPadOS, and macOS layouts unchanged"
    - "Platform-preprocessed source tests in SettingFeatureTests lock VISION-05 and VISION-06 exclusions with .isolatedAppStorage"
key-files:
  created:
    - AppPackage/Tests/SettingFeatureTests/VisionSettingsExclusionsTests.swift
  modified:
    - AppPackage/Sources/SettingFeature/Components/LaboratorySettingView.swift
    - AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift
    - AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
    - AppPackage/Sources/SettingFeature/Components/AboutView.swift
    - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift
    - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
    - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
key-decisions:
  - "Placed visionOS copyright and version header in AboutView's leading Form section header instead of .navigationSubtitle because SwiftUI on visionOS has no navigationSubtitle API (consistent with LibraryNavigationTitle)"
  - "Extended ReadingSettingView's landscapePageWidthDescriptionMacos footer and showsDoneButton confirmation toolbar to #if os(macOS) || os(visionOS) because Automatic Layout (Match Screen Orientation) is absent on visionOS"
  - "Kept HostedViewTests/LaboratoryOptionRowTests.swift unchanged because iOS assertions remain valid as-is"
requirements-completed: [VISION-05, VISION-06]
completed: 2027-01-01
status: complete
---

# Phase 33 Plan 02: visionOS Settings Exclusions and Polish Summary

**Implemented `VISION-05` and `VISION-06` Settings exclusions, native visionOS Laboratory styling, 6-locale foreground-only download copy, and `About`/`General`/`AppActivityLogs` visionOS polish.**

## Accomplishments

- **Laboratory (`LaboratorySettingView.swift`):** Updated `LaboratoryOptionRow.isVision` to evaluate `true` under `#if os(visionOS)` (while retaining `ProcessInfo.processInfo.isiOSAppOnVision` on `#else`), ensuring solid system-purple tiles with white glyphs and white hairline dividers render on native visionOS.
- **Appearance (`AppearanceSettingView.swift`):** Added an `#elseif os(visionOS)` branch hiding `themePicker`, `App Icon`, and `Privacy Mask` (plus `.privacyMaskFooter`), leaving only `List` and `Gallery` sections on visionOS while preserving macOS and iOS layouts unchanged.
- **Downloads (`DownloadSettingView.swift` + `SettingFeature/Resources/Localizable.xcstrings`):** Added `downloads_foreground_only_footer` across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`), displayed it in the primary section footer on visionOS, and omitted the `Network` / `Allow Cellular Downloads` section on `#elseif os(visionOS)`.
- **Reading (`ReadingSettingView.swift`):** Tightened `Automatic Layout` (`Match Screen Orientation`, `Landscape Direction`, `Portrait Direction`) from `#if !os(macOS)` to `#if os(iOS)`, extended `landscapePageWidthDescriptionMacos` (which describes vertical window-width behavior without referencing `Match Screen Orientation`) to `#if os(macOS) || os(visionOS)`, and enabled `@Environment(\.dismiss)` + `showsDoneButton` confirmation toolbar on `#if os(macOS) || os(visionOS)`.
- **About, General, Logs (`AboutView.swift`, `GeneralSettingView.swift`, `AppActivityLogsView.swift`):** Added a visionOS grouped header displaying copyright and `Version X.Y.Z (N)` above the top section of `AboutView` along with `640 pt` ideal sheet width for `FeedbackSheet` (already omitting `AltStore Source` and showing `arrow.up.right` on external links); extended `GeneralSettingView`'s `.withExternalLinkArrow()` `Language` row to `#if os(macOS) || os(visionOS)` (keeping `.buttonStyle(.plain)` scoped to `#if os(macOS)`); omitted `.searchable` (and unused `keyword` state) on `#if os(visionOS)` in `AppActivityLogsView` while preserving `Runs` and `Open in Files`.
- **Tests (`VisionSettingsExclusionsTests.swift`):** Added parallel `@Suite(.isolatedAppStorage)` tests verifying all `VISION-05`/`VISION-06` source exclusions across platforms and `ReadingSettingReducer.State` with `volumeButtonClient = .noop`.

## Differences Against `19-settings-pages.md#settingspages-vision`

- `AboutView` uses a clean top `Section` header (`visionVersionHeader`) rather than `.navigationSubtitle` because `.navigationSubtitle` is unavailable in the visionOS SDK (matching `AppComponents/LibraryNavigationTitle.swift`).
- `LaboratorySettingView` relies on SwiftUI's native grouped `Form` `Section` platter on visionOS rather than drawing a second manual `15 pt` platter inside the `Form`.

## Verification

- `python3 Scripts/catalog/check_catalogs.py`: `0 problems in 26 catalogs, 1358 keys` (all 6 shipped locales: `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).
- `swiftlint lint --strict` (SwiftLint `0.65.1`) on all 7 modified Swift files and `VisionSettingsExclusionsTests.swift`: `0 violations, 0 serious`.
- `Scripts/lint/fast_check.sh`: exited `0` (all script test suites passed: 43 + 202 + 52 + 115 + 483 + 608 tests; cookie audit, Ruff, ShellCheck, shfmt, and actionlint passed).
- `xcodebuild` / `platform_build_check.py` / `swift test` were not run on this host per the quiet-Mac rule and require remote Mac mini verification.

## Deviations from Plan

- Left `AppPackage/Tests/HostedViewTests/LaboratoryOptionRowTests.swift` untouched because iOS assertions already pass unchanged without modification.
- Did not modify `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` or `AppPackage/Sources/Resources/ResourceStringSymbols.swift` because `downloads_foreground_only_footer` is local to `SettingFeature`.

---
*Phase: 33-visionos-app*
*Completed: 2027-01-01*
