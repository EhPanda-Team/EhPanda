---
phase: 21-platform-foundation
plan: "31"
type: execute
subsystem: platform
tags: [public-api, uikit, platform-neutral, representables, color-bridge]
requires:
  - phase: 21-platform-foundation
    provides: the public API guard (21-30)
provides:
  - DeviceType.init(idiom:) and UIApplication.endEditing() private to their one caller
  - PlatformColor and Color(platformColor:) at package level
  - ActivityView, SessionWebView and WindowDeviceObservation as public SwiftUI views over private representables
affects: [21-32, 21-33, 21-34]
actuals:
  tokens: 0
  tasks: 1
  commits: 2
key-files:
  created: []
  modified:
    - AppPackage/Sources/DeviceClient/Platform/DeviceClient+Live.swift
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+UIKit.swift
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift
    - AppPackage/Sources/AppTools/Platform/PlatformColor.swift
    - AppPackage/Sources/AppComponents/Platform/ActivityView.swift
    - AppPackage/Sources/AppComponents/Platform/SessionWebViewController.swift
    - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
  deleted:
    - AppPackage/Sources/AppTools/Platform/DeviceType+UIKit.swift
    - AppPackage/Sources/AppTools/Platform/EndEditing+UIKit.swift

key-decisions:
  - "The UIKit and AppKit imports of PlatformColor.swift stay internal: the compiler reports a package import there as unused (a typealias's underlying type does not count as a use), and an internal import is accepted"
  - "DeviceView is a file-private class and SessionWebViewController an internal one (its test reaches makeConfiguration through a testable import)"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "No public declaration of AppTools or AppComponents names a UIKit type for the helpers, the color bridge and the three representables"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "public_api_check.py --platform ios on the rebuilt products: 31 findings (was 48), none of this plan's names; the plan's negative grep prints nothing"
        status: pass
    human_judgment: false
  - id: D2
    description: "iPhone and iPad see the same views: the wrappers add no modifier, no call site changed, the UIKit objects are built from the same values"
    requirement: PLAT-01
    verification:
      - kind: test
        ref: "xcodebuild test-without-building FeatureTests on EhPanda iPhone Air, AppToolsTests, AppComponentsTests, HomeFeatureTests: exit 0, 397 test cases passed, 0 failed"
        status: pass
    human_judgment: false
duration: about 1.5 hours of work, most of it waiting for the shared test mutex
completed: 2026-12-14
status: complete
---

# Phase 21 Plan 31: The helpers, the color bridge and the representables leave the public surface

## Outcome

The UIKit-only helpers, the color bridge and the three representables no longer put a UIKit type into a public API of a shared module. The guard of plan 21-30 reports 31 findings on iOS (48 at the phase head): AppTools 13, AppComponents 4, AppFeature 4, AnimatedImageFeature 3, LibraryClient 3, ClipboardClient 2, ImageClient 1, ReadingFeature 1. What is left belongs to plans 21-32 and 21-33 (`PlatformImage` and its members, the four Kingfisher modifiers, `AppDelegate`); the guard still exits 1.

## What changed

- `DeviceType.init(idiom:)` is a `private extension DeviceType` at the end of `DeviceClient+Live.swift`, under `canImport(UIKit)`, with the same `switch`. `UIApplication.endEditing()` is a `private extension UIApplication` in `ApplicationClient+UIKit.swift`, same body. Both AppTools files are deleted. The comment about ending text editing on macOS lives once, on the AppKit `hideKeyboard` (reworded from "Mac" to "macOS").
- `PlatformColor.swift`: `PlatformColor` and `Color.init(platformColor:)` are `package` in both twins; `Color(system:)`, `Color(light:dark:)` and `SystemColor` stay public.
- `ActivityView`, `SessionWebView` and `WindowDeviceObservation` are `public struct ...: View` on the UIKit branch, with unchanged public initializers; their `body` returns a private representable (`ActivityViewRepresentable`, `SessionWebViewRepresentable`, `WindowDeviceObservationRepresentable`) built from the same stored values, with the old `make`, `update` and `dismantle` bodies moved unchanged and no modifier added. `SessionWebViewController` is internal and `DeviceView` file-private; `SessionWebViewController.swift` and `WindowDeviceObservation.swift` import UIKit internally. The non-UIKit twins are untouched, and no call site changed.

## Verification

| Check | Result |
|---|---|
| `xcodebuild build-for-testing ... FeatureTests ... EhPanda iPhone Air` (final code) | exit 0, `** TEST BUILD SUCCEEDED **`, no `warning:` or `error:` line |
| `xcodebuild test-without-building` with `-only-testing:AppToolsTests`, `AppComponentsTests`, `HomeFeatureTests` | exit 0, 397 test cases passed, 0 failed (`PlatformColorTests` among them) |
| `public_api_check.py --platform ios` into `.capture/phase-21/21-30/api-t2` | exit 1 as planned, finding file written (31 lines), no `Module: <reason>` line |
| the plan's negative grep on the finding file | prints nothing |
| acceptance: both files gone; no `public struct ...: UIViewControllerRepresentable` or `UIViewRepresentable`; `grep -c 'package typealias PlatformColor'` | files absent, nothing printed, 2 |
| acceptance: diff of the seven call-site files against the phase head | empty |
| extra, not in the plan: `platform_build_check.py` for macOS and visionOS (AppFeature and EhPanda schemes) | both exit 0, no warning or error in repository code |

The plan's first commands name no earlier failing state to run: the guard did not exist before 21-30, whose red run is the failing direction (48 findings, 13 of this plan's names present).

## Deviations

1. **Imports of `PlatformColor.swift`.** The plan says the platform framework import becomes `package import`. The first build with `package import UIKit` gave `warning: package import of 'UIKit' was not used in package declarations [#UnusedImportAccess]` (the typealias's underlying type does not count), and a warning fails the zero-warning gates. Both the UIKit and the AppKit import are plain internal imports; the build is then clean. The AppKit twin was proven by the macOS platform build (exit 0, no warning).
2. **A file outside the plan's list.** `ApplicationClient+AppKit.swift` changed in one comment line ("A Mac window" to "A macOS window"), because the plan asks to keep the single copy of that comment worded with "macOS" and names the file in its read list.
3. **Extra check.** The macOS and visionOS platform builds were run (the plan has only iOS) to prove the AppKit twin and the visionOS branch after the import change.
4. **State files not touched.** In a worktree the orchestrator updates STATE.md and ROADMAP.md centrally; no gsd-tools state command was run.
5. **Shared test mutex.** All builds, tests and guard runs ran under `/tmp/br-73/test.mutex`; most of the wall time was waiting for other holders.

## Next

Ready for 21-32 (`PlatformImage`, its members and the Kingfisher modifiers).

## Self-Check: PASSED

- Commit `9a5c4db94` (signed, +0800) holds the nine source files; the two deleted files are absent.
- The tests and the guard run were made on the committed code (the one change after the iOS build is the AppKit import, proven by the macOS build).
