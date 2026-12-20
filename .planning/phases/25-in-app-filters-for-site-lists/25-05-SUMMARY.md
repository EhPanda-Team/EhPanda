---
phase: 25-in-app-filters-for-site-lists
plan: "05"
type: execute
subsystem: setting-feature
tags: [filters, tca, settings, editor, validation, accessibility]
requires:
  - phase: 25-01
    provides: SiteFilterRule, SiteFilterRules, SiteFilterTagKey
  - phase: 25-03
    provides: Filter Rules page and its focus targets
provides:
  - New Rule and Edit Rule sheet (FilterRuleEditorReducer, FilterRuleEditorView) for all four kinds
  - Validation on Return and after a 500 ms pause (malformed tag, unknown namespace, duplicate), announced once per change
  - Local tag suggestions from the tag translator; a namespace picker for Namespace rules
  - Delete Rule from Edit Rule, with focus returned to the neighbouring row
  - Reduce Motion gating of the editor's error animation (census row)
  - FilterRulesTitleLayoutUITests on iPhone and iPad, and the "New Rule / Edit Rule" scroll-edge row
affects: [25-13, 25-15]
actuals:
  tasks: 3
  commits: 5
  plan_head_before: 04505b198
  plan_head_after: 775bf3367
key-files:
  created:
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorReducer.swift
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorView.swift
    - AppPackage/Tests/SettingFeatureTests/FilterRuleEditorReducerTests.swift
    - EhPandaUITests/FilterRulesTitleLayoutUITests.swift
  modified:
    - AppPackage/Sources/AppModels/Filters/SiteFilterTagKey.swift
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesReducer.swift
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesView.swift
    - AppPackage/Tests/SettingFeatureTests/FilterRulesReducerTests.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - UITests-iPad.xctestplan
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
key-decisions:
  - "The editor validates on Return at once and otherwise after a 500 ms pause on the continuous clock; Add stays disabled while a value is empty or invalid"
  - "At accessibility sizes the Type and Namespace choices are a SwiftUI Menu holding the same Picker, so a wrapped value sizes its row; regular sizes keep the native menu picker"
requirements-completed: [FILTER-01, FILTER-02, FILTER-03, FILTER-04, FILTER-05]
duration: 95min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 05: Filter Rule Editor Summary

**Filter Rules now adds and edits rules from a New Rule / Edit Rule sheet: four kinds, validation on Return or after a pause, local tag suggestions, a namespace picker, Delete Rule, Reduce Motion gating, and a title-layout UI test that runs on iPhone and iPad.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `cc615b996` | `feat(25-05): add and edit filter rules from a sheet` |
| Task 2 | `aa88f6529` | `feat(25-05): validate rules, suggest tags and gate editor motion` |
| Task 3 (fix found by the UI test) | `302d7ddc1` | `fix(25-05): name the rule field for VoiceOver` |
| Task 3 | `8a572aa50` | `test(25-05): check Filter Rules titles at every size on iPhone and iPad` |
| Task 3 (fix found by Device MCP) | `775bf3367` | `fix(25-05): size the rule kind choice to its text at accessibility sizes` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w4-a`: SettingFeatureTests 220 passed plus 1 expected failure; FilterRuleEditorReducerTests 18 of 18, FilterRulesReducerTests 5 of 5; ReduceMotionGatingSourceTests 5 of 5 (AppToolsTests 76 passed).
- UI test `FilterRulesTitleLayoutUITests` (7 tests) on `EhPanda iPhone Air` (UITests plan) and `EhPanda iPad Pro 11-inch (M5)` (UITests-iPad plan): 6 of 7 passed on both at first; `testAddRuleOpensNewRuleWithTheKeywordFieldFocused` failed on both because the value field had no accessibility label (the attached hierarchy showed `TextField, placeholderValue: 'Word or phrase'` with no label). After `302d7ddc1` the test passed on both (`ui05b-phone`, `ui05b-pad`).
- Gates: run for wave 4 together with 25-10 (`g-w4`, see 25-10-SUMMARY).

## Device MCP Check

Build from `dd-ios` installed with `install_app` on both simulators; stubbed launch with four rules (`EHPANDA_UITEST_FILTER_RULES`). Screens under `.capture/phase-25/25-05/shots/`; each was opened and compared with the boards `muRw5`, `qIn9p`, `P9TbQ` and `OdAU9`.

- `new-keyword.png`: New Rule, Close and a dimmed Add, Type "Title Keyword", Keyword field focused with the caret and its prompt, helper text under the card, keyboard up. Matches the board. (The first take showed the system's one-time slide-to-type tip over the keyboard; it was dismissed and the shot retaken.)
- `new-tag.png`: Type "Tag", value `female:cat`, Add enabled. No suggestions: the simulator has no tag database, which the plan allows ("if the tag database is present"); the hosted reducer tests cover the local suggestions.
- `error-unknown.png`, `error-format.png`, `error-duplicate.png`: the red footer with the exclamation mark ("Enter a recognized tag namespace before the colon.", "Enter a tag in namespace:tag format.", "This rule already exists."), Add dimmed. Return dismisses the keyboard for the two tag errors; the duplicate appears from the live check with the keyboard still up.
- `namespace-picker.png`: Type "Namespace", Namespace "Reclass" menu, helper text. Matches the board.
- `edit.png`: Edit Rule for "Full Color" with Save and a Delete Rule row in red. Matches the board.
- `new-ax3.png`: labels on their own lines over the values; card and helper text intact.
- `new-ax5.png` (first build): the Type row overflowed its cell: "Title Keyword" wrapped to two lines in the native menu picker, the row was sized for one, "Type" ran over the card's top edge and the value touched the separator. Retaken after hiding the keyboard: the same. Fixed in `775bf3367`; retaken shot below.
- `error-ax5.png`: the format error wraps to three lines; "namespace:tag" breaks inside the token because it is one word at that size.
- `new-dark.png`: dark sheet, green value and caret, keyboard dark. `error-contrast.png`: Increase Contrast on, the error in the darker red.
- `new-ipad.png`: New Rule as a form sheet stacked over the Settings sheet over Home, keyboard up. `new-ipad-ax5.png`: the same at AX5; the Type value fits on one line at the sheet's width.
- `new-ax5.png` (retaken on the build with `775bf3367`): at accessibility sizes the Type value is a menu whose label is the value text with the up-and-down chevron; "Title Keyword" wraps to two leading-aligned lines inside the row, "Type" sits on its own line above it, the separator and the Keyword row below are clear.
- Accessibility and appearance were reset to Large, light, no Increase Contrast, no Reduce Motion afterwards.

## Deviations from Plan

1. **`SiteFilterTagKey.namespace(named:)` made public** for the editor's unknown-namespace check, instead of a second lookup table.
2. **No smart-quotes API:** the field disables autocorrection; the reducer normalises the full-width colon, which covers the case the plan named.
3. **Focus targets `.add` and `.emptyAdd`:** the page returns focus to the button that opened the sheet, so the two Add Rule buttons are separate targets.
4. **`@CasePathable` on `FilterRuleEditorReducer.Delegate`** so the page tests can receive `\.editor.presented.delegate.saved`.
5. **Two fixes found during verification** (`302d7ddc1` accessibility label; `775bf3367` row sizing at AX5), each committed on its own.
6. **Advisory deferred** to the single 25-15 advisory for disk space (also in 25-06 to 25-08).

**Total deviations:** 6. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
