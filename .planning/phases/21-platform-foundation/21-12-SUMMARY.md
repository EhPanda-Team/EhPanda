---
phase: 21-platform-foundation
plan: "12"
type: execute
subsystem: ui-components
tags: [swift, platform, representables, fonts, appcomponents]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - AppComponents/Platform with the activity view, the session web view, the window probe, the first line metrics and the title guard font
  - TitleWidowGuard.guarded(_:width:textStyle:bold:dynamicTypeSize:)

affects: [21-13, 21-16]
actuals:
  tokens: 60000
  tasks: 3
  commits: 3
key-files:
  created:
    - AppPackage/Sources/AppComponents/Platform/ActivityView.swift
    - AppPackage/Sources/AppComponents/Platform/SessionWebViewController.swift
    - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
    - AppPackage/Sources/AppComponents/Platform/FirstLineCapMetrics.swift
    - AppPackage/Sources/AppComponents/Platform/TitleWidowGuardFont.swift

  modified:
    - AppPackage/Sources/AppComponents/SessionWebView.swift
    - AppPackage/Sources/AppComponents/FirstLineCapAlignment.swift
    - AppPackage/Sources/AppComponents/TitleWidowGuard.swift
    - AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersView.swift
    - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift
    - AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift

key-decisions:
  - "FirstLineCapMetrics stays a shared struct in FirstLineCapAlignment.swift whose init calls two Platform functions (cap height, glyph point size); SymbolInk and the text-style mappings are the Platform file"
  - "WebKitSessionTarget lost its private modifier so the Platform controller can build it; the seeding code is otherwise untouched"
  - "Font.TextStyle to UIFont.TextStyle gets the visionOS-only extraLargeTitle cases (an exhaustive-switch warning on visionOS otherwise)"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "Representables and font measurements sit in Platform with non-UIKit twins naming the phase that fills them; the hinge probe is iOS only"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "platform_build_check.py --scheme AppComponents on macOS and visionOS: no finding, exit 0 (.capture/phase-21/w678/macos2.out and visionos2.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "TitleWidowGuard public API names no UIKit type; its tests keep their meaning and pass"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-13: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w678/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Session web view seeding tests, FirstLineCap and the title tests unchanged on iOS"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-13: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w678/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 12: AppComponents representables and fonts behind Platform

**The AppComponents pieces that have no vocabulary equivalent sit in `Platform/` with a neutral public face, the hinge probe is iOS only, and `TitleWidowGuard` measures from a text style, a bold flag and a Dynamic Type size.**

## Accomplishments

- `Platform/ActivityView.swift` (git mv): the UIKit representable under `canImport(UIKit)`; elsewhere a `ShareLink` over URL items, empty if an item is not a URL (Phase 26 designs Mac sharing, D-16).
- `SessionWebView.swift` keeps the target protocol, the seeding and the WebKit target; `Platform/SessionWebViewController.swift` holds the representable and controller unchanged under `canImport(UIKit)` and an empty `SessionWebView` elsewhere that loads nothing and writes no cookie (Phase 26). `SessionWebViewSeeding`, `SessionWebViewTarget` and `makeConfiguration()` keep their visibility, so `BlockedCommentPresentationTests` compiles unchanged.
- `Platform/WindowDeviceObservation.swift` (git mv): the hinge interaction compiles under `os(iOS)` only; the non-UIKit twin reports nothing (Phase 26, D-13).
- `Platform/FirstLineCapMetrics.swift`: UIKit branch is the previous code (the byte scan of the rendered symbol became one shared function); the AppKit branch uses `NSFont.preferredFont` for the cap height and an alpha-only bitmap of the `NSImage` symbol for the ink padding. `FirstLineCapAlignment.swift` keeps the public modifier and imports no UIKit.
- `TitleWidowGuard.guarded(_:width:textStyle:bold:dynamicTypeSize:)` replaces the font overload and `boldFont`; `Platform/TitleWidowGuardFont.swift` has the measurement per platform. `BlockedUsersView` (`.title3`) and `FirstLaunchGateView` (`.title`, which maps to UIKit's title1) pass bold true. The two tests use the new overload; `aWidthMeasuresThePairInTheGivenFont` takes the pair width from the internal function through `@testable import AppComponents`.

## Verification

| Check | Result |
|---|---|
| iOS: FeatureTests, iPhone (GalleryFeatureTests, AppFeatureTests, HomeFeatureTests, SettingFeatureTests included; both TitleWidowGuard tests ran and passed) | 2705 passed, 0 failed, 145 skipped |
| macOS and visionOS gate, `AppComponents` | no finding, exit 0 |
| Standalone typecheck of the Platform font files for iOS, visionOS and macOS 27, warnings as errors | clean |
| `lint_check.py` | exit 0 |

## Task Commits

1. **Task 1: ActivityView and session web view controller** - `86f32424c` (feat)
2. **Task 2: window probe and first line metrics** - `65d19153e` (feat)
3. **Task 3: TitleWidowGuard neutral API** - `c5641ff29` (feat)

## Deviations from Plan

- The AppKit twins of the font and symbol code are not exercised on a Mac (nothing runs the Mac app in this phase); they compile warning-free under the gate and the standalone typecheck. Their numbers are as close as the platform allows, as the plan says.
- Verified in one batch with 21-11 and 21-13.

## Issues Encountered

A SwiftLint rule (single-line trailing closure) flagged the new `ActivityView` twin on the first gate run; fixed in the file. Needs the owner: nothing.

## Next Phase Readiness

21-13 turns `AppComponents` green; later plans can call `TitleWidowGuard` and the representables without UIKit.

## Self-Check: PASSED
