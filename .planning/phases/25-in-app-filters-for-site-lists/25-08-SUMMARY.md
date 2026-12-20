---
phase: 25-in-app-filters-for-site-lists
plan: "08"
type: execute
subsystem: home-feature
tags: [filters, tca, popular, toplists, global-filter]
requires:
  - phase: 25-01
    provides: SiteListFilter (with the Popular Global filter), SiteListSkip and FilteredEmptyKind
  - phase: 25-04
    provides: GalleryList filtered-empty, skip-cap and re-filter parameters
provides:
  - Popular filtered by rules, hidden My Tags (signed in) and the Global filter's minimum rating and page range on the device
  - Each Toplists period filtered from its own list with its own skip state
affects: [25-10, 25-11, 25-15]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: 4c96a684f
  plan_head_after: 4427a5cf0
key-files:
  created:
    - AppPackage/Tests/HomeFeatureTests/PopularFilteringTests.swift
    - AppPackage/Tests/HomeFeatureTests/ToplistsFilteringTests.swift
  modified:
    - AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
key-decisions:
  - "Popular is a single page, so an all-hidden Popular shows the end-of-list text with Reload"
  - "Toplists continues automatically only for the period on screen; other periods settle when shown"
requirements-completed: [FILTER-06, FILTER-08, FILTER-10, FILTER-12]
duration: 35min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 08: Popular and Toplists Filtering Summary

**Popular hides galleries by the rules, hidden My Tags and the Global filter's minimum rating and page range; each Toplists period filters its own list with its own skip cap and Load More; both re-filter live.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `ee83d8fba` | `feat(25-08): filter Popular with rules and the on-device rating and page range` |
| Task 2 | `4427a5cf0` | `feat(25-08): filter each Toplists period with its own skip cap` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w3-a`: HomeFeatureTests 125 of 125; PopularFilteringTests 6 of 6, ToplistsFilteringTests 5 of 5.
- Gate `g-w3` on `7f4dd7825`: all exit 0 (see 25-03-SUMMARY).
- Device MCP, each shot in `.capture/phase-25/25-08/shots/` opened:
  - `popular-filtered.png` and `toplists-filtered.png` (Toplists - Yesterday): hidden galleries absent.
  - `popular-filtered-empty.png`: No Visible Galleries, the end-of-list text and Reload.
  - `toplists-filtered-empty.png`: the more-available text and Load More.
  - `toplists-filtered-empty-ax5.png`: the title truncates to "Toplists - Ye…", the icon, title and text scale and the content scrolls under the tab bar.
  - `popular-filtered-empty-ax5.png`: the title and the end-of-list text wrap and scroll; Reload is below the fold.
  - `popular-filtered-empty-ipad.png`: inline Popular title, Filter field, the view centred with Reload.

## Deviations from Plan

1. **Toplists auto-continue** runs only for the period on screen, so switching periods does not start background bursts for the others.
2. **Shared wave 3 adjustments** as in 25-06.
3. **Advisory deferred** to the 25-15 advisory for disk space.
4. **Gates batched** for wave 3.

**Total deviations:** 4. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
