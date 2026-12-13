---
phase: 21-platform-foundation
plan: "04"
subsystem: app-tools
tags: [swiftui, wrappers, glass, toolbar, scroll-edge, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: the gate script (21-02) and the AppTools vocabulary (21-03)
provides:
  - one platform-prefixed wrapper per missing SwiftUI symbol family, in AppTools
  - the macOS branch of the hover helpers
  - AppTools green on macOS and the visionOS Simulator through the gate
affects: [21-08, 21-10, 21-11, 21-13, 21-14, 21-17, 21-18, 21-20, 21-21, 21-23, 21-24, 21-25]
actuals:
  tokens: 70000
  tasks: 3
  commits: 3
tech-stack:
  added: []
  patterns: ["wrapper = the same modifier with the same arguments on iOS, a documented neutral form elsewhere (D-16)"]
key-files:
  created:
    - AppPackage/Sources/AppTools/View+PlatformScrollEdge.swift
    - AppPackage/Sources/AppTools/View+PlatformGlass.swift
    - AppPackage/Sources/AppTools/View+PlatformToolbar.swift
    - AppPackage/Sources/AppTools/View+PlatformPresentation.swift
    - AppPackage/Sources/AppTools/View+PlatformTextInput.swift
  modified:
    - AppPackage/Sources/AppTools/InteractiveHover.swift
    - AGENTS.md
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
key-decisions:
  - "PlatformNavigationBarMinimization mirrors ToolbarMinimizationBehavior (automatic, onScrollDown, onScrollUp, never) because the behavior is applied on iOS only"
  - "platformKeyboardType switches over explicit .default/.asciiCapable/... calls so AppTools names no UIKit type"
requirements-completed: [PLAT-01, PLAT-02, PLAT-03]
coverage:
  - id: D1
    description: "The AppTools scheme builds for macOS and the visionOS Simulator with zero repository warnings through the gate script"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py --platform macos|visionos --scheme AppTools: no finding, exit 0 (.capture/phase-21/21-04/macos and visionos)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Every wrapper's iOS branch is the same modifier as today; the other platforms fall back to a neutral form (D-16)"
    requirement: PLAT-03
    verification:
      - kind: unit
        ref: "AppToolsTests (incl. PointerHoverAuditTests, HoverShapeTests) on the iPhone Air simulator: 252 passed, 0 failed; no call site changed yet, so iOS behavior is unchanged by construction; the D-15 advisory run is 21-28"
        status: pass
    human_judgment: false
  - id: D3
    description: "The AGENTS.md scroll-edge policy and SCROLL-EDGE-INVENTORY.md name the wrapper (D-25)"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "grep -nF platformScrollEdgeEffect AGENTS.md and the inventory print one line each"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 04: Platform wrappers and the first green module Summary

**`AppTools` is the first module that passes the platform gate on macOS and the visionOS Simulator, and every SwiftUI symbol family that is missing on one platform now has one wrapper whose iOS branch is today's modifier.**

## Accomplishments

- `View+PlatformScrollEdge.swift`: `PlatformScrollEdgeStyle` (`automatic`, `soft`, `hard`), `platformScrollEdgeEffect(_:for:)`, `platformScrollEdgeEffectHidden(_:for:)`: the SwiftUI modifiers on iOS and macOS, the view unchanged on visionOS (D-16, Phase 33).
- `InteractiveHover.swift`: a macOS branch where the modifier returns the content unchanged (Phase 26 decides the Mac pointer look); the header line that said the package is iOS-only now says so. `PointerHoverAuditTests` needed no change.
- `AGENTS.md` ("Scroll-edge policy") and `SCROLL-EDGE-INVENTORY.md` name `.platformScrollEdgeEffect(.soft, for: .top)` as the form every page carries and say the call sites move to it module by module in this phase; nothing else in either text changed (D-25).
- `View+PlatformGlass.swift`: `PlatformGlass` (`regular`, `clear`, `tint(_:)`, `interactive(_:)`; on iOS and macOS it wraps SwiftUI's `Glass`, built in the chained order), `platformGlassEffect(_:)`, `(_:in:)` and `(in:)`, `PlatformGlassEffectContainer`, `platformGlassButtonStyle()`, `platformGlassButtonStyle(_:)`, `platformGlassProminentButtonStyle()`. visionOS: regular material in the same shape, the container is its content, bordered and bordered prominent button styles.
- `View+PlatformToolbar.swift`: `ToolbarItemPlacement.platformTopBarLeading/Trailing/BottomBar`, `ToolbarTitleDisplayMode.platformLarge/platformInlineLarge`, `SearchFieldPlacement.platformDrawer/platformDrawerAlwaysVisible`, and the modifiers `platformNavigationBarBackButtonHidden`, `platformNavigationBarBackground`, `platformNavigationBarBackgroundVisibility`, `platformNavigationBarVisibility`, `platformNavigationBarMinimizationBehavior`, `platformStatusBarVisibility`.
- `View+PlatformPresentation.swift`: the two `platformFullScreenCover` forms (a sheet on macOS until Phase 27). `View+PlatformTextInput.swift`: `PlatformKeyboardType`, `PlatformAutocapitalization` (an optional is taken, so the five `.none` sites keep passing nil), `platformInsetGroupedListStyle()`.
- No `swiftlint:disable` was added.

## Verification

| Check | Result |
|---|---|
| Gate script, `AppTools`, macOS, after each task's files existed (final tree) | no finding, exit 0 |
| Gate script, `AppTools`, visionOS Simulator | no finding, exit 0 |
| `AppToolsTests` + `AppModelsTests`, iPhone Air | 252 passed, 0 failed (same run as 21-03) |
| Standalone typecheck of the five wrapper files for macOS 27, visionOS 27 and iOS 27 | no error, no warning |
| SwiftLint over `AppTools` | 0 violations |
| `lint_check.py` over the final tree of 21-03 and 21-04 (every test plan built for the iOS Simulator, SwiftLint over every module, app-storage check) | exit 0: no compiler warning or error, no SwiftLint violation, no isolation break |

## Task Commits

1. **Task 1: scroll-edge wrapper, hover branch, policy text** - `38b996d2b` (feat)
2. **Task 2: glass and toolbar wrappers** - `590d96e6d` (feat)
3. **Task 3: presentation and text-input wrappers** - `8b6c0acf6` (feat)

## Deviations from Plan

- The gate builds ran once on the final tree, not once per task; the three tasks' files were typechecked for all three SDKs standalone as they were written.
- `PlatformNavigationBarMinimization` is a new neutral enum (the plan said the wrapper takes the behavior): the research lists the minimization modifier as missing on visionOS and the behavior type is only used on iOS, so a public signature naming it would tie the wrapper to iOS. Its cases are the four iOS values; the modifier is applied on iOS only.
- `platformKeyboardType` uses explicit per-case calls instead of a `UIKeyboardType` mapping, so the file names no UIKit type (the boundary rule of 21-05 would flag it).

## Issues Encountered

None.

## Next Phase Readiness

The module plans (21-08 onward) can replace their call sites with the wrappers; the signatures are fixed by the plan's artifact list.

## Self-Check: PASSED
