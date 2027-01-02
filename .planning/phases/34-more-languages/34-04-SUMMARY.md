---
phase: 34-more-languages
plan: "04"
subsystem: ui-localization
tags: [rtl, sf-symbols, bidi, dynamic-type, tall-scripts, macos, visionos, ios]
requires: []
provides:
  - "RTL-mirroring .chevronForward and .arrowUpForward SF Symbols across AppComponents, AppFeature, HomeFeature, and DateSeekFeature"
  - "RTL-mirrored diagonal shimmer slope in SkeletonBlock via testable shimmerGradientPoints(phase:layoutDirection:)"
  - "Thai (th) exemption in TitleWidowGuard"
  - "LTR bidi isolation on CookieRow keys and cookie TextFields with natural outer row direction"
  - "Script+region-preserving displayLanguageName helper and AdaptiveStack rows in GeneralSettingView"
  - "Tall-script vertical clearance and adaptive wrapping across CategoryView, DownloadsView+Subviews, MacFirstLaunchSidebar, ExcludedLanguagesSection, ReadingSettingView, and DateSeekPickerView"
affects:
  - "34-05"
  - "34-06"
tech-stack:
  added: []
  patterns:
    - "SkeletonBlock.shimmerGradientPoints(phase:layoutDirection:) pure static geometry helper"
    - "GeneralSettingView.displayLanguageName(preferredLocalizations:locale:) full-identifier locale resolution"
    - "AdaptiveStack(hSpaceBetween: true) and ViewThatFits(in: .horizontal) for multi-platform long-text / tall-script clearance"
key-files:
  created: []
  modified:
    - "AppPackage/Sources/AppComponents/ViewModifiers.swift"
    - "AppPackage/Sources/AppComponents/Skeleton/SkeletonBlock.swift"
    - "AppPackage/Sources/AppComponents/CategoryView.swift"
    - "AppPackage/Sources/AppComponents/TitleWidowGuard.swift"
    - "AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift"
    - "AppPackage/Sources/AppFeature/FirstLaunch/MacFirstLaunchSidebar.swift"
    - "AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift"
    - "AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift"
    - "AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift"
    - "AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift"
    - "AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections3.swift"
    - "AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift"
decisions:
  - "Avoided .minimumScaleFactor in ExcludedLanguagesSection and CategoryCell because SwiftLint bans it (no_minimum_scale_factor); used 2-line wrapping with fixedSize(horizontal: false, vertical: true) and adaptive container layout instead."
  - "Added outer layoutDirection-aware multilineTextAlignment on single-line CookieRow TextFields so the field aligns toward the trailing validity glyph in RTL while keeping internal text and cursor LTR."
  - "Exposed SkeletonBlock.shimmerGradientPoints(phase:layoutDirection:) as public static so AppComponentsTests can test it without @testable import."
metrics:
  completed: "2027-01-02"
---

# Phase 34 Plan 04: RTL Symbols, Shimmer, Bidi, Locale Display, and Adaptive Layout Summary

## One-Liner

Fixed semantic directional SF Symbols, RTL skeleton shimmer tilt, Thai widow-guard skip, cookie bidi isolation, script/region-preserving language display, and tall-script / longest-text layout clearance across `AppComponents`, `AppFeature`, `HomeFeature`, `DateSeekFeature`, `SettingFeature`, `ReadingSettingFeature`, and `DownloadsFeature`.

## Changes Made

### Task 1: Semantic Directional SF Symbols (U3, U4), RTL Shimmer Tilt (U5), and Thai TitleWidowGuard
- **`AppPackage/Sources/AppComponents/ViewModifiers.swift`**: Switched `.withArrow(isVisible:)` from `.chevronRight` to `.chevronForward` and `.withExternalLinkArrow()` from `.arrowUpRight` to `.arrowUpForward`.
- **`AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift`** and **`AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift`**: Switched external-link indicators (`setupPrivacyLink`, `privacyLink`, and `HomeDestinationCard`) from `.arrowUpRight` to `.arrowUpForward`.
- **`AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift`**: Switched `MacCalendarGrid` month buttons to `.chevronBackward` / `.chevronForward`, applied `.flipsForRightToLeftLayoutDirection(true)` to `SeekButton` and `MacSeekButton` chevrons, widened `macBody` from fixed `width: 296` to `minWidth: 340, idealWidth: 340`, and wrapped the bottom `MacSeekButton` pair in `ViewThatFits(in: .horizontal)` with `VStack` fallback and 2-line wrapping / `minHeight: 28`.
- **`AppPackage/Sources/AppComponents/Skeleton/SkeletonBlock.swift`**: Read `@Environment(\.layoutDirection)` and extracted `public static func shimmerGradientPoints(phase:layoutDirection:) -> (startPoint: UnitPoint, endPoint: UnitPoint)` mirroring `tiltOffset` sign in `.rightToLeft`.
- **`AppPackage/Sources/AppComponents/TitleWidowGuard.swift`**: Added `"th"` to the skipped language codes alongside `"ja"` and `"zh"`.

