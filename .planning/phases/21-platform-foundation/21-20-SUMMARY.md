---
phase: 21-platform-foundation
plan: "20"
type: execute
subsystem: ui-features
tags: [swift, gallery, wrappers]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - GalleryFeature green on macOS and visionOS

affects: [21-23, 21-24, 21-25, 21-26]
actuals:
  tokens: 5180
  tasks: 3
  commits: 2
key-files:
  modified:
    - AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift
    - AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift
    - AppPackage/Sources/GalleryFeature/Components/PostCommentView.swift
    - AppPackage/Sources/GalleryFeature/FolderManager/FolderManagerView.swift
    - AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift
    - AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
    - AppPackage/Sources/GalleryFeature/GallerySheetView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+CommentCells.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift
    - AppPackage/Sources/GalleryFeature/GalleryView.swift
    - AppPackage/Sources/GalleryFeature/Moderation/ReportPageSheet.swift
    - AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift
    - AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
    - AppPackage/Sources/GalleryFeature/Moderation/ReportFormView.swift

key-decisions:
  - "The report close item uses the same iOS-only axis behavior form as `SheetCloseToolbar`."

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "GalleryFeature builds for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS unchanged: GalleryFeatureTests and AppToolsTests pass"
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

# Phase 21 Plan 20: Second GalleryFeature plan: views on the wrappers

**All GalleryFeature views reach scroll edges, glass, toolbar placements, the search drawer, the reader cover and the overflow menu through wrappers, and `GalleryFeature` builds on macOS and visionOS with no warning.**

## Accomplishments

- Sixteen views: `platformScrollEdgeEffect` (the bottom edge of the archives page included), `platformGlassEffect`, `platformGlassButtonStyle(.regular.interactive())`, `platformGlassProminentButtonStyle()`, `platformGlassButtonStyle()` for the retry button, `platformTopBarTrailing`, `platformDrawer`, `platformFullScreenCover` (reader, three sites), `platformHoverEffectDisabled` (two sites in the header section) and `PlatformToolbarOverflowMenu` (gallery page and gallery search); five files import `AppTools`.
- Three single-site conditionals found by the gate, each with a comment naming Phase 26 or 33: `menuActionDismissBehavior(.disabled)` (header section menu, missing on macOS), `contentShape(.contextMenuPreview, ...)` (comment cell, missing on macOS) and the report sheet close item `axisBehavior` (an iOS 27.1 API; the same shape as `SheetCloseToolbar` in 21-13).

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `ec2a03042` (feat)
2. `5078ace5e` (fix)

## Deviations from Plan

- **Gaps the plan did not list (Rule 3).** The three conditionals above; the gate named them only once the module compiled, so they are a second commit.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
