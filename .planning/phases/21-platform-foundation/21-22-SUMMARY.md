---
phase: 21-platform-foundation
plan: "22"
type: execute
subsystem: app-shell
tags: [swift, appfeature, platform, delegate, debug-capture]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - AppFeature/Platform/AppDelegate+UIKit.swift, AppDelegate+AppKit.swift, UITestSupport/Platform files

affects: [21-26]
actuals:
  tokens: 6525
  tasks: 2
  commits: 2
key-files:
  modified:
    - App/EhPandaApp.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
    - AppPackage/Sources/AppFeature/Platform/AppDelegate+AppKit.swift
    - AppPackage/Sources/AppFeature/Platform/AppDelegate+UIKit.swift
    - AppPackage/Sources/AppFeature/UITestSupport/CaptureDiagnostics.swift
    - AppPackage/Sources/AppFeature/UITestSupport/CaptureScenePreparation.swift
    - AppPackage/Sources/AppFeature/UITestSupport/Platform/CaptureDiagnostics+UIKit.swift
    - AppPackage/Sources/AppFeature/UITestSupport/Platform/UITestStubPageImage.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift

key-decisions:
  - "`AppLaunch` is the single place both delegates share; both twins call it with the same arguments."

requirements-completed: [PLAT-03, PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "The delegate and the Debug capture support are split at the Platform seam; no shared AppFeature file names a UIKit type"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS launch and capture unchanged: AppFeatureTests (capture scene and stub tests included) pass"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-26: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/21-26/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-14
status: complete
---

# Phase 21 Plan 22: First AppFeature plan: delegate and capture support behind Platform

**The application delegate has a UIKit and an AppKit twin over one launch helper, the Debug capture support names UIKit only under `Platform`, and `EhPandaApp` picks the adaptor per platform.**

## Accomplishments

- `AppDelegateReducer.swift` keeps the reducer and gains `AppLaunch` with `makeStore()` (Debug UI test preparation exactly as before) and `finishLaunching(store:)` (crash reporting first, then `onLaunchFinish` unless testing). `Platform/AppDelegate+UIKit.swift` is the UIKit delegate with the background URL session hand-off; `Platform/AppDelegate+AppKit.swift` is a minimal `NSApplicationDelegate` over the same helper (D-22). `App/EhPandaApp.swift` uses `@NSApplicationDelegateAdaptor` under `os(macOS)`.
- `UITestSupport/Platform/CaptureDiagnostics+UIKit.swift` holds the trait readers and the diagnostics anchor and element under `DEBUG && os(iOS)`, with a view that shows nothing for other Debug builds; `UITestStubPageImage.swift` holds `pageImage(number:)` the same way, returning empty data off iOS (D-24). `CaptureDeviceFamily` takes a `DeviceType` and `UITestAutomation` reads it from `DeviceClient.live`; `CaptureSceneTests` call `.pad` and `.phone` unchanged.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `225f267b2` (feat)
2. `66968cd5e` (fix)

## Deviations from Plan

- **Import access (Rule 1).** The AppKit and UIKit twins imported `ComposableArchitecture` as public; the gate flagged it as unused public access, so both use a plain import (`66968cd5e`).
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
