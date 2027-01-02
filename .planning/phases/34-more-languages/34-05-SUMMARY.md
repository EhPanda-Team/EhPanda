---
phase: 34-more-languages
plan: "05"
subsystem: testing
tags: [rtl, bidi, typography, dynamic-type, tall-scripts, reader, gallery, settings, hosted-views]
requires:
  - "34-01"
  - "34-02"
  - "34-03"
  - "34-04"
provides:
  - "Cross-platform ReaderRTLAndDirectionTests covering R1-R5, Reader B2, and LOCALE-09 keyboard parity"
  - "Cross-platform GalleryRTLAndLayoutTests covering U1, U2, B1-B3, T1, T2, T4-Archives, and T6"
  - "Cross-platform AppComponentsRTLAndLayoutTests covering U3, U5, TitleWidowGuard, and CategoryLabel/CategoryView contracts"
  - "Cross-platform SettingsLocaleAndBidiTests covering B1, B4, and T5 settings invariants"
  - "HostedViewTests RTLAndTallScriptLayoutTests verifying rendered SwiftUI layouts under .rightToLeft, tall scripts, and longest European text at .large and .accessibility5"
affects:
  - "34-06"
tech-stack:
  added: []
  patterns:
    - "Parallel Swift Testing @Suite(.isolatedAppStorage) cross-platform unit tests without UIKit/AppKit leaks"
    - "Hosted SwiftUI accessibility frame & scroll-height bounds verification across RTL (ar, he, ur) and tall-script / long-text fixtures (ur, ml, th, de, ru, el) at .large and .accessibility5"
key-files:
  created:
    - "AppPackage/Tests/ReadingFeatureTests/ReaderRTLAndDirectionTests.swift"
    - "AppPackage/Tests/GalleryFeatureTests/GalleryRTLAndLayoutTests.swift"
    - "AppPackage/Tests/AppComponentsTests/AppComponentsRTLAndLayoutTests.swift"
    - "AppPackage/Tests/SettingFeatureTests/SettingsLocaleAndBidiTests.swift"
    - "AppPackage/Tests/HostedViewTests/RTLAndTallScriptLayoutTests.swift"
  modified: []
decisions:
  - "Matched HostedViewTests existing convention by using @Suite(.accessibilityRuntime) and withIsolatedAppStorage(named:) in RTLAndTallScriptLayoutTests.swift, since HostedViewTests cleans up isolated UserDefaults suites via IsolatedAppStorage.swift rather than linking TestingSupport."
  - "Used TestStore.receive(\\.confirmRatingDone, timeout: .seconds(5)) in GalleryRTLAndLayoutTests so the 1-second rating dismissal sleep cannot race with TestStore's default receive timeout."
metrics:
  completed: "2027-01-02"
---

# Phase 34 Plan 05: Cross-Platform RTL, Tall-Script, and Hosted Layout Tests Summary

## One-Liner

Added five parallel Swift Testing suites covering every Wave 1 RTL, bidi, typography, adaptive-layout, and Reader physical-direction invariant across iOS/iPadOS, macOS, and visionOS before Wave 3 translation ingestion.

## Changes Made

### Task 1: `AppPackage/Tests/ReadingFeatureTests/ReaderRTLAndDirectionTests.swift`
- **`R1` (`SliderThumb.contains` & `ControlPanel.previewPageOrder`)**: Verified physical left-to-right thumb hit-testing at start, midpoint, and end across both `isReversed == false` and `isReversed == true`, plus preview window reversal.
- **`R4` (`ReaderPagesAccessibility.scrollStep`)**: Exhaustively tested all 6 combinations of `(ReadingDirection.leftToRight / .rightToLeft / .vertical)` x `(LayoutDirection.leftToRight / .rightToLeft)` x `(Edge.leading / .trailing / .top / .bottom)` to confirm physical 3-finger VoiceOver swipes never invert in RTL UI.
- **Reader `B2` (`ReaderReadout.compact`)**: Verified single-page, spread, and 4-digit readouts across `en_US`, `ar_SA`, `ur_PK`, and `he_IL` with locale-consistent digits and zero grouping separators.
- **`LOCALE-09` (`MacReaderKeyCommand.map`)**: Verified hardware arrow, Space, Shift+Space, and Escape mappings across `.leftToRight`, `.rightToLeft`, and `.vertical` reading directions.
- **Source Pinning Guards**: Verified `.environment(\.layoutDirection, .leftToRight)` isolation in `ControlPanel.swift`, `VisionReaderOrnament.swift`, `MacReaderThumbnailStrip.swift`, `LiveTextView.swift` (with `.translationPresentation` restored to `uiLayoutDirection`), `ReadingToolbar.swift`, and `MacReaderChrome.swift`.

