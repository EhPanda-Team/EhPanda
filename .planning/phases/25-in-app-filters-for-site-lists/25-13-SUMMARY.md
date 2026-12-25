---
phase: 25-in-app-filters-for-site-lists
plan: "13"
type: execute
subsystem: visual-matrix
tags: [visual-snapshots, matrix, filters, settings, home, front-page]
requires:
  - phase: 25-05
    provides: the filter rule editor and its states
  - phase: 25-10
    provides: Home's filtered-empty view
  - phase: 25-04
    provides: the Front Page filtered-empty view and the skip-cap footer
provides:
  - 13 new matrix scenarios (148 in all) for Filter Rules, the rule editor, Front Page filtered-empty and skip-cap, and Home filtered-empty
  - A capture step that holds a focused field with its caret and without the keyboard
  - Snapshot runs that overlap on different simulators
affects: [25-14, 25-15]
actuals:
  tasks: 3
  commits: 12
  plan_head_before: c1e43dd3f
  plan_head_after: 0cbeaff35
key-files:
  created:
    - AppPackage/Tests/HostedViewTests/FilterRuleEditorFocusTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/FilterRulesViewSnapshot.swift
  modified:
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorReducer.swift
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorView.swift
    - AppPackage/Tests/SettingFeatureTests/FilterRuleEditorReducerTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingSnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingStepTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/SettingsScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/SettingsSnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/FrontPageViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/HomeViewSnapshot.swift
    - Scripts/visual/README.md
    - Scripts/visual/run-snapshot-local.sh
    - Scripts/visual/snapshot_matrix.py
    - Scripts/visual/test_run_snapshot_local.py
    - Scripts/visual/test_snapshot_matrix.py
key-decisions:
  - "Editor states with a focused field are held with the focus and the caret and without the keyboard (GalleryScenarios.holdFocusWithoutKeyboard), as D-05 records; the edit and namespace states have no focused text and use the plain factory"
  - "The keyboard's report counts once the focusing call is off its call stack, instead of after the main queue's next block"
  - "The suggestions state types its tag into the field (GalleryScenarios.type), because the rows are only looked up when the text changes on screen"
  - "The rule editor has one text field for Tag and one for the two wrapping kinds, each with its own focus value"
  - "Snapshot runs lock their simulator and the build, and no longer wait for every xcodebuild on the host"
  - "The matrix inventory's closed plan list gains 25-13 rather than being opened to any plan ID"
requirements-completed: [FILTER-01, FILTER-02, FILTER-03, FILTER-04, FILTER-05, FILTER-06, FILTER-10]
completed: 2026-12-22
status: complete
---

# Phase 25 Plan 13: Visual Matrix Scenarios for Filters Summary

**The visual matrix now holds the Filter Rules page, seven rule editor states, the Front Page filtered-empty and skip-cap states, and Home's filtered-empty view: 13 new scenarios, 148 in all. Every one of them measures at `en-large` on iPhone and iPad with no `error`, `did-not-converge` or `cannot-cover`. Opening the pictures found two defects of the rule editor itself, both fixed.**

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `dc27e7533` | `test(25-13): add the Filter Rules page to the visual matrix` |
| Task 2 | `156aba434` | `test(25-13): add the filter rule editor states to the visual matrix` |
| Task 3 | `15d62933a` | `test(25-13): add the filtered-empty and skip-cap states to the visual matrix` |
| Task 3 (fix found by `--totals`) | `284e6b27e` | `fix(25-13): let the matrix inventory take the 25-13 rows` |
| Task 2 (dark editor states) | `aa12b656c` | `fix(25-13): count the keyboard's report from the end of the focusing call` |
| Task 2 (landscape editor states) | `80aee438c` | `fix(25-13): hold the rule editor's focus without the keyboard` |
| Snapshot script | `15cc1fec0` | `feat(25-13): let snapshot runs overlap on different simulators` |
| App defect 1 | `97625c4ca` | `fix(25-13): keep a tag's format error until its text changes` |
| App defect 2 | `67c3eda8d` | `fix(25-13): focus the new field when a rule changes to or from Tag` |
| Task 2 (suggestions state) | `c1150112e` | `fix(25-13): type the tag whose suggestions the editor shows` |
| Lint gate fix | `78999ca0c` | `test(25-13): import the rule kinds the focus tests use and assert the focus wait` |
| Focus wait fix | `0cbeaff35` | `test(25-13): keep the main queue free while the focus tests wait` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Scenario IDs

