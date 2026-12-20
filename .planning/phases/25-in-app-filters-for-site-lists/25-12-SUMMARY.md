---
phase: 25-in-app-filters-for-site-lists
plan: "12"
type: execute
subsystem: home-feature
tags: [home, carousel, swiftui, accessibility, dynamic-type]
requires:
  - phase: 25-11
    provides: Home at accessibility sizes (headers, Toplists, More)
provides:
  - The iPad carousel card capped to the app width less both margins and both neighbours' minimum peeks
  - Two-line carousel titles with a tail ellipsis on iPhone and iPad at every size
  - iPad carousel stats one per line from AX4; iPhone stats under the cover when they do not fit beside it
affects: [25-13, 25-14]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: 37d7dcb9d
  plan_head_after: 0b3e46bf0
key-files:
  created:
    - AppPackage/Tests/HomeFeatureTests/HomeSlideshowSizingTests.swift
    - AppPackage/Tests/HostedViewTests/HomeCarouselCardLayoutTests.swift
  modified:
    - AppPackage/Sources/HomeFeature/HomeSlideshowSizing.swift
    - AppPackage/Sources/HomeFeature/GalleryCardCell.swift
    - AppPackage/Sources/HomeFeature/HomeCompactSlideshowContent.swift
    - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
key-decisions:
  - "The rich iPad card width is capped at the available width less two card spacings and two minimum neighbour peeks, rounded down; the phone width is unchanged"
  - "From AX4 the iPad card lists Pages and Category one per line, the same stat lines the compact card uses"
requirements-completed: [FILTER-06]
duration: 70min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 12: Home Carousel at Accessibility Sizes Summary

**The iPad carousel card now stays inside the app with both neighbours peeking at every size, carousel titles keep two lines with an ellipsis, and the stats grow the card instead of being cut.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `a4d527c77` | `fix(25-12): keep the iPad carousel card inside the app` |
| Task 2 | `0b3e46bf0` | `feat(25-12): hold the Home carousel card at accessibility sizes` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w6-a` (HostedViewTests, HomeFeatureTests, AppToolsTests): HomeSlideshowSizingTests 5 of 5, HomeCarouselCardLayoutTests 6 of 6, SlideshowInformationLayoutTests 3 of 3. The two failures in that job belong to 25-11 and to the pre-existing Report form test.
- Test job `w6-c`: HomeCarouselCardLayoutTests 6 of 6, HomeSlideshowSizingTests 5 of 5, HomeFeatureTests all passed (172 of 172 in the job).
- Gates: run with the wave 4 to 6 gate (below).

## Device MCP Check

Screens are under `.capture/phase-25/25-12/shots/`; each was opened and inspected.

- iPad portrait and landscape at Large, AX1, AX3 and AX5 (`ipad-{portrait,landscape}-{large,ax1,ax3,ax5}-carousel.png`):
  - The focused card stays inside the app with both neighbours peeking.
  - The title keeps two lines with a tail ellipsis.
  - At AX5, Pages and Category each take a line, and the star grows with its number.
- iPad at AX5 after a cold launch (`ipad-{portrait,landscape}-ax5-cold-carousel.png`) and after swiping to the next card and back (`-ax5-swiped-next.png`, `-ax5-swiped-back.png`): the same card layout, no card past the app's edge.
- iPhone at Large, AX1, AX3, AX4, AX5 and a cold AX5 launch (`iphone-*-carousel.png`):
  - The card stays inside the app with both neighbours peeking.
  - The title keeps two lines with an ellipsis.
  - From AX3 the stats go under the cover at the card's width, one per line.
- Reduce Motion stayed on throughout; the carousel's paging behaviour was not changed by this plan.
- Accessibility sizes and orientation were reset to Large and portrait afterwards.

## Deviations from Plan

1. **The cap rarely acts in today's build:** before the change, the iPad card at AX1 in portrait already stayed inside the app (a pre-change shot showed a three-line title, not an overflow). The cap acts only where the fitting width is smaller than the height-driven width; `HomeSlideshowSizingTests` covers both cases.
2. **Shared file with 25-11:** the stats hunk in `HomeGalleryInformation.swift` was held out of the 25-11 commit and committed here.
3. **Advisory deferred** to the single 25-15 advisory for disk space.

**Total deviations:** 3. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