### Task 2: CookieRow Bidi Isolation (B1), GeneralSettingView Locale Display & Stacking (B4, T5), ReadingSettingView & EhSettingView (T5)
- **`AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift`**: Isolated `CookieRow`'s `keyLabel` and all three `TextField` variants (macOS, iOS `<= .large`, iOS `> .large`) in `.environment(\.layoutDirection, .leftToRight)` while preserving outer row mirroring and aligning single-line `TextField` content toward the trailing validity glyph.
- **`AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift`**: Added `import Foundation`, extracted `static func displayLanguageName(preferredLocalizations:locale:) -> String?` preserving `zh-Hans`, `zh-Hant`, and `pt-BR` script/region qualifiers, and replaced the iOS Language and Clear Image Cache rows with `AdaptiveStack(hSpaceBetween: true)`.
- **`AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections3.swift`**: Shared `languageColumnWidthRatio = 0.30` across `columnHeader` and `ExcludeRow`, relaxed column headers to 2-line centered wrapping (`fixedSize(horizontal: false, vertical: true)` without `.fixedSize()`), and allowed 2-line wrapping on `ExcludeRow` language titles.
- **`AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift`**: Widened macOS `macPopoverBody` from fixed `width: 320` to `minWidth: 356, idealWidth: 368` and added `.fixedSize(horizontal: false, vertical: true)` to popover row titles so wrapped labels do not clip.

### Task 3: Tall-Script & Longest-Text Clearance in CategoryView (T3), DownloadsView+Subviews (T4), and MacFirstLaunchSidebar (T5)
- **`AppPackage/Sources/AppComponents/CategoryView.swift`**: Lifted `CategoryLabel` default `insets` to `EdgeInsets(top: 2, leading: 4, bottom: 2, trailing: 4)` with `.fixedSize(horizontal: false, vertical: true)`, and updated `CategoryCell` to allow 2-line centered wrapping (`lineLimit = 2` at `<= .large`, unlimited above) with `wrappedNameInset` (`4 pt` scaled) horizontal padding and flexible vertical sizing.
- **`AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift`**: Replaced fixed `.frame(height: 28)` + `.lineLimit(1)` on `macActionButton` and `macVerifyButton` with 2-line centered wrapping, `.fixedSize(horizontal: false, vertical: true)`, `.padding(.vertical, 5)`, `.padding(.horizontal, 8)`, and `minHeight: 28`, wrapped in `ViewThatFits(in: .horizontal)` (3-across `HStack` falling back to 2+1 `VStack`).
- **`AppPackage/Sources/AppFeature/FirstLaunch/MacFirstLaunchSidebar.swift`**: Replaced fixed footer heights (`52` / `84` / `51 pt`) on macOS and visionOS setup sidebars and bottom bars with vertical padding and `minHeight` + `.fixedSize(horizontal: false, vertical: true)` on footer progress text.

## Verification

- **SwiftLint (`0.65.1`)**: Ran `swiftlint lint --strict --config .swiftlint.yml` on all 13 modified Swift files -> `Done linting! Found 0 violations, 0 serious in 13 files.`
- **Fast Lint (`PATH="/opt/homebrew/bin:$PATH" Scripts/lint/fast_check.sh`)**: Exited 0 (`==> Fast lint passed`), covering dependency allowlist, pins, test plans, string catalogs, script tests (55 + 205 + 52 + 9 + 115 + 485 + 629 tests OK), cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint.
- **Deferred to Mac mini CI / Wave 2**: Full `xcodebuild` builds (`ios`, `macos`, `visionos`), `public_api_check.py`, `AppComponentsTests`, `AppFeatureTests`, `SettingFeatureTests`, `DownloadsFeatureTests`, and `HostedViewTests` (local `xcodebuild` / `swift test` skipped per workspace policy).