- Settings: `filter-rules-filled`, `filter-rules-empty`, `filter-rule-editor-new-tag`, `filter-rule-editor-edit-keyword`, `filter-rule-editor-namespace`, `filter-rule-editor-uploader`, `filter-rule-editor-invalid-tag`, `filter-rule-editor-unknown-namespace`, `filter-rule-editor-duplicate`.
- Front Page: `front-page-filtered-empty-more`, `front-page-filtered-empty-end`, `front-page-skip-capped`.
- Home: `home-filtered-empty`.

`python3 Scripts/visual/snapshot_matrix.py --totals`: 148 scenarios, 21312 coordinates, 20952 expected, 360 not applicable.

## Two Findings of the First Measuring Run, Fixed

The first run measured 41 of 52 iPhone coordinates. The other 11 had two causes, both in the harness.

### Dark editor states failed the keyboard step (`caret=drawn keyboard-done=false`, 3 lines)

- **Cause:** `KeyboardWatch.finishedFocusing` waits for UIKit's report that the keyboard's task queue is empty, and it must not count the report made inside the call that focuses the field. The end of that call was taken by a `DispatchQueue.main.async` block, which ran up to 120 ms later. A keyboard that had been up before posts its last reports in that gap, and no other one follows, so the step waited out its 40 s with the field focused, the caret drawn and the keyboard up.
- **Evidence:** in a logged run of `uploader`, portrait dark, the field began editing at 31.303 s, the reports came at 31.342 s and 31.354 s, and the block ran at 31.421 s; no other report came until the step gave up. A second logged run read the call stacks: in the two coordinates that failed (`duplicate`, landscape dark, and `uploader`, portrait dark) both reports of the gap came from outside `becomeFirstResponder`. In a passing coordinate a report comes after the block.
- **Fix:** a report counts when `becomeFirstResponder` is not on its call stack. In 40 logged focusings, 8 of them with the keyboard's process held for 6 s of every 9 s, the first such report always came after `completeUpdateForChangedSelection:`, never before it, so the step still waits for the update that starts the caret blinking. `testTheKeyboardsReportCountsOnceTheFocusingCallHasReturned` fails on the old rule and passes on the new one.

### Landscape editor states could not be covered (`cannot-cover:keyboard`, 8 lines)

- **Cause:** the editor really takes the focus in a capture, so the software keyboard comes up and the form makes room for it. The page then needs 484 pt on a 420 pt screen, and no window height covers a need that comes from the keyboard. No picture draws the keyboard, so the state was also not the one the matrix records: `scenarios.json` says a focused field is captured without it (D-05), and the design boards draw the caret and no keyboard.
- **Why the other focused states did not show it:** `settings-login-filled` and `quick-search-word-editor` never take the focus in a capture. At the end of their step no field is focused, there is no caret and the keyboard is down, because their view sends the reducer's focus to the field only when it changes, and it is set before the view appears.
- **Fix:** `GalleryScenarios.holdFocusWithoutKeyboard`. It waits for the page's own focus, gives the focused field an empty input view and an empty shortcuts bar (an iPad shows that bar without the keyboard), and passes only with the field focused, no keyboard on the screen and the window at rest, twice in a row. It then stops the caret as the keyboard step does. A step that does not get there fails with `focus-without-keyboard:<state>`. `testAFocusedFieldIsHeldWithoutTheKeyboard` covers it.

## Two Editor States That Did Not Show Their State, Fixed

A height can be measured on the wrong page, so the editor pictures were opened beside the boards. Two of the nine did not show what they are named for.

### `filter-rule-editor-new-tag` showed no suggestions

