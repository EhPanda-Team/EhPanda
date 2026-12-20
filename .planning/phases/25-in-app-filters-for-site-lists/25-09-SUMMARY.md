---
phase: 25-in-app-filters-for-site-lists
plan: "09"
type: execute
subsystem: home-feature
tags: [filters, tca, home, carousel, crash-fix]
requires:
  - phase: 25-01
    provides: SiteListFilter
provides:
  - Carousel filled from every Popular candidate after filtering (up to 6), wall filtered before removing repeated titles (up to 25)
  - No crash on an empty or all-hidden carousel; the current card moves to a valid card or clears
  - Section visibility (showsCarousel, showsCoverWall, showsToplists, per-period columns) and isFilteredEmpty for 25-10
  - homeFilterValue for live re-filtering of Home
affects: [25-10, 25-11]
actuals:
  tasks: 2
  commits: 1
  plan_head_before: 4427a5cf0
  plan_head_after: 7f4dd7825
key-files:
  created:
    - AppPackage/Tests/HomeFeatureTests/HomeFilteringTests.swift
  modified:
    - AppPackage/Sources/HomeFeature/HomeClient.swift
    - AppPackage/Sources/HomeFeature/HomeReducer.swift
    - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
    - AppPackage/Tests/HomeFeatureTests/HomeClientTests.swift
key-decisions:
  - "HomeClient arranges every candidate (the six longest titles shuffled first, then the rest), and the reducer takes the first six visible"
  - "homeFilterValue includes My Tags regardless of sign-in so the view re-filters when they change; the filters themselves apply My Tags only signed in"
requirements-completed: [FILTER-06, FILTER-07, FILTER-08, FILTER-12]
duration: 40min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 09: Filter-Aware Home Data Summary

**Home's carousel now fills from the visible Popular galleries after filtering, the cover wall filters before removing repeats, an empty carousel no longer crashes, the current card stays valid on live edits, and the reducer exposes section visibility and the all-filtered-empty state.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Tasks 1 and 2 | `7f4dd7825` | `fix(25-09): fill Home's carousel after filtering, never crash on an empty one, and expose section visibility` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w3-a`: HomeFeatureTests 125 of 125; HomeFilteringTests 10 of 10, HomeClientTests 5 of 5.
- Gate `g-w3` on `7f4dd7825`: all exit 0 (see 25-03-SUMMARY).
- Device MCP: the view work is 25-10's; the Home shots are taken there.

## Deviations from Plan

1. **`arrangedCarousel`** no longer cuts the candidates to the 10 longest titles first; it keeps every candidate once so filtering can refill the carousel.
2. **`setFrontPageGalleries` removed:** the wall is derived (`visibleFrontPageGalleries`).
3. **`cookieClient` dependency** on HomeReducer for `isSignedIn`.
4. **`homeFilterValue`** carries My Tags even when signed out, only as a change signal.
5. **One commit** for both tasks: the reducer and client changes are interdependent and do not build apart.
6. **Gates batched** for wave 3.

**Total deviations:** 6. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
