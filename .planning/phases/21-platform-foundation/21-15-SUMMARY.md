---
phase: 21-platform-foundation
plan: "15"
type: execute
subsystem: ui-features
tags: [swift, wrappers, edit-mode, quick-search]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - FiltersFeature and QuickSearchFeature green on macOS and visionOS

affects: [21-26]
actuals:
  tokens: 1134
  tasks: 2
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/FiltersFeature/FiltersView.swift
    - AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift
    - AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift

key-decisions:
  - "The animation watches the Bool on every platform, so one animation line serves all three."

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "FiltersFeature and QuickSearchFeature build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS saved search editing is unchanged: QuickSearchFeatureTests and AppToolsTests pass"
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

# Phase 21 Plan 15: Filters and quick search on the wrappers

**`FiltersFeature` and `QuickSearchFeature` use the scroll edge, toolbar and text input wrappers, the quick search edit state keeps `EditMode` on iOS and visionOS, and both modules build on macOS and visionOS with no warning.**

## Accomplishments

- `FiltersView`: soft top scroll edge through `platformScrollEdgeEffect`.
- `QuickSearchReducer`: `listEditMode` and the bridging `isListEditing` stay under `#if !os(macOS)` (an `else` branch stores `isListEditing` as a plain Bool, with a comment naming Phase 26, D-13 and D-25); the `@ObservableState` macro accepts the conditional members.
- `QuickSearchView`: the edit environment is set under `#if !os(macOS)`; the list animation now watches `store.isListEditing`, which changes exactly when `listEditMode` did, so the animation line count of `ReduceMotionGatingSourceTests` is unchanged and the test needed no edit. Scroll edges, the top-bar-trailing group and the autocapitalization use their wrappers.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `e38bf3224` (feat)

## Deviations from Plan

- None - followed plan as specified.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
