---
phase: 25-in-app-filters-for-site-lists
plan: "01"
type: execute
subsystem: filters-model
tags: [filters, app-storage, schema-versioned, swift-testing, pagination]
requires: []
provides:
  - SiteFilterRuleKind and SiteFilterRule with normalized values, strict decoding and a display value
  - SchemaVersioned SiteFilterRules (version 1) with duplicate detection, insert, replace, remove and display sorting
  - SiteFilterTagKey canonical tag keys for gallery tags, My Tags names and user input
  - SiteListFilter, an Equatable pure filter over My Tags Hidden tags, the four rule kinds and the Popular rating and page range
  - SiteListSkip with SiteListPageStep and FilteredEmptyKind for the skip-cap pagination
  - SharedKey.siteFilterRules app storage key
  - Gallery.metadataTags and Gallery.allTagsForFiltering
affects: [25-02, 25-03, 25-04, 25-05, 25-06, 25-07, 25-08, 25-09]
actuals:
  tokens: 10746
  tasks: 3
  commits: 3
  plan_head_before: a7922604379f24f48625750709a15e83337863fb
  plan_head_after: d40b89b42bd561a65d1fe38e1ed485c9100b813c
tech-stack:
  added: []
  patterns:
    - "Rules are a versioned app storage object outside Setting, rejected whole on an unusable stored value"
    - "Every tag goes through one canonical key, so gallery tags, My Tags names and typed input compare equal"
key-files:
  created:
    - AppPackage/Sources/AppModels/Filters/SiteFilterRule.swift
    - AppPackage/Sources/AppModels/Filters/SiteFilterRules.swift
    - AppPackage/Sources/AppModels/Filters/SiteFilterTagKey.swift
    - AppPackage/Sources/AppModels/Filters/SiteListFilter.swift
    - AppPackage/Sources/AppModels/Filters/SiteListSkip.swift
    - AppPackage/Tests/AppModelsTests/SiteFilterRulesTests.swift
    - AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift
  modified:
    - AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift
    - AppPackage/Sources/AppModels/Gallery/Gallery.swift
key-decisions:
  - "SiteListSkip continues automatically through 5 hidden pages and caps on the 6th, the count 25-06 and RESEARCH section 5.2 use"
  - "A page that added no new gallery follows the cursor without counting toward the cap"
requirements-completed: [FILTER-02, FILTER-03, FILTER-04, FILTER-05, FILTER-07, FILTER-08, FILTER-10, FILTER-11]
coverage:
  - id: D1
    description: "Versioned rule storage with strict decoding, duplicates, insert, replace, remove and display sorting"
    requirement: FILTER-02
    verification:
      - kind: unit
        ref: "AppModelsTests/SiteFilterRulesTests (12 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Matching for the four rule kinds, canonical tag keys, My Tags Hidden tags and the Popular criteria"
    requirement: FILTER-03
    verification:
      - kind: unit
        ref: "AppModelsTests/SiteFilterTagKeyTests (10) and SiteListFilterTests (9)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Skip-cap pagination helper"
    requirement: FILTER-10
    verification:
      - kind: unit
        ref: "AppModelsTests/SiteListSkipTests (9 tests)"
        status: pass
    human_judgment: false
duration: 25min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 01: Filter Rule Model, Matching and Skip Helper Summary

**Filter rules persist as one versioned app storage object, a pure `SiteListFilter` hides galleries by title keyword, uploader, tag, namespace, My Tags Hidden tags and the Popular criteria, and `SiteListSkip` drives the five-page skip cap.**

## Performance

- **Duration:** about 25 min
- **Started:** 2026-12-20T16:34:35+08:00
- **Completed:** 2026-12-20T17:38:58+08:00 (commits; verification ran with Plans 25-02 and 25-04)
- **Tasks:** 3
- **Files modified:** 9

## Accomplishments

- `SiteFilterRules` (schema version 1) lives under the `siteFilterRules` app storage key. A newer schema, a blank value, an unknown namespace or a malformed tag fails decoding, so the key falls back to no rules.
- `SiteFilterTagKey` lowercases, converts a full-width colon, resolves namespace abbreviations (with `t`, `mis` and `misc` for temp) and reads a bare tag or gdata `misc` as `temp`.
- `SiteListFilter` applies My Tags Hidden tags of enabled sets first (only while My Tags are cached), then the four rule kinds, then the Popular minimum rating and page range exactly when the site's own URL builder would send them.
- `Gallery.metadataTags` (optional, decoded if present) and `allTagsForFiltering` merge the list tags with the gdata tags.
- `SiteListSkip` reports `.siteEmpty`, `.settled`, `.fetchNext`, `.capped` and `.ended`, and `filteredEmptyKind` picks More Available or End of List.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `b90635be7` | `feat(25-01): store filter rules and hide galleries by title keyword` |
| Task 2 | `ff3e9815d` | `feat(25-01): match every rule kind, My Tags Hidden and Popular criteria` |
| Task 3 | `d40b89b42` | `feat(25-01): add the skip-cap pagination helper` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `01-a` (FeatureTests plan on `EhPanda iPhone Air`, iOS 27.3, `-only-testing` AppModelsTests, NetworkingFeatureTests, UITestStubTests, HostedViewTests, GalleryListComponentsTests, AppToolsTests, AppComponentsTests): 670 tests, 669 passed. AppModelsTests 241 of 241, including SiteFilterRulesTests 12, SiteFilterTagKeyTests 10, SiteListFilterTests 9 and SiteListSkipTests 9.
- The one failure, `HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit()`, also fails when run alone (job `01-b`). It predates Phase 25: 24-04-SUMMARY and 24-VERIFICATION record it failing on the Phase 24 base commit, and Phase 25 does not touch the Report form.
- Gates for Plans 25-01, 25-02 and 25-04 ran once on the wave 2 head; see 25-04-SUMMARY.

## Deviations from Plan

### Auto-fixed Issues

**1. Skip cap count**
- **Found during:** Task 3
- **Issue:** the plan text described the cap differently from Plan 25-06 and RESEARCH section 5.2, which continue through 5 hidden pages and cap on the next one.
- **Fix:** `countHiddenPage` continues while fewer than 5 hidden pages were counted and caps on the 6th, matching 25-06 and the research.
- **Files modified:** `AppPackage/Sources/AppModels/Filters/SiteListSkip.swift`, `AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift`
- **Committed in:** `d40b89b42`

**2. Mutating calls inside `#expect`**
- **Issue:** a mutating call inside `#expect(...)` does not compile.
- **Fix:** each result is bound with `let` before the expectation.
- **Committed in:** `ff3e9815d`, `d40b89b42`

**3. Commit split**
- `SiteListFilter.swift` and `Gallery.swift` land whole in Task 1, because the keyword path already goes through the full filter; Task 2 carries the matcher tests and Task 3 the skip helper with its tests.

**Total deviations:** 3. **Impact:** none on scope.

## Issues Encountered

- The pre-existing ReportForm hosted test failure (above).

## User Setup Required

None.

## Next Phase Readiness

- Plans 25-02 and 25-04 build on the model; the list plans (25-06 to 25-09) read `siteFilterRules` and use `SiteListFilter` and `SiteListSkip`.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
