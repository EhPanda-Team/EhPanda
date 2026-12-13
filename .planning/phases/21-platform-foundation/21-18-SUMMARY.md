---
phase: 21-platform-foundation
plan: "18"
type: execute
subsystem: ui-features
tags: [swift, gallery, vocabulary, moderation]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - Twelve GalleryFeature files neutral

affects: [21-20]
actuals:
  tokens: 2970
  tasks: 3
  commits: 1
key-files:
  modified:
    - AppPackage/Sources/GalleryFeature/Archives/ArchivesReducer.swift
    - AppPackage/Sources/GalleryFeature/Comments/CommentsReducer.swift
    - AppPackage/Sources/GalleryFeature/Components/PreviewThumbnail.swift
    - AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift
    - AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Download.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Fetch.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
    - AppPackage/Sources/GalleryFeature/Moderation/BlockedCommentCard.swift
    - AppPackage/Sources/GalleryFeature/Moderation/ReportFormView.swift
    - AppPackage/Sources/GalleryFeature/Torrents/TorrentsReducer.swift

key-decisions:
  - "No new decisions."

requirements-completed: [PLAT-03, PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "The gallery reducers, links, colors and report form name no UIKit type and use only wrappers for one-platform modifiers"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py, default schemes (AppFeature, EhPanda), macOS and visionOS Simulator, on the tree after 21-25: no finding, exit 0 (.capture/phase-21/g2/macos.out and visionos.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "iOS unchanged: GalleryFeatureTests (pill color tests included) pass without test edits"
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

# Phase 21 Plan 18: First GalleryFeature plan: reducers, colors and moderation

**Seven gallery reducers drop an unused UIKit import, the tag links open through `ApplicationClient`, and the gallery colors and the report form use the vocabulary and wrappers.**

## Accomplishments

- Seven reducers (`ArchivesReducer`, `CommentsReducer`, `GalleryInfoReducer`, `GalleryReducer+Actions`, `+Download`, `+Fetch`, `TorrentsReducer`) no longer import UIKit; none needed a replacement import.
- `TagDetailView`: `LinksSection` reads `@Dependency(\.applicationClient)` and opens each link with `openURL` (D-11). `PreviewThumbnail` and `GalleryView+Subviews`: grays and the secondary background are `Color(system:)`.
- `BlockedCommentCard`: the pill fill is `Color(light: .white, dark: Color(system: .gray3))` and the stroke `Color(light: .clear, dark: Color(system: .gray))`; `BlockedCommentCardPillColorTests` pass unchanged.
- `ReportFormView`: `Color(system: .groupedBackground)`, `Color(light: .white, dark: .black)` for the on-accent label, and the keyboard, capitalization, two scroll edges, prominent glass button and the leading placement through wrappers. The text content type line compiled on macOS and stays as it is.

## Verification

| Check | Result |
|---|---|
| macOS and visionOS gate, default schemes (`AppFeature`, `EhPanda`), tree after 21-25 | no finding, exit 0 (`.capture/phase-21/g2`) |
| iOS: FeatureTests, iPhone (this plan's test targets included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

Verified together with plans 21-14 to 21-26 in one batch on the final tree (the plans of waves 9 to 13 were verified as a group to save build time on the shared machine). The first whole-app gate after the module edits (`.capture/phase-21/g1`) had 14 findings per platform, all in files named in the deviations of the plans that own them; they are fixed in the `fix(...)` commits listed below.

## Task Commits

1. `2ed7a822e` (feat)

## Deviations from Plan

- **`TagDetailView` scroll edge (Rule 2).** The plan listed the file for its link call only; its soft top scroll edge moved in the same file.
- Verification batched with the other plans of waves 9 to 13, as the earlier waves were.

## Issues Encountered

None.

## Next Phase Readiness

The tree builds on all three platforms after 21-26; 21-27 can land the boundary rule.

## Self-Check: PASSED
