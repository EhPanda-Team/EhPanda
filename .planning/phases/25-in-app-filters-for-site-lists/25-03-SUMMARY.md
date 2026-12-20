---
phase: 25-in-app-filters-for-site-lists
plan: "03"
type: execute
subsystem: setting-feature
tags: [filters, settings, swiftui, accessibility, string-catalog]
requires:
  - phase: 25-01
    provides: SiteFilterRule, SiteFilterRules and the siteFilterRules shared key
  - phase: 25-02
    provides: the stub environment's filter rule seeding
provides:
  - Filter Rules page (sorted rule rows, footer, swipe and context-menu Delete, empty state with Add Rule)
  - Account row "Filter Rules" with the rule count, reachable signed in or out
  - FilterRulesReducer with add, edit and delete actions, the editor presentation following in 25-05
  - Filter Rules and editor strings in the SettingFeature catalog in 6 locales
affects: [25-05, 25-13, 25-14]
actuals:
  tasks: 3
  commits: 3
  plan_head_before: 5836b06f4
  plan_head_after: d140914fd
key-files:
  created:
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesReducer.swift
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesView.swift
    - AppPackage/Tests/SettingFeatureTests/FilterRulesReducerTests.swift
  modified:
    - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift
    - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift
    - AppPackage/Sources/SettingFeature/SettingPath.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Sources/SettingFeature/SettingView.swift
    - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
    - .planning/codebase/SCROLL-EDGE-INVENTORY.md
key-decisions:
  - "Rows sort by value, then kind, so the page reads the same however the rules were added"
  - "Deleting a row is immediate (no confirmation), as the spec states for a list that is cheap to rebuild"
requirements-completed: [FILTER-07, FILTER-09, FILTER-11]
duration: 45min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 03: Filter Rules Page Summary

**Account now opens a Filter Rules page that lists the rules sorted, deletes them immediately, states the filter order and the excluded lists in its footer, and shows an empty state with Add Rule; it works signed in or out.**

## Accomplishments

- `SettingPath.filterRules` and an Account row "Filter Rules" with the rule count and a chevron, next to Blocked Users.
- `FilterRulesView`: rows read the value over the kind ("catgirl" / "Tag, Female"), sorted; swipe and context menu Delete in red; a footer naming the order and the lists filtering skips; a + toolbar button; the empty state (`eye.slash`, No Rules Yet, description, capsule Add Rule).
- `FilterRulesReducer`: `addTapped`, `emptyStateAddTapped` placeholder, `editTapped`, `deleteTapped` writing the shared rules.
- All page and editor strings (used by 25-05 too) in 6 locales.
- Scroll-edge inventory row for the page.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `ef91b03a6` | `feat(25-03): route Account to a Filter Rules page that lists and deletes rules` |
| Task 2 | `aabffc279` | `feat(25-03): add the Filter Rules page, rows, empty state and Account row` |
| Task 3 | `d140914fd` | `docs(25-03): record the Filter Rules page in the scroll-edge inventory` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w3-a` (wave 3 head): SettingFeatureTests 202 passed plus the known `pushingAccountLoadsCookies` expected failure; FilterRulesReducerTests 5 of 5, SettingReducerNavigationTests 13 of 13.
- Gate `g-w3` on `7f4dd7825` (all of wave 3): storage isolation 0, `check_catalogs.py` 0 problems in 25 catalogs (1207 keys), full `lint_check.py` 0 (all test plans built, SwiftLint clean, which also clears the lint step deferred from wave 2), macOS and visionOS builds 0 with no warning.
- Device MCP (`EhPanda iPhone Air`, `EhPanda iPad Pro 11-inch (M5)`, stub environment with 4 rules), each shot in `.capture/phase-25/25-03/shots/` opened:
  - `account-row.png`: Blocked Users 0 and Filter Rules 4 with a chevron.
  - `rules-large.png`: catgirl (Tag, Female), Full Color (Title Keyword), hobohobo (Uploader), Parody (Namespace); footer; + button; large title.
  - `rules-context-menu.png`: Edit and red Delete.
  - `rules-empty.png`: `eye.slash`, No Rules Yet, description, capsule Add Rule, centred.
  - `rules-ax1.png`, `rules-ax3.png` (the footer scrolls under the tab bar), `rules-ax5.png` (rows grow, no clipping).
  - `rules-dark.png`, `rules-contrast.png`.
  - `rules-ipad.png` (Settings form sheet, large title, back to Account) and `rules-ipad-ax5.png`.
  - VoiceOver reads a row as "Tag, catgirl, Female".

## Deviations from Plan

1. **Focus target helper:** a small enum for the + button and the empty-state button, extended in 25-05.
2. **Compact catalog entries:** the new keys follow the catalog's existing compact formatting.
3. **Empty-state title trait:** "No Rules Yet" has no heading trait (the filtered-empty "No Visible Galleries" has one). The spec does not state it; listed for human review in 25-15.
4. **Gates batched:** the plan's gates ran once for all wave 3 plans on `7f4dd7825`.

**Total deviations:** 4. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