- **Cause:** the suggestion list looks its rows up when the tag's text changes on screen, and the state's text was set before the page appeared. `FilterRules-Add-iPhone` shows the match count and the rows.
- **Fix:** the state now types the tag into the focused field once the page is up (`GalleryScenarios.type`), as a person does. `testTypingAddsTheTextToTheHeldFieldAndHoldsItAgain` covers the step.

### `filter-rule-editor-invalid-tag` showed the helper text instead of the red error

- **Cause:** the app, not the harness. When a text field takes the focus, SwiftUI writes its text back unchanged. The reducer treated that as an edit and cleared the format error, which only shows again after Return or after leaving the field.
- **Evidence:** on the iPad simulator, New Rule on Tag with `catgirl` showed the error after Return. Tapping back into the field, without typing, brought the helper text back. A small test app with the same field logged the writes of the unchanged text at each focus.
- **Fix:** the reducer reacts to the text only when it changed. `aFormatErrorStaysUntilTheTextChanges` and `focusingTheFieldAgainKeepsItsFormatError` cover it.

## A Second App Defect: the Focus Was Lost When the Kind Changed to or from Tag

- **Finding:** the design says that switching between the three text kinds moves the focus to the new field. On the iPad simulator, Title Keyword to Tag, Tag to Uploader and Namespace to Tag left no field focused and the keyboard down. Title Keyword to Uploader and back, and Namespace to Uploader, kept it.
- **Cause:** Tag is a one-line field and the other two wrap, and the editor used one `TextField` whose axis changed with the kind. That swaps a text field for a text view under the same field, and the focus does not survive it reliably. A small test app shows the arrangement is the cause; the system's own steps were not traced.
- **Fix:** the editor has a field for Tag and a field for the wrapping kinds, each with its own focus value. In the test app, one field with a changing axis still lost the focus with two focus values, in 4 of 7 changes from Namespace. Two fields kept it in all 12 changes, 7 of them from Namespace. `theNewFieldIsFocusedWhenTheKindChangesToAndFromTag` covers it.

Opening the editor right after another one was closed has no defect: 20 openings on the iPhone simulator, at once or after 0.4 s, in light and dark. All 8 New Rule openings had the focus and the keyboard, and the 12 Edit Rule openings had no focus, which is what the editor does by design.

## Verification

At `en-large`, on the final code, all through `run-snapshot-local.sh`:

| Run | Result |
| --- | --- |
| 13 scenarios, iPhone, both orientations, measuring | `52/52` measured (`final2/iphone`; `new-tag` landscape moved `420 -> 594`) |
| 13 scenarios, iPad portrait, measuring | `26/26` measured (`final2/ipad-portrait`) |
| 13 scenarios, iPad landscape, measuring | `26/26` measured (`final2/ipad-landscape`) |
| Pictures of the five focused editor states, iPhone | `20/20` recorded (`16` in `final2/pictures-iphone` + `4` `new-tag` in `last/pictures-iphone` at `594 pt`) |
| Pictures of `new-tag` and `invalid-tag`, iPad, both orientations | `8/8` recorded (`4` portrait + `4` landscape in `final2/pictures-ipad-*`) |
| Filter rule reducer suites, Home slice and sizing suites, `FilterRuleEditorFocusTests` | `33/35` on first run (the 2 focus tests failed before `0cbeaff35`); after `0cbeaff35`: `FilterRuleEditorFocusTests` `2/2` passed x5 (`focus rc=0`), `HostedViewTests` `139/139` passed (`hosted rc=0`) |
| `ScenarioInventoryTests` | `6/6` passed (`inventory rc=0`) |
| `BrowsingStepTests`, five times each | `9/9` passed (`steps rc=0`) |
| `FilterRuleEditorFocusTests` on the code before the two app fixes | `0/2` passed (`red rc=65`: failed on `movesToTag` and `store.error == .invalidTag`) |
| `lint_check.py` | Passed on `25-13-gate` `c560a1052` (`lint rc=0`, `0` findings) |

