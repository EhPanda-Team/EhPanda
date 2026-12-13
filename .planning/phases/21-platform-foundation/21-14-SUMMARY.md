---
phase: 21-platform-foundation
plan: "14"
type: execute
subsystem: ui-components
tags: [swift, wrappers, glass, scroll-edge, hover]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - SystemNotification and GalleryListComponents green on macOS and visionOS
  - `View.platformHoverEffectDisabled(_:)`

affects: [21-26]
actuals:
  tokens: 1316
  tasks: 2
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/AppTools/InteractiveHover.swift
    - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
    - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/SystemNotification/View+Toast.swift

key-decisions:
  - "`platformHoverEffectDisabled` lives with the hover helper, the one home of hover code."

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "SystemNotification and GalleryListComponents build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "On iOS the toast, the cells and the lists are unchanged; AppToolsTests, SystemNotificationTests and GalleryListComponentsTests pass"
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

# Phase 21 Plan 14: Toast and gallery list components on the wrappers

**The toast and the gallery list cells use `platformGlassEffect`, `Color(system:)` and `platformScrollEdgeEffect`, and `SystemNotification` and `GalleryListComponents` build on macOS and the visionOS Simulator with no warning.**

## Accomplishments

- `View+Toast`: the toast capsule is `.platformGlassEffect(.regular, in: .capsule)` in the same chain position; no animation line moved, so the `ReduceMotionGatingSourceTests` line counts hold.
- `GalleryDetailCell` and `GalleryThumbnailCell`: the fourth and fifth gray and the secondary background are `Color(system:)` of the same constants, ternaries kept.
- `GalleryList`: both soft top scroll edges use `platformScrollEdgeEffect`; the two footer hover gates use the new `platformHoverEffectDisabled` (see Deviations).

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `e68d48437` (feat)

## Deviations from Plan

- **New wrapper instead of two `#if` sites (Rule 2, missing critical functionality).** `hoverEffectDisabled` is missing on macOS, and the call has four sites in two files (two in `GalleryList`, two in the gallery header section of 21-20). The plan said `#if` at the site; one conditional in one wrapper is the single-site form. `View.platformHoverEffectDisabled(_:)` sits beside the hover helper in `AppTools/InteractiveHover.swift`: `hoverEffectDisabled` on iOS and visionOS, the view unchanged on macOS, where no hover helper draws (D-16, Phase 26). The header section sites move in 21-20.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
