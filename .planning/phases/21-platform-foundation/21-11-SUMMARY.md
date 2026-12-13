---
phase: 21-platform-foundation
plan: "11"
type: execute
subsystem: ui-components
tags: [swift, vocabulary, appcomponents, colors, images]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - ten AppComponents files that name images and colors only through the vocabulary and the wrappers

affects: [21-13]
actuals:
  tokens: 35000
  tasks: 2
  commits: 2
key-files:
  created:
    []

  modified:
    - AppPackage/Sources/AppComponents/ViewModifiers.swift
    - AppPackage/Sources/AppComponents/PreviewImageView.swift
    - AppPackage/Sources/AppComponents/GalleryCover.swift
    - AppPackage/Sources/AppComponents/Placeholder.swift
    - AppPackage/Sources/AppComponents/LibraryTitleMenuIndicator.swift
    - AppPackage/Sources/AppComponents/NewDawnView.swift
    - AppPackage/Sources/AppComponents/SettingTextField.swift
    - AppPackage/Sources/AppComponents/FirstLaunchContinueButton.swift
    - AppPackage/Sources/AppComponents/CheckboxToggleStyle.swift
    - AppPackage/Sources/AppComponents/ChoiceCard.swift

key-decisions:
  - "Every Color(system:) case maps to the SystemColor of the same UIKit constant (gray5, gray2, gray3, gray6, secondaryBackground, secondaryFill, teal, indigo, groupedBackground, secondaryGroupedBackground, tertiaryFill); the D-23 test of 21-03 proves the iOS branch is that constant"
  - "CheckboxToggleStyle and ChoiceCard keep their sensory feedback modifiers: the macOS gate never named them"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "Ten AppComponents files name images and colors only through the vocabulary and the wrappers; iOS unchanged"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-13: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w678/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D2
    description: "No root error of the macOS AppComponents log names one of the ten files"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py --scheme AppComponents on macOS and visionOS: no finding, exit 0 (.capture/phase-21/w678/macos2.out and visionos2.out)"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 11: AppComponents images and colors on the vocabulary

**Ten `AppComponents` files no longer name a UIKit image or color, and the one-platform modifiers among them go through the `AppTools` wrappers; iOS behavior is unchanged.**

## Accomplishments

- `ViewModifiers.swift` drops its UIKit import (the Kingfisher modifiers already used the `PlatformImage` members); `PreviewImageView.swift` holds `PlatformImage` for the thumbnail state, decoder and cache, builds it with `PlatformImage(platformCGImage:)` and shows it with `Image(platformImage:)`.
- `GalleryCover`, `Placeholder`, `LibraryTitleMenuIndicator`, `NewDawnView`, `SettingTextField`, `CheckboxToggleStyle`, `ChoiceCard` and `FirstLaunchContinueButton` use `Color(system:)` for every UIKit system color, including the leading-dot forms; the ternary in `GalleryCover` stays a ternary between two `Color(system:)` cases. The on-accent label is `Color(light: .white, dark: .black)`.
- `NewDawnView` scroll edge, `SettingTextField` keyboard type and autocapitalization, and `FirstLaunchContinueButton` glass style use `platformScrollEdgeEffect`, `platformKeyboardType`, `platformTextInputAutocapitalization` and `platformGlassProminentButtonStyle`, each in the position of the modifier it replaces.

## Verification

| Check | Result |
|---|---|
| iOS: FeatureTests, iPhone (AppToolsTests, AppFeatureTests included) | 2705 passed, 0 failed, 145 skipped |
| macOS and visionOS gate, `AppComponents` | no finding, exit 0 (stronger than the plan's "no root error in the ten files": the whole module is green after 21-13) |
| `lint_check.py` | exit 0 |

Verified together with 21-12 and 21-13 in one run on the final tree (the three plans of waves 6 to 8 were verified as a batch to save build time); the plan-11 commits come first in the history.

## Task Commits

1. **Task 1: image and plain color sites** - `6d6940926` (feat)
2. **Task 2: leading-dot colors, on-accent label, wrapped modifiers** - `6b1de8c1e` (feat)

## Deviations from Plan

- Verification batched with 21-12 and 21-13 as described; the plan's iOS AppFeature build is covered by the FeatureTests build.

## Issues Encountered

None.

## Next Phase Readiness

21-12 and 21-13 finish `AppComponents`.

## Self-Check: PASSED
