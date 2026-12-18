---
phase: 23-reader-improvements
plan: "03"
type: execute
subsystem: reader-landscape-page-width
tags: [reader, settings, localization, swiftui, layout, gestures, accessibility, dynamic-type, swift-testing, cross-platform]
requires:
  - 23-02
provides:
  - Optional `Setting.landscapePageWidthPreference` storage with clamped/snapped `landscapePageWidth` (40...100, step 5, default 100) and `landscapePageWidthFraction` (`schemaVersion` kept at 2)
  - Six-locale strings (`landscape_page_width`, `landscape_page_width_description`, `accessibility.percentage`) in `ReadingSettingFeature/Resources/Localizable.xcstrings`
  - Conditional `LandscapePageWidthRow` stepped slider and `Appearance` section footer in `ReadingSettingView`
  - `contentWidthFraction`-aware `GestureHandler` horizontal pan clamp and double-tap zoom anchor clamping
  - Defaulted `pageWidthFraction` on `AdvancedList`, centered `NarrowedStripRow` layout with full-width tap hit target, and live top re-alignment on width fraction change
  - `RelativeWidthLayout` clamping `UnloadedPage` linear progress bar to half the offered page width
  - `ReadingView.effectiveStripWidthFraction(readingSetting:isLandscape:)` wired to `AdvancedList` and `GestureHandler`
affects: [23-04]
actuals:
  tasks: 3
  commits: 4
key-files:
  created:
    - AppPackage/Tests/AppModelsTests/Persistent/LandscapePageWidthPersistenceTests.swift
    - AppPackage/Tests/HostedViewTests/ReadingSettingLandscapeWidthTests.swift
    - AppPackage/Tests/ReadingFeatureTests/LandscapePageWidthTests.swift
    - .planning/phases/23-reader-improvements/23-03-SUMMARY.md
  modified:
    - AppPackage/Sources/AppModels/Persistent/Setting.swift
    - AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
    - AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift
    - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
    - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Tests/ReadingFeatureTests/GestureHandlerTests.swift
    - .planning/ROADMAP.md
    - .planning/STATE.md
key-decisions:
  - "Used a private `Int.sliderValue` projected `Binding` (`$percentage.sliderValue`) in `ReadingSettingView` instead of `Binding<Double>(get:set:)` to satisfy `.swiftlint.yml`'s `binding_initializer` error rule without adding a suppression (matching `DownloadSettingView`'s `downloadThreadLimitSliderValue` pattern)."
  - "Formatted visible percentage readouts via `Text(_:format: .percent)` instead of `Int.formatted(.percent)` so SwiftUI honors `Environment(\\.locale)` in previews, hosted tests, and localized views while producing identical locale-native spacing (including `U+00A0` in `de`) without modifying `Constant.xcstrings`."
  - "Kept `Setting.landscapePageWidthPreference` optional (`Int?`) with integer midpoint snapping `(offset + step / 2) / step * step` and `schemaVersion = 2`, so pre-Phase-23 blobs decode unchanged to 100%."
  - "Preserved the exact original `GestureHandler.edgeWidth(xAxis:)` arithmetic when `contentWidthFraction >= 1` for zero floating-point drift against wave-0 baseline tests, and added a `proposedWidth(for:)` helper on internal `RelativeWidthLayout` for direct unit testing."
  - "Design contract reference: `../ehpanda-design` snapshot `1796711602-1b7f` (`app/behavior/17-reader.md`, `app/behavior/19-settings-pages.md`)."
requirements-completed: [READER-03, READER-04]
coverage:
  - id: T1-setting-persistence
    description: "Optional `landscapePageWidthPreference` with 40...100 step-5 clamping and `schemaVersion` 2"
    requirement: READER-03
    verification:
      - kind: unit-test
        ref: "AppModelsTests/LandscapePageWidthPersistenceTests (12 passed), AppModelsTests/WebtoonReadingPersistenceTests (10 passed)"
        status: pass
    human_judgment: false
  - id: T2-reading-setting-ui-and-copy
    description: "Conditional `LandscapePageWidthRow` slider, conditional `Appearance` footer, and verbatim 6-locale strings"
    requirement: READER-04
    verification:
      - kind: hosted-test
        ref: "HostedViewTests/ReadingSettingLandscapeWidthTests (7 passed), ReadingFeatureTests/WebtoonReadingTests (41 passed)"
        status: pass
      - kind: script
        ref: "Scripts/catalog/check_catalogs.py (0 problems in 25 catalogs, 1162 keys)"
        status: pass
    human_judgment: true
  - id: T3-reader-narrowing-and-gestures
    description: "Centered vertical landscape narrowing, live re-alignment, clamped progress bar, narrowed zoom/pan bounds, and AX5 screenshot inspection"
    requirement: READER-03
    verification:
      - kind: unit-test
        ref: "ReadingFeatureTests (including GestureHandlerTests: 16 passed, LandscapePageWidthTests: 3 passed, WebtoonReadingTests: 41 passed), VisualSnapshotTests/ReaderListPositionTests (19 passed, untouched)"
        status: pass
    human_judgment: true
