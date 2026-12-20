---
phase: 25-in-app-filters-for-site-lists
plan: "10"
type: execute
subsystem: home-feature
tags: [filters, home, swiftui, empty-state]
requires:
  - phase: 25-09
    provides: section visibility and isFilteredEmpty on HomeReducer
provides:
  - Home omits a section whose galleries are all hidden (carousel, Front Page wall, Toplists columns per period)
  - Home's filtered-empty view, top-aligned, with More below it and one toolbar Reload
  - Compact iPhone Toplists keeps the periods that still have a visible gallery
affects: [25-11, 25-12, 25-13]
actuals:
  tasks: 3
  commits: 2
  plan_head_before: 04505b198
  plan_head_after: a8b9a0417
key-files:
  created:
    - AppPackage/Tests/HomeFeatureTests/ToplistsSectionSliceTests.swift
    - AppPackage/Tests/HostedViewTests/HomeFilteredEmptyLayoutTests.swift
  modified:
    - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
    - AppPackage/Sources/HomeFeature/HomeSectionsView.swift
    - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
    - AppPackage/Sources/HomeFeature/Resources/Localizable.xcstrings
key-decisions:
  - "The filtered-empty view has no button of its own; Reload stays the toolbar's, so the screen has one Reload"
  - "Toplists filters each period's column from the view's filter value, so a live rule edit re-slices the columns without a reload"
requirements-completed: [FILTER-06, FILTER-08, FILTER-12]
duration: 55min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 10: Filter-Aware Home View Summary

**Home now drops the sections that filters emptied, shows its own filtered-empty view with More below it when every section is hidden, and keeps compact iPhone Toplists to the periods that still have a visible gallery.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Tasks 1 and 2 (view and hosted test) | `0a99952d4` | `feat(25-10): omit filtered Home sections and show Home's filtered-empty view` |
| Task 2 (Toplists slice) | `a8b9a0417` | `fix(25-10): hide filtered Toplists columns and keep short periods on compact iPhone` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w4-b`: HomeFeatureTests 128 of 128 (ToplistsSectionSliceTests 3 of 3); HomeFilteredEmptyLayoutTests 1 of 2: the Reload count found two elements, an outer frame `(346,72,36,36)` and the glass button's own `(348,75.3,32,27.3)` inside it.
- Test job `w4-c` after the fix (one Reload counted when every Reload frame holds the first one's centre): HomeFilteredEmptyLayoutTests 2 of 2.
- The `home.filtered_empty.description` string is in all six locales.
- Gates: run for wave 4 (`g-w4`, below).

## Device MCP Check

Build installed with `install_app`; the stub serves the same fixture list to Popular, Front Page and Toplists. Screens under `.capture/phase-25/25-10/shots/`; each was opened and compared with `Home-FilteredEmpty-iPhone` (`eV83a`, `N4Nej`) and `Home-FilteredEmpty-iPad` (`eUd9R`, `Wm9GO`).

- `home.png`: no rules; carousel, Front Page wall and the rest as before.
- `home-partial.png`: an Uploader rule for `KEYLUN`; the carousel's current card moved to a visible gallery and the other sections stayed.
- `home-filtered-empty.png`: twelve rules hiding every fixture gallery; the eye-slash symbol, "No Visible Galleries", the description, then More with its cards; no button in the view; one Reload in the toolbar. Top-aligned, as drawn.
- `home-filtered-empty-ax3.png`, `home-filtered-empty-ax5.png`: the title and description wrap and stay centred; More follows below. At AX5 the More card title wraps inside "Watched"; 25-11 handles More cards at accessibility sizes.
- `home-filtered-empty-dark.png`, `home-filtered-empty-contrast.png`: correct colours; the description stays secondary.
- `home-filtered-empty-ipad.png` (portrait) and `home-filtered-empty-ipad-landscape.png`: no title, as on the iPad board; the view top-aligned under the tab bar, More in three cards, one Reload.
- `home-restored.png`: Reduce Motion on, all twelve rules deleted from Filter Rules (the page showed "No Rules Yet"), back to Home: the carousel and Front Page are back. The still shows the end state only; whether the sections returned without animation was not verified (no recording).
- Accessibility and appearance were reset afterwards.

## Deviations from Plan

1. **Reload counted by frame:** the hosted test treats nested Reload frames (the glass button inside its toolbar item) as one control.
2. **`@MainActor` on the slice tests:** `ToplistsSectionSliceTests` crashed HomeFeatureTests through a main-actor assertion without it (job `w4-a`).
3. **Advisory deferred** to the single 25-15 advisory for disk space.

**Total deviations:** 3. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