- `Scripts/visual` unit tests: 483 passed. `snapshot_matrix.py --totals`: 148 scenarios. `app_storage_isolation.py check`: 0 breaks. `fast_check.sh --no-tests`: passed.
- On iPhone at `de-accessibility5`, before the last three commits, all 52 coordinates were measured.

**Other scenarios that use the changed keyboard step.** `CommentsSnapshotTests` and `AppWideSnapshotTests`, iPhone, `en-large`: 32 measured, 4 `cannot-cover`, 4 `error`.

- `app-wide-app-alert` is `cannot-cover:keyboard`. The state has its own recorded `.viewport` decision.
- `comments-posting-warning` fails with `caret-not-focused caret=hidden keyboard-done=true`. The 21-01 and 21-28 summaries record the same error as a baseline one. Both `shared-alone-iphone` (`25-13-final` `0cbeaff35`) and `shared-base-iphone` (`25-13-base` `8892ce2ba`, 32 measured, 4 `cannot-cover`, 4 `error`) fail identically on all 4 coordinates (`en__large`, portrait/landscape, light/dark), confirming it predates 25-13.

## Snapshot Runs at the Same Time

`run-snapshot-local.sh` waited until no `xcodebuild` ran on the host, and it built and tested in the checkout's one derived data folder, so an iPhone run and an iPad run could not overlap. Now a run locks its simulator from start to end and locks only the build step, and it tests its own copy of the built products (`<out>/products`, removed when the run ends). Two runs overlap when they use different simulators and different `--out` directories. In the runs of this plan, the iPad portrait run (11:12:49 to 11:16:03 UTC) went on while the iPhone run of the Comments and App-Wide classes did (11:06:57 to 11:16:52 UTC), and both finished without an error of their own.

Capture inside one run is still serial, as before.

Test time for one configuration, 13 scenarios, on a busy host:

| Run | Filter Rules | Front Page | Home | Total |
| --- | --- | --- | --- | --- |
| iPhone, both orientations, `en-large` | 110 s | 33 s | 12 s | 155 s |
| iPhone, both orientations, `de-accessibility5` | 257 s | 83 s | 22 s | 362 s |
| iPad portrait, `en-large` | 65 s | 9 s | 3 s | 78 s |
| iPad landscape, `en-large` | 63 s | 9 s | 3 s | 75 s |

A build adds 95 s to 120 s once per run.

## Deviations from Plan

1. **New capture step:** the plan expected the matrix's existing focused states to show the way. They do not take the focus, so the editor needed its own step, as above.
2. **Snapshot script:** the first runs used an untracked copy of the script without its wait for other builds. The copy is gone, and the committed script no longer needs one.
3. **Derived data:** the first inventory runs used the phase's shared iOS derived data, for disk space. The final runs used `.capture/phase-25/dd-visual`, as planned.
4. **Inventory validator:** `snapshot_matrix.py` accepted only the 19-05 to 19-08 plan IDs, so `--totals` rejected the 25-13 rows the plan prescribes. `25-13` was added to its list, with a test.
5. **Commit layout:** the three task commits were cut from one working tree, one per task.
6. **App source:** the plan touches tests and scripts only. Two defects of the rule editor were found while its states were checked, and each has its own commit with tests.

## Notes for Later Plans

- Heights for the 13 scenarios are measured and committed in 25-14.
- The tag suggestions are not looked up when the editor opens, or when a rule changes to Tag, with text already in the field. They appear at the next change of the text, as in My Tags. Not changed here.
- The inventory text of `quick-search-word-editor` and `settings-login-filled` says that the field shows its focus. Their pictures do not show it. Not changed here.
- `25-14-PLAN.md` and `.planning/codebase/TESTING.md` still say that two captures or test runs never overlap. The script now allows it on different simulators.

## Self-Check: PASSED

- All `check.py` checks print `ok` (`last.done` rc=0).
- All 28 editor/filter pictures (`final2/pictures-*` and `last/pictures-iphone`) were inspected: solid caret, no keyboard, expected error/helper text and match rows on iPhone; iPad suggestion-row inline bug fixed separately in 25-14 (`52d0038c6`).

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-22*
