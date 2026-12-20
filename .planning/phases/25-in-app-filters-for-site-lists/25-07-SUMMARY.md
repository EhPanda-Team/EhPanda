---
phase: 25-in-app-filters-for-site-lists
plan: "07"
type: execute
subsystem: search-feature
tags: [filters, tca, search, detail-search, source-audit]
requires:
  - phase: 25-01
    provides: SiteListFilter, SiteListSkip and FilteredEmptyKind
  - phase: 25-04
    provides: GalleryList filtered-empty, skip-cap and re-filter parameters
provides:
  - Search results and Detail Search filtered strictly (no exemption for a search naming a blocked tag or uploader)
  - Skip cap, filtered-empty and live re-filtering on both search lists
  - A source audit that Favorites, History, Recently Viewed and Downloads never read the filter
affects: [25-15]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: c801a4fda
  plan_head_after: 4c96a684f
key-files:
  created:
    - AppPackage/Tests/SearchFeatureTests/SearchFilteringTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GallerySearchFilteringTests.swift
    - AppPackage/Tests/AppToolsTests/SiteFilterExclusionSourceTests.swift
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/SearchFeature/SearchReducer.swift
    - AppPackage/Sources/SearchFeature/SearchView.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
key-decisions:
  - "Filtering is strict on searches: a search for a blocked tag shows the filtered-empty view, as FILTER-06 states"
requirements-completed: [FILTER-06, FILTER-09, FILTER-10, FILTER-12]
duration: 35min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 07: Search and Detail Search Filtering Summary

**Search results and Detail Search hide galleries by the rules with the same paging, skip cap, filtered-empty view and live re-filtering as the site lists; a source audit keeps Favorites, History, Recently Viewed and Downloads unfiltered.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `4fb6a152c` | `feat(25-07): filter search results` |
| Task 2 | `4c96a684f` | `feat(25-07): filter Detail Search and audit the excluded lists` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w3-a`: SearchFeatureTests 32 of 32 (SearchFilteringTests 5), GalleryFeatureTests 302 of 302 (GallerySearchFilteringTests 4), AppToolsTests 76 of 76 (SiteFilterExclusionSourceTests 3).
- Gate `g-w3` on `7f4dd7825`: all exit 0 (see 25-03-SUMMARY).
- Device MCP, each shot in `.capture/phase-25/25-07/shots/` opened:
  - `search-filtered.png`: "rom" with the hobohobo rule; the ROM gallery by hobohobo is absent. `search-filtered-ax5.png` and `search-filtered-ipad.png` likewise.
  - `recently-viewed.png`: the Search root's Recently Viewed still lists the ROM gallery by hobohobo with the rule on (FILTER-09).

## Deviations from Plan

1. **`Package.swift`:** `SearchFeatureTests` gains the `GalleryClient` dependency its filtering tests override.
2. **Shared wave 3 adjustments:** `displayedGalleries`, `isSignedIn` from `cookieClient.didLogin`, the first-page burst failure and `skipReceivedActions(strict: false)` as in 25-06.
3. **Advisory deferred** to the 25-15 advisory for disk space (see 25-06-SUMMARY).
4. **Gates batched** for wave 3.

**Total deviations:** 4. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
