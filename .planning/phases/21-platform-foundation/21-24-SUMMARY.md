---
phase: 21-platform-foundation
plan: "24"
type: execute
subsystem: ui-features
tags: [swift, search, favorites, downloads, platform]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - SearchFeature/Platform/LeadingGalleryAnchor.swift; SearchFeature, FavoritesFeature and DownloadsFeature green on macOS and visionOS

affects: [21-26]
actuals:
  tokens: 2834
  tasks: 3
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/SearchFeature/Platform/LeadingGalleryAnchor.swift
    - AppPackage/Sources/SearchFeature/SearchRootView.swift
    - AppPackage/Sources/SearchFeature/SearchView.swift

key-decisions:
  - "No new decisions."

requirements-completed: [PLAT-03, PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "SearchFeature, FavoritesFeature and DownloadsFeature build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS unchanged: SearchFeatureTests, FavoritesFeatureTests and DownloadsFeatureTests pass"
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

# Phase 21 Plan 24: Search, Favorites and Downloads on the wrappers

**The Recently Viewed scroll anchor sits in `SearchFeature/Platform` with an empty twin off UIKit, and Search, Favorites and Downloads reach every one-platform symbol through wrappers and build on macOS and visionOS with no warning.**

## Accomplishments

- `LeadingGalleryAnchor` moved with `git mv`: the keeper class is outside any conditional, the representable and its view extension stay under `canImport(UIKit)`, and the other branch is a view with the same stored properties that shows nothing, naming Phase 26 (D-13, D-22).
- `SearchRootView` (`platformDrawerAlwaysVisible`, `platformInlineLarge`, the tab-bar ternary bottom edge), `SearchView`, `FavoritesView` and `DownloadsView` use `platformDrawer`, `platformTopBarTrailing`, `PlatformToolbarOverflowMenu`, `platformFullScreenCover(item:)` and `platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))`; `DownloadsView+Subviews` uses `platformInsetGroupedListStyle()`; `DownloadsReducer` drops its UIKit import.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `9f29c675e` (feat)

## Deviations from Plan

- None - followed plan as specified.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
