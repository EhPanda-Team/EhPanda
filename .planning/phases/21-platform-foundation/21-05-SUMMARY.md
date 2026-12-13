---
phase: 21-platform-foundation
plan: "05"
type: execute
subsystem: clients
tags: [swift, haptics, background-processing, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - HapticImpact and HapticNotification, the neutral haptic styles
  - the iOS haptic live value behind Platform and the documented no-op elsewhere (D-12)
  - the continued processing scheduler behind Platform, refusing registration on macOS and visionOS (D-12)

affects: [21-11, 21-14, 21-18]
actuals:
  tokens: 40000
  tasks: 2
  commits: 2
key-files:
  created:
    - AppPackage/Sources/HapticsClient/HapticImpact.swift
    - AppPackage/Sources/HapticsClient/HapticNotification.swift
    - AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift
    - AppPackage/Sources/BackgroundProcessingClient/Platform/ContinuedTaskScheduling+BackgroundTasks.swift

  modified:
    - AppPackage/Sources/HapticsClient/HapticsClient.swift
    - AppPackage/Sources/HapticsClient/Reducer+Haptics.swift
    - AppPackage/Sources/BackgroundProcessingClient/ContinuedTaskScheduling.swift

key-decisions:
  - "The unused public SwiftUI imports of the two HapticsClient files are removed (Pitfall 1): neither file names a SwiftUI type"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "HapticsClient public API names HapticImpact and HapticNotification; no call site outside the module changed"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D2
    description: "HapticsClient and BackgroundProcessingClient build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py on macOS and visionOS over HapticsClient, BackgroundProcessingClient, AnimatedImageFeature, ClipboardClient, ApplicationClient, DeviceClient and AppModels: no finding, exit 0 (.capture/phase-21/w4, macos and visionos, then macos2 and visionos2 after the AnimatedImageFeature import fix)"
        status: pass
    human_judgment: false
  - id: D3
    description: "iOS behavior unchanged: the generators and the system scheduler are moved code; DownloadsFeatureTests and the invariant suites pass without a census change"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult); lint_check.py over the tree after 21-10 (every test plan built, SwiftLint over every module): exit 0, no compiler warning or error, no SwiftLint violation (.capture/phase-21/w5/lint.out)"
        status: pass
    human_judgment: false

duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 05: Haptics and continued processing without a platform type

**HapticsClient's public API takes `HapticImpact` and `HapticNotification`, the iOS generators and the system task scheduler sit behind `Platform/`, and macOS and visionOS get a documented no-op and a refusing scheduler.**

## Accomplishments

- `HapticImpact` (light, medium, heavy, soft, rigid) and `HapticNotification` (success, warning, error) replace the two UIKit types in `HapticsClient` and in `Reducer.haptics(style:)`; the 44 call sites pass leading-dot cases and compile unchanged (the commit lists only `HapticsClient` files).
- `Platform/HapticsClient+Live.swift`: under `os(iOS)` an exhaustive switch maps each case to the UIKit style or type and fires the same generator as before; elsewhere `live` is `noop`, with the D-12 reason in a comment. No Phase 23 additions (intensity, selection tick), as the plan says.
- `Platform/ContinuedTaskScheduling+BackgroundTasks.swift`: `live`, the private submit function and `SystemContinuedTask` moved unchanged under `os(iOS)`; elsewhere `live.register` returns `false` and the rest does nothing, so a session ends as unavailable and downloads take their foreground path (D-12). The protocol, the struct and the session store stay shared and import no system framework.

## Verification

| Check | Result |
|---|---|
| Gate, macOS and visionOS, `HapticsClient` and `BackgroundProcessingClient` | no finding, exit 0 |
| FeatureTests, iPhone (includes DownloadsFeatureTests, `BackgroundExecutionInvariantTests`, `DownloadSourceInventoryTests`) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

The invariant suites needed no census change: the new twin file sits inside `BackgroundProcessingClient/`, which they already allow. The gate and iOS runs of waves 4 and 5 were batched on one tree (waves 4 and 5 go in one run per the "batch where the plan allows" rule); the per-plan commands of the plan files were not run one by one.

## Task Commits

1. **Task 1: neutral haptic styles, iOS live value behind Platform** - `c440ae1f7` (feat)
2. **Task 2: continued processing scheduler behind Platform** - `a4981ba83` (feat)

## Deviations from Plan

None in scope. Verification batched as above.

## Issues Encountered

The host's other projects held the build lock and ran xcodebuild for long stretches; no effect on results.

## Next Phase Readiness

21-11 and the feature modules can name `HapticImpact` and `HapticNotification`; downloads need no change.

## Self-Check: PASSED