### Task 2: `GalleryRTLAndLayoutTests.swift`, `AppComponentsRTLAndLayoutTests.swift`, and `SettingsLocaleAndBidiTests.swift`
- **`AppPackage/Tests/GalleryFeatureTests/GalleryRTLAndLayoutTests.swift`**:
  - Verified `GalleryReducer.ratingValue(locationX:width:layoutDirection:)` at standard (`155 pt`) and enlarged `AX5` (`310 pt`) widths in both `.leftToRight` and `.rightToLeft`, out-of-bounds/zero-width clamping, and full TCA `TestStore` drag + confirm flow (`U1`).
  - Verified `GalleryView+MacHeroHeader.swift` contains zero `.tracking(` calls and uses `.galleryRatingWithCount` + locale-formatted size + `NamespaceColumnLayout` (`U2`, `B3`, `T2`).
  - Verified `GalleryInfoView.swift` LTR bidi isolation and locale-formatted counters (`B1`, `B2`), and verified `GalleryInspector.swift`, `DescriptionSection` (`GalleryView+Subviews.swift`), and `MacDownloadFooterButton` (`ArchivesView.swift`) remove rigid clipping heights (`T1`, `T4`, `T6`).
- **`AppPackage/Tests/AppComponentsTests/AppComponentsRTLAndLayoutTests.swift`**:
  - Verified `SkeletonBlock.shimmerGradientPoints(phase:layoutDirection:)` mirrors diagonal tilt slope across `.leftToRight` and `.rightToLeft` (`U5`).
  - Verified `TitleWidowGuard.guarded` skips `"th"`, `"ja"`, `"zh"` while joining final two words with `\u{00A0}` for `"de"`, `"ru"`, `"el"`, `"en"`.
  - Verified `ViewModifiers.swift` uses `.chevronForward` and `.arrowUpForward` (`U3`) and `CategoryView` / `CategoryLabel` contracts (`T3`).
- **`AppPackage/Tests/SettingFeatureTests/SettingsLocaleAndBidiTests.swift`**:
  - Verified `GeneralSettingView.displayLanguageName(preferredLocalizations:locale:)` preserves distinct display names for `zh-Hans`, `zh-Hant`, and `pt-BR` (`B4`).
  - Verified `CookieRow` LTR isolation (`B1`) and adaptive layouts in `GeneralSettingView.swift`, `EhSettingView+Sections3.swift`, and `ReadingSettingView.swift` (`T5`).

### Task 3: `AppPackage/Tests/HostedViewTests/RTLAndTallScriptLayoutTests.swift`
- **RTL Trio (`ar`, `he`, `ur` under `.environment(\.layoutDirection, .rightToLeft)`)**:
  - Hosted `ActionSection` (`showUserRating: true` and LTR/RTL button mirroring), `DownloadBadgeLabel`, `AccountImageLimitSection`, `GeneralSettingView`, and `GalleryInfoView` at `.large` and `.accessibility5`, asserting positive non-zero frames and zero horizontal overflow.
- **Tall-Script & Longest-Text Stress (`ur`, `ml`, `th`, `de`, `ru`, `el`)**:
  - Hosted `CategoryLabel` (asserting rendered height `>= floor(font.lineHeight)`), `CategoryView` (asserting all 10 cells fit and mirror LTR vs RTL), `DescriptionSection` (asserting `UIScrollView` height `>= 60` without vertical clipping), and `DateSeekPickerView` (asserting Seek Older / Seek Newer stay within bounds without overlap) at `.large` and `.accessibility5`.

## Verification

- **Static SwiftLint / Hygiene Check**: Verified all 5 new Swift files pass line-length `<= 120`, sorted imports, `MemberImportVisibility`, zero `.serialized`, zero `.inMemory`, zero `try?`, zero UIKit/AppKit leaks in cross-platform test targets, and zero hygiene violations.
- **Fast Lint (`Scripts/lint/fast_check.sh`)**: Passed with exit code 0 (`==> Fast lint passed`), covering dependency allowlist, SwiftLintPlugins pins, test plans, string catalogs, script tests (55 + 205 + 52 + 9 + 115 + 485 + 629 = 1,550 tests OK), cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint.
- **Deferred to Mac mini CI / Build Host**: `lint_check.py --swiftlint all`, `platform_build_check.py` (`macos`, `visionos`), `FeatureTests` (iOS: `ReadingFeatureTests`, `GalleryFeatureTests`, `AppComponentsTests`, `SettingFeatureTests`, `HostedViewTests`), `FeatureTests-macOS`, `FeatureTests-visionOS`, and `Scripts/visual/snapshot_advisory.py`.
