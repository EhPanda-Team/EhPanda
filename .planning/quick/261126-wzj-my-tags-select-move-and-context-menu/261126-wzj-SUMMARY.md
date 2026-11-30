---
phase: 261126-wzj-my-tags-select-move-and-context-menu
plan: 01
subsystem: my-tags
status: complete
commits: 10
plan_head_before: 841337191736e1541520986339a3182f84ba8a05
plan_head_after: 590ee885e307f6bdb6524476aa1cafa8638cc8e7
actuals:
  tasks: 10
  commits: 10
completed: 2026-11-29
---

# Quick 261126-wzj: My Tags select, move and context menu

All ten tasks are committed on `develop` (signed, `+08:00`, nothing pushed). The native My Tags page has the tags section of the site's /mytags page: a context menu (Show Galleries, Edit, Select, Remove), select mode, Move to another tag set with counts, bulk Delete with a confirmation, a progress view in the started control's place while a move or a delete is on its way, and Gallery Detail's tag chip menu leads with Show Galleries.

BASE: `841337191`.

## Commits

`git log -10 --format='%h %G? %aI %cI %s'`, all ten `G` with two `+08:00` instants:

| Task | Commit | Subject |
|---|---|---|
| 1 | `7a88f1045` | tags: read each tag set's count from the picker |
| 2 | `25161bd27` | tags: add the move of tags to My Tags requests |
| 3 | `9c3a92bce` | settings: host the gallery drill-down |
| 4 | `566a156f2` | settings: add Show Galleries to My Tags |
| 5 | `4581961dc` | settings: add Edit and Remove to tag menus |
| 6 | `320623920` | settings: add select mode to My Tags |
| 7 | `3957132bc` | settings: move selected tags to another set |
| 8 | `c7c9e36ea` | settings: delete selected tags from My Tags |
| 9 | `b924622c9` | settings: show progress on Move and Delete |
| 10 | `590ee885e` | detail: add Show Galleries to tag menus |

## Verification runs

Logs are under `.capture/261126-wzj/`. Every build: `** BUILD SUCCEEDED **`, 0 warnings. Every test run: `** TEST SUCCEEDED **`, 0 failed cases, 0 warnings.

| Run | Targets | Result |
|---|---|---|
| task1-tests, task2-tests | per Task | succeeded |
| task3-build, task3-tests | SettingFeatureTests and the Settings stack | succeeded |
| task4-tests | SettingFeatureTests (`MyTagsShowGalleriesTests`, 2 cases) | succeeded |
| task5-build, task5-tests | SettingFeatureTests, QuickSearch | succeeded |
| task6b-build, task6b-tests | SettingFeatureTests (`MyTagsSelectTests`, 8 cases) | succeeded |
| task7b-tests | SettingFeatureTests (`MyTagsMoveTests`, 9 cases) | succeeded |
| task8d-build, task8d-tests | SettingFeatureTests (`MyTagsDeleteTagsTests`, 6 cases) | succeeded |
| task9-build, task9-tests | SettingFeatureTests (`MyTagsMoveTests` 9, `MyTagsDeleteTagsTests` 7 incl. `aDeleteAnsweredSignedOutShowsLogInAndEndsSelectMode`, `MyTagsInFlightTests` 2) | succeeded |
| task10-build, task10-tests | DetailFeatureTests, SettingFeatureTests (`AnalyticsEmissionTests/tagSearchTapRecordsTheNamespaceAndForwardsTheKeyword(namespace:)` passed 14 times, one per namespace) | succeeded |
| full-plan | FeatureTests plan, `-skip-testing:VisualSnapshotTests` | `** TEST SUCCEEDED **`, 3844 cases passed, 0 failed, 0 warnings |

Final gates: lint `--strict` over `App AppPackage/Sources AppPackage/Tests EhPandaUITests ShareExtension` prints nothing; `app_storage_isolation.py check` prints `0 break(s)`; `copy.py check` (13 keys), `check-edit` and the shared-catalog `my_tags.show_galleries` check print `ok`; `git diff BASE -- AppPackage` has 0 added `swiftlint:`/`.serialized` lines, 0 changed tag-set controls in `MyTagsView.swift`, 0 removed `scrollEdgeEffectStyle` lines; `git diff --stat BASE -- EhPanda.xcodeproj App ShareExtension` is empty. `git status --short` shows only the three files under `.planning/` (CONTEXT and PLAN modified by the orchestrator, this SUMMARY untracked).

## Deviations from Plan

All were decided or approved by the orchestrator when the executor paused.

