---
phase: 33-visionos-app
plan: "03"
type: execute
subsystem: visionos-first-launch
tags: [visionos, first-launch, setup-assistant, age-restricted, localization, accessibility]
requires:
  - phase: 33-01
    provides: "visionOS 1280x720 VisionWindow scene sizing and push-based root routing"
  - phase: 33-02
    provides: "visionOS settings exclusions and platform guard conventions"
provides:
  - Two-column Setup Assistant rail and step layout generalized for macOS and visionOS
  - Native visionOS glass AgeWallView with 24 pt rounded square checkbox and VisionSetupContinueButton
  - Native visionOS glass AnalyticsChoiceView with keyboard Up/Down/Space/Return navigation and Privacy Policy highlight
  - Optically centered AgeRestrictedView on visionOS with 6-locale age_range.restricted.footnote_visionos
  - Unit tests covering visionOS restricted footnote wording and keyboard analytics wraparound
affects: [33-05, 33-06]
tech-stack:
  added: []
  patterns:
    - "Shared #if os(macOS) || os(visionOS) Setup Assistant shell keeps macOS 215/52/51 metrics untouched while giving visionOS 320 pt glass rail, 64 pt icon, 960 pt scrollable content pane, and 84 pt bottom bar"
    - "Platform-guarded .focusSection() and .pointerStyle(.link) stay #if os(macOS) only where visionOS SwiftUI marks them unavailable or pointer-incompatible"
key-files:
  created:
    - .planning/phases/33-visionos-app/33-03-SUMMARY.md
  modified:
    - AppPackage/Sources/AppFeature/FirstLaunch/MacFirstLaunchSidebar.swift
    - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift
    - AppPackage/Sources/AppFeature/FirstLaunch/AgeWallView.swift
    - AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift
    - AppPackage/Sources/AppFeature/FirstLaunch/AgeRestrictedView.swift
    - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
    - AppPackage/Sources/Resources/ResourceStringSymbols.swift
    - AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift
key-decisions:
  - "Added VisionSetupContinueButton inside MacFirstLaunchSidebar under #if os(visionOS) rather than altering AppComponents/FirstLaunchContinueButton, keeping iOS full-width Continue and macOS Continue untouched"
  - "Built VisionDeclarationToggleStyle with a custom 24x24 pt rounded square checkbox over .regularMaterial because SwiftUI .checkbox toggle style is macOS-only"
  - "Kept .focusSection() strictly under #if os(macOS) because visionOS SwiftUI marks focusSection() unavailable, while keeping .onKeyPress(.upArrow) and .onKeyPress(.downArrow) active on both macOS and visionOS"
  - "Omitted Color(system: .groupedBackground) on AgeRestrictedView under #if os(visionOS) so the VisionWindow glass ground shows through cleanly"
requirements-completed: [VISION-01, VISION-02]
completed: 2027-01-01
status: complete
---

# Phase 33 Plan 03: visionOS First Launch Setup Assistant Summary

**Adapted the two-column Setup Assistant onboarding (`FirstLaunchGateView`, `MacFirstLaunchSidebar`, `AgeWallView`, `AnalyticsChoiceView`) natively to visionOS glass and added the 6-locale visionOS closing footnote to `AgeRestrictedView`.**

## Accomplishments

- **Two-Column Setup Assistant Frame (`MacFirstLaunchSidebar.swift`, `FirstLaunchGateView.swift`):** Widened the Setup Assistant split layout to `#if os(macOS) || os(visionOS)` while preserving every macOS dimension (`215 pt` rail, `52 pt` icon, `51 pt` bottom bar, `MacSetupColors`). On visionOS, the leading rail is `320 pt` wide over `.regularMaterial` with `1 px` `Color(system: .separator)` edge, `64 x 64 pt` app icon, `"EhPanda"` + `"First Launch"`, 2-step checklist (`28 x 28 pt` badges), and `84 pt` `"Step 1 of 2"` / `"Step 2 of 2"` footer; the trailing `960 pt` pane lets `VisionWindow` glass show through, wraps content in a size-bounced `ScrollView` for Dynamic Type safety, uses an `84 pt` bottom action bar, and crossfades steps (`0.15 s` under Reduce Motion, `0.25 s` `.smooth` otherwise).
- **Age Wall & Analytics Choice (`AgeWallView.swift`, `AnalyticsChoiceView.swift`):**
  - `AgeWallView` renders left-aligned `.largeTitle.bold()` title + secondary body, `VisionDeclarationToggleStyle` (`24 x 24 pt` rounded square checkbox inside a `.regularMaterial` inset glass card with `.interactiveHover(.highlight, in: ...)`), leading footnote, and trailing `VisionSetupContinueButton` (`.borderedProminent`, `.capsule`, `.controlSize(.large)`, `.keyboardShortcut(.defaultAction)`).
  - `AnalyticsChoiceView` renders left-aligned `.largeTitle.bold()` title + `Self.intro` paragraph, a `.regularMaterial` card holding `Minimal`, `Basic` (`Recommended` capsule), and `Full` radio rows (`22 x 22 pt` circles, unselected on arrival, `.interactiveHover(.highlight, in: .rect)`, `.accessibilityAddTraits` with `.isSelected`), `Privacy Policy` link (`arrow.up.right`, `.interactiveHover(.highlight, in: HoverTextCapsule())`), and hardware keyboard `Up`/`Down` navigation via `AnalyticsChoiceView.nextAnalyticsLevel(from:offset:)`.
- **Age Restricted & 6-Locale Catalog (`AgeRestrictedView.swift`, `Localizable.xcstrings`, `ResourceStringSymbols.swift`):** Added `age_range.restricted.footnote_visionos` (and `.RLocalizable.ageRangeRestrictedFootnoteVisionOS`) across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) with zero em dashes, and wired `#elseif os(visionOS)` in `AgeRestrictedView` with `horizontalMargin = 64` centered optically on `VisionWindow` glass.
- **Unit Tests (`FirstLaunchGateTests.swift`):** Added `ageRangeRestrictedFootnoteVisionOSResolvesSettingsWording` and parameterized `nextAnalyticsLevelWrapsAcrossAllCases` (`AnalyticsKeyboardStep`) covering `nil`, first, middle, and last `AnalyticsLevel` cases in both directions.

## Verification

- `python3 Scripts/lint/lint_check.py --swiftlint all`: `SwiftLint: no violation.`
- `python3 Scripts/catalog/check_catalogs.py`: `0 problems in 26 catalogs, 1359 keys`.
- `Scripts/lint/fast_check.sh`: exited `0` (all script test suites passed: 43 + 202 + 52 + 115 + 483 + 608 tests; cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint passed).
- `xcodebuild` / `platform_build_check.py` / `swift test` were not run on this Mac per the quiet-Mac rule and require remote Mac mini verification.

## Deviations from Plan

- Built `VisionSetupContinueButton` inside `MacFirstLaunchSidebar.swift` (`#if os(visionOS)`) instead of editing `AppComponents/FirstLaunchContinueButton.swift`, keeping the change strictly within the files owned by `33-03-PLAN.md` while avoiding full-width stretching in the `84 pt` bottom action bar.
- Exposed `AgeRestrictedView.visionFootnoteResource` at internal access so `AppFeatureTests` (`@testable import AppFeature`) can resolve `.RLocalizable.ageRangeRestrictedFootnoteVisionOS` directly without modifying `AppPackage/Package.swift` target dependencies.

---
*Phase: 33-visionos-app*
*Completed: 2027-01-01*
