---
phase: 21-platform-foundation
plan: "10"
type: execute
subsystem: features
tags: [swift, wrappers, scroll-edge, glass, reading-setting, date-seek]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - the first module-level call sites of platformScrollEdgeEffect, ToolbarTitleDisplayMode.platformLarge and platformGlassButtonStyle(_:)

affects: [21-14, 21-16]
actuals:
  tokens: 12000
  tasks: 2
  commits: 2
key-files:
  created:
    []

  modified:
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
    - AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift
    - AppPackage/Sources/DateSeekFeature/DateSeekReducer.swift

key-decisions:
  - "Each wrapper replaces the modifier in the same chain position, so the iOS chain is the same as before"

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "ReadingSettingFeature and DateSeekFeature build for macOS and the visionOS Simulator with zero repository warnings, reaching the missing symbols only through AppTools wrappers"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py over ReadingSettingFeature and DateSeekFeature on macOS and visionOS: no finding, exit 0 (w5 macos and visionos)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS tests of both modules unchanged and green"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false

duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 10: The two small feature modules on the wrappers

**`ReadingSettingFeature` and `DateSeekFeature` use `platformScrollEdgeEffect`, `platformLarge` and `platformGlassButtonStyle(.clear)` in place of the one-platform modifiers, and both build on macOS and visionOS with no warning.**

## Accomplishments

- `ReadingSettingView`: `.platformScrollEdgeEffect(.soft, for: .top)` (the last visionOS UI root of the research).
- `DateSeekPickerView`: `.platformScrollEdgeEffect(.soft, for: .top)`, `.toolbarTitleDisplayMode(.platformLarge)`, `.platformGlassButtonStyle(.clear)`; `DateSeekReducer` loses its unused UIKit import.

## Verification

| Check | Result |
|---|---|
| Gate, macOS and visionOS, `ReadingSettingFeature` and `DateSeekFeature` | no finding, exit 0 |
| FeatureTests, iPhone (ReadingFeatureTests and FavoritesFeatureTests included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

The date-seek picker's visual snapshot is covered by the D-15 advisory run of 21-28, as the plan states.

## Task Commits

1. **Task 1: ReadingSettingFeature scroll edge** - `8655ded77` (feat)
2. **Task 2: DateSeekFeature wrappers** - `7a52c150a` (feat)

## Deviations from Plan

None.

## Issues Encountered

None.

## Next Phase Readiness

The wrappers are proven at real call sites for the large modules.

## Self-Check: PASSED