1. **Set 1's URL has no query.** Task 2's test uses `Self.tagSet1URL` (`https://e-hentai.org/mytags`) in place of the plan's `?tagset=1`, which does not match `Defaults.URL.myTags`.
2. **Task 2's grep count also matched `removeTags`.** The gate's `grep -c moveTags` prints 13 against HEAD's 7; the +6 delta is the gate.
3. **`MyTagsFeature.Delegate` gains `@CasePathable`** so Task 4's tests (`\.delegate.showGalleries`) compile.
4. **View sends use `withAnimation(.default) { _ = store.send(...) }`** in place of the deprecated `send(_:animation:)` (Task 6: Select, Done, the context menu's Select; Task 9 follows it). `.run` effects keep `await send(..., animation: .default)`.
5. **`selectedTagsChanged` takes a `SelectedTagsChange`** (`tagSetID`, `tagIDs`, `source`, `title`) in place of four parameters, for `function_parameter_count`.
6. **The Move success test asserts the cache once.** A received action is reduced when its effect sends it, while the assertion happens later at `receive`; the stubbed target read answers at once, so `moveTargetFetched` is reduced before `moveTagsDone` is asserted. The shared cache is compared against its live value, which already holds the target page, and the tracker resets after each assertion. `aMoveSendsTheSelectedTagsInThePagesOrderAndEndsSelectMode` therefore asserts, in the `moveTagsDone` step, the precomputed `cache.applying(answer).applying(target)` and receives `moveTargetFetched.success` with no closure. No reducer change.
7. **The select, move and delete cases live in `selectedTagsReducer`** (`MyTagsFeature+SelectedTags.swift`, which imports AppComponents and SwiftUI too for MemberImportVisibility). The domain's own `.ifLet(\.$deleteTagsDialog, ...)` is inside it (orchestrator option 2), see the finding below.
8. **The Delete tests' `makeStore` takes an extra `deleteTagsDialog` parameter** (the in-flight test starts with the dialog presented).
9. **Task 9's line-length fix.** The plan's comment text for `.tagSelectionChanged` was rewrapped to stay within 120 characters; the wording is unchanged.

## Finding for future changes to MyTagsFeature

A chain of seven `.ifLet` operators on `body`'s `CombineReducers` exceeded the Swift type-checker's limit (`the compiler is unable to type-check this expression in reasonable time`); six compile. Moving the `Reduce` closure into a separate property did not help. Keep `body` at six `.ifLet`s and scope any new presentation inside the domain sub-reducer (`selectedTagsReducer`), as `deleteTagsDialog` is.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None beyond the plan's threat model. Show Galleries sends the same search a Detail tag tap sends.

## Owner's device checks

Not done by the executor: the live site needs the owner's signed-in account. On iPhone and iPad (Settings as a sheet, and in compact width as a tab), in Account, My Tags:

1. Long-press a tag row: Select, a divider, Edit, Show Galleries, a divider, Remove, with their symbols (order since `9c1c0cf90`). Show Galleries opens Detail Search for the tag on the Settings stack (iPad: inside the sheet) with the galleries a tag tap in Detail finds; open one, its reader, then go back to My Tags. Edit opens Edit Tag; Remove removes at once.
2. The page is a List now (P-7): compare it with the previous build at Large, Accessibility 3 and Accessibility 5 (sections, footer, Default Color field, picker, swipe to remove).
3. Select (only with tags, before Add Tag): circles, no chevron, a tap toggles, the tag set section dimmed, the title Select Tags then N Tags Selected (inline), Select All then Deselect All, Done (checkmark), no back button and no swipe back; iPhone: the tab bar hides and the bottom bar shows Move and Delete; iPad sheet: the bar at the sheet's bottom, the window's tab bar stays. The bars at Accessibility 3 and 5.
4. Move: the menu headed Move to Tag Set lists the other sets with their counts (No tags for an empty one); after a move the set shows without the tags and select mode ends; choose the other set: the tags are there. Offline: Couldn't Move Tags on Move, select mode and the selection kept. During the request (J-8; a slow network shows it longest): no loading view, the title, the list and the selection stay, a tap on a row changes nothing, a progress view stands where Move was, and Select All, Done and Delete are disabled; Move is back when the site answers.
5. Delete: the confirmation's arrow points at Delete on iPad; its message names the count and the set; Delete Tags (Delete Tag for one) deletes; offline: Couldn't Delete Tags on Delete. During the request a progress view stands where Delete was, and Select All, Done and Move are disabled.
6. VoiceOver: a row's actions offer Show Galleries and Remove; in select mode a selected row reads Selected once and no "Edits the tag." hint; Move and Delete read their labels; during a request the progress view reads Move or Delete and the other controls read as dimmed.
7. After a move, look at a moved tag on a gallery's Detail: its My Tags symbol shows at once, in the target set's colour and state (G-1); with the device offline right after the move, the page shows no alert and stays on the set the tags left.
8. Withdrawn: Gallery Detail's tag chip menu no longer has Show Galleries (`e09011639`, see Follow-up).

## Follow-up (owner, 2026-11-29)

- J-9 withdrawn: Show Galleries is gone from Gallery Detail's tag chip menu and accessibility actions, because a tap on the chip already does the same; `my_tags.show_galleries` is back in SettingFeature's catalog with the same six values (`e09011639`, a revert of `590ee885e`).
- J-1 reordered: a My Tags row's context menu is Select, a divider, Edit and Show Galleries, a divider, then Remove (`9c1c0cf90`).

## Planner readings

P-1 to P-17, G-1 and G-2 were applied as the plan wrote them (G-2: no change). For the owner and the design session: P-2, P-3, P-7 (List instead of Form), P-10, P-11, P-15 (no loading view, progress view in the control's place), P-17 (Detail's menu item sends the tap's own action and analytics signal, which carries the namespace only) and G-2.

## Self-Check: PASSED

All ten commits found in `HEAD`'s history with `G` signatures; the files named above exist; the gates above printed their expected results.