completed: 2026-12-18
status: complete
---

# Phase 23 Plan 03: Landscape Vertical Page Width

**Vertical reading in landscape now narrows pages to a persisted `40%`–`100%` (step `5%`, default `100%`) centered column with full-width scrolling, side-band panel taps, live top re-alignment, clamped placeholder progress bars, and narrowed zoom/pan bounds, controlled by a conditional six-locale slider in Reading settings.**

## Outcome

- **Task 1 (`f4828b7de`):** Added `landscapePageWidthRange`, `landscapePageWidthStep`, `landscapePageWidthDefault`, `normalizedLandscapePageWidth(_:)`, optional `landscapePageWidthPreference: Int?`, `landscapePageWidth`, and `landscapePageWidthFraction` to `AppPackage/Sources/AppModels/Persistent/Setting.swift`, keeping `schemaVersion = 2`. Added `AppPackage/Tests/AppModelsTests/Persistent/LandscapePageWidthPersistenceTests.swift` covering legacy decode defaults, round-trip persistence, clamping/snapping, and initializer defaults.
- **Task 2 (`94be3cc38`):** Merged the approved verbatim six-locale strings (`accessibility.percentage`, `landscape_page_width`, `landscape_page_width_description`, preserving German `U+00A0` in `100 %`) into `AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings` without modifying `Constant.xcstrings`. Added `showsLandscapePageWidth`, `LandscapePageWidthRow` (matching `ScaleFactorRow` with trailing tinted value, hidden min/max end labels, accessibility vertical stacking, `SliderHoverShape()` hover, and `.accessibilityPercentage(value:)` VoiceOver value), and the conditional `Appearance` section footer in `AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift`. Added `AppPackage/Tests/HostedViewTests/ReadingSettingLandscapeWidthTests.swift` covering the 5-state visibility matrix, footer visibility, VoiceOver value/hidden labels, and AX5 vertical stacking at 393 pt width.
- **Task 3 (`49d6f93b4`):**
  - Updated `AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift` with `contentWidthFraction` (`didSet { correctOffset() }`), centered-when-fitting / edge-clamped-when-wider `edgeWidth(xAxis:)`, and column-edge-clamped `correctScaleAnchor(point:)` while leaving `onSingleTapGestureEnded`'s vertical guard untouched (D-05).
  - Updated `AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift` with defaulted `pageWidthFraction: CGFloat = 1`, `NarrowedStripRow` layout (geometrically centered in LTR and RTL with `.contentShape(.rect)` over full row width), and `.onChange(of: pageWidthFraction)` top re-alignment, leaving `.scrollPosition($position, anchor: .center)`, `AboveScreenHeightLock`, and `ReaderPosition` untouched.
  - Updated `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift` with internal `RelativeWidthLayout` clamping `UnloadedPage`'s linear `ProgressView` to half the offered page width. Confirmed `LiveTextView` overlays `image(url:)` inside `ImageContainer` and inherits narrowed bounds automatically.
  - Updated `AppPackage/Sources/ReadingFeature/ReadingView.swift` with `effectiveStripWidthFraction(readingSetting:isLandscape:)` wired into `AdvancedList` and `gestureHandler.contentWidthFraction`.
  - Extended `AppPackage/Tests/ReadingFeatureTests/GestureHandlerTests.swift` (keeping all existing wave-0 tests intact) and added `AppPackage/Tests/ReadingFeatureTests/LandscapePageWidthTests.swift`.

## AX5 Simulator Screenshot Verification

Captured on `EhPanda iPhone Air` (iOS 27.3) at AX5 (`accessibility-extra-extra-extra-large`, 393 × 852 pt viewport, `@2x`, `Direction = Vertical`, `Landscape Page Width = 60%`) via a temporary `HostedViewTests` step-scroll harness (removed after capture), and restored the simulator content size back to `large`. Saved under `.capture/phase-23/23-03/ax5-screenshots/` (and mirrored under `/tmp/ehp-ph23/23-03-screens/`). Every retained image was opened and inspected directly:

