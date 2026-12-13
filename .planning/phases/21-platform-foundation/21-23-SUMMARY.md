---
phase: 21-platform-foundation
plan: "23"
type: execute
subsystem: ui-features
tags: [swift, home, wrappers]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - HomeFeature green on macOS and visionOS

affects: [21-26]
actuals:
  tokens: 2779
  tasks: 2
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
    - AppPackage/Sources/HomeFeature/History/HistoryView.swift
    - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
    - AppPackage/Sources/HomeFeature/HomeSectionsView.swift
    - AppPackage/Sources/HomeFeature/HomeSlideshowTags.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift

key-decisions:
  - "No new decisions."

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "HomeFeature builds for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS Home unchanged: HomeFeatureTests pass"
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

# Phase 21 Plan 23: Second HomeFeature plan: views on the wrappers

**The Home navigation, sections, slideshow tags, Watched and the four list screens use the wrappers, and `HomeFeature` builds on macOS and visionOS with no warning.**

## Accomplishments

- `HomeNavigationView` (tab-bar ternary bottom scroll edge kept, `platformInlineLarge` in both title modes, top bar trailing items), `HomeSectionsView`, `HomeSlideshowTags` (`PlatformGlassEffectContainer(spacing: 0)` and `platformGlassEffect(.regular, in: .rect(cornerRadius: 6))`), `WatchedView`, `FrontPageView`, `HistoryView`, `PopularView`, `ToplistsView` (`platformDrawer`, `platformTopBarTrailing`, `PlatformToolbarOverflowMenu` in Watched); `ToplistsReducer` drops its UIKit import; three files import `AppTools`.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `f8e8f2445` (feat)

## Deviations from Plan

- None - followed plan as specified.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
