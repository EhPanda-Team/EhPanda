---
phase: 21-platform-foundation
plan: "21"
type: execute
subsystem: ui-features
tags: [swift, home, platform, sheet]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - HomeFeature/Platform/HomePaneSheet.swift

affects: [21-23]
actuals:
  tokens: 1612
  tasks: 2
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/HomeFeature/GalleryCardCell.swift
    - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
    - AppPackage/Sources/HomeFeature/HomeHingeCrease.swift
    - AppPackage/Sources/HomeFeature/HomePane.swift
    - AppPackage/Sources/HomeFeature/HomeSheetView.swift
    - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
    - AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift

key-decisions:
  - "The stub keeps the `UIBinding` item type of the iOS branch, so the two call sites do not change."

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "The pane sheet sits in Platform, HomePane is neutral and the Home colors use the vocabulary"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS Home unchanged: HomeFeatureTests (the duo presentation tests included) pass unchanged"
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

# Phase 21 Plan 21: First HomeFeature plan: pane sheet into Platform

**The Home pane sheet and its placement mapping live in `HomeFeature/Platform` with an empty presenter off iOS, `HomePane` is a neutral enum, and the Home colors and section glass use the vocabulary and wrappers.**

## Accomplishments

- `HomePaneSheet` moved with `git mv` into `Platform/`; its body is unchanged under `#if os(iOS)` together with `HomePane.placement(layoutDirection:)`, moved there as an internal extension so `HomeDuoPresentationTests` keep calling it (the test file is unchanged). The other branch has the same generic parameters and stored properties, shows nothing and names Phase 26 and Phase 33 (D-13, D-22).
- `HomePane.swift` is the enum and `opposite` only. `HomeHingeCrease` uses `Color(system: .separator)`, `GalleryCardCell` previews use `Color(platformColor:)` for the ColorfulX palette (the element type is the platform color on both SDKs, so no conversion was needed), `HomeGalleryInformation` uses `Color(system: .secondaryBackground)`, `HomeView+Sections` uses `platformGlassEffect(.clear.tint(Color(system: .gray6)), in:)`, `HomeSheetView` uses the scroll edge wrapper.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `1cc857e97` (feat)

## Deviations from Plan

- None - followed plan as specified.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
