---
phase: 25-in-app-filters-for-site-lists
plan: "06"
type: execute
subsystem: home-feature
tags: [filters, tca, front-page, watched, paging]
requires:
  - phase: 25-01
    provides: SiteListFilter, SiteListSkip and FilteredEmptyKind
  - phase: 25-04
    provides: GalleryList filtered-empty, skip-cap and re-filter parameters
provides:
  - Front Page and Watched keep raw galleries and show only visible ones
  - Hidden first pages and Date Seek results continue behind the loading view; later hidden pages stop at the skip cap with Load More
  - Live re-filtering of both lists when rules or My Tags change, without fetching
  - SiteFilterTestSupport fixtures for the HomeFeature filtering tests
affects: [25-10, 25-15]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: d140914fd
  plan_head_after: c801a4fda
key-files:
  created:
    - AppPackage/Tests/HomeFeatureTests/FrontPageFilteringTests.swift
    - AppPackage/Tests/HomeFeatureTests/WatchedFilteringTests.swift
    - AppPackage/Tests/HomeFeatureTests/SiteFilterTestSupport.swift
  modified:
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
    - AppPackage/Tests/HomeFeatureTests/GalleryListFavoritesWiringTests.swift
key-decisions:
  - "isSignedIn is read from cookieClient.didLogin on each response, so My Tags apply only signed in"
  - "A failure inside the first-page burst fails the list's loadingState, since no gallery is on screen yet"
requirements-completed: [FILTER-06, FILTER-07, FILTER-10, FILTER-11, FILTER-12]
duration: 40min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 06: Front Page and Watched Filtering Summary

**Front Page and Watched now hide galleries by the rules and hidden My Tags, go on past all-hidden first pages, stop later hidden pages at the skip cap with Load More, show the filtered-empty view instead of Not Found, and re-filter live.**

## Accomplishments

- Both reducers keep `galleries` raw and expose `visibleGalleries`, `displayedGalleries` (the title keyword applied to visible galleries only), `filteredEmptyState` and `skip`.
- First page and Date Seek: `settleFirstPage` continues while nothing is visible and a next page exists; a site-empty page keeps Not Found.
- Later pages go through `SiteListSkip.nextPage`; at the cap the footer shows Load More (`loadMoreTapped` resets the skip).
- Views pass `filteredEmptyState`, `isSkipCapped`, `loadMoreAction` and `refilterValue` to `GalleryList`.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `6e337d4c7` | `feat(25-06): filter Front Page and skip hidden pages` |
| Task 2 | `c801a4fda` | `feat(25-06): filter Watched and Date Seek results and re-filter live` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w3-a`: HomeFeatureTests 125 of 125; FrontPageFilteringTests 8 of 8, WatchedFilteringTests 4 of 4, GalleryListFavoritesWiringTests 2 of 2. AppFeatureTests 233 of 233.
- Gate `g-w3` on `7f4dd7825`: storage, catalogs, full lint, macOS and visionOS all exit 0 (see 25-03-SUMMARY).
- Device MCP, each shot in `.capture/phase-25/25-06/shots/` opened:
  - `front-page-filtered.png` (Uploader hobohobo) and `front-page-tag.png` (`artist:rom`): the ROM gallery is gone and ゃなぎ by sera1938 leads.
  - `front-page-filtered-empty.png` (every fixture hidden): Filter field, No Visible Galleries, the more-available text and Load More, as the FrontPage-States skip-capped board (the board draws no filter field).
  - `front-page-filtered-empty-ax5.png`: the title wraps and the content scrolls; `front-page-filtered-empty-dark.png`.
  - `front-page-filtered-empty-ipad.png`: inline title under the tab bar and Load More (the board draws a large title).

## Deviations from Plan

1. **`filteredGalleries` renamed `displayedGalleries`**, so the keyword-filtered list and the rule-filtered list are not confused.
2. **`isSignedIn` from `cookieClient.didLogin`**, set on each response; imports added for `MemberImportVisibility`.
3. **First-page burst failure** fails `loadingState` instead of the footer.
4. **Test support:** a non-exhaustive `TestStore` keeps stale state until received actions are skipped, so the filtering tests call `skipReceivedActions(strict: false)` after `finish()`; GalleryListFavoritesWiringTests now expects `isSignedIn = true`.
5. **Advisory deferred:** the front-page and watched snapshot advisory runs in the 25-15 advisory over every touched group. With under 10 GiB free, two extra base and head trees with their derived data would not fit.
6. **Gates batched** for wave 3.

**Total deviations:** 6. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
