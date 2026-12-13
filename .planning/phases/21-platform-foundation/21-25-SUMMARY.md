---
phase: 21-platform-foundation
plan: "25"
type: execute
subsystem: ui-features
tags: [swift, settings, wrappers, text-input]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - SettingFeature green on macOS and visionOS

affects: [21-26]
actuals:
  tokens: 4081
  tasks: 3
  commits: 2
key-files:
  modified:
    - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift
    - AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections3.swift
    - AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift
    - AppPackage/Sources/SettingFeature/Login/LoginView.swift
    - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
    - AppPackage/Sources/SettingFeature/SettingView.swift
    - AppPackage/Sources/SettingFeature/Components/AboutView.swift

key-decisions:
  - "No new decisions."

requirements-completed: [PLAT-03, PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "SettingFeature builds for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS sign-in, settings and My Tags unchanged: SettingFeatureTests and AppToolsTests pass"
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

# Phase 21 Plan 25: Second SettingFeature plan: views on the vocabulary and wrappers

**The account, site settings, settings root, sign-in and My Tags views use the vocabulary and wrappers with three documented single-site conditionals, and `SettingFeature` builds on macOS and visionOS with no warning.**

## Accomplishments

- `AccountSettingView`, `EhSettingView`, `EhSettingView+Sections3`, `SettingView`: scroll edge, `platformTextInputAutocapitalization(nil)` and `Color(system: .darkGray/.lightGray)`. `LoginView`: grays, scroll edges, `platformNavigationBarBackgroundVisibility`, both tinted glass effects, `platformTopBarTrailing`, `platformKeyboardType` with the same ternary and `platformTextInputAutocapitalization(nil)`; the text content type line compiled on macOS and is unchanged.
- `MyTagsView`: scroll edge, `platformNavigationBarBackButtonHidden`, `platformTopBarLeading`, `platformBottomBar` (spacer included), `platformInsetGroupedListStyle()` and `platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))`; the tab bar hiding and the edit mode environment each sit under `#if !os(macOS)`.
- From the gate (`4dafb6b77`): the About large subtitle toolbar item under `#if os(iOS)` (missing on macOS and visionOS), the My Tags toolbar spacer under `#if !os(visionOS)`, and `SettingView` uses `platformLarge` and `platformInlineLarge` for its title mode.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `607489482` (feat)
2. `4dafb6b77` (fix)

## Deviations from Plan

- None - the three conditionals are the single-site forms the plan allowed, found by the gate.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
