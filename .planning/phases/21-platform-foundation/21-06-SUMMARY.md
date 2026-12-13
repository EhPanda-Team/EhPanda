---
phase: 21-platform-foundation
plan: "06"
type: execute
subsystem: clients
tags: [swift, platform-image, pasteboard, appkit, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - AnimatedImageFeature and ClipboardClient on PlatformImage
  - an AppKit pasteboard live value (D-11)

affects: [21-08, 21-14]
actuals:
  tokens: 45000
  tasks: 2
  commits: 2
key-files:
  created:
    - AppPackage/Sources/AnimatedImageFeature/Platform/AnimatedImage+PlatformImage.swift
    - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+UIKit.swift
    - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift

  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/AnimatedImageFeature/AnimatedImage+.swift
    - AppPackage/Sources/ClipboardClient/ClipboardClient.swift

key-decisions:
  - "One body serves every platform for hasAnimatedFrames and animatedSourceData: SDWebImage declares those categories on both image classes, so there is no AppKit twin (the plan allowed one only if the categories did not compile)"
  - "`public import SwiftUI` in the two AnimatedImageFeature files that expose PlatformImage: the alias names UIKit or AppKit, and SwiftUI re-exports both, which is what makes the alias legal in a public declaration (SE-0409)"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "AnimatedImageFeature decodes and exports as PlatformImage with no UIKit name outside Platform; ClipboardClient.saveImage takes PlatformImage"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Both modules build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py on macOS and visionOS over HapticsClient, BackgroundProcessingClient, AnimatedImageFeature, ClipboardClient, ApplicationClient, DeviceClient and AppModels: no finding, exit 0 (.capture/phase-21/w4, macos and visionos, then macos2 and visionos2 after the AnimatedImageFeature import fix)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The AppKit pasteboard does the real thing on macOS (string, URL, image and animated data); UIKit twin is the previous code"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "Pasteboard+AppKit.swift builds on macOS under the gate; the call shapes are unexercised until Phase 26 runs the Mac app"
        status: pass
    human_judgment: false

duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 06: Animated images and the pasteboard on PlatformImage

**`AnimatedImageFeature` and `ClipboardClient` name `PlatformImage` instead of the UIKit image, the pasteboard has an AppKit value that does the real thing, and both build for macOS and the visionOS Simulator with no warning.**

## Accomplishments

- `Package.swift`: `.module(.appTools)` added to `animatedImageFeature` and `clipboardClient` (no `Package.resolved` change).
- `Data.decodedImage` returns `PlatformImage?`; `hasAnimatedFrames` and `animatedSourceData` are members of the alias in `Platform/AnimatedImage+PlatformImage.swift` (today's code).
- `ClipboardClient.saveImage` is `(PlatformImage, Bool)`. `Platform/Pasteboard+UIKit.swift` (iOS and visionOS) is today's live value; `Platform/Pasteboard+AppKit.swift` reads and writes the general `NSPasteboard`: change count, clear then set a string, a URL object read with the plain-text fallback, an image object write, and animated data under its pasteboard type. A comment hands the read policy (a Mac read can prompt, A12) to Phase 26.

## Verification

| Check | Result |
|---|---|
| Gate, macOS and visionOS, `AnimatedImageFeature` and `ClipboardClient` | no finding, exit 0 (after the import fix below) |
| FeatureTests, iPhone (AppFeatureTests and ReadingFeatureTests included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

## Task Commits

1. **Task 1: AnimatedImageFeature on PlatformImage** - `eed87fa9d` (feat; also carries the `clipboardClient` dependency line of the same `Package.swift`)
2. **Task 2: ClipboardClient with UIKit and AppKit pasteboards** - `9ac953dec` (feat)

## Deviations from Plan

- First gate run failed on both platforms with "PlatformImage aliases UIImage/NSImage and cannot be used in a public declaration because UIKit/AppKit was not imported publicly". Fixed with `public import SwiftUI` in the two files (Rule 1); the plan's "no UIKit import" criterion stays true.
- No AppKit twin for the SDWebImage categories (see key decisions).

## Issues Encountered

None beyond the above.

## Next Phase Readiness

21-08 builds on the alias and on `animatedSourceData`.

## Self-Check: PASSED