- `.capture/phase-23/23-03/ax5-screenshots/en-ax5-01.png`: `Automatic Layout` (2 lines) and `Match Screen Orientation` (3 lines next to switch) wrap cleanly with zero clipping or overlap.
- `.capture/phase-23/23-03/ax5-screenshots/en-ax5-03.png`: `Automatic Layout` footer, `Appearance` header, and `Page Spacing` wrap cleanly.
- `.capture/phase-23/23-03/ax5-screenshots/en-ax5-04.png`: `Landscape Page Width` wraps onto 2 lines leading-aligned; tinted `60%` sits trailing-aligned on its own line below; `40%` leading, full-width slider, `100%` trailing; matches `ScaleFactorRow` with zero clipping or truncation.
- `.capture/phase-23/23-03/ax5-screenshots/en-ax5-06.png` and `en-ax5-07.png`: `Double-Tap Zoom` matches `Landscape Page Width` layout; the entire English `Appearance` footer wraps cleanly with zero clipping or truncation.
- `.capture/phase-23/23-03/ax5-screenshots/de-ax5-01.png`, `de-ax5-04.png`, and `de-ax5-07.png`: German `An Ausrichtung anpassen`, `Seitenbreite im Querformat` (`60 %`, `40 %`, `100 %` with locale-native spacing), and the full German `Appearance` footer (`Bei 100 % wird die volle Breite genutzt.`) wrap cleanly with zero clipping or truncation.

## Verification

- **RED phases:**
  - Task 1: `AppModelsTests/LandscapePageWidthPersistenceTests` failed compilation before editing `Setting.swift`.
  - Task 2: `HostedViewTests/ReadingSettingLandscapeWidthTests` compiled and failed 5/7 assertions (2 hidden cases passed, 3 visible cases + slider accessibility + AX5 failed) before editing `ReadingSettingView.swift`.
  - Task 3: `ReadingFeatureTests/GestureHandlerTests` and `ReadingFeatureTests/LandscapePageWidthTests` failed compilation before editing `ReadingFeature`.
- **String catalogs:** `Scripts/catalog/check_catalogs.py` -> `0 problems in 25 catalogs, 1162 keys` (exit 0).
- **Task 1 GREEN:** `AppModelsTests/LandscapePageWidthPersistenceTests` (12) + `AppModelsTests/WebtoonReadingPersistenceTests` (10) on `EhPanda iPhone Air` (iOS 27.3) -> 22 passed, 0 failed.
- **Task 2 GREEN:** `HostedViewTests/ReadingSettingLandscapeWidthTests` (7) + `ReadingFeatureTests/WebtoonReadingTests` (41) on `EhPanda iPhone Air` (iOS 27.3) -> 48 passed, 0 failed.
- **Task 3 full targeted iOS run:** `AppModelsTests/LandscapePageWidthPersistenceTests` (12), `ReadingFeatureTests` (including `GestureHandlerTests`: 16, `LandscapePageWidthTests`: 3, `WebtoonReadingTests`: 41), `HostedViewTests/ReadingSettingLandscapeWidthTests` (7), `VisualSnapshotTests/ReaderListPositionTests` (19, untouched) on `EhPanda iPhone Air` (iOS 27.3) -> 433 passed, 0 failed.
- **Cross-platform builds (`Scripts/lint/platform_build_check.py`, reusing local derived data and package checkouts):**
  - `ReadingSettingFeature` macOS & visionOS: exit 0 (0 warnings/errors, 0 AppKit/UIKit public API leaks).
  - `ReadingFeature` macOS & visionOS: exit 0 (0 warnings/errors, 0 AppKit/UIKit public API leaks).
- **Full lint gate (`Scripts/lint/lint_check.py`, temporary `derived-data` removed after exit):** exit 0 (app-storage isolation clean, all 7 test plans built with 0 warnings/errors, SwiftLint clean across every module, 0 public API leaks, built `Info.plist` keys valid).
- **Prohibitions check:** `Setting.schemaVersion` remains `2`; `git diff` on `Constant.xcstrings`, `ReaderPosition.swift`, and `ReaderListPositionTests.swift` is empty; no `swiftlint:disable` added; no push performed.
- **Not verified:** `Scripts/visual/snapshot_advisory.py` was not run during this plan because it exports and rebuilds base and head revisions across both iPhone and iPad simulators (run at phase verification if desired).

## Deviations

- Replaced the plan's `Binding<Double>(get:set:)` in `LandscapePageWidthRow` with a projected `Binding` (`$percentage.sliderValue`) because `.swiftlint.yml`'s `binding_initializer` rule rejects `Binding(get:set:)` at error severity.
- Used `Text(_:format: .percent)` instead of `Int.formatted(.percent)` so SwiftUI honors `Environment(\.locale)` inside previews and hosted tests.
- Reused existing local derived data and cloned package checkouts, and invoked Python 3.10 from the local toolchain shim because the system Python 3.9 lacks `Counter <= Counter` used by `Scripts/catalog/check_catalogs.py`.
