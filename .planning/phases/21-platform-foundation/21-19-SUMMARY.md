---
phase: 21-platform-foundation
plan: "19"
type: execute
subsystem: ui-features
tags: [swift, settings, platform, web-view]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - SettingFeature/Platform/ChallengeWebView.swift, SettingFeature/Platform/WebView.swift

affects: [21-25]
actuals:
  tokens: 3268
  tasks: 3
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift
    - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
    - AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift
    - AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersView.swift
    - AppPackage/Sources/SettingFeature/Components/AboutView.swift
    - AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift
    - AppPackage/Sources/SettingFeature/Components/LaboratorySettingReducer.swift
    - AppPackage/Sources/SettingFeature/Components/LaboratorySettingView.swift
    - AppPackage/Sources/SettingFeature/Components/SiteSessionPageSheet.swift
    - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift
    - AppPackage/Sources/SettingFeature/Platform/ChallengeWebView.swift
    - AppPackage/Sources/SettingFeature/Platform/WebView.swift

key-decisions:
  - "The non-UIKit twins keep the type name and initializer, so `LoginView` compiles unchanged."

requirements-completed: [PLAT-03, PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "The two settings web views sit in Platform with documented twins; the first ten settings views are neutral"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS sign-in and settings unchanged: SettingFeatureTests pass"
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

# Phase 21 Plan 19: First SettingFeature plan: web views into Platform

**The challenge and login web views live in `SettingFeature/Platform` with an empty twin off UIKit, the settings reducers import no UIKit, and ten settings views use the vocabulary and wrappers.**

## Accomplishments

- `ChallengeWebView` and `WebView` moved with `git mv`; their UIKit code is unchanged under `canImport(UIKit)` and the other branch is a view with the same initializer that is empty and never reports a clearance or a login, with a comment naming Phase 26 (D-13, D-22); `LoginView` is untouched by this plan.
- `AccountSettingReducer` and `LaboratorySettingReducer` drop the UIKit import; `AppearanceSettingView` loads the icon preview with `PlatformImage(named:in: .main)`.
- Scroll edge wrappers in the nine views that had one, `platformDrawer` and `platformTopBarTrailing` in the activity logs, `Color(system:)` for the grays and the three purples, `platformLarge` for the laboratory title; `BlockedUsersView` and `SiteSessionPageSheet` import `AppTools`.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `df7e60139` (feat)

## Deviations from Plan

- None - followed plan as specified. The About large-subtitle placement stayed for 21-25, as the plan said, and was put under `#if os(iOS)` there when the gate named it.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
