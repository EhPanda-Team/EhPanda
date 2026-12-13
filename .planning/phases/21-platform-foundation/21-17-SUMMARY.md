---
phase: 21-platform-foundation
plan: "17"
type: execute
subsystem: ui-features
tags: [swift, reader, platformimage, wrappers, live-text]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - ReadingFeature green on macOS and visionOS
  - `PlatformToolbarOverflowMenu`, `platformHighVisibilityPriority`, `platformSharedBackgroundHidden`

affects: [21-20, 21-23, 21-24]
actuals:
  tokens: 4600
  tasks: 2
  commits: 2
key-files:
  modified:
    - AppPackage/Sources/AppComponents/PlatformToolbarOverflowMenu.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
    - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
    - AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift
    - AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift
    - AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift
    - AppPackage/Sources/AppTools/View+PlatformToolbar.swift

key-decisions:
  - "The toolbar content wrappers extend `ToolbarContent`, not `View`."

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "ReadingFeature builds for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS reader unchanged: ReadingFeatureTests and AppToolsTests pass"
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

# Phase 21 Plan 17: The reader on the vocabulary and wrappers

**The reader names `PlatformImage`, `Color(system:)` and the wrappers only, the Live Text translation popover is compiled out on visionOS, and `ReadingFeature` builds on macOS and visionOS with no warning.**

## Accomplishments

- `ReadingReducer.ShareItem.image`, `LoadedReaderImage.still` and the private image extension use `PlatformImage`; display goes through `Image(platformImage:)` and the two pixel reads through `cgImageValue`. The private pixel-size extension member is renamed `readerPixelSize` so it cannot be confused with `PlatformImage.pixelSize`, a plain `CGSize` (Pitfall 10); on macOS the call resolved to the wrong one.
- `ReadingView`: the grays are `Color(system:)`; scroll edges (top and bottom, and the hidden bottom edge), the minimization, navigation bar and status bar visibility and the bar background, and the preview cover use the wrappers in the order they were written (Pitfall 9); `AdvancedList`, `ControlPanel` and `ReadingToolbar` use the scroll edge, glass and top bar wrappers.
- `LiveTextView`: `import Translation` and `translationPresentation` sit under `#if !os(visionOS)` with a comment naming Phase 33 (D-22).

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `e606fea7a` (feat)
2. `eb5f15063` (fix)

## Deviations from Plan

- **New `PlatformToolbarOverflowMenu` (Rule 3, blocking).** `ToolbarOverflowMenu` is missing on macOS and has six call sites in five modules (reader, gallery page, gallery search, favorites, watched, search). `AppComponents/PlatformToolbarOverflowMenu.swift` is a `ToolbarContent` that is `ToolbarOverflowMenu` on iOS and visionOS and, on macOS, one toolbar item with a pull-down menu of the same content labelled with the existing "Actions" string (D-16, Phase 26). The other five sites move in 21-20, 21-23 and 21-24.
- **Two visionOS toolbar gaps (Rule 3).** The gate showed `visibilityPriority(.high)` and `sharedBackgroundVisibility(.hidden)` missing on visionOS; `platformHighVisibilityPriority()` and `platformSharedBackgroundHidden()` in `AppTools/View+PlatformToolbar.swift` leave the item unchanged there (Phase 33). `AdvancedList` also needed `import AppTools`. Fixed in `eb5f15063`.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
