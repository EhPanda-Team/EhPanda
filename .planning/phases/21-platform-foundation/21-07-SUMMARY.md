---
phase: 21-platform-foundation
plan: "07"
type: execute
subsystem: clients
tags: [swift, application-client, device-client, interface-style, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - ApplicationClient with a UIKit and an AppKit live value, taking InterfaceStyle
  - Setting.userInterfaceStyle returning InterfaceStyle
  - DeviceClient live value behind Platform, nil orientation off iOS
  - UserRatingTint through Color(light:dark:)

affects: [21-15, 21-24]
actuals:
  tokens: 50000
  tasks: 3
  commits: 3
key-files:
  created:
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+UIKit.swift
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift
    - AppPackage/Sources/DeviceClient/Platform/DeviceClient+Live.swift

  modified:
    - AppPackage/Sources/ApplicationClient/ApplicationClient.swift
    - AppPackage/Sources/AppModels/Persistent/Setting.swift
    - AppPackage/Sources/DeviceClient/DeviceClient.swift
    - AppPackage/Sources/DeviceClient/InterfaceOrientation.swift
    - AppPackage/Sources/AppModels/Gallery/UserRatingTint.swift

key-decisions:
  - "settingsURL is an internal static of each twin (UIKit: the Settings URL string; AppKit: nil, Phase 26), openSettings stays shared"
  - "visionOS uses the UIKit twin with alternate icons refused (D-12); the AppKit twin refuses them too"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "ApplicationClient and Setting name no UIKit type; the style closure and PreferredColorScheme.userInterfaceStyle use InterfaceStyle"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D2
    description: "ApplicationClient, DeviceClient and AppModels build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py on macOS and visionOS over HapticsClient, BackgroundProcessingClient, AnimatedImageFeature, ClipboardClient, ApplicationClient, DeviceClient and AppModels: no finding, exit 0 (.capture/phase-21/w4, macos and visionos, then macos2 and visionos2 after the AnimatedImageFeature import fix)"
        status: pass
    human_judgment: false
  - id: D3
    description: "UserRatingTint keeps its resolved values: UserRatingTintColorTests unchanged and green"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false

duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 07: The system clients and the style setting without UIKit names

**`ApplicationClient` has a UIKit and an AppKit live value on `InterfaceStyle`, `DeviceClient` keeps its live value behind `Platform`, `UserRatingTint` uses `Color(light:dark:)`, and all three modules build on macOS and visionOS with no warning.**

## Accomplishments

- `ApplicationClient`: `setUserInterfaceStyle` takes `InterfaceStyle`; the shared file keeps the type, key, `noop`, `unimplemented`, `openSettings` and `openFileApp` and imports no UIKit. The UIKit twin is today's code plus the exhaustive `InterfaceStyle` to UIKit mapping; alternate icons are `nil`/refused on visionOS. The AppKit twin opens URLs with the shared workspace and sets `NSApplication.shared.appearance` (nil, aqua, dark aqua) (D-11); icons refused (D-12); hide keyboard and the Settings URL are empty with Phase 26 comments (D-13); `openFileApp` documents that the URL works on iOS only.
- `Setting.swift` drops `import UIKit`; `PreferredColorScheme.userInterfaceStyle` returns `InterfaceStyle` (name kept, so `SettingReducer+Body`, `AppearanceSettingReducer` and `AppIconReducerTests` compile unchanged).
- `DeviceClient/Platform/DeviceClient+Live.swift`: per-OS device type as before; orientation reads the foreground window scene under `os(iOS)`, `nil` elsewhere with a D-13 comment; the internal orientation init moved there.
- `UserRatingTint.color` is `Color(light:dark:)` over a private sRGB hex helper; `UserRatingTintColorTests` is unchanged and passes.
- "Keep the Mac awake" and "reveal in Finder" have no call site, so nothing was wrapped, as the plan found.

## Verification

| Check | Result |
|---|---|
| Gate, macOS and visionOS, `ApplicationClient`, `DeviceClient`, `AppModels` | no finding, exit 0 |
| FeatureTests, iPhone (SettingFeatureTests, AnalyticsClientTests, AppModelsTests included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

## Task Commits

1. **Task 1: ApplicationClient twins, Setting on InterfaceStyle** - `67aa9f21b` (feat)
2. **Task 2: DeviceClient live value behind Platform** - `c84574caf` (feat)
3. **Task 3: UserRatingTint on Color(light:dark:)** - `1d0de4657` (feat)

## Deviations from Plan

- The first gate run warned that `public import AppTools` in `UserRatingTint.swift` is unused in public declarations (Pitfall 1); it is an internal import now.

## Issues Encountered

None.

## Next Phase Readiness

The feature modules can call `setUserInterfaceStyle` with `InterfaceStyle`; 21-15 and later do not touch these clients again.

## Self-Check: PASSED
