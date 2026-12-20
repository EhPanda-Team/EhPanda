---
phase: 25-in-app-filters-for-site-lists
plan: "02"
type: execute
subsystem: networking-ui-test-support
tags: [filters, gdata, networking, ui-test-preset, swift-testing]
requires:
  - phase: 25-01
    provides: Gallery.metadataTags, SiteFilterRules and SharedKey.siteFilterRules
provides:
  - List galleries keep the gdata tags as metadataTags and take the gdata uploader when the list HTML has none
  - EHPANDA_UITEST_FILTER_RULES launch preset that seeds canonical rules into app storage for stubbed launches
affects: [25-03, 25-05, 25-06, 25-07, 25-08, 25-09, 25-10, 25-15]
actuals:
  tokens: 3767
  tasks: 2
  commits: 2
  plan_head_before: d40b89b42bd561a65d1fe38e1ed485c9100b813c
  plan_head_after: 0e9c20aea9d7280fd27e32e5b476ae0d8140a419
tech-stack:
  added: []
  patterns:
    - "The gdata call every list already makes supplies the tags and uploader the list HTML lacks"
key-files:
  created:
    - AppPackage/Tests/NetworkingFeatureTests/GalleryTitlesEnrichmentTests.swift
  modified:
    - AppPackage/Sources/NetworkingFeature/Request+GalleryTitles.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Tests/AppFeatureTests/UITestStubTests.swift
    - EhPandaUITests/Support/UITestConstants.swift
key-decisions:
  - "An uploader the list HTML gave is kept; only a missing or blank one takes the gdata value"
  - "The preset decodes a JSON array of kind and value pairs, builds each rule through SiteFilterRule's own normalization and drops invalid and duplicate entries"
requirements-completed: [FILTER-03, FILTER-04, FILTER-05, FILTER-06]
coverage:
  - id: D1
    description: "gdata tags and uploader on list galleries in every display mode"
    requirement: FILTER-05
    verification:
      - kind: unit
        ref: "NetworkingFeatureTests/GalleryTitlesEnrichmentTests (5 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Filter rules launch preset"
    requirement: FILTER-06
    verification:
      - kind: unit
        ref: "AppFeatureTests/UITestStubTests (41 tests, 4 new, 2 parameterized)"
        status: pass
    human_judgment: false
duration: 10min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 02: gdata Tags and Uploader on List Galleries, and the Rules Launch Preset Summary

**List galleries now carry the gdata tags and, where the list HTML had none, the gdata uploader, so Tag, Namespace and Uploader rules hold in every display mode; stubbed launches can seed rules through `EHPANDA_UITEST_FILTER_RULES`.**

## Performance

- **Duration:** about 10 min
- **Completed:** 2026-12-20T17:39:04+08:00
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- `Request+GalleryTitles` sets `metadataTags` from the gdata response and fills a missing or blank uploader from it; the HTML tags and an HTML uploader are kept.
- `UITestAutomation.StoragePreset` gains `filterRules`, read from `EHPANDA_UITEST_FILTER_RULES` (a JSON array of `{"kind","value"}`), and writes them to `@Shared(.siteFilterRules)` with the other preset values. A missing or malformed value seeds no rules.
- `UITestConstants.filterRulesEnvironmentKey` names the key for the UI tests.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `ad784603a` | `feat(25-02): keep gdata tags and uploader on list galleries` |
| Task 2 | `0e9c20aea` | `test(25-02): seed filter rules for stubbed launches` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `01-a` (see 25-01-SUMMARY): NetworkingFeatureTests 172 of 172, including GalleryTitlesEnrichmentTests 5; AppFeatureTests/UITestStubTests 41 of 41, including the 4 new preset tests.
- Gates (storage isolation, catalogs, lint, macOS and visionOS builds) ran once on the wave 2 head; see 25-04-SUMMARY.
- No user-visible change, so no Device MCP check applies (plan section "verification").

## Deviations from Plan

- None in behavior. The plan's per-task gate commands ran once for Plans 25-01, 25-02 and 25-04 together on the wave 2 head, because the three plans share one tree and the gates build the whole package.

## Issues Encountered

None.

## User Setup Required

None.

## Next Phase Readiness

- Plans 25-03 and later seed rules with `EHPANDA_UITEST_FILTER_RULES` for Device MCP checks and UI tests.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
