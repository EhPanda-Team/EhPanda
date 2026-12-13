---
phase: 21-platform-foundation
plan: "03"
subsystem: app-tools
tags: [swift, platform-vocabulary, uikit, appkit, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: the multiplatform package and app target (21-01)
provides:
  - PlatformImage, PlatformColor, SystemColor, InterfaceStyle and the neutral Color initializers in AppTools
  - the UIKit code of AppTools moved into AppTools/Platform/
affects: [21-04, 21-05, 21-06, 21-07]
actuals:
  tokens: 70000
  tasks: 3
  commits: 3
tech-stack:
  added: []
  patterns: ["both twins in one Platform file: #if canImport(UIKit) / #elseif canImport(AppKit)"]
key-files:
  created:
    - AppPackage/Sources/AppTools/Platform/PlatformImage.swift
    - AppPackage/Sources/AppTools/Platform/PlatformColor.swift
    - AppPackage/Sources/AppTools/Platform/EndEditing+UIKit.swift
    - AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift
    - AppPackage/Sources/AppTools/Platform/DeviceType+UIKit.swift
    - AppPackage/Sources/AppTools/SystemColor.swift
    - AppPackage/Sources/AppTools/InterfaceStyle.swift
    - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
    - AppPackage/Tests/AppToolsTests/PlatformColorTests.swift
  modified:
    - AppPackage/Sources/AppTools/Extensions.swift
    - AppPackage/Sources/AppTools/ColorCodable.swift
    - AppPackage/Sources/AppTools/DataCache.swift
    - AppPackage/Sources/AppTools/DeviceType.swift
    - AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift
key-decisions:
  - "gray (systemGray) is in the fixed-value table too, so every numbered gray is the iOS value on a Mac"
requirements-completed: [PLAT-03]
coverage:
  - id: D1
    description: "Shared code names images as PlatformImage and colors through Color(platformColor:), Color(system:) and Color(light:dark:); iOS values are the UIKit values of today"
    requirement: PLAT-03
    verification:
      - kind: unit
        ref: "AppToolsTests and AppModelsTests on the iPhone Air simulator: 252 passed, 0 failed (PlatformImageTests 7, PlatformColorTests 39)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Every SystemColor case resolves to its UIKit constant in light and dark, and the copied macOS values equal them (D-23)"
    requirement: PLAT-03
    verification:
      - kind: unit
        ref: "PlatformColorTests: aSystemColorResolvesToItsUIKitConstantInLightAndDark over allCases (17), theFixedValuesTheMacBranchCopiesEqualWhatUIKitResolves (11 entries, within 1/255)"
        status: pass
    human_judgment: false
  - id: D3
    description: "AppTools outside Platform/ names no UIKit or AppKit type, and the AppTools scheme builds for macOS and the visionOS Simulator"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py --scheme AppTools on macOS and visionOS: no finding, exit 0; the plan's token grep over AppTools (Platform/ excluded) prints nothing"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 03: Image, color and interface style vocabulary Summary

**`AppTools` now offers `PlatformImage`, `Color(platformColor:)`, `Color(system:)`, `Color(light:dark:)`, `SystemColor` and `InterfaceStyle`, its UIKit code lives in `AppTools/Platform/`, and the whole module builds for macOS and the visionOS Simulator with no warning.**

## Accomplishments

- `Platform/PlatformImage.swift`: `PlatformImage` is `UIImage` or `NSImage`; neutral members `init?(imageData:)`, `init(platformCGImage:)`, `init?(named:in:)`, `cgImageValue`, `pixelSize` (pixels, not points) and `Image(platformImage:)`. `cropping(to:)`, `cropping(size:offset:)` and `withRoundedCorners(radius:)` are members of the alias: the UIKit twin is today's code line for line; the AppKit twin crops the bitmap and clips with a Core Graphics rounded path in a drawing handler.
- `SystemColor` (17 cases, no platform import) with a table of light and dark sRGB values for `gray` to `gray6`, the three backgrounds and the two fills. `Platform/PlatformColor.swift`: `PlatformColor`, `Color(platformColor:)`, `Color(system:)` (iOS and visionOS: the UIKit constant each site named; macOS: the AppKit constant, else a dynamic color from the table), `Color(light:dark:)` (trait-resolved on UIKit, appearance-resolved on AppKit) and the internal `colorComponents` reader. `ColorCodable.swift` has no platform import and no nested alias.
- `InterfaceStyle` (`unspecified`, `light`, `dark`). `DataCache` reads its two notification names from `Platform/DataCachePurgeTriggers.swift` (iOS: memory warning and did-enter-background, as before; macOS: only resign-active for the purge on leave, with a comment that Phase 26 decides the Mac cache policy, D-13). `DeviceType.init(idiom:)` moved to `Platform/DeviceType+UIKit.swift`; `endEditing()` to `Platform/EndEditing+UIKit.swift` (its Mac meaning is Phase 26).

## Verification

| Check | Result |
|---|---|
| `AppToolsTests` + `AppModelsTests`, FeatureTests plan, iPhone Air | 252 passed, 0 failed, 0 skipped; this builds the whole app scheme for iOS |
| `PlatformImageTests` | 7 passed (decode, bad bytes, bitmap read-back, from-bitmap, crop size, crop outside, rounded corners transparent at all four corners and opaque at the center) |
| `PlatformColorTests` | 39 passed (17 cases in light and dark against the UIKit constant, the color-of-a-platform-color check, the 11 fixed values against UIKit, light/dark color, coded color) |
| Gate script, `AppTools` scheme, macOS | no finding, exit 0 |
| Gate script, `AppTools` scheme, visionOS Simulator | no finding, exit 0 |
| Standalone typecheck of each new file for macOS 27 and visionOS 27 | no error |
| Token grep over `AppTools` outside `Platform/` | empty (this includes `InteractiveHover.swift`, which 21-04 finished in the same tree) |
| SwiftLint over `AppTools` and `AppToolsTests` | 0 violations |
| `lint_check.py` (one run over the final tree of 21-03 and 21-04) | exit 0: no compiler warning or error, no SwiftLint violation (`.capture/phase-21/21-04/lint/`) |

## Task Commits

1. **Task 1: PlatformImage, endEditing move** - `9311bf69e` (feat)
2. **Task 2: SystemColor and the Color initializers** - `b8b551bab` (feat)
3. **Task 3: InterfaceStyle, cache triggers, idiom init** - `4be4797d4` (feat)

## Deviations from Plan

- **[Rule 3, blocking]** `Image(platformImage:)` made `Image.init` ambiguous at `SettingFeature/AppearanceSetting/AppearanceSettingView.swift`, which passes `Image.init` as a function. The call is now `Image.init(uiImage:)` (same initializer; a one-line change in Task 1's commit). The module plans move this site to the neutral image later.
- `gray` is in the fixed table although AppKit has `systemGray`: the table then covers every numbered gray with the iOS value (D-23 intent), and the test checks it.
- One verification run covers all three tasks (the iOS test command, the macOS and visionOS gate builds), not one per task; the files are independent and each was typechecked for both platforms standalone before.
- The macOS `AppTools` build is already clean (the plan expected only `InteractiveHover.swift` to remain); 21-04's hover branch is in the same working tree.
- A moved comment in `DataCache.swift` had an em dash; it is now a comma.

## Issues Encountered

None beyond the call-site ambiguity above.

## Next Phase Readiness

21-04 (wrappers) is done on top of this; the client plans can use `PlatformImage`, `SystemColor` and `InterfaceStyle`.

## Self-Check: PASSED
