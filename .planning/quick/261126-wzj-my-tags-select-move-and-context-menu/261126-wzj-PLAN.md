---
phase: 261126-wzj-my-tags-select-move-and-context-menu
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - AppPackage/Sources/AppModels/Tags/MyTags.swift
  - AppPackage/Sources/AppModels/Gallery/GalleryState.swift
  - AppPackage/Sources/ParserFeature/Parser+MyTags.swift
  - AppPackage/Tests/ParserFeatureTests/Other/MyTagsParserTests.swift
  - AppPackage/Tests/AppModelsTests/MyTagsTests.swift
  - AppPackage/Sources/NetworkingFeature/Request+MyTags.swift
  - AppPackage/Sources/MyTagsClient/MyTagsClient.swift
  - AppPackage/Tests/NetworkingFeatureTests/MyTagsRequestTests.swift
  - AppPackage/Package.swift
  - AppPackage/Sources/SettingFeature/SettingPath.swift
  - AppPackage/Sources/SettingFeature/SettingReducer.swift
  - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
  - AppPackage/Sources/SettingFeature/SettingView.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Tests/SettingFeatureTests/SettingGalleryNavigationTests.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagRow.swift
  - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
  - AppPackage/Tests/SettingFeatureTests/MyTagsShowGalleriesTests.swift
  - AppPackage/Sources/Resources/ResourceStringSymbols.swift
  - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
  - AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsFeatureTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsSessionTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsSelectTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsInFlightTests.swift
  - AppPackage/Sources/DetailFeature/DetailView+Subviews.swift
autonomous: true
requirements: [J-0, J-1, J-2, J-3, J-4, J-5, J-6, J-7, J-8, J-9]

estimate:
  tokens: 310000
  raw_tokens: 310000
  tasks: 10
  confidence: low

must_haves:
  truths:
    - "A tag row's context menu offers Show Galleries (magnifyingglass), Edit (square.and.pencil, the app's Edit string), Select (checkmark.circle), a divider and Remove (trash, destructive, at once like the swipe); Show Galleries pushes Detail Search for the tag's `namespace:\"tag$\"` search, the one a tag tap in Detail makes, on the Settings stack, and a gallery opened there opens on the same stack (J-1)."
    - "Select (a text item before Add Tag, shown while the set has tags) and the context menu's Select start select mode: List selection in edit mode, selection circles, no chevron, a tap toggles, no swipe or context menu, the tag set section disabled, the title Select Tags or N Tags Selected, Select All or Deselect All leading, Done trailing, no back button; the tab bar hides and the bottom bar shows Move leading and Delete trailing, both disabled with nothing selected (J-2)."
    - "Each tag set's count is read from the picker's `Name (N)` and kept in memory only, never in the stored cache; the shown set counts its tags (J-0)."
    - "Move is a menu headed Move to Tag Set listing every other set with its count (No tags for none), disabled with one set; a choice posts the mass form with that set's id as the target; success shows the set without the tags and ends select mode, then the target set's page is read into the cache in the background (no loading view, the shown set unchanged; a failed read changes nothing, G-1); a reason or a failure keeps select mode and the selection and shows Couldn't Move Tags on Move (J-3, J-5)."
    - "Delete asks in a confirmation dialog on the Delete button (title hidden, the count and the set's name), then posts the mass form with target 0; success and failure as for Move, the alert Couldn't Delete Tags on Delete (J-4, J-5)."
    - "While a move or a delete is on its way the page stays in select mode with the title, the list and the selection unchanged and the rows taking no input; a progress view, read with the control's label, takes the place of Move or Delete, whichever started the request, and the other three controls are disabled, the reducer refusing each; one request at a time; no full-page loading view (J-6, J-8)."
    - "A tag chip's context menu in Gallery Detail leads with Show Galleries (magnifyingglass, the shared `my_tags.show_galleries` string), signed in and signed out, before Detail, the vote items, the divider and the My Tags item; it pushes what a tap on the chip pushes, Detail Search for `namespace:\"tag$\"` (inside Detail's sheet on iPad), and is one of the chip's accessibility actions (J-9)."
    - "The reducer, request, parser and model tests listed in the tasks pass in parallel; the 14 copy keys carry CONTEXT's values in all six locales (J-7, Copy)."
  artifacts:
    - path: "AppPackage/Sources/AppModels/Tags/MyTags.swift"
      provides: "The in-memory tag count of a set, the page's picker counts, and a tag's Detail search"
      contains: "public internal(set) var listedTagCount: Int?"
    - path: "AppPackage/Sources/ParserFeature/Parser+MyTags.swift"
      provides: "Every picker option's count"
      contains: "private static func tagSetOption(_ text: String) -> (name: String, tagCount: Int?)"
    - path: "AppPackage/Sources/NetworkingFeature/Request+MyTags.swift"
      provides: "The move of tags through the mass form"
      contains: "public struct MoveMyTagsRequest: Request"
    - path: "AppPackage/Sources/MyTagsClient/MyTagsClient.swift"
      provides: "moveTags in live, noop, unimplemented and failing"
      contains: "public var moveTags: @Sendable ("
    - path: "AppPackage/Sources/SettingFeature/SettingPath.swift"
      provides: "The gallery drill-down nested on the Settings stack"
      contains: "case gallery(GalleryPath.Body = GalleryPath.body)"
    - path: "AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift"
      provides: "Show Galleries, select mode, move and delete of the selected tags, and the request on its way"
      contains: "public var selectedTagsRequest: SelectedTagsRequest?"
    - path: "AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift"
      provides: "The context menu, List selection, the select-mode bars, Move menu and Delete dialog, and their progress views"
      contains: "List(selection: $store.selectedTagIDs.sending(\\.tagSelectionChanged))"
    - path: "AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"
      provides: "13 of the 14 copy keys (Show Galleries moves to the shared catalog in Task 10)"
      contains: "\"my_tags.delete_tags.message\" : {"
    - path: "AppPackage/Sources/Resources/Resources/Localizable.xcstrings"
      provides: "Show Galleries, shared by My Tags and Gallery Detail"
      contains: "\"my_tags.show_galleries\" : {"
    - path: "AppPackage/Sources/DetailFeature/DetailView+Subviews.swift"
      provides: "Show Galleries first in a tag chip's context menu and accessibility actions"
      contains: "Label(.RLocalizable.myTagsShowGalleries, systemSymbol: .magnifyingglass)"
  key_links:
    - from: "AppPackage/Sources/SettingFeature/SettingReducer+Body.swift"
      to: "AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift"
      via: "the showGalleries delegate pushes .gallery(.detailSearch) through present(_:_:)"
      pattern: "case \\.path\\(\\.element\\(id: _, action: \\.myTags\\(\\.delegate\\(\\.showGalleries\\(let keyword\\)\\)\\)\\)\\):"
    - from: "AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift"
      to: "AppPackage/Sources/SettingFeature/SettingPath.swift"
      via: "readingFlushEffects flushes a reader on top of the Settings stack"
      pattern: "state\\.settingState\\.path\\[id: id\\]\\?\\.readingFlushAction"
    - from: "AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift"
      to: "AppPackage/Sources/MyTagsClient/MyTagsClient.swift"
      via: "a move asks myTagsClient.moveTags, a delete myTagsClient.removeTags with the selection"
      pattern: "try await myTagsClient\\.moveTags\\(host, tagIDs, tagSet\\.id, targetTagSetID\\)"
    - from: "AppPackage/Sources/MyTagsClient/MyTagsClient.swift"
      to: "AppPackage/Sources/NetworkingFeature/Request+MyTags.swift"
      via: "live moveTags builds MoveMyTagsRequest"
      pattern: "MoveMyTagsRequest\\(host: host, tagSetID: tagSetID, tagIDs: tagIDs, targetTagSetID: targetTagSetID\\)"
    - from: "AppPackage/Sources/AppModels/Tags/MyTags.swift"
      to: "AppPackage/Sources/ParserFeature/Parser+MyTags.swift"
      via: "MyTags.applying(_:) takes page.tagCounts, which the parser reads from the picker"
      pattern: "tagSet\\.listedTagCount = page\\.tagCounts\\[id\\]"
    - from: "AppPackage/Sources/DetailFeature/DetailView+Subviews.swift"
      to: "AppPackage/Sources/DetailFeature/DetailReducer+Actions.swift"
      via: "Show Galleries and the chip's tap call showGalleries(_:), whose navigateSearchAction DetailView sends as .tagSearchTapped, which pushes Detail Search"
      pattern: "showGalleries\\(content\\)"
---

## Points for the orchestrator before execution

The plan follows CONTEXT's J-0 to J-7 and copy table. These readings are the planner's, each final for the executor
unless the orchestrator changes them; the ones marked **(confirm)** touch what the owner sees or a design question.

- **P-1 Task shape.** Ten green commits, domain first (counts and keyword, the move request), then Settings learning
  to host the gallery drill-down, then the page slices (Show Galleries, Edit and Remove, select mode, Move, Delete),
  then the owner's decisions of 2026-11-28: Task 9, Move's and Delete's progress view (J-8), last among the My Tags
  tasks, and Task 10, Show Galleries on Gallery Detail (J-9). Tasks 3 and 4 together are the first end-to-end slice.
- **P-2 Done and Edit (confirm).** No shared "Done" or "Edit" key exists. Done is the system's confirm button,
  `Button(role: .confirm)` in `.confirmationAction`, as Edit Tag, Post Comment and Quick Search use it (the design
  says "Done (confirm)"); it has no string key. Edit is QuickSearchFeature's `edit` key (Edit, Bearbeiten, 編集, 편집,
  编辑, 編輯), moved unchanged into the shared Resources catalog with an `RLocalizable.edit` forwarder, and Quick
  Search uses it from there.
- **P-3 Show Galleries on the Settings stack (confirm).** `SettingPath` nests the shared gallery drill-down as
  `.gallery(GalleryPath)`, as Home's and Search's stacks do, so Detail Search and every gallery it opens push on the
  Settings stack (in the Settings sheet on iPad). The gallery states are not `Sendable`, so `SettingPath.State` and
  `SettingReducer.State` drop their `Sendable` conformance, as `HomeReducer.State` and `SearchRootReducer.State` have
  none. SettingFeature gains a dependency on DetailFeature (no cycle), and the app's scene-phase reader flush learns
  the Settings stack.
- **P-4 The search.** `MyTag.searchKeyword` applies Detail's own rule, shared as `GalleryTag.searchKeyword(rawNamespace:
  text:)`: abbreviated namespace, the tag quoted when it holds a space, `$` inside, temp without its namespace. A name
  without a colon is a bare tag (temp).
- **P-5 Counts.** `MyTagsPage.tagCounts` holds every picker option's `(N)` by set id. `MyTagSet.listedTagCount`
  (in memory, out of `CodingKeys`, like `isDeletable`) is set by `MyTags.applying(_:)` on every set but the page's
  own; `tagCount` is `listedTagCount ?? tags.count`, so the shown set and a stored set count their tags.
- **P-6 The move request.** `MoveMyTagsRequest` shares a mass-form builder with `RemoveMyTagsRequest`, which bulk
  delete keeps using through `removeTags`. It keeps `fetch`'s four attempts, as the remove does: a replayed move of
  tags the set no longer holds moves nothing. That is the site's behaviour as assumed for the remove; the owner's
  device check cannot provoke a lost response, so it stays an assumption.
- **P-7 Select mode's basis (confirm).** State holds `isSelecting` and `selectedTagIDs`; the page's `Form` becomes
  `List(selection:)` with `.listStyle(.insetGrouped)` (a `Form` takes no selection) and edit mode from
  `.environment(\.editMode, .constant(...))`. Rows carry `.tag(tag.id)` only in select mode and are then plain rows
  (no button), so iPad's List selection never acts outside select mode. That the List looks as the Form did is an
  owner's device check.
- **P-8 Select mode ends where the list ends.** A read of every set, a failed read, and a write answered signed out
  end select mode; every page taken into the cache keeps only the selected tags the shown set still lists.
- **P-9 Select waits for a tag set change.** Select (toolbar and menu) is disabled, and refused, while a tag set
  create, rename or delete is on its way: its answer can switch the shown set under the selection.
- **P-10 Judging a move's or a delete's answer (confirm).** J-5 as written, plus: the answer must show the set the
  tags were sent from (a page of another set says nothing of them), as rename's answer is judged; otherwise the
  unknown error shows and the selection stays.
- **P-11 The bottom bar's controls (confirm, design).** Move is a `Menu` labelled `Label(.myTagsMove, systemSymbol:
  .folder)` whose title is the VoiceOver label; its menu is one `Section(.myTagsMoveTo)` of buttons, each the set's
  name with the count as a second line. Delete is a plain button labelled with the shared `delete` key and `trash`
  (no destructive tint; the dialog's action is destructive). `ToolbarSpacer(.flexible)` separates them.
- **P-12 VoiceOver.** The row's "Edits the tag." hint moves from `MyTagRow` to the non-select row; a selected row
  carries `.isSelected`; Show Galleries is an `accessibilityAction(named:)` (the design's custom action); Remove
  stays the swipe's custom action.
- **P-13 Title and bars.** In select mode the title display mode is `.inline` (the design), the back button and the
  tab bar are hidden; outside it nothing changes (`.automatic`).
- **P-14 `removeSwiped` becomes `removeTapped`.** The swipe and the context menu's Remove send it.
- **P-15 Task 9, the in-flight presentation: decided (owner, 2026-11-28; J-8).** No full-page loading view. The page
  stays in select mode with the title, the list and the selection unchanged, the rows take no input, a progress view
  read with the control's label takes the place of Move or Delete (whichever started the request), and the other
  three controls are disabled. The swap follows Edit Tag's confirm item: the control leaves while its own request is
  on its way and comes back with that request's failure alert, if any, so the alert stays on its control.
- **P-16 The request on its way names its control (Task 9).** `selectedTagsRequest` (`.move` or `.delete`) replaces
  the stored flag of Tasks 7 and 8, which stays as the computed `isChangingSelectedTags`; one stored value then says
  both that a request is on its way and which control shows the progress view. The move and delete tests change by
  that rename only. A selection change is refused meanwhile, and the select-mode rows carry `.selectionDisabled`.
- **P-17 Show Galleries on Detail (Task 10, confirm).** The menu item calls what the chip's tap calls, which sends
  `.tagSearchTapped`, so it pushes what a tap pushes and records the tap's `tagTapped(namespace:)` analytics signal; no
  new signal. The string moves unchanged from SettingFeature's catalog to the shared one with an
  `RLocalizable.myTagsShowGalleries` forwarder, as Detail's other My Tags strings are shared, and My Tags then uses the
  shared key.
- **G-1 Decided: option (b) (orchestrator decision, 2026-11-28; planned in Task 7).** Without it, after a move the
  cache's target set would lack the moved tags until the next full read (launch, sign-in, host change), so their My
  Tags symbol on Detail and in lists would be missing meanwhile. After a move succeeds, the target set's page is read
  into the cache in the background: no loading view, the shown set unchanged; a failed read shows no alert and changes
  nothing (the cache stays as it was until the next full read). Option (a), leaving it, was not taken.
- **G-2 Pull to refresh in select mode (design difference, open).** The design turns it off in select mode; Task 6
  keeps it, its selection pruned to what the answer still lists (P-8). The iOS 27.2 SDK offers no native switch for a
  live List's `refreshable` (only `refreshable(action:)`; `EnvironmentValues.refresh` is get-only). Reported to the
  orchestrator on 2026-11-28; Tasks 6 to 8 are not changed here.

CONTEXT and the design behaviour file disagree on copy (CONTEXT wins: `my_tags.selected_count`, `my_tags.move_to`,
`my_tags.delete_tags`, and `my_tags.no_tags` in place of a zero plural) and on pull to refresh in select mode (G-2,
open). The in-flight presentation is the owner's decision J-8 (Task 9).

<objective>
Give the native My Tags page the tags section of the site's /mytags page, exactly as CONTEXT's J-0 to J-7 and copy
table say: a tag row's context menu (Show Galleries, Edit, Select, Remove), select mode (Select All or Deselect All,
Done), Move of the selected tags to another tag set (each set with its tag count) and their bulk Delete after a
confirmation; then, by the owner's decisions of 2026-11-28 (CONTEXT J-8, J-9), Move's and Delete's progress view
while their request is on its way, and Show Galleries in Gallery Detail's tag menu. Ten signed commits on `develop`
(nothing pushed):

1. Tag counts and a tag's search in the model and parser (J-0, J-1).
2. `MoveMyTagsRequest` and `MyTagsClient.moveTags` (J-3).
3. Settings hosts the gallery drill-down (J-1).
4. Show Galleries from the context menu (J-1).
5. Edit and Remove in the context menu (J-1).
6. Select mode (J-2).
7. Move (J-3, J-5, J-6).
8. Delete (J-4, J-5, J-6).
9. Move's and Delete's progress view while their request is on its way (J-8, J-6).
10. Show Galleries in Gallery Detail's tag menu (J-9).

Every task carries its tests (J-7); Task 10 adds no reducer behaviour and runs the chip tap's existing tests.

Purpose: the native page offers what the site's tags form offers, so it can replace the site's /mytags page.
Output: ten signed `+08:00` commits; `261126-wzj-SUMMARY.md` (not committed) with the owner's device checks.
</objective>

<execution_context>
@$HOME/.claude/gsd-core/workflows/execute-plan.md
@$HOME/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@.planning/quick/261126-wzj-my-tags-select-move-and-context-menu/261126-wzj-CONTEXT.md
@.planning/STATE.md
@CLAUDE.md
@.swiftlint.yml

### Execution fidelity (applies to every step)

Follow this plan exactly. If anything cannot be done exactly as written (ambiguity, conflicting requirements, missing
information, unexpected repository state, an anchor below not found exactly once, a compiler error or lint rule that
forces a different shape, a test that fails, a gate that prints anything but its EXPECT value, a copy value that
differs from CONTEXT, a needed user-facing string the plan does not name, or any other deviation), stop immediately
and ask the orchestrator. Do not choose, invent or implement a solution on your own. The only latitude: wrapping a
line this plan gives when it would pass 120 columns, and the formatting of Swift the plan describes in prose, within
the lint rules (the identifiers, signatures, conditions, order of statements and comment wording are fixed). Comment
text in quotes is written as given.

Run Tasks 1 to 10 in order (Tasks 9 and 10 are the owner's decisions of 2026-11-28, CONTEXT J-8 and J-9). Stop after
Task 10's commit and the final verification, write the SUMMARY, and report.

### Precondition (check before Task 1; halt if any does not hold)

- `git rev-parse --abbrev-ref HEAD` prints `develop`, and `git merge-base --is-ancestor 1166d719a HEAD && echo ok`
  prints `ok`.
- `git status --short` prints nothing but paths under `.planning/quick/261126-wzj-my-tags-select-move-and-context-menu/`
  (or nothing).
- `grep -rnwE 'MoveMyTagsRequest|moveTags|listedTagCount|tagCounts|showGalleries|showGalleriesTapped|selectedTagIDs|isChangingSelectedTags|isSelecting|massFormFields' AppPackage/Sources AppPackage/Tests | wc -l`
  prints `0`.
- `grep -c 'case gallery' AppPackage/Sources/SettingFeature/SettingPath.swift` prints `0`;
  `grep -c '"edit" : {' AppPackage/Sources/Resources/Resources/Localizable.xcstrings` prints `0`;
  `grep -c '"edit": {' AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings` prints `1`.
- `xcrun simctl list devices | grep -c 19DB23C0-8C35-49C7-9A7D-5D99566BF092` prints `1`.
- `python3 -I Scripts/lint/app_storage_isolation.py check` prints `0 break(s) of the app-storage isolation rule.`
- Record `git rev-parse --short HEAD` as BASE in the SUMMARY.

### Where and how you work

- This checkout, branch `develop`. New commits go on top; no new branch, no worktree, no rebase, no pull, no amend,
  no push, nothing on GitHub, no bare `git stash`. Never commit this PLAN, the SUMMARY, STATE.md or anything under
  `.planning/` (the orchestrator commits planning artifacts).
- Read `AGENTS.local.md` before the first commit and follow it; never copy its content into any artifact.
- Read the root `.swiftlint.yml` before writing Swift. No `swiftlint:disable` of any kind, no rule changes, no
  `.serialized`. MemberImportVisibility is on: every file imports each module whose members it uses.
- Logs and scratch files go under `.capture/261126-wzj/` (gitignored). The SUMMARY carries no absolute home paths
  (write `$HOME/...`) and names no other local project.
- Code comments use the decision IDs (J-0 to J-7, P-n of this plan) and the quick task id, never agent names.
- The executor writes no copy: the 14 keys come from CONTEXT's table through S1, unchanged, and the Edit key moves
  unchanged.
- The Tag Set picker, the Enabled toggle, Default Color and the three tag set rows keep their code; Task 6 only wraps
  their section in `.disabled(store.isSelecting)`.
- `.scrollEdgeEffectStyle(.soft, for: .top)` stays on the page's `content` and on the browser sheet (2 lines in
  `MyTagsView.swift`).

### COMMIT (each of Tasks 1 to 10 ends with exactly one)

Stage only the task's own files by path (`git add <path> ...`, whole files, never `-A`, `-p` or `-U0` hunks), check
`git diff --cached --stat` lists exactly them, then `TZ=Asia/Shanghai git commit -m "<subject>"` with the subject the
task gives (no body, no attribution or co-author lines; every subject is under 50 characters). Verify
`git log -1 --format='%G? %aI %cI'` prints `G` and two `+08:00` instants; if signing fails, follow AGENTS.local.md,
then retry the same commit.

### BUILD, TEST and LINT (shared rules)

- Before every `xcodebuild` invocation, `pgrep -x xcodebuild; pgrep -x xctest` must print nothing. If either prints a
  pid, wait (poll every 30 s with `pgrep -x`, never `pgrep -f`) and never kill anything. One invocation at a time.
- BUILD (the app scheme), from the repository root:
  `mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/<log>.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'`
  passes when it prints `** BUILD SUCCEEDED **` and `grep -E ': warning: ' .capture/261126-wzj/<log>.log | sort -u`
  prints nothing.
- TEST on `EhPanda iPhone Air (phase19)`, from the repository root (fill the targets and the log name):
  `mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never <-only-testing:Target ...> 2>&1 | tee .capture/261126-wzj/<log>.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'`
  It passes when it prints `** TEST SUCCEEDED **`, `grep -cE "Test case '.*' failed" .capture/261126-wzj/<log>.log`
  prints `0`, and `grep -E ': warning: ' .capture/261126-wzj/<log>.log | sort -u` prints nothing. The per-case
  `Test case '<Suite>/<name>(<labels>)' passed on ...` lines are the evidence. A warning in a file this plan does not
  touch: stop and report it.
- LINT, from the repository root, on the task's trees:
  `SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet <trees>`
  must print nothing and exit 0.
- Known flake: if the only failure of the final full run is
  `FavoritesFeatureTests/LoginReturnObservationTests/cookieLoginTriggersReloadWithoutAViewCallback`, re-run
  `-only-testing:FavoritesFeatureTests` once; it must pass; record both runs.
- No test reaches the network: request tests use NetworkingFeatureTests' stubbed `URLProtocol` session; reducer tests
  replace `myTagsClient` (and, where a task says so, `galleryClient` and `analyticsClient` with `.noop`).
- Every new SettingFeatureTests file carries `@Suite(.isolatedAppStorage)` and imports TestingSupport; members are
  `@MainActor`, never the suite type. AppModels, Parser and Networking suites carry no trait.

### Settled facts (checked by the planner against the tree at 1166d719a; do not re-derive)

1. `MyTagSet` keeps its stored fields in a private `CodingKeys` (id, name, isEnabled, color, tags); `isDeletable` is
   in memory only. `MyTags.applying(_:)` rebuilds `tagSets` in the page's picker order, the page's own set from the
   page, the others from the cache. `MyTagsPage.init(tagSet:tagSetIDs:apiuid:apikey:message:)` is called by tests in
   AppModelsTests, SettingFeatureTests and DetailFeatureTests; a trailing defaulted parameter leaves them unchanged.
2. The parser reads the picker at `//div[@id='tagset_outer']//select`; the fixtures' options read `Tagset #1 (4)`,
   `Fixture Picks (1)` and (MyTagsTagSet3) `Fixture Holds (0)`; the tags form's target select is not inside
   `tagset_outer`. `MyTagsParserTests` compares two whole pages with `==`.
3. `RemoveMyTagsRequest(host:tagSetID:tagIDs:)` posts `usertag_action=mass`, one `modify_usertags[]` per id and
   `usertag_target=0` to `Defaults.URL.myTags(host:tagSetID:)` through `postMyTagsForm` with four attempts.
   `MyTagsClient` is built only in its own file (live, noop, unimplemented, failing).
4. `SettingPath` is a `@Reducer enum`; `present(_:_:)` in `SettingReducer+Body.swift` appends through
   `appendGuardingDuplicate` (route keys) and sends the element's `onPresentedAction`. `GalleryPath.State` and
   `DetailReducer.State` are `Equatable` only; `HomePath` nests `case gallery(GalleryPath.Body = GalleryPath.body)`
   and routes `GalleryNavigation.nextScreen(for:)`. `galleryDestination(_:)` is DetailFeature's public view builder.
   `GalleryInfoReducer.State(gallery:galleryDetail:)` has no `onPresentedAction`. `Gallery.preview` and
   `GalleryDetail.preview` exist in AppModels. SettingFeature does not depend on DetailFeature, and DetailFeature does
   not depend on SettingFeature.
5. `AppReducer.readingFlushEffects(_:)` sends each host stack's top `readingFlushAction`; its comment requires every
   new host of a reader to be registered there.
6. Detail's tag tap searches `GalleryTag.Content.serachKeyword(tag:)`: the namespace's abbreviation, else its raw
   value, else the raw namespace lowercased; `text$`, quoted when the text holds a space; a temp tag without the
   namespace. `TagNamespace.location` and `.temp` have no abbreviation.
7. No shared `done` or `edit` key exists (S1's facts). The shared catalog `AppPackage/Sources/Resources/Resources/
   Localizable.xcstrings` is not in canonical form; its `cancel` entry is in the expanded form. QuickSearchFeature's
   catalog holds `edit` (41 lines, not the last entry); `QuickSearchView.swift` uses it once,
   `Label(.edit, systemSymbol: .pencilCircle)`. `RLocalizable.delete` and `RLocalizable.cancel` exist.
8. `xcstringstool` generates, from S1's entries, `myTagsSelect`, `myTagsSelectTags`, `myTagsSelectedCount(count: Int)`,
   `myTagsSelectAll`, `myTagsDeselectAll`, `myTagsMove`, `myTagsMoveTo`, `myTagsDeleteTagsMessage(count: Int, _ arg2:
   String)`, `myTagsDeleteTags(count: Int)`, `myTagsNoTags`, `myTagsTagCount(count: Int)`, `myTagsMoveFailed`,
   `myTagsDeleteTagsFailed`, `myTagsShowGalleries`, and `edit` in the shared catalog. A non-positional `%@` beside
   `%#@count@` fails generation ("format specifiers are inconsistent"), so S1 writes `%2$@`. The compiled catalog
   renders `Delete 3 tags from “Set 1”?`, `Delete Tag`, `タグセット「Set 1」から3個のタグを削除しますか？`,
   `1 Tag aus dem Tag-Set „Set 1“ löschen?` (checked with Foundation). S1 was dry-run on copies committed task by task:
   the four batches add 41, 313, 313 and 339 lines to SettingFeature's catalog and delete none, and the Edit move adds
   41 lines to the shared catalog and deletes 41 from QuickSearchFeature's.
9. `MyTagsFeatureTests.swift` has 833 lines (34 tests); new reducer tests live in new files. Test counts at HEAD:
   `MyTagsParserTests` 10, AppModels `MyTagsTests` 15, `MyTagsRequestTests` 19.
10. `removeSwiped` appears 6 times: MyTagsFeature.swift (2), MyTagsView.swift (1), MyTagsFeatureTests.swift (2),
    MyTagsSessionTests.swift (1). MyTagEditorFeature has its own `removeTapped`, untouched.

### Shapes

#### S1: `.capture/261126-wzj/copy.py` (Task 4 creates it; Tasks 4 to 8 run it; never committed)

The whole file:

```python
"""Inserts or checks the copy keys of quick 261126-wzj, taken verbatim from CONTEXT's copy table, and moves the
existing Edit key into the shared catalog.

    python3 -I .capture/261126-wzj/copy.py insert <key> ...
    python3 -I .capture/261126-wzj/copy.py check <key> ...
    python3 -I .capture/261126-wzj/copy.py move-edit
    python3 -I .capture/261126-wzj/copy.py check-edit
    python3 -I .capture/261126-wzj/copy.py check-unchanged

Run from the repository root. `insert` writes each key into SettingFeature's catalog in Xcode's canonical form (keys
sorted, two-space indent, " : " separators, no trailing newline) and then checks it; `check` prints `ok` when the
catalog holds exactly CONTEXT's six values for every key given. A cell that starts with `other:` or `one:` is a COUNT
key: its outer value is `%#@count@`, its integer plural variable `count` (argument 1) holds each category's text with
`{count}` as `%arg`, and a `%@` in it is the set's name, argument 2 (`%2$@`). `move-edit` moves QuickSearchFeature's
`edit` entry, unchanged, into the shared Resources catalog directly above `cancel`, in that catalog's expanded form;
`check-edit` prints `ok` when it sits there and QuickSearchFeature's catalog no longer holds it. `check-unchanged`
prints `ok` when, against the last commit, the three catalogs keep every entry they had unchanged (QuickSearchFeature's
`edit` excepted, which moves) and gain no key but this task's copy keys and the moved `edit`.
"""
import json
import subprocess
import sys
from pathlib import Path

CONTEXT = Path(".planning/quick/261126-wzj-my-tags-select-move-and-context-menu/261126-wzj-CONTEXT.md")
CATALOG = Path("AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings")
SHARED = Path("AppPackage/Sources/Resources/Resources/Localizable.xcstrings")
QUICK_SEARCH = Path("AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings")
LOCALES = ["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"]
PLURAL_CATEGORIES = {"en": ["one", "other"], "de": ["one", "other"]}
KEYS = [
    "my_tags.select",
    "my_tags.select_tags",
    "my_tags.selected_count",
    "my_tags.select_all",
    "my_tags.deselect_all",
    "my_tags.move",
    "my_tags.move_to",
    "my_tags.delete_tags.message",
    "my_tags.delete_tags",
    "my_tags.no_tags",
    "my_tags.tag_count",
    "my_tags.move_failed",
    "my_tags.delete_tags_failed",
    "my_tags.show_galleries",
]


def canonical(catalog):
    return json.dumps(catalog, indent=2, ensure_ascii=False, separators=(",", " : "))


def copy_table():
    rows = {}
    for line in CONTEXT.read_text(encoding="utf-8").splitlines():
        if line.startswith("| `my_tags."):
            cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
            assert len(cells) == 1 + len(LOCALES), line
            rows[cells[0].strip("`")] = dict(zip(LOCALES, cells[1:]))
    assert sorted(rows) == sorted(KEYS), list(rows)
    return rows


def is_count(cell):
    return cell.startswith("one: ") or cell.startswith("other: ")


def plural(locale, cell):
    variations = {}
    for part in cell.split(" / "):
        category, _, text = part.partition(": ")
        assert category in ("one", "other") and text and text.strip() == text, (locale, cell)
        assert "{count}" in text or category == "one", (locale, cell)
        assert text.count("%@") <= 1 and "%" not in text.replace("%@", ""), (locale, cell)
        text = text.replace("{count}", "%arg").replace("%@", "%2$@")
        variations[category] = {"stringUnit": {"state": "translated", "value": text}}
    assert list(variations) == PLURAL_CATEGORIES.get(locale, ["other"]), (locale, cell)
    return {
        "stringUnit": {"state": "translated", "value": "%#@count@"},
        "substitutions": {
            "count": {
                "argNum": 1,
                "formatSpecifier": "lld",
                "variations": {"plural": variations},
            }
        },
    }


def entry(values):
    counts = [is_count(values[locale]) for locale in LOCALES]
    assert all(counts) or not any(counts), values
    localizations = {}
    for locale in sorted(values):
        cell = values[locale]
        if counts[0]:
            localizations[locale] = plural(locale, cell)
        else:
            assert "%" not in cell and "{" not in cell and cell.strip() == cell and cell, (locale, cell)
            localizations[locale] = {"stringUnit": {"state": "translated", "value": cell}}
    return {"extractionState": "manual", "localizations": localizations}


def load():
    text = CATALOG.read_text(encoding="utf-8")
    catalog = json.loads(text)
    assert canonical(catalog) == text, f"{CATALOG} is not in Xcode's canonical form"
    assert list(catalog["strings"]) == sorted(catalog["strings"]), f"{CATALOG} keys are not sorted"
    return catalog


def insert(keys):
    catalog = load()
    rows = copy_table()
    strings = dict(catalog["strings"])
    for key in keys:
        assert key in KEYS, key
        assert key not in strings, f"{key} is already in {CATALOG}"
        strings[key] = entry(rows[key])
    catalog["strings"] = {name: strings[name] for name in sorted(strings)}
    CATALOG.write_text(canonical(catalog), encoding="utf-8")
    check(keys)


def check(keys):
    strings = load()["strings"]
    rows = copy_table()
    for key in keys:
        assert key in KEYS, key
        assert strings[key] == entry(rows[key]), key
    print("ok")


def move_edit():
    quick_lines = QUICK_SEARCH.read_text(encoding="utf-8").split("\n")
    start = quick_lines.index('    "edit": {')
    end = quick_lines.index("    },", start)
    assert quick_lines[end + 1].startswith('    "'), "the edit entry is the catalog's last"
    moved = json.loads("{" + "\n".join(quick_lines[start:end]) + "}}")["edit"]
    shared_lines = SHARED.read_text(encoding="utf-8").split("\n")
    assert '    "edit" : {' not in shared_lines, f"{SHARED} already holds edit"
    anchor = shared_lines.index('    "cancel" : {')
    ordered = {"extractionState": moved["extractionState"], "localizations": dict(sorted(moved["localizations"].items()))}
    block = ('"edit" : ' + json.dumps(ordered, indent=2, ensure_ascii=False, separators=(",", " : ")) + ",").split("\n")
    shared_lines[anchor:anchor] = ["    " + line for line in block]
    del quick_lines[start:end + 1]
    SHARED.write_text("\n".join(shared_lines), encoding="utf-8")
    QUICK_SEARCH.write_text("\n".join(quick_lines), encoding="utf-8")
    check_edit(moved)


def check_edit(expected=None):
    shared = json.loads(SHARED.read_text(encoding="utf-8"))["strings"]
    quick = json.loads(QUICK_SEARCH.read_text(encoding="utf-8"))["strings"]
    assert "edit" not in quick, f"{QUICK_SEARCH} still holds edit"
    values = {locale: unit["stringUnit"]["value"] for locale, unit in shared["edit"]["localizations"].items()}
    assert values == {
        "de": "Bearbeiten", "en": "Edit", "ja": "編集", "ko": "편집", "zh-Hans": "编辑", "zh-Hant": "編輯"
    }, values
    assert expected is None or shared["edit"] == expected
    names = list(shared)
    assert names[names.index("edit") + 1] == "cancel", names
    print("ok")


def check_unchanged():
    allowed = set(KEYS) | {"edit"}
    for path in (CATALOG, SHARED, QUICK_SEARCH):
        committed = subprocess.run(["git", "show", f"HEAD:{path}"], check=True, capture_output=True, text=True)
        before = json.loads(committed.stdout)["strings"]
        after = json.loads(path.read_text(encoding="utf-8"))["strings"]
        for key, value in before.items():
            if key == "edit" and path == QUICK_SEARCH:
                continue
            assert after.get(key) == value, (str(path), key)
        assert set(after) - set(before) <= allowed, (str(path), sorted(set(after) - set(before)))
    print("ok")


if __name__ == "__main__":
    command, arguments = sys.argv[1], sys.argv[2:]
    if command == "move-edit":
        move_edit()
    elif command == "check-edit":
        check_edit()
    elif command == "check-unchanged":
        check_unchanged()
    else:
        {"insert": insert, "check": check}[command](arguments)
```

#### S2: shared test fixtures of the new SettingFeatureTests files (Tasks 6 to 8)

Each of `MyTagsSelectTests`, `MyTagsMoveTests` and `MyTagsDeleteTagsTests` declares, as `private static let` on the
suite: `refusal = "Sample refusal from the site"`; `glasses = MyTag(id: 101, name: "female:sample glasses", isWatched:
true, isHidden: false, color: nil, weight: 10)`; `beard = MyTag(id: 102, name: "male:sample beard", isWatched: false,
isHidden: true, color: nil, weight: 10)`; `series = MyTag(id: 103, name: "parody:sample series", isWatched: false,
isHidden: false, color: nil, weight: -20)`; `artist = MyTag(id: 201, name: "artist:sample artist", isWatched: false,
isHidden: false, color: nil, weight: 5)`; `set1 = MyTagSet(id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags:
[glasses, beard, series])`; `set2 = MyTagSet(id: 2, name: "Fixture Picks", isEnabled: false, color: nil, tags:
[artist])`; `set3 = MyTagSet(id: 3, name: "Fixture Holds", isEnabled: false, color: nil, tags: [])`. A `private static
func page(_ tagSet: MyTagSet, tagSetIDs: [Int] = [1, 2, 3], message: String? = nil, tagCounts: [Int: Int] = [:]) ->
MyTagsPage` returns `MyTagsPage(tagSet:tagSetIDs:apiuid: 1234567, apikey: "0123456789abcdef", message:tagCounts:)`.
A `@MainActor private func makeStore(myTags: MyTags = MyTags(tagSets: [set1, set2, set3], selectedTagSetID: 1),
isSelecting: Bool = false, selectedTagIDs: Set<Int> = [], isChangingSelectedTags: Bool = false (Tasks 7 and 8 only),
isChangingTagSets: Bool = false, client: (inout MyTagsClient) -> Void = { _ in }) -> TestStoreOf<MyTagsFeature>` starts
from `MyTagsClient.unimplemented`, applies `client`, builds `MyTagsFeature.State()` with `$user.withLock({ $0.myTags =
myTags })` and the given flags, and returns a `TestStore` with `$0.myTagsClient` set. Each file imports AppComponents
(when it names `AppAlertState`), AppModels, ComposableArchitecture, Foundation, MyTagsClient, Resources,
`@testable import SettingFeature`, Sharing, Testing, TestingSupport, in that sorted order, and opens with a comment
saying what it covers and that the sets are invented.

### Source coverage audit

| Source | Item | Plan |
|---|---|---|
| GOAL | the tags section of /mytags natively: context menu, select mode, move, bulk delete | Tasks 3 to 8 |
| CONTEXT | J-0 counts in memory, parser keeps N, model and parser tests | Task 1 (P-5) |
| CONTEXT | J-1 context menu, Show Galleries push on the Settings stack (iPad sheet) | Tasks 3, 4, 5 (P-2, P-3, P-4) |
| CONTEXT | J-2 select mode, toolbar and menu entry, bars, bottom toolbar | Tasks 6, 7, 8 (P-7, P-8, P-9, P-13) |
| CONTEXT | J-3 Move menu with counts, success, failure on Move | Tasks 2, 7 (P-6, P-11) |
| CONTEXT | J-4 Delete dialog on Delete, target 0, failure on Delete | Task 8 |
| CONTEXT | J-5 success detection, answer page into the cache, refusal keeps the selection | Tasks 7, 8 (P-10) |
| CONTEXT | J-6 one request at a time, four controls disabled | Tasks 7, 8, 9 (P-16) |
| CONTEXT | J-8 no loading view; progress view in the started control's place, rows take no input, the rest disabled | Task 9 (P-15, P-16) |
| CONTEXT | J-9 Show Galleries first in Detail's tag menu, every session, the tap's search, an accessibility action, shared string | Task 10 (P-17) |
| CONTEXT | J-7 reducer, request and push tests | Tasks 1 to 8 |
| CONTEXT | Copy: 14 keys verbatim, COUNT keys as `%#@count@`, Edit, Done and Cancel reused | Tasks 4 to 8 (S1, P-2) |
| CONTEXT | Rules: lint, Feature suffix, dialog placement, scroll edge, parallel tests, WHY, emptied actions, commits | every task |
| Design | VoiceOver: Show Galleries and Remove custom actions, Selected state, labelled Move and Delete | Tasks 4, 6, 7, 8 (P-12) |
| Design | While the site answers: progress view, rows without input, the other controls disabled | Task 9 (J-8) |
| Design | A delete answered signed out ends select mode and shows Log In, no alert | Tasks 8, 9 (test in Task 9) |
| Design | The Detail tag menu opens above a chip low on the screen | Task 10 (iOS places it; device check 8) |
| Design | Pull to refresh off in select mode | Not planned: G-2, reported to the orchestrator 2026-11-28 |
| Gap | target set's cached tags after a move | Task 7 (G-1, orchestrator decision: option b) |
</context>

<tasks>

<task type="auto" tdd="true">
  <name>Task 1: Tag counts and a tag's search in the model and parser (J-0, J-1)</name>
  <files>AppPackage/Sources/AppModels/Tags/MyTags.swift, AppPackage/Sources/AppModels/Gallery/GalleryState.swift, AppPackage/Sources/ParserFeature/Parser+MyTags.swift, AppPackage/Tests/ParserFeatureTests/Other/MyTagsParserTests.swift, AppPackage/Tests/AppModelsTests/MyTagsTests.swift</files>
  <read_first>AppPackage/Sources/AppModels/Tags/MyTags.swift, AppPackage/Sources/AppModels/Gallery/GalleryState.swift (lines 55 to 120), AppPackage/Sources/ParserFeature/Parser+MyTags.swift, AppPackage/Tests/ParserFeatureTests/Other/MyTagsParserTests.swift, AppPackage/Tests/AppModelsTests/MyTagsTests.swift</read_first>
  <behavior>
    - The fixtures' pages read `tagCounts` `[1: 4, 2: 1]` (MyTagsTagSet1 and 2) and `[1: 4, 2: 1, 3: 0]` (MyTagsTagSet3).
    - An option without ` (N)` keeps its whole text as the name and has no count entry.
    - `applying(page)` gives every other listed set the page's count (nil when none), the page's own set counts its tags; a stored set has no listed count and counts its tags; `listedTagCount` is never encoded.
    - `MyTag.searchKeyword` equals Detail's tag-tap search for the same namespace and text.
  </behavior>
  <action>
1. `GalleryState.swift`: inside `public struct GalleryTag`, directly below its `public var namespace: TagNamespace?`
   property, add `public static func searchKeyword(rawNamespace: String, text: String) -> String` with the doc comment
   "The search a tap on a tag in Detail makes: `namespace:tag$`, the namespace abbreviated where the site has an
   abbreviation, the tag quoted when it holds a space, and a temp tag without its namespace. My Tags' Show Galleries
   makes the same search (J-1 of quick 261126-wzj)." Its body is the three statements `GalleryTag.Content
   .serachKeyword(tag:)` has now, preceded by `let tagNamespace = TagNamespace(rawValue: rawNamespace)`, with every
   `tag.namespace` read as `tagNamespace` and `tag.rawNamespace.lowercased()` as `rawNamespace.lowercased()` (the
   `let keyword` and `let namespace` names stay). Replace the body of `serachKeyword(tag:)` with the single line
   returning `GalleryTag.searchKeyword(rawNamespace: tag.rawNamespace, text: text)`; its name stays.
2. `MyTags.swift`, `MyTag`: directly below the `kind` property add `public var searchKeyword: String` with the doc
   comment "The search a tap on the tag in Detail makes, for My Tags' Show Galleries (J-1 of quick 261126-wzj): the
   name split at its first colon, as `GalleryTag.Content.myTagsName` joins it. A name without a colon is a bare tag,
   which the site files under temp." Body: when `name.firstIndex(of: ":")` is nil, return
   `GalleryTag.searchKeyword(rawNamespace: TagNamespace.temp.rawValue, text: name)`; else pass the part before the
   colon as `rawNamespace` and the part after it as `text`.
3. `MyTags.swift`, `MyTagSet`: directly below `isDeletable` add `public internal(set) var listedTagCount: Int?` with the
   doc comment "How many tags the set holds as the picker of the page read last listed it (`Name (N)`, J-0 of quick
   261126-wzj), when that page showed another set; nil when the set's own page was read last, whose tags are then the
   count. A move adds tags to a set whose page has not been read since, which the Move menu's count must show." and a
   second paragraph "Never stored, as `isDeletable` is not: `CodingKeys` leaves it out, so a stored set keeps the
   shape it always had, and a set read back from storage counts its stored tags." Below it add
   `public var tagCount: Int { listedTagCount ?? tags.count }` with the doc comment "The set's tag count, as the Move
   menu shows it (J-0 of quick 261126-wzj): the count its picker listed, else its tags'." Change the `CodingKeys` doc
   comment to "The stored fields; `isDeletable` and `listedTagCount` are left out on purpose (see their notes)." The
   initializer is unchanged.
4. `MyTags.swift`, `MyTags.applying(_:)`: the closure returns `page.tagSet` for the page's own id; for any other id it
   takes the cached set (none: nil, as now), sets `listedTagCount = page.tagCounts[id]` on its copy and returns it.
   Append to the doc comment: "Every other set takes the tag count the page's picker lists for it, none when it lists
   none (J-0 of quick 261126-wzj)."
5. `MyTags.swift`, `MyTagsPage`: add `public let tagCounts: [Int: Int]` directly below `tagSetIDs`, doc "Every set's
   tag count as the page's picker lists it (`Name (N)`), by set id; a set listed without one has none (J-0 of quick
   261126-wzj)." The init gains a last parameter `tagCounts: [Int: Int] = [:]` and assigns it.
6. `Parser+MyTags.swift`: add `private static func tagSetOption(_ text: String) -> (name: String, tagCount: Int?)`
   with the doc comment "A picker option's text, `Name (N)`: the name and the tag count, or the whole text and no
   count when it has none (J-0 of quick 261126-wzj)."; it matches `text.wholeMatch(of: /(.*) \((\d+)\)/)` and returns
   `(String(match.output.1), Int(match.output.2))`, else `(text, nil)`. The selected set's `name:` becomes
   `tagSetOption(optionText).name`. Before the `return`, build `var tagCounts = [Int: Int]()` over
   `picker.xpath(".//option")`: an option with an `Int` `value`, a text trimmed of whitespace and newlines, and a
   `tagSetOption(text).tagCount` sets `tagCounts[id]`; any other option is skipped (`continue`). Pass
   `tagCounts: tagCounts` last to `MyTagsPage`. In the function's doc comment replace "each named with its tag count in
   parentheses, which is dropped" with "each named with its tag count in parentheses, which is dropped from the name
   and kept as the set's count (J-0 of quick 261126-wzj)".
7. `MyTagsParserTests.swift`: the two whole-page `==` tests pass `tagCounts: [1: 4, 2: 1]` and
   `tagCounts: [1: 4, 2: 1, 3: 0]`; `aColouredDisabledSetReadsItsColourAndState` adds
   `#expect(page.tagCounts == [1: 4, 2: 1])`. Add `anOptionWithoutACountKeepsItsNameAndListsNone` (comment "An option
   without its count keeps its whole text as the name and lists no count (J-0 of quick 261126-wzj)."): with
   `myTagsPage(replacing: "<option value=\"2\">Fixture Picks (1)</option>", with: "<option value=\"2\">Fixture
   Picks</option>")` it expects `tagCounts == [1: 4]`; with `myTagsPage(replacing: "<option value=\"1\"
   selected=\"selected\">Tagset #1 (4)</option>", with: "<option value=\"1\" selected=\"selected\">Tagset
   #1</option>")` it expects `tagSet.name == "Tagset #1"` and `tagCounts == [2: 1]`.
8. `AppModelsTests/MyTagsTests.swift`: the `page(_:tagSetIDs:)` helper gains `tagCounts: [Int: Int] = [:]` and passes
   it. Add `private static let beard = MyTag(id: 102, name: "male:sample beard", isWatched: false, isHidden: true,
   color: nil, weight: 10)`. Add three tests, each with a one-line comment naming J-0 or J-1 of quick 261126-wzj:
   - `aTagsSearchIsTheOneATapInDetailMakes(name:keyword:)` with `@Test(arguments: zip([...], [...]))` over the pairs
     `female:sample glasses` / `f:"sample glasses$"`, `parody:sample` / `p:sample$`, `location:sample place` /
     `location:"sample place$"`, `temp:sample note` / `"sample note$"`, `sample bare` / `"sample bare$"`,
     `other:re:sample` / `o:re:sample$`. It expects `MyTag(id: 1, name: name, isWatched: false, isHidden: false,
     color: nil, weight: 0).searchKeyword == keyword`, and, for a name with a colon, that it equals
     `GalleryTag.Content(rawNamespace:text:isVotedUp: false, isVotedDown: false).serachKeyword(tag:
     GalleryTag(rawNamespace:contents: []))` for the name's two parts.
   - `aPagesPickerCountsReachTheOtherSetsAndItsOwnSetCountsItsTags`: the cache holds `MyTagSet(id: 1, name:
     "Tagset #1", isEnabled: true, color: nil, tags: [Self.glasses])`, `MyTagSet(id: 2, name: "Fixture Picks",
     isEnabled: false, color: Self.green, tags: [Self.artist])` and `MyTagSet(id: 3, name: "Fixture Holds", isEnabled:
     false, color: nil, tags: [Self.beard])`, selected 1; before any page every `tagCount` is 1; applying a page of set
     1 emptied (`tags: []`) with `tagSetIDs: [1, 2, 3]` and `tagCounts: [1: 0, 2: 4]` gives `tagCount`s `[0, 4, 1]` and
     `listedTagCount`s `[nil, 4, nil]`; applying to that the same page with no counts gives `tagCount`s `[0, 1, 1]`.
   - `aSetsListedCountIsNeverStoredAndAStoredSetCountsItsTags`: the cache of sets 1 and 2 above, with a page of set 1
     (`tagSetIDs: [1, 2]`, `tagCounts: [2: 7]`) applied; its set 2 has `tagCount == 7`; that set's JSON keys sorted are
     `["color", "id", "isEnabled", "name", "tags"]`; decoded it has `listedTagCount == nil` and `tagCount == 1`.
   Extend the file's opening comment with "the tag counts the picker lists, kept in memory only, and a tag's search
   (quick 261126-wzj)".
  </action>
  <verify>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:AppModelsTests -only-testing:ParserFeatureTests -only-testing:NetworkingFeatureTests -only-testing:SettingFeatureTests -only-testing:DetailFeatureTests 2>&1 | tee .capture/261126-wzj/task1-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task1-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task1-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -oE "Test case 'MyTagsParserTests/[A-Za-z]+" .capture/261126-wzj/task1-tests.log | sort -u | wc -l | tr -d ' '   [HEAD=10 EXPECT==11]</automated>
    <automated>grep -oE "Test case 'MyTagsTests/[A-Za-z]+" .capture/261126-wzj/task1-tests.log | sort -u | wc -l | tr -d ' '   [HEAD=15 EXPECT==18]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/AppModels AppPackage/Sources/ParserFeature AppPackage/Tests/AppModelsTests AppPackage/Tests/ParserFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [HEAD: 0 break(s); EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>The parser keeps each option's count, the cache carries it in memory only, a tag's search matches Detail's; the five suites pass; committed as `tags: read each tag set's count from the picker`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Move tags through the site's mass form (J-3)</name>
  <files>AppPackage/Sources/NetworkingFeature/Request+MyTags.swift, AppPackage/Sources/MyTagsClient/MyTagsClient.swift, AppPackage/Tests/NetworkingFeatureTests/MyTagsRequestTests.swift</files>
  <read_first>AppPackage/Sources/NetworkingFeature/Request+MyTags.swift, AppPackage/Sources/MyTagsClient/MyTagsClient.swift, AppPackage/Tests/NetworkingFeatureTests/MyTagsRequestTests.swift (lines 150 to 180 and 440 to 515)</read_first>
  <behavior>
    - `MoveMyTagsRequest(host: .ehentai, tagSetID: 1, tagIDs: [101, 103], targetTagSetID: 2)` posts `usertag_action=mass&modify_usertags%5B%5D=101&modify_usertags%5B%5D=103&usertag_target=2`, form-encoded, to `https://e-hentai.org/mytags?tagset=1`, and answers the parsed page.
    - The remove's body is unchanged.
  </behavior>
  <action>
1. `Request+MyTags.swift`, the `extension Request` at the top: below `tagSetFormFields(...)` add
   `fileprivate func massFormFields(tagIDs: [Int], target: Int) -> [URLQueryItem]` with the doc comment "The tags
   form's mass action as the site's `do_usertags_mass` submits it: the action, one `modify_usertags[]` per tag in the
   given order, and the target, `0` to delete them or a tag set's id to move them there (J-3 of quick 261126-wzj)."
   It returns the three parts `RemoveMyTagsRequest.response()` builds now, the target as `String(target)`.
   `RemoveMyTagsRequest.response()` then builds `let fields = massFormFields(tagIDs: tagIDs, target: 0)`.
2. Directly below `RemoveMyTagsRequest`, add `public struct MoveMyTagsRequest: Request` with the doc comment "Moves tags
   from a tag set into another through the page's Move to action (J-3 of quick 261126-wzj): the mass form of the set
   they are in, posted to that set's page, with the other set's id as the target. Answers the page the site returns,
   the set the tags left." It has `public init(host: GalleryHost, tagSetID: Int, tagIDs: [Int], targetTagSetID: Int,
   urlSession: URLSession = .shared)`, the five `public let`s in that order, and `response()` posting
   `massFormFields(tagIDs: tagIDs, target: targetTagSetID)` to `Defaults.URL.myTags(host: host, tagSetID: tagSetID)`
   through `postMyTagsForm(fields, to: url, in: urlSession)` (default attempts, P-6).
3. The file's header comment: after "a remove of a tag the set no longer holds removes nothing," insert "a move of a
   tag the set no longer holds moves nothing (quick 261126-wzj)," (re-wrap the comment).
4. `MyTagsClient.swift`: directly below `removeTags` declare `public var moveTags: @Sendable (_ host: GalleryHost,
   _ tagIDs: [Int], _ tagSetID: Int, _ targetTagSetID: Int) async throws(AppError) -> MyTagsPage` with the doc comment
   "Moves tags from the set `tagSetID` into the set `targetTagSetID`; answers the page the site returned, the set they
   left (`MoveMyTagsRequest`)." Add `moveTags:` directly after `removeTags:` in `live` (`requestMoveTags`, a private
   static func below `requestRemoveTags` building `MoveMyTagsRequest(host: host, tagSetID: tagSetID, tagIDs: tagIDs,
   targetTagSetID: targetTagSetID).response()`), `noop` (throws `.notFound`), `unimplemented`
   (`"MyTagsClient.moveTags"`) and `failing` (throws `error`), each closure spelled as its neighbours are. In the type's
   doc comment, after "the create, the rename and the delete of a tag set," add "the move of tags (quick 261126-wzj),"
   in the list's flow (re-wrap).
5. `MyTagsRequestTests.swift`: directly below `aRemovePostsTheMassActionToTheSetsPageOnTheSelectedHost`, add
   `aMovePostsTheMassActionWithTheTargetSetToTheSetsPage` (comment "A move posts the mass form of the set the tags are
   in, with the other set's id as the target (J-3 of quick 261126-wzj).") shaped as that remove test: URL
   `https://e-hentai.org/mytags?tagset=1`, fixture `.myTagsTagSet1`, the request of the behavior above; it expects
   `answer.tagSet.id == 1`, the URL, `POST`, the content type and the body of the behavior.
  </action>
  <verify>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:NetworkingFeatureTests -only-testing:SettingFeatureTests -only-testing:DetailFeatureTests 2>&1 | tee .capture/261126-wzj/task2-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task2-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task2-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -oE "Test case 'MyTagsRequestTests/[A-Za-z]+" .capture/261126-wzj/task2-tests.log | sort -u | wc -l | tr -d ' '   [HEAD=19 EXPECT==20]</automated>
    <automated>grep -v '^\s*///' AppPackage/Sources/MyTagsClient/MyTagsClient.swift | grep -c 'moveTags'   [HEAD=0 EXPECT==6]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/NetworkingFeature AppPackage/Sources/MyTagsClient AppPackage/Tests/NetworkingFeatureTests   [EXPECT: no output, exit 0]</automated>
  </verify>
  <done>The move request and the client's `moveTags` exist in all four clients; the remove's body is unchanged; committed as `tags: add the move of tags to My Tags requests`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 3: Settings hosts the gallery drill-down (J-1)</name>
  <files>AppPackage/Package.swift, AppPackage/Sources/SettingFeature/SettingPath.swift, AppPackage/Sources/SettingFeature/SettingReducer.swift, AppPackage/Sources/SettingFeature/SettingReducer+Body.swift, AppPackage/Sources/SettingFeature/SettingView.swift, AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift, AppPackage/Tests/SettingFeatureTests/SettingGalleryNavigationTests.swift</files>
  <read_first>AppPackage/Sources/SettingFeature/SettingPath.swift, AppPackage/Sources/SettingFeature/SettingReducer+Body.swift, AppPackage/Sources/HomeFeature/HomePath.swift, AppPackage/Sources/HomeFeature/HomeReducer+Body.swift (lines 168 to 190), AppPackage/Sources/DetailFeature/GalleryNavigation.swift, AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift (lines 700 to 745)</read_first>
  <behavior>
    - A Detail on the Settings stack whose delegate asks for Gallery Info pushes `.gallery(.galleryInfo(...))` on the Settings stack; the same request again pushes nothing (route dedupe).
  </behavior>
  <action>
Per P-3.
1. `Package.swift`: in the `.target(module: .settingFeature, ...)` dependencies insert `.module(.detailFeature),`
   directly below `.module(.cookieClient),`; in `.testTarget(module: .settingFeatureTests, ...)` insert
   `.module(.detailFeature),` directly below its `.module(.cookieClient),`.
2. `SettingPath.swift`: add `public import DetailFeature` between the two imports. Add the last case
   `case gallery(GalleryPath.Body = GalleryPath.body)` with the comment "The gallery drill-down, nested as Home's and
   Search's stacks nest it: Detail Search opened from My Tags, and the galleries it opens (J-1 of quick
   261126-wzj)." Change `extension SettingPath.State: Equatable, Sendable {}` to `extension SettingPath.State:
   Equatable {}` with the comment "Not `Sendable`: the gallery drill-down's states are not, as on Home's and Search's
   stacks (P-3 of quick 261126-wzj)." In `routeKey` add `case .gallery(let state): return "gallery/\(state.routeKey)"`
   and append to the comment above it "A gallery screen carries its own identity, its route key." In
   `onPresentedAction` add `case .gallery(let screen): return screen.onPresentedAction.map({ .gallery($0) })`. Add
   `extension SettingPath.State` with `public var readingFlushAction: SettingPath.Action?` (doc "The scoped action that
   flushes the reader a gallery screen on this stack presents, if any (quick 261126-wzj).") returning
   `state.readingFlushAction.map({ .gallery($0) })` for `.gallery(let state)` and `nil` for every other case
   (`default`). Add `extension StackState where Element == SettingPath.State` with `func galleryDetailID(forGID gid:
   String) -> StackElementID?`, body and comment as `HomePath.swift`'s.
3. `SettingReducer.swift`: `public struct State: Equatable, Sendable {` becomes `public struct State: Equatable {`; add
   to the comment above the state's properties the sentence "Not `Sendable`: its stack holds the gallery drill-down,
   whose states are not (P-3 of quick 261126-wzj)."
4. `SettingReducer+Body.swift`: add `import DetailFeature` in sorted order. Directly below the `pushAppIcon` case add,
   in this order, with the comment "The gallery drill-down on this stack, as on Home's (quick 261126-wzj): a vote's
   answer goes to the detail's own copy of the comment, a comment action reads the detail again, and every other push
   follows `GalleryNavigation`.": the `commentVoted` case and the `performedCommentAction` case written as
   `HomeReducer+Body.swift`'s, with `state.path.galleryDetailID(forGID:)`; then
   `case let .path(.element(id: _, action: .gallery(galleryAction))):` which guards
   `GalleryNavigation.nextScreen(for: galleryAction)` (else `.none`) and returns `present(&state, .gallery(next))`.
5. `SettingView.swift`: add `import DetailFeature` in sorted order; in `destination(_:)` add the last case
   `case .gallery(let galleryStore):` rendering `galleryDestination(galleryStore)`.
6. `AppReducer.swift`, `readingFlushEffects(_:)`: directly below the SearchRoot block add a block with the comment
   "Settings nests the gallery stack under a `.gallery` element too: Detail Search opened from My Tags, and the
   galleries it opens (quick 261126-wzj)." that, for `state.settingState.path.ids.last` and its `readingFlushAction`,
   appends `.send(.setting(.path(.element(id: id, action: action))))`, shaped as the two blocks above it.
7. New `AppPackage/Tests/SettingFeatureTests/SettingGalleryNavigationTests.swift`, `@Suite(.isolatedAppStorage) struct
   SettingGalleryNavigationTests`, imports AppModels, ComposableArchitecture, DetailFeature, `@testable import
   SettingFeature`, Testing, TestingSupport; opening comment "The gallery drill-down on the Settings stack (quick
   261126-wzj). The gallery is the preview one." One `@MainActor @Test` `aGalleryScreenPushesItsNextScreenOnTheSettingsStack`:
   a `SettingReducer.State` whose path holds `.gallery(.detail(DetailReducer.State(gallery: .preview)))`, an exhaustive
   `TestStore(initialState:reducer: SettingReducer.init)`; sending that element
   `.gallery(.detail(.delegate(.pushGalleryInfo(gallery: .preview, galleryDetail: .preview))))` appends
   `.gallery(.galleryInfo(GalleryInfoReducer.State(gallery: .preview, galleryDetail: .preview)))`; sending it again
   changes nothing.
  </action>
  <verify>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/task3-build.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** BUILD SUCCEEDED **]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task3-build.log | sort -u   [EXPECT: no output]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests -only-testing:AppFeatureTests 2>&1 | tee .capture/261126-wzj/task3-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task3-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task3-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -c "Test case 'SettingGalleryNavigationTests/aGalleryScreenPushesItsNextScreenOnTheSettingsStack()' passed" .capture/261126-wzj/task3-tests.log   [EXPECT==1]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Sources/AppFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>The Settings stack hosts the gallery drill-down with its reader flush registered; committed as `settings: host the gallery drill-down`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 4: Show Galleries from a tag row's context menu (J-1)</name>
  <files>AppPackage/Package.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/SettingFeature/SettingReducer+Body.swift, AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings, AppPackage/Tests/SettingFeatureTests/MyTagsShowGalleriesTests.swift</files>
  <read_first>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Tests/SettingFeatureTests/MyTagsFeatureTests.swift (lines 290 to 320)</read_first>
  <behavior>
    - `.showGalleriesTapped(glasses)` sends `.delegate(.showGalleries(keyword: #"f:"sample glasses$""#))` and changes no state.
    - On the Settings stack that delegate pushes `.gallery(.detailSearch)` with that keyword, which then receives `.onPresented`.
  </behavior>
  <action>
1. Create S1 at `.capture/261126-wzj/copy.py` exactly as given; run `python3 -I .capture/261126-wzj/copy.py insert
   my_tags.show_galleries`.
2. `Package.swift`: in `.testTarget(module: .settingFeatureTests, ...)` insert `.module(.galleryClient),` directly
   below its `.module(.fileClient),`.
3. `MyTagsFeature.swift`: `Delegate` gains `case showGalleries(keyword: String)` with the comment "Show Galleries asks
   for Detail Search with the tag's search, which Settings pushes on its stack (J-1 of quick 261126-wzj)."; `Action`
   gains `case showGalleriesTapped(MyTag)` directly below `case tagTapped(MyTag)`; the reducer handles it directly
   below the `tagTapped` case, returning `.send(.delegate(.showGalleries(keyword: tag.searchKeyword)))`, with the
   comment "The search a tap on the tag in Detail makes (J-1 of quick 261126-wzj)." Add to the type's doc comment,
   after the paragraph that ends "a swipe removes the tag at once. ...", the paragraph "A tag row's context menu shows
   the tag's galleries: Detail Search for its `namespace:"tag$"` search, pushed on the Settings stack (J-1 of quick
   261126-wzj)."
4. `MyTagsView.swift`: on the tag row's `Button`, between `.swipeActions` and `.appAlert`, add `.contextMenu` with one
   `Button` (action `store.send(.showGalleriesTapped(tag))`, label `Label(.myTagsShowGalleries, systemSymbol:
   .magnifyingglass)`), then `.accessibilityAction(named: .myTagsShowGalleries)` sending the same action, with the
   comment "VoiceOver's custom action for Show Galleries (design section 21); Remove is the swipe's." Add to the view's
   doc comment "A row's context menu shows the tag's galleries (quick 261126-wzj)."
5. `SettingReducer+Body.swift`: directly below the `.myTags(.delegate(.pushLogin))` case add
   `case .path(.element(id: _, action: .myTags(.delegate(.showGalleries(let keyword))))):` returning
   `present(&state, .gallery(.detailSearch(.init(keyword: keyword))))`, with the comment "Show Galleries on My Tags
   pushes Detail Search for the tag on this stack, in the Settings sheet on iPad (J-1 of quick 261126-wzj)."
6. New `MyTagsShowGalleriesTests.swift` (`@Suite(.isolatedAppStorage) struct MyTagsShowGalleriesTests`; imports
   AnalyticsClient, AppModels, ComposableArchitecture, DetailFeature, GalleryClient, MyTagsClient, `@testable import
   SettingFeature`, Sharing, Testing, TestingSupport; opening comment "Show Galleries on the My Tags page (J-1 of quick
   261126-wzj): the tag's search and its push on the Settings stack. The tag is invented."). `glasses` as in S2. Tests:
   - `showGalleriesAsksForTheTagsSearch`: a `MyTagsFeature` store (unimplemented client); send
     `.showGalleriesTapped(Self.glasses)` with no state change; `await store.receive(\.delegate.showGalleries,
     #"f:"sample glasses$""#)`.
   - `settingsPushesDetailSearchForTheTagOnItsStack`: a `SettingReducer.State` whose path holds
     `.myTags(MyTagsFeature.State())`; store dependencies `analyticsClient = .noop`, `galleryClient = .noop`;
     `exhaustivity = .off`; send that element `.myTags(.showGalleriesTapped(Self.glasses))`; receive
     `\.path[id: myTagsID].myTags.delegate.showGalleries`; then the path has 2 elements and the last's
     `gallery?.detailSearch?.keyword` is `#"f:"sample glasses$""#`; receive `\.path[id: id].gallery.detailSearch.onPresented`;
     `await store.skipInFlightEffects(strict: false)`.
  </action>
  <verify>
    <automated>python3 -I .capture/261126-wzj/copy.py check my_tags.show_galleries   [EXPECT: ok]</automated>
    <automated>python3 -I .capture/261126-wzj/copy.py check-unchanged   [EXPECT: ok]</automated>
    <automated>git diff --numstat -- AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings   [HEAD: no output; EXPECT: "41	0	AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests 2>&1 | tee .capture/261126-wzj/task4-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task4-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task4-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -oE "Test case 'MyTagsShowGalleriesTests/[A-Za-z]+" .capture/261126-wzj/task4-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==2]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>A row's context menu and VoiceOver action open Detail Search for the tag on the Settings stack; committed as `settings: add Show Galleries to My Tags`.</done>
</task>

<task type="auto">
  <name>Task 5: Edit and Remove in the context menu (J-1)</name>
  <files>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Tests/SettingFeatureTests/MyTagsFeatureTests.swift, AppPackage/Tests/SettingFeatureTests/MyTagsSessionTests.swift, AppPackage/Sources/Resources/ResourceStringSymbols.swift, AppPackage/Sources/Resources/Resources/Localizable.xcstrings, AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings, AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift</files>
  <read_first>AppPackage/Sources/Resources/ResourceStringSymbols.swift (lines 1 to 30), AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift (lines 144 to 165)</read_first>
  <action>
Per P-2 and P-14.
1. Run `python3 -I .capture/261126-wzj/copy.py move-edit` (prints `ok`).
2. `ResourceStringSymbols.swift`: directly below the `cancel` forwarder (a blank line between, as the file's style)
   add `public static var edit: LocalizedStringResource { .edit }`.
3. `QuickSearchView.swift`: `Label(.edit, systemSymbol: .pencilCircle)` becomes
   `Label(.RLocalizable.edit, systemSymbol: .pencilCircle)`.
4. Rename the action `removeSwiped(MyTag)` to `removeTapped(MyTag)` at its 6 places (settled fact 10). Above the
   reducer's `case .removeTapped(let tag):` add the comment "The swipe's Remove and the context menu's, at once
   (D-05; J-1 of quick 261126-wzj)."
5. `MyTagsView.swift`, the row's `.contextMenu`: below Show Galleries add a `Button` sending `.tagTapped(tag)` labelled
   `Label(.RLocalizable.edit, systemSymbol: .squareAndPencil)`, then `Divider()`, then
   `Button(role: .destructive)` sending `.removeTapped(tag)` labelled `Label(.myTagsRemove, systemSymbol: .trash)`.
   The view's doc comment sentence of Task 4 becomes "A row's context menu shows the tag's galleries, edits the tag
   and removes it at once (quick 261126-wzj)."
6. `MyTagsFeature.swift`, the type's doc paragraph of Task 4 becomes "A tag row's context menu shows the tag's
   galleries, Detail Search for its `namespace:"tag$"` search pushed on the Settings stack, and edits or removes the
   tag as a tap and the swipe do (J-1 of quick 261126-wzj)."
  </action>
  <verify>
    <automated>python3 -I .capture/261126-wzj/copy.py check-edit   [EXPECT: ok]</automated>
    <automated>python3 -I .capture/261126-wzj/copy.py check-unchanged   [EXPECT: ok]</automated>
    <automated>git diff --numstat -- AppPackage/Sources/Resources/Resources/Localizable.xcstrings AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings   [HEAD: no output; EXPECT exactly two lines, "0	41	AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings" and "41	0	AppPackage/Sources/Resources/Resources/Localizable.xcstrings"]</automated>
    <automated>grep -rn 'removeSwiped' AppPackage/Sources AppPackage/Tests | wc -l | tr -d ' '   [HEAD=6 EXPECT==0]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/task5-build.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** BUILD SUCCEEDED **]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task5-build.log | sort -u   [EXPECT: no output]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests -only-testing:QuickSearchFeatureTests 2>&1 | tee .capture/261126-wzj/task5-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task5-tests.log   [EXPECT=0]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Sources/Resources AppPackage/Sources/QuickSearchFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
  </verify>
  <done>The context menu reads Show Galleries, Edit, a divider and Remove; Edit is the shared Edit key Quick Search also uses; committed as `settings: add Edit and Remove to tag menus`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 6: Select mode (J-2)</name>
  <files>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagRow.swift, AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings, AppPackage/Tests/SettingFeatureTests/MyTagsSelectTests.swift</files>
  <read_first>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagRow.swift, AppPackage/Tests/SettingFeatureTests/MyTagsRenameTests.swift (lines 220 to 284)</read_first>
  <behavior>
    - Select starts select mode with nothing selected; the menu's Select with its row selected; Done ends it with nothing selected.
    - A selection keeps only the shown set's tag ids; Select All selects every tag, Deselect All none.
    - Select is refused without tags or while a tag set change is on its way; outside select mode the selection actions change nothing.
    - A taken page drops selected ids it no longer lists; a read of every set or a failed read ends select mode.
  </behavior>
  <action>
Per J-2 and P-7 to P-9, P-12, P-13.
1. `python3 -I .capture/261126-wzj/copy.py insert my_tags.select my_tags.select_tags my_tags.selected_count
   my_tags.select_all my_tags.deselect_all`.
2. `MyTagsFeature.swift`, `State`, directly below `isChangingTagSets`:
   - `public var isSelecting = false`, doc "Select mode (J-2 of quick 261126-wzj): the tags section's rows show
     selection circles and toggle on a tap, the tag set section is disabled, and the bars show Select All or Deselect
     All, Done, Move and Delete."
   - `public var selectedTagIDs: Set<Int> = []`, doc "The selected tags in select mode; only ids of the shown set's
     tags, since every page taken into the cache drops the ones it no longer lists (P-8 of quick 261126-wzj)."
   Computed, below `isSessionExpired`: `selectedTags: [MyTag]` (the shown set's tags whose id is selected, in the
   page's order; doc "What Move and Delete send, in the page's order (J-3, J-4 of quick 261126-wzj)."),
   `areAllTagsSelected: Bool` (false when the shown set has no tags, else `selectedTagIDs.count` equals its tag count;
   doc "Every tag of the shown set is selected, so the leading item reads Deselect All (J-2)."), and
   `canStartSelecting: Bool` (`!isChangingTagSets && selectedTagSet?.tags.isEmpty == false`; doc "Select needs tags,
   and no tag set create, rename or delete on its way, whose answer can switch the shown set (P-9 of quick
   261126-wzj).").
3. `Action`, directly below `case deleteTagSetDone(...)`: `selectTapped`, `selectTagTapped(MyTag)`,
   `tagSelectionChanged(Set<Int>)`, `selectAllTapped`, `deselectAllTapped`, `selectDoneTapped`.
4. Reducer cases, directly above `case .destination(.presented(.editor(.delegate(.removed)))):`, with the comments
   given:
   - `.selectTapped` ("Select starts select mode with nothing selected (J-2)."): guard `!state.isSelecting`,
     `state.canStartSelecting`; set `isSelecting = true`, `selectedTagIDs = []`.
   - `.selectTagTapped(let tag)` ("The context menu's Select starts select mode with its row selected (J-2)."): guard
     `!state.isSelecting`, `state.canStartSelecting`, the shown set holds `tag.id`; set `isSelecting = true`,
     `selectedTagIDs = [tag.id]`.
   - `.tagSelectionChanged(let tagIDs)` ("The list's selection, kept to the shown set's tags (P-8)."): guard
     `state.isSelecting`; `selectedTagIDs = tagIDs.intersection(<the shown set's tag ids>)`.
   - `.selectAllTapped` / `.deselectAllTapped` ("Select All and Deselect All (J-2)."): guard `state.isSelecting`; every
     shown tag's id, or `[]`.
   - `.selectDoneTapped` ("Done ends select mode (J-2)."): guard `state.isSelecting`; `endSelecting(&state)`.
5. Helpers: `private func endSelecting(_ state: inout State)` (doc "Ends select mode with nothing selected (J-2 of
   quick 261126-wzj).") sets `isSelecting = false` and `selectedTagIDs = []`. `take(_:into:)` ends with
   `state.selectedTagIDs.formIntersection(...)` over the shown set's tag ids after the cache update, comment "The
   selection names rows the page shows: a tag the answer no longer lists leaves it (P-8 of quick 261126-wzj)."
   `endSelecting(&state)` is also called: first in `.fetchMyTags` (comment "Every set is read again behind the loading
   view, so select mode ends (P-8 of quick 261126-wzj)."), in the shared `.fetchMyTagsDone(.failure)` /
   `.fetchTagSetDone(.failure)` case, and in `presentFailure`'s `loginRequired` branch before setting the state.
6. The type's doc comment gains the paragraph "Select, in the toolbar while the set has tags, and the context menu's
   Select start select mode (J-2 of quick 261126-wzj): List selection in edit mode, the tag set section disabled, Select
   All or Deselect All and Done in the bar. It ends with Done and wherever the list ends (P-8)."
7. `MyTagRow.swift`: remove `.accessibilityHint(.myTagsRowHint)`; the doc comment's last sentence becomes "One
   VoiceOver element: the tag, its state, its weight and its colour; the page adds the hint, or in select mode the
   selected state (P-12 of quick 261126-wzj)."
8. `MyTagsView.swift`:
   - `Form {` becomes `List(selection: $store.selectedTagIDs.sending(\.tagSelectionChanged)) {`; after the List add
     `.listStyle(.insetGrouped)` and `.environment(\.editMode, .constant(store.isSelecting ? .active : .inactive))`
     (both before `.refreshable`), with the comment "A List, not a Form, which takes no selection; edit mode is select
     mode's own (P-7 of quick 261126-wzj)." Rename `form(_:)` to `list(_:)` and its caller.
   - The tag set `Section` gains `.disabled(store.isSelecting)` with the comment "Its controls would drop the selection
     (J-2)."
   - The `ForEach` body calls a new `@ContentBuilder private func tagRow(_ tag: MyTag, in tagSet: MyTagSet) -> some
     View`. In select mode it is `MyTagRow(tag:tagSetColor:)` with `.accessibilityAddTraits(store.selectedTagIDs
     .contains(tag.id) ? .isSelected : [])`, `.appAlert(alert(for: .tag(tag.id)))` and, last, `.tag(tag.id)`, with the
     comment "A plain row: edit mode selects it on a tap, and only here is it tagged, so List selection never acts
     outside select mode (P-7). A remove still on its way shows its alert here." Otherwise it is today's `Button` row,
     its label `MyTagRow(...).accessibilityHint(.myTagsRowHint).withArrow()`, with its `.foregroundStyle`,
     `.swipeActions`, `.contextMenu` (Select added between Edit and the divider: `Button` sending
     `.selectTagTapped(tag)` with animation `.default`, labelled `Label(.myTagsSelect, systemSymbol: .checkmarkCircle)`,
     `.disabled(store.isChangingTagSets)`), `.accessibilityAction` and `.appAlert` as now.
   - `toolbar()` becomes `@ToolbarContentBuilder`. In select mode: `ToolbarItem(placement: .topBarLeading)` holding
     `Button(store.areAllTagsSelected ? .myTagsDeselectAll : .myTagsSelectAll)` sending `.deselectAllTapped` or
     `.selectAllTapped` likewise, and `ToolbarItem(placement: .confirmationAction)` holding `Button(role: .confirm)`
     sending `.selectDoneTapped` with animation `.default` (comment "Done, the system's confirm button (P-2)."). Else:
     when `showsSelect`, `ToolbarItem(placement: .primaryAction)` holding `Button(.myTagsSelect)` sending
     `.selectTapped` with animation `.default`, `.disabled(store.isChangingTagSets)`; then the Add Tag item as now.
     `private var showsSelect: Bool` is `didLogin && store.loadingState == .idle && store.selectedTagSet?.tags.isEmpty
     == false` (doc "Select shows while the set has tags (J-2).").
   - `body`: `.navigationTitle(.myTags)` becomes `.navigationTitle(title)`; add after it
     `.toolbarTitleDisplayMode(store.isSelecting ? .inline : .automatic)`; directly below `.toolbar(content: toolbar)`
     add `.toolbar(store.isSelecting ? .hidden : .automatic, for: .tabBar)` and
     `.navigationBarBackButtonHidden(store.isSelecting)`, comment "Select mode hides the tab bar and the back button
     and takes the inline title (J-2, P-13 of quick 261126-wzj)." `private var title: LocalizedStringResource` is
     `.myTags` outside select mode, `.myTagsSelectTags` with nothing selected, else
     `.myTagsSelectedCount(count: store.selectedTagIDs.count)`.
   - The view's doc comment gains "Select starts select mode (quick 261126-wzj)."
9. New `MyTagsSelectTests.swift` (S2; opening comment "Select mode on the My Tags page (J-2 of quick 261126-wzj):
   entering and leaving it, toggling, Select All and Deselect All, and what ends it. The sets are invented."). Eight
   `@MainActor @Test`s, exhaustive stores, each asserting every state change:
   - `selectStartsSelectModeWithNothingSelectedAndDoneEndsIt`: `.selectTapped` sets `isSelecting`;
     `.tagSelectionChanged([101])` sets `[101]`; `.selectDoneTapped` clears both.
   - `theContextMenusSelectStartsSelectModeWithItsRowSelected`: `.selectTagTapped(Self.beard)` sets `isSelecting` and
     `[102]`.
   - `aTapTogglesARowAndOnlyTheShownSetsTagsAreSelected`: from select mode, `[101, 102, 201, 999]` gives `[101, 102]`,
     then `[102]` gives `[102]`.
   - `selectAllSelectsEveryTagAndDeselectAllNone`: `.selectAllTapped` gives `[101, 102, 103]` and
     `areAllTagsSelected`; `.deselectAllTapped` gives `[]` and not `areAllTagsSelected`.
   - `selectWaitsForTagsAndForNoTagSetChange`: with set 3 shown (`selectedTagSetID: 3`) `.selectTapped` changes
     nothing; with `isChangingTagSets: true` `.selectTapped` and `.selectTagTapped(Self.glasses)` change nothing.
   - `outsideSelectModeTheSelectionActionsChangeNothing`: `.tagSelectionChanged([101])`, `.selectAllTapped`,
     `.deselectAllTapped`, `.selectDoneTapped` change nothing.
   - `anAnswerPageKeepsOnlyTheSelectedTagsItStillLists`: in select mode with `[101, 102]`, `.refresh` with
     `fetchTagSet` answering `page(set1 without beard)`: `fetchTagSetDone` sets the credentials, the cache
     (`applying`) and `selectedTagIDs = [101]`; `isSelecting` stays.
   - `aReadOfEverySetOrAFailedReadEndsSelectMode`: in select mode with `[101]`, `.fetchMyTags` sets `loadingState =
     .loading` and ends select mode, and its failure (`.networkingFailed`) sets `.failed(.networkingFailed)`; in a second
     store, `.refresh` failing with `.networkingFailed` sets `.failed(.networkingFailed)` and ends select mode.
  </action>
  <verify>
    <automated>python3 -I .capture/261126-wzj/copy.py check my_tags.select my_tags.select_tags my_tags.selected_count my_tags.select_all my_tags.deselect_all   [EXPECT: ok]</automated>
    <automated>python3 -I .capture/261126-wzj/copy.py check-unchanged   [EXPECT: ok]</automated>
    <automated>git diff --numstat -- AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings   [HEAD: no output; EXPECT: "313	0	AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/task6-build.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** BUILD SUCCEEDED **]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task6-build.log | sort -u   [EXPECT: no output]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests 2>&1 | tee .capture/261126-wzj/task6-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task6-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task6-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -oE "Test case 'MyTagsSelectTests/[A-Za-z]+" .capture/261126-wzj/task6-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==8]</automated>
    <automated>grep -c 'scrollEdgeEffectStyle(.soft, for: .top)' AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift   [HEAD=2 EXPECT==2; GUARD MUTATION: CLAUDE.md scroll-edge policy, the List swap must keep both lines]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>Select mode works from the toolbar and the menu with Select All, Deselect All and Done; committed as `settings: add select mode to My Tags`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 7: Move the selected tags (J-3, J-5, J-6)</name>
  <files>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings, AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift</files>
  <read_first>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift</read_first>
  <behavior>
    - Move sends the selected ids in the page's order from the shown set to the chosen other set; success (no reason, the sent set shown, none of the ids listed) takes the page and ends select mode.
    - A reason, an answer that does not show that, or a failure keeps select mode and the selection and shows `my_tags.move_failed` on Move; signed out shows Log In and ends select mode.
    - While a move is on its way, Move, Select All, Deselect All and Done are refused; Move needs a selection and another set.
    - After a successful move the target set's page is read in the background and taken into the cache, the shown set and the loading state unchanged; a failed background read changes nothing; a refused or failed move reads nothing (G-1).
  </behavior>
  <action>
Per J-3, J-5, J-6, P-10, P-11, G-1.
1. `python3 -I .capture/261126-wzj/copy.py insert my_tags.move my_tags.move_to my_tags.no_tags my_tags.tag_count
   my_tags.move_failed`.
2. `MyTagsFeature.swift`: `CancelID` gains `case moveTargetFetch` as its last case. `AlertSource` gains
   `case moveTags` ("Move, whose move was refused or failed (J-3 of quick 261126-wzj)."). `State`, below
   `selectedTagIDs`: `public var isChangingSelectedTags = false`, doc "A move or a
   delete of the selected tags is on its way (J-6 of quick 261126-wzj): Move, Delete, Select All, Deselect All and Done
   are disabled, and the reducer refuses each, until the site answers, one such request at a time. Select mode and the
   selection stay meanwhile, so the failure alert has its control to show on (J-3, J-4)." Computed:
   `moveTargets: [MyTagSet]` (every cached set but the shown one, in the picker's order; doc "The sets the Move menu
   lists, each with its tag count (J-3, J-0 of quick 261126-wzj).") and `canMoveTags: Bool` (`isSelecting &&
   !selectedTagIDs.isEmpty && !moveTargets.isEmpty && !isChangingSelectedTags`; doc "Move needs select mode, a
   selection, another set and no move or delete on its way (J-3, J-6).").
3. `Action`, below `selectDoneTapped`: `moveTagsTapped(toTagSetID: Int)`, `moveTagsDone(tagSetID: Int,
   targetTagSetID: Int, tagIDs: [Int], result: Result<MyTagsPage, AppError>)` and
   `moveTargetFetched(Result<MyTagsPage, AppError>)`.
4. `.selectAllTapped`, `.deselectAllTapped` and `.selectDoneTapped` also guard `!state.isChangingSelectedTags`.
5. Reducer cases below the select cases:
   - `.moveTagsTapped(let targetTagSetID)` (comment "Only to another set the Move menu lists, with tags selected, and
     not while a move or a delete is on its way (J-3, J-6). The tags go in the page's order, from the shown set's
     page."): guard `state.canMoveTags`, `let tagSet = state.selectedTagSet`, `state.moveTargets` holds
     `targetTagSetID`; `let tagIDs = state.selectedTags.map(\.id)`; `isChangingSelectedTags = true`; run
     `try await myTagsClient.moveTags(host, tagIDs, tagSet.id, targetTagSetID)` in `Result.Swift::init` as the other
     writes do, then `await send(.moveTagsDone(tagSetID: tagSet.id, targetTagSetID: targetTagSetID, tagIDs: tagIDs,
     result: result), animation: .default)` (comment "The rows leave with the list's animation.").
   - `.moveTagsDone(let tagSetID, let targetTagSetID, let tagIDs, .success(let page))` returns
     `selectedTagsChanged(&state, page: page, tagSetID: tagSetID, tagIDs: tagIDs, source: .moveTags, title:
     .myTagsMoveFailed, followUp: fetchMoveTarget(targetTagSetID, host: state.setting.galleryHost))`.
   - `.moveTagsDone(_, _, _, .failure(let error))`: `isChangingSelectedTags = false`; return `presentFailure(&state,
     .moveTags, title: .myTagsMoveFailed, error: error)`.
   - `.moveTargetFetched(.success(let page))` (comment "The target set's page, read after a move took, so the cache
     holds the moved tags there too, for their My Tags symbol (G-1 of quick 261126-wzj). It never changes the shown
     set: the page shows the set the tags left."): `take(page, into: &state)`; `.none`.
   - `.moveTargetFetched(.failure)` (comment "A failed background read changes nothing: no loading view, no alert, no
     Log In; the cache keeps the target set as it was until the next full read (G-1)."): `.none`.
6. Helper `private func selectedTagsChanged(_ state: inout State, page: MyTagsPage, tagSetID: Int, tagIDs: [Int],
   source: AlertSource, title: LocalizedStringResource, followUp: Effect<Action> = .none) -> Effect<Action>`, doc "A
   move's or a delete's answer (J-5 of quick 261126-wzj), taken into the cache first: the tags left the set when the
   page gives no reason, shows the set they were sent from, and lists none of them (P-10). Select mode then ends (J-3,
   J-4) and `followUp` runs, a move's read of its target set (G-1); otherwise select mode and the selection stay and
   the alert shows on the control that sent them." Body: `isChangingSelectedTags = false`; `take(page, into: &state)`;
   a `page.message` presents it (`presentAlert(&state, source, title: title, message:)`); a page whose `tagSet.id` is
   not `tagSetID` or that lists any of `tagIDs` presents `AppError.unknown.alertText`, with the comment "Neither gone
   nor a reason: as with a create whose answer lists no new set, all the app knows is that the site did not do it.";
   else `endSelecting(&state)` and `followUp`. (Task 8's call keeps the default.)
   Helper `private func fetchMoveTarget(_ tagSetID: Int, host: GalleryHost) -> Effect<Action>`, doc "Reads the set
   `tagSetID`'s page after a move into it took (G-1 of quick 261126-wzj), behind no loading view, in place of any such
   read still on its way, so the last move's answer wins. It has its own cancel id: a pull to refresh or a switch of
   set must not cancel it, nor it them." Body: `.run` calling `myTagsClient.fetchTagSet(host, tagSetID)` in
   `Result.Swift::init` and sending `.moveTargetFetched(result)`, then
   `.cancellable(id: CancelID.moveTargetFetch, cancelInFlight: true)`, shaped as `fetchTagSet(_:host:)`.
7. The type's doc comment gains "Move sends the selected tags to another set from its menu, each set listed with its
   tag count (J-3 of quick 261126-wzj); select mode ends when the site's answer shows them gone (J-5), and the target
   set's page is then read into the cache in the background, a failed read changing nothing (G-1)."
8. `MyTagsView.swift`: in select mode the toolbar adds `ToolbarItem(placement: .bottomBar)` holding `moveMenu`, and
   the Select All or Deselect All button and Done gain `.disabled(store.isChangingSelectedTags)` (comment "J-6."). New
   `private var moveMenu: some View`: `Menu` whose content is `Section(.myTagsMoveTo)` with a `ForEach(store.moveTargets)`
   of `Button`s sending `.moveTagsTapped(toTagSetID: tagSet.id)`, each label `Text(tagSet.name)` then
   `Text(tagSet.tagCount == 0 ? .myTagsNoTags : .myTagsTagCount(count: tagSet.tagCount))`; its label
   `Label(.myTagsMove, systemSymbol: .folder)`; then `.disabled(!store.canMoveTags)` and
   `.appAlert(alert(for: .moveTags))` with the comment "On the control whose move failed (AGENTS.md dialog placement);
   the bar stays in select mode, so it does (J-3)."
9. New `MyTagsMoveTests.swift` (S2; opening comment "Move on the My Tags page (J-3, J-5, J-6 of quick 261126-wzj),
   and the read of the target set after it (G-1). The sets are invented."). Nine `@MainActor @Test`s, exhaustive
   unless stated. Only the two success tests stub `fetchTagSet`; in the others it stays unimplemented, so a background
   read after a refused or failed move fails the test:
   - `moveWaitsForASelectionAndAnotherSet`: in select mode with nothing selected `canMoveTags` is false and
     `.moveTagsTapped(toTagSetID: 2)` changes nothing; with `[101]` it is true, and `.moveTagsTapped(toTagSetID: 1)`
     and `(toTagSetID: 9)` change nothing; with the cache `MyTags(tagSets: [Self.set1], selectedTagSetID: 1)` and
     `[101]` it is false.
   - `theMoveMenuListsEveryOtherSetWithTheCountItsPickerListed`: `moveTargets.map(\.id) == [2, 3]` and their
     `tagCount`s `[1, 0]`; `.refresh` answering `page(Self.set1, tagCounts: [1: 3, 2: 6, 3: 2])` (credentials and cache
     asserted); then the `tagCount`s are `[6, 2]`.
   - `aMoveSendsTheSelectedTagsInThePagesOrderAndEndsSelectMode`: in select mode with `[103, 101]`, the client records
     its arguments and answers `page(<set1 holding beard only>, tagCounts: [1: 1, 2: 3])`; `.moveTagsTapped(toTagSetID:
     2)` sets `isChangingSelectedTags`; the recorded call's host is `store.state.setting.galleryHost`, its ids
     `[101, 103]`, from 1, to 2; `moveTagsDone` sets the credentials, the cache, `isChangingSelectedTags = false`,
     `isSelecting = false`, `selectedTagIDs = []`. The client's `fetchTagSet` records its arguments and answers the
     target page `page(<set2 holding artist, glasses and series>, tagCounts: [1: 1, 2: 3, 3: 0])`; the store then
     receives `moveTargetFetched` (success), which sets the cache (`applying` the target page; the credentials are the
     same); the recorded read is set 2 on `store.state.setting.galleryHost`; afterwards `store.state.selectedTagSetID ==
     1`, `store.state.loadingState == .idle`, and the cached set 2 holds 201, 101 and 103.
   - `aFailedReadOfTheTargetSetAfterAMoveChangesNothing`: as the success test, but `fetchTagSet` throws
     `.networkingFailed`; after `moveTagsDone` the store receives `moveTargetFetched` (failure) with no state change:
     no alert, `loadingState` `.idle`, the shown set 1, and the cache as the move's answer left it.
   - `aRefusedMoveKeepsSelectModeAndShowsTheReasonOnMove`: the answer is `page(Self.set1, message: Self.refusal)`;
     done sets the credentials, the cache, `isChangingSelectedTags = false`, `alertSource = .moveTags`,
     `alert = .failure(title: .myTagsMoveFailed, message: Self.refusal)`; selection kept.
   - `aMoveTheAnswerDoesNotShowFailsWithTheUnknownError`: answers `page(Self.set1)` (tags still listed), then in a
     second store `page(Self.set2)`; each ends with the alert's message `AppError.unknown.alertText` on `.moveTags`
     and select mode kept.
   - `aFailedMoveKeepsSelectModeAndShowsTheErrorOnMove`: failure `.networkingFailed`; the alert's message is
     `AppError.networkingFailed.alertText`; selection kept.
   - `aMoveAnsweredSignedOutShowsLogInAndEndsSelectMode`: failure `.loginRequired`; `loadingState =
     .failed(.loginRequired)`, select mode ended, no alert.
   - `whileAMoveIsOnItsWayMoveSelectAllAndDoneSendNothing`: `isChangingSelectedTags: true`, select mode, `[101]`;
     `canMoveTags` is false; `.moveTagsTapped(toTagSetID: 2)`, `.selectAllTapped`, `.deselectAllTapped`,
     `.selectDoneTapped` change nothing.
  </action>
  <verify>
    <automated>python3 -I .capture/261126-wzj/copy.py check my_tags.move my_tags.move_to my_tags.no_tags my_tags.tag_count my_tags.move_failed   [EXPECT: ok]</automated>
    <automated>python3 -I .capture/261126-wzj/copy.py check-unchanged   [EXPECT: ok]</automated>
    <automated>git diff --numstat -- AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings   [HEAD: no output; EXPECT: "313	0	AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests 2>&1 | tee .capture/261126-wzj/task7-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task7-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task7-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -oE "Test case 'MyTagsMoveTests/[A-Za-z]+" .capture/261126-wzj/task7-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==9]</automated>
    <automated>grep -c "Test case 'MyTagsMoveTests/aFailedReadOfTheTargetSetAfterAMoveChangesNothing()' passed" .capture/261126-wzj/task7-tests.log   [EXPECT==1]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>Move lists the other sets with counts, moves the selection, ends select mode on success and then reads the target set into the cache in the background (a failed read changing nothing), and keeps select mode with the alert on Move otherwise; committed as `settings: move selected tags to another set`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 8: Delete the selected tags (J-4, J-5, J-6)</name>
  <files>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings, AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift</files>
  <read_first>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift</read_first>
  <behavior>
    - Delete asks first: a confirmation (title hidden) naming the count and the set, `my_tags.delete_tags` destructive, Cancel; confirming posts the selected ids with target 0 and ends select mode on success.
    - A reason or a failure keeps select mode and the selection and shows `my_tags.delete_tags_failed` on Delete.
    - While a move or a delete is on its way, Delete and a confirmation are refused.
  </behavior>
  <action>
Per J-4, J-5, J-6, P-11.
1. `python3 -I .capture/261126-wzj/copy.py insert my_tags.delete_tags.message my_tags.delete_tags
   my_tags.delete_tags_failed`.
2. `MyTagsFeature.swift`: `AlertSource` gains `case deleteTags` ("Delete, whose delete was refused or failed (J-4 of
   quick 261126-wzj)."). Below `DeleteTagSetDialog` add `public enum DeleteTagsDialog: Equatable, Sendable { case
   delete(tagSetID: Int, tagIDs: [Int]) }`, doc "The Delete confirmation's action besides Cancel; it names the set and
   the tags it was opened for (J-4 of quick 261126-wzj)." `State` gains, below `deleteTagSetDialog`,
   `@Presents public var deleteTagsDialog: ConfirmationDialogState<DeleteTagsDialog>?` (doc "The confirmation that
   deletes the selected tags (J-4 of quick 261126-wzj).") and, below `canMoveTags`, `canDeleteTags: Bool`
   (`isSelecting && !selectedTagIDs.isEmpty && !isChangingSelectedTags`; doc "Delete needs select mode, a selection
   and no move or delete on its way (J-4, J-6).").
3. `Action`: `case deleteTagsDialog(PresentationAction<DeleteTagsDialog>)` below `deleteTagSetDialog`; directly
   below `moveTargetFetched`: `deleteTagsTapped` and `deleteTagsDone(tagSetID: Int, tagIDs: [Int], result: Result<MyTagsPage,
   AppError>)`. Add `.deleteTagsDialog(.dismiss)` to the first case's list, and
   `.ifLet(\.$deleteTagsDialog, action: \.deleteTagsDialog)` below the `deleteTagSetDialog` one.
4. Reducer cases below the move cases:
   - `.deleteTagsTapped` (comment "Delete asks first, as the site does (J-4); the confirmation names the set and the
     tags."): guard `state.canDeleteTags`, `let tagSet = state.selectedTagSet`; `let tagIDs = state.selectedTags
     .map(\.id)`; set `deleteTagsDialog = ConfirmationDialogState(titleVisibility: .hidden)` with title
     `TextState(localized: .myTagsDeleteTags(count: tagIDs.count))`, actions
     `ButtonState(role: .destructive, action: .delete(tagSetID: tagSet.id, tagIDs: tagIDs))` labelled
     `TextState(localized: .myTagsDeleteTags(count: tagIDs.count))` and `ButtonState(role: .cancel)` labelled
     `TextState(localized: .RLocalizable.cancel)`, message `TextState(localized: .myTagsDeleteTagsMessage(count:
     tagIDs.count, tagSet.name))`.
   - `.deleteTagsDialog(.presented(.delete(let tagSetID, let tagIDs)))` (comment "Only the tags the confirmation names,
     of the set it was opened for while it is still shown, and not while a move or a delete is on its way (J-6); the
     mass form deletes with target 0."): guard `state.isSelecting`, `!state.isChangingSelectedTags`,
     `state.selectedTagSet?.id == tagSetID`, `!tagIDs.isEmpty`; `isChangingSelectedTags = true`; run
     `try await myTagsClient.removeTags(host, tagIDs, tagSetID)` and send `.deleteTagsDone(tagSetID:tagIDs:result:)`
     with animation `.default`.
   - `.deleteTagsDone(let tagSetID, let tagIDs, .success(let page))` returns `selectedTagsChanged(...)` with
     `.deleteTags` and `.myTagsDeleteTagsFailed`; the failure case clears `isChangingSelectedTags` and returns
     `presentFailure(&state, .deleteTags, title: .myTagsDeleteTagsFailed, error: error)`.
5. The type's doc comment gains "Delete asks in a confirmation on its button, then has the site delete the selected
   tags, as Move ends (J-4 of quick 261126-wzj)."
6. `MyTagsView.swift`: in select mode, after the Move item, the toolbar adds `ToolbarSpacer(.flexible, placement:
   .bottomBar)` and `ToolbarItem(placement: .bottomBar)` holding `deleteButton`. New `private var deleteButton: some
   View`: `Button` sending `.deleteTagsTapped`, label `Label(.RLocalizable.delete, systemSymbol: .trash)`,
   `.disabled(!store.canDeleteTags)`, then `.confirmationDialog($store.scope(\.$deleteTagsDialog, action:
   \.deleteTagsDialog))` and `.appAlert(alert(for: .deleteTags))` with the comment "On the button that opens them, the
   confirmation and its failure alert (AGENTS.md dialog placement): on iPad the confirmation is a popover whose arrow
   points at this button (J-4)."
7. New `MyTagsDeleteTagsTests.swift` (S2; opening comment "Delete of the selected tags on the My Tags page (J-4, J-5,
   J-6 of quick 261126-wzj). The sets are invented."). A `private static func deleteTagsDialog(tagIDs: [Int]) ->
   ConfirmationDialogState<MyTagsFeature.DeleteTagsDialog>` builds the dialog of step 4 for set 1 ("Tagset #1"). Six
   `@MainActor @Test`s:
   - `deleteWaitsForASelection`: in select mode with nothing selected `canDeleteTags` is false and `.deleteTagsTapped`
     changes nothing.
   - `deleteAsksFirstWithTheCountAndTheSetsName`: with `[102, 101]`, `.deleteTagsTapped` sets
     `deleteTagsDialog(tagIDs: [101, 102])`; `.deleteTagsDialog(.dismiss)` clears it; nothing is posted.
   - `aConfirmedDeleteSendsTheSelectedTagsAndEndsSelectMode`: the client records its call and answers `page(<set1
     holding series only>)`; confirming clears the dialog and sets `isChangingSelectedTags`; the recorded call is ids
     `[101, 102]` of set 1; done sets the credentials, the cache and ends select mode.
   - `aRefusedDeleteKeepsSelectModeAndShowsTheReasonOnDelete`: the answer carries `Self.refusal`; `alertSource =
     .deleteTags`, `alert = .failure(title: .myTagsDeleteTagsFailed, message: Self.refusal)`; selection kept.
   - `aFailedDeleteKeepsSelectModeAndShowsTheErrorOnDelete`: failure `.networkingFailed`; the alert's message is its
     `alertText`; selection kept.
   - `whileADeleteIsOnItsWayDeleteAndAConfirmationSendNothing`: `isChangingSelectedTags: true`, `[101]`, the dialog
     presented; `.deleteTagsTapped` changes nothing; `.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs:
     [101])))` only clears the dialog.
  </action>
  <verify>
    <automated>python3 -I .capture/261126-wzj/copy.py check my_tags.delete_tags.message my_tags.delete_tags my_tags.delete_tags_failed   [EXPECT: ok]</automated>
    <automated>python3 -I .capture/261126-wzj/copy.py check-unchanged   [EXPECT: ok]</automated>
    <automated>git diff --numstat -- AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings   [HEAD: no output; EXPECT: "339	0	AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/task8-build.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** BUILD SUCCEEDED **]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task8-build.log | sort -u   [EXPECT: no output]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests 2>&1 | tee .capture/261126-wzj/task8-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task8-tests.log   [EXPECT=0]</automated>
    <automated>grep -oE "Test case 'MyTagsDeleteTagsTests/[A-Za-z]+" .capture/261126-wzj/task8-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==6]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>Delete confirms on its button, deletes the selection, and ends or keeps select mode as Move does; committed as `settings: delete selected tags from My Tags`.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 9: Move's and Delete's progress view while their request is on its way (J-8, J-6)</name>
  <files>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift, AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift, AppPackage/Tests/SettingFeatureTests/MyTagsInFlightTests.swift</files>
  <read_first>AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/MyTagEditor/MyTagEditorView.swift (lines 36 to 52: the confirm item's progress view, the shape this task follows), AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift, AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift</read_first>
  <behavior>
    - Move's tap records `.move` as the request on its way and the delete confirmation `.delete`; every answer clears it (the move and delete tests, renamed).
    - While either is on its way the rows take no input: a selection change is refused.
    - While a move is on its way Delete is refused, and while a delete is on its way Move is refused (one request at a time).
    - A delete answered signed out clears the request, ends select mode and shows Log In with no alert, as a move does.
  </behavior>
  <action>
Per J-8 (the owner's decision of 2026-11-28, which supersedes J-3's loading view), J-6, P-15 and P-16. No full-page
loading view is added; the page's `LoadingView` keeps its present uses only.
1. `MyTagsFeature.swift`:
   - Directly below `DeleteTagsDialog` add `public enum SelectedTagsRequest: Equatable, Sendable` with `case move` and
     `case delete` on their own lines, doc "The bottom bar's request on its way for the selected tags: Move's or
     Delete's (J-8 of quick 261126-wzj)."
   - `State`: the stored in-flight flag Task 7 added is replaced, in its place and with a new doc, by
     `public var selectedTagsRequest: SelectedTagsRequest?`, doc "The move or the delete of the selected tags on its
     way (J-6, J-8 of quick 261126-wzj), one at a time: a progress view takes its control's place, the rows take no
     input, and the other three controls are disabled, the reducer refusing each, until the site answers. Select mode,
     the title, the list and the selection stay meanwhile, so the failure alert has its control to show on (J-3,
     J-4)." Directly above `canMoveTags` add the computed `public var isChangingSelectedTags: Bool {
     selectedTagsRequest != nil }`, doc "A move or a delete of the selected tags is on its way (J-6 of quick
     261126-wzj)." `canMoveTags`, `canDeleteTags` and every guard that reads the flag keep reading it by that name.
   - The five statements that set the stored flag set `selectedTagsRequest` instead: Move's tap (Task 7 step 5) sets
     `state.selectedTagsRequest = .move`; the delete confirmation (Task 8 step 4) sets `state.selectedTagsRequest =
     .delete`; the move's failure case, the delete's failure case and `selectedTagsChanged` set
     `state.selectedTagsRequest = nil`. Nothing else in those cases changes.
   - `.tagSelectionChanged`'s guard gains `!state.isChangingSelectedTags`; its comment becomes "The list's selection,
     kept to the shown set's tags (P-8), and left as it is while a move or a delete is on its way: the rows take no
     input (J-8)."
   - The type's doc comment gains "While a move or a delete is on its way, a progress view takes its control's place
     and the rows take no input; the page stays in select mode (J-8 of quick 261126-wzj)."
2. `MyTagsView.swift`, in select mode:
   - The bottom bar item that holds `moveMenu` holds instead, as Edit Tag's confirm item does, `if
     store.selectedTagsRequest == .move` a `ProgressView()` with `.accessibilityLabel(.myTagsMove)`, `else`
     `moveMenu`, with the comment "While its move is on its way a progress view takes Move's place and reads its
     label; a failed move's alert shows on Move once it is back (J-8, J-3 of quick 261126-wzj)."
   - The bottom bar item that holds `deleteButton` likewise: `if store.selectedTagsRequest == .delete` a
     `ProgressView()` with `.accessibilityLabel(.RLocalizable.delete)`, `else` `deleteButton`, with the comment "While
     its delete is on its way a progress view takes Delete's place and reads its label; the confirmation's own Delete
     started it, and a failed delete's alert shows on Delete once it is back (J-8, J-4 of quick 261126-wzj)."
   - Task 6's select-mode row gains `.selectionDisabled(store.isChangingSelectedTags)` directly above its
     `.tag(tag.id)`, with the comment "The rows take no input while a move or a delete is on its way (J-8)."
   - `moveMenu`, `deleteButton` and their `.disabled`, `.confirmationDialog` and `.appAlert`, the leading item, Done,
     the title and the List stay as Tasks 6 to 8 wrote them.
3. `MyTagsMoveTests.swift` and `MyTagsDeleteTagsTests.swift`, the rename and nothing else: `makeStore`'s in-flight
   parameter becomes `selectedTagsRequest: MyTagsFeature.SelectedTagsRequest? = nil`, copied into the state where the
   flag was copied; a call that passed the flag as true passes `selectedTagsRequest: .move` in MyTagsMoveTests and
   `selectedTagsRequest: .delete` in MyTagsDeleteTagsTests; in every state assertion the flag set true becomes
   `$0.selectedTagsRequest = .move` (MyTagsMoveTests) or `$0.selectedTagsRequest = .delete` (MyTagsDeleteTagsTests),
   and the flag set false becomes `$0.selectedTagsRequest = nil`. Reads of `isChangingSelectedTags` stay.
4. `MyTagsDeleteTagsTests.swift` gains a seventh `@MainActor @Test`, `aDeleteAnsweredSignedOutShowsLogInAndEndsSelectMode`:
   in select mode with `[101]`, `removeTags` throws `AppError.loginRequired`; `.deleteTagsTapped` sets
   `deleteTagsDialog(tagIDs: [101])`; `.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs: [101])))` clears the
   dialog and sets `selectedTagsRequest = .delete`; the received `deleteTagsDone` makes the state changes that
   MyTagsMoveTests' `aMoveAnsweredSignedOutShowsLogInAndEndsSelectMode` asserts at its `moveTagsDone` (the request
   cleared, `loadingState = .failed(.loginRequired)`, select mode ended), and no alert.
5. New `MyTagsInFlightTests.swift` (S2 without `refusal`, its `makeStore` taking step 3's `selectedTagsRequest`
   parameter; opening comment "What the My Tags page refuses while a move or a delete is on its way (J-6, J-8 of quick
   261126-wzj). The sets are invented."). Two `@MainActor @Test`s, exhaustive stores:
   - `whileAMoveOrADeleteIsOnItsWayTheRowsTakeNoInput`: in select mode with `[101]` and `selectedTagsRequest: .move`,
     `.tagSelectionChanged([101, 102])` changes nothing; a second store with `.delete`, the same.
   - `oneMoveOrDeleteAtATime`: in select mode with `[101]` and `.move`, `canDeleteTags` is false and
     `.deleteTagsTapped` changes nothing; a second store with `.delete`: `canMoveTags` is false and
     `.moveTagsTapped(toTagSetID: 2)` changes nothing.
  </action>
  <verify>
    <automated>grep -hv '^[[:space:]]*//' AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift | grep -cE 'isChangingSelectedTags +=[^=]'   [HEAD=0 EXPECT==0; GUARD MUTATION: 0 at planning, 6 after Task 8 as planned (the declaration and five assignments), which this task replaces]</automated>
    <automated>grep -c 'selectedTagsRequest = \.move' AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift   [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c 'selectedTagsRequest = \.delete' AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift   [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c 'selectedTagsRequest = nil' AppPackage/Sources/SettingFeature/MyTags/MyTagsFeature.swift   [HEAD=0 EXPECT==3]</automated>
    <automated>grep -hv '^[[:space:]]*//' AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift | grep -cE 'isChangingSelectedTags( =|:)'   [HEAD=0 EXPECT==0; GUARD MUTATION: both files are absent at planning, Tasks 7 and 8 create them with the flag, this task renames it]</automated>
    <automated>grep -c 'selectedTagsRequest = \.move' AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift   [HEAD: file absent; EXPECT>=1]</automated>
    <automated>grep -c 'selectedTagsRequest = \.delete' AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift   [HEAD: file absent; EXPECT>=2]</automated>
    <automated>grep -c 'ProgressView()' AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift   [HEAD=0 EXPECT==2]</automated>
    <automated>grep -c 'selectionDisabled(store.isChangingSelectedTags)' AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift   [HEAD=0 EXPECT==1]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/task9-build.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** BUILD SUCCEEDED **]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task9-build.log | sort -u   [EXPECT: no output]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:SettingFeatureTests 2>&1 | tee .capture/261126-wzj/task9-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task9-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task9-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -oE "Test case 'MyTagsInFlightTests/[A-Za-z]+" .capture/261126-wzj/task9-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==2]</automated>
    <automated>grep -oE "Test case 'MyTagsMoveTests/[A-Za-z]+" .capture/261126-wzj/task9-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==9]</automated>
    <automated>grep -oE "Test case 'MyTagsDeleteTagsTests/[A-Za-z]+" .capture/261126-wzj/task9-tests.log | sort -u | wc -l | tr -d ' '   [EXPECT==7]</automated>
    <automated>grep -c "Test case 'MyTagsDeleteTagsTests/aDeleteAnsweredSignedOutShowsLogInAndEndsSelectMode()' passed" .capture/261126-wzj/task9-tests.log   [EXPECT==1]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/SettingFeature AppPackage/Tests/SettingFeatureTests   [EXPECT: no output, exit 0]</automated>
    <automated>python3 -I Scripts/lint/app_storage_isolation.py check   [EXPECT: 0 break(s) of the app-storage isolation rule.]</automated>
  </verify>
  <done>While a move or a delete is on its way, a progress view read with its label takes the place of the control that started it, the rows take no input and the other three controls are disabled, with no loading view; committed as `settings: show progress on Move and Delete`.</done>
</task>

<task type="auto">
  <name>Task 10: Show Galleries in a Gallery Detail tag's context menu (J-9)</name>
  <files>AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings, AppPackage/Sources/Resources/Resources/Localizable.xcstrings, AppPackage/Sources/Resources/ResourceStringSymbols.swift, AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift, AppPackage/Sources/DetailFeature/DetailView+Subviews.swift</files>
  <read_first>AppPackage/Sources/DetailFeature/DetailView+Subviews.swift (lines 440 to 600: `TagsSection.TagRow`, its chip and `tagContextMenu`), AppPackage/Sources/DetailFeature/DetailView.swift (lines 156 to 170: `navigateSearchAction` sends `.tagSearchTapped`), AppPackage/Sources/Resources/ResourceStringSymbols.swift (lines 20 to 45), AppPackage/Sources/Resources/Resources/Localizable.xcstrings (lines 1 to 82)</read_first>
  <action>
Per J-9 (the owner's decision of 2026-11-28) and P-17.
1. Move the `my_tags.show_galleries` entry, unchanged, from SettingFeature's catalog into the shared one, so
   SettingFeature and DetailFeature both use it, as the My Tags strings Detail already shows (`my_tags.remove_from_my_tags`,
   `my_tags.removed`, `my_tags.remove_failed`) are shared:
   - `AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings`: delete the entry's 41 lines, from
     `    "my_tags.show_galleries" : {` to its closing `    },`; `my_tags.tag_count` then follows
     `my_tags.selected_count`.
   - `AppPackage/Sources/Resources/Resources/Localizable.xcstrings`: directly below the `my_tags.remove_failed` entry
     (above `open_in_browser`) insert the entry in its neighbours' form, 11 lines: `    "my_tags.show_galleries" : {`,
     `      "extractionState" : "manual",`, `      "localizations" : {`, one line per locale in the order de, en, ja,
     ko, zh-Hans, zh-Hant, each `        "<locale>" : { "stringUnit" : { "state" : "translated", "value" : "<value>" } },`
     with no comma after zh-Hant's, then `      }` and `    },`. Each value is the deleted entry's value for that
     locale, CONTEXT's: de `Galerien mit diesem Tag anzeigen`, en `Show Galleries`, ja `このタグのギャラリーを表示`, ko
     `이 태그가 붙은 갤러리 보기`, zh-Hans `查看带有此标签的画廊`, zh-Hant `顯示含有此標籤的畫廊`.
   - Do not run S1's `check-unchanged` in this task: it refuses a key leaving SettingFeature's catalog, as it should
     for Tasks 4 to 8. This task's own checks below stand in for it.
2. `ResourceStringSymbols.swift`: directly below the `myTagsRemoveFailed` forwarder (a blank line between, as the
   file's style) add `public static var myTagsShowGalleries: LocalizedStringResource { .myTagsShowGalleries }`.
3. `MyTagsView.swift`: the two uses of the module's own Show Galleries string (Task 4's context menu `Label` and
   `.accessibilityAction(named:)`) become `.RLocalizable.myTagsShowGalleries`. Nothing else changes.
4. `DetailView+Subviews.swift`, `TagsSection.TagRow`:
   - New `private func showGalleries(_ content: GalleryTag.Content)` calling `navigateSearchAction(content
     .serachKeyword(tag: tag), tag.namespace)`, doc "Detail Search for the tag's `namespace:"tag$"` search, pushed as
     Detail pushes it (inside Detail's sheet on iPad): what a tap on the chip and its menu's Show Galleries do (J-9 of
     quick 261126-wzj)." The chip's `Button` action calls `showGalleries(content)` in place of its
     `navigateSearchAction` line.
   - `tagContextMenu(content:translation:)` opens, before `if let detail = translation?.detail`, with a `Button`
     calling `showGalleries(content)`, labelled `Label(.RLocalizable.myTagsShowGalleries, systemSymbol:
     .magnifyingglass)`, outside `if didLogin`, so it shows signed in and signed out. Give `tagContextMenu` the doc
     comment "The chip's context menu and its accessibility actions: Show Galleries first, in every session, so every
     tag has a menu (J-9 of quick 261126-wzj, design section 13); then Detail when the translation has one, and,
     signed in, the vote items, a divider and the My Tags item." The accessibility actions take Show Galleries through
     the same builder; the rest of the menu is unchanged.
   - No code places the menu: iOS opens it above a chip low on the screen (design section 13); it is device check 8.
  </action>
  <verify>
    <automated>python3 -I -c "import json,subprocess;S='AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings';R='AppPackage/Sources/Resources/Resources/Localizable.xcstrings';K='my_tags.show_galleries';old=lambda p:json.loads(subprocess.run(['git','show','HEAD:'+p],check=True,capture_output=True,text=True).stdout)['strings'];new=lambda p:json.loads(open(p,encoding='utf-8').read())['strings'];s0,s1,r0,r1=old(S),new(S),old(R),new(R);t=open(S,encoding='utf-8').read();n=list(r1);assert K in s0 and K not in s1 and K not in r0,'key';assert r1[K]==s0[K],'value';assert {k:v for k,v in s0.items() if k!=K}==s1,'setting';assert [k for k in n if k!=K]==list(r0) and {k:v for k,v in r1.items() if k!=K}==r0,'shared';assert n[n.index(K)-1]=='my_tags.remove_failed','place';assert json.dumps(json.loads(t),indent=2,ensure_ascii=False,separators=(',',' : '))==t,'canonical';print('ok')"   [EXPECT: ok]</automated>
    <automated>python3 -I -c "import json,runpy;g=runpy.run_path('.capture/261126-wzj/copy.py',run_name='copy_keys');k='my_tags.show_galleries';s=json.load(open(g['SHARED'],encoding='utf-8'))['strings'];assert s[k]==g['entry'](g['copy_table']()[k]),k;print('ok')"   [HEAD: KeyError, the shared catalog has no such key; EXPECT: ok]</automated>
    <automated>python3 -I .capture/261126-wzj/copy.py check my_tags.select my_tags.select_tags my_tags.selected_count my_tags.select_all my_tags.deselect_all my_tags.move my_tags.move_to my_tags.delete_tags.message my_tags.delete_tags my_tags.no_tags my_tags.tag_count my_tags.move_failed my_tags.delete_tags_failed   [EXPECT: ok]</automated>
    <automated>git diff --numstat -- AppPackage/Sources/Resources/Resources/Localizable.xcstrings AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings   [HEAD: no output; EXPECT exactly two lines, "11	0	AppPackage/Sources/Resources/Resources/Localizable.xcstrings" and "0	41	AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"]</automated>
    <automated>grep -c 'RLocalizable.myTagsShowGalleries' AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift   [HEAD=0 EXPECT==2]</automated>
    <automated>grep -c 'RLocalizable.myTagsShowGalleries' AppPackage/Sources/DetailFeature/DetailView+Subviews.swift   [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c 'showGalleries(content)' AppPackage/Sources/DetailFeature/DetailView+Subviews.swift   [HEAD=0 EXPECT==2]</automated>
    <automated>grep -n -E 'myTagsShowGalleries|richtextPage' AppPackage/Sources/DetailFeature/DetailView+Subviews.swift   [HEAD: one line, the `richtextPage` label; EXPECT: two lines, the `myTagsShowGalleries` label first]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild build -scheme EhPanda -destination 'generic/platform=iOS Simulator' 2>&1 | tee .capture/261126-wzj/task10-build.log | grep -E '\*\* BUILD (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** BUILD SUCCEEDED **]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task10-build.log | sort -u   [EXPECT: no output]</automated>
    <automated>mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -only-testing:DetailFeatureTests -only-testing:SettingFeatureTests 2>&1 | tee .capture/261126-wzj/task10-tests.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'   [EXPECT: ** TEST SUCCEEDED **]</automated>
    <automated>grep -cE "Test case '.*' failed" .capture/261126-wzj/task10-tests.log   [EXPECT=0]</automated>
    <automated>grep -E ': warning: ' .capture/261126-wzj/task10-tests.log | sort -u   [EXPECT: no output]</automated>
    <automated>grep -cE "Test case 'AnalyticsEmissionTests/tagSearchTapRecordsTheNamespaceAndForwardsTheKeyword\(namespace:\)' passed" .capture/261126-wzj/task10-tests.log   [EXPECT>=1; the tap's action, which Show Galleries sends]</automated>
    <automated>SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet AppPackage/Sources/DetailFeature AppPackage/Sources/SettingFeature AppPackage/Sources/Resources   [EXPECT: no output, exit 0]</automated>
  </verify>
  <done>Every tag chip in Gallery Detail has a context menu that leads with Show Galleries, signed in or not, pushing what a tap pushes and offered as an accessibility action; My Tags and Detail share the one Show Galleries string; committed as `detail: add Show Galleries to tag menus`.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| app to site | The mass form (`usertag_action=mass`, tag ids, target) is posted with the session's cookies, as the site's own My Tags page posts it |
| site to app | The answer page (picker names and counts, the tags listed, `#msg`) is parsed into the cache and the page's state |
| app to site (search) | Show Galleries sends the tag's name as a search, as a tag tap in Detail does |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261126-wzj-01 | Tampering | the mass form's ids and target | medium | mitigate | Ids come from the shown set's selected tags only (the selection is pruned to them, P-8), the target from `moveTargets` only, both form-encoded through `URLQueryItem` by `massFormFields`; tested by `aMovePostsTheMassActionWithTheTargetSetToTheSetsPage`, `moveWaitsForASelectionAndAnotherSet`, `aTapTogglesARowAndOnlyTheShownSetsTagsAreSelected` |
| T-261126-wzj-02 | Spoofing | an answer page read as a move or a delete that took | medium | mitigate | Success only with no `#msg`, the sent set shown and none of the ids listed (J-5, P-10); tested by the refused, unknown and failed tests of MyTagsMoveTests and MyTagsDeleteTagsTests |
| T-261126-wzj-03 | Tampering | concurrent mass operations | medium | mitigate | One move or delete at a time through `isChangingSelectedTags`, refused in the reducer and disabled in the view (J-6); the delete's confirmation names its set and tags; tested by the two in-flight tests |
| T-261126-wzj-04 | Repudiation | a replayed move after a lost response | low | accept | Four attempts as the remove has; a replay asks for tags the set no longer holds, which the site is assumed to leave alone (P-6) |
| T-261126-wzj-05 | Information disclosure | Show Galleries' search (My Tags and Detail) | low | accept | The same search a Detail tag tap already sends, on the host chosen in Account; Detail's menu item sends the tap's own action and analytics signal, which carries the namespace only (P-17) |
| T-261126-wzj-06 | Elevation of privilege | a mass write answered signed out | medium | mitigate | `loginRequired` ends select mode and shows the page's own Log In (P-8, W-5 of quick 261126-wzf); tested by `aMoveAnsweredSignedOutShowsLogInAndEndsSelectMode` |
| T-261126-wzj-SC | Tampering | npm/pip/cargo installs | high | accept | No package installs; `Package.swift` gains only local module dependencies (DetailFeature for SettingFeature; DetailFeature and GalleryClient for its tests) |
</threat_model>

<verification>
After Task 10, once, from the repository root (the shared rules apply), before the SUMMARY:
- Full plan: `mkdir -p .capture/261126-wzj && set -o pipefail && xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'id=19DB23C0-8C35-49C7-9A7D-5D99566BF092' -collect-test-diagnostics never -skip-testing:VisualSnapshotTests 2>&1 | tee .capture/261126-wzj/full-plan.log | grep -E '\*\* TEST (SUCCEEDED|FAILED) \*\*'` prints `** TEST SUCCEEDED **`; `grep -cE "Test case '.*' failed" .capture/261126-wzj/full-plan.log` prints `0`; `grep -E ': warning: ' .capture/261126-wzj/full-plan.log | sort -u` prints nothing.
- Lint over every source tree: `SWIFTLINT="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/EhPanda-*/SourcePackages/artifacts/swiftlintplugins/SwiftLintBinary/SwiftLintBinary.artifactbundle/macos/swiftlint | head -n 1)" && "$SWIFTLINT" lint --strict --quiet App AppPackage/Sources AppPackage/Tests EhPandaUITests ShareExtension` prints nothing.
- `python3 -I Scripts/lint/app_storage_isolation.py check` prints `0 break(s) of the app-storage isolation rule.`
- `python3 -I .capture/261126-wzj/copy.py check my_tags.select my_tags.select_tags my_tags.selected_count my_tags.select_all my_tags.deselect_all my_tags.move my_tags.move_to my_tags.delete_tags.message my_tags.delete_tags my_tags.no_tags my_tags.tag_count my_tags.move_failed my_tags.delete_tags_failed` prints `ok`, `check-edit` prints `ok`, and Task 10's second check (`runpy` over S1, the shared catalog's `my_tags.show_galleries` against CONTEXT's table) prints `ok`.
- Invariant (no suppression, no serialization added): `git diff <BASE> -- AppPackage | grep -cE '^\+.*(swiftlint:|\.serialized)'` prints `0`.
- Invariant (the tag set controls untouched): `git diff <BASE> -- AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift | grep -cE '^[-+].*(Picker\(|pickerStyle|AppToggle|HexColorField)'` prints `0`.
- Invariant (scroll-edge policy kept): `git diff <BASE> -- AppPackage | grep -cE '^-.*scrollEdgeEffectStyle'` prints `0`.
- `git diff --stat <BASE> -- EhPanda.xcodeproj App ShareExtension` prints nothing.
- `git log -10 --format='%G? %aI %cI %s'` shows the ten subjects, each `G` with two `+08:00` instants; `git status --short` shows nothing but planning files under `.planning/`; nothing is pushed.
</verification>

<success_criteria>
- J-0: each picker option's count is parsed and kept in memory only; a stored set decodes as before and counts its tags.
- J-1: the context menu reads Show Galleries, Edit, Select, a divider, Remove; Show Galleries pushes Detail Search with Detail's search on the Settings stack, which hosts the gallery drill-down with its reader flush.
- J-2: select mode from Select and from the menu; circles, no chevron, toggling, the tag set section disabled, the titles, Select All or Deselect All, Done, no back button, no tab bar, Move and Delete in the bottom bar disabled with nothing selected.
- J-3: Move's menu lists every other set with its count (No tags for none), disabled with one set; success ends select mode and reads the target set into the cache in the background, a failed read changing nothing (G-1); failure keeps select mode with the alert on Move.
- J-4: Delete's confirmation on its button with the count and the set's name; target 0; failure alert on Delete.
- J-5: success is no reason, the sent set shown and none of the ids listed; the answer is taken into the cache; a refusal keeps the selection.
- J-6: one move or delete at a time; Move, Delete, Select All and Done disabled meanwhile, with the list kept in select mode.
- J-7: the listed reducer, request, parser and model tests pass in parallel.
- J-8: no full-page loading view during a move or a delete; the title, the list and the selection stay, the rows take no input, a progress view read with the control's label takes the place of Move or Delete (whichever started it), and the other three controls are disabled.
- J-9: Gallery Detail's tag menu leads with Show Galleries in every session, before Detail, the vote items, the divider and the My Tags item; it pushes what a tap pushes (inside Detail's sheet on iPad) and is one of the chip's accessibility actions.
- Copy: the 14 keys carry CONTEXT's values in all six locales; Show Galleries is in the shared catalog, used by My Tags and Detail; Edit is the moved shared key; Done is the system's confirm button.
- Ten signed `+08:00` commits, 0 warnings, lint clean, full FeatureTests plan green (VisualSnapshotTests skipped).
</success_criteria>

<output>
Create `.planning/quick/261126-wzj-my-tags-select-move-and-context-menu/261126-wzj-SUMMARY.md` when Task 10 and the
final verification are done (not committed). Record: BASE; the ten commit hashes and subjects with their
`%G? %aI %cI`; each build and test run (log name, targets, result, failed-case count, the new test names seen as
passed); the gate outputs; and, for the orchestrator:

- **Owner's device checks**, not done by the executor because the live site needs the owner's signed-in account. On
  iPhone and on iPad (Settings as a sheet, and in compact width as a tab), in Account, My Tags:
  1. Long-press a tag row: Show Galleries, Edit, Select, a divider, Remove, with their symbols. Show Galleries opens
     Detail Search for the tag on the Settings stack (iPad: inside the sheet) with the galleries a tag tap in Detail
     finds; open one, its reader, then go back to My Tags. Edit opens Edit Tag; Remove removes at once.
  2. The page is a List now (P-7): compare it with the previous build at Large, Accessibility 3 and Accessibility 5
     (sections, footer, Default Color field, picker, swipe to remove).
  3. Select (only with tags, before Add Tag): circles, no chevron, a tap toggles, the tag set section dimmed, the title
     Select Tags then N Tags Selected (inline), Select All then Deselect All, Done (checkmark), no back button and no
     swipe back; iPhone: the tab bar hides and the bottom bar shows Move and Delete; iPad sheet: the bar at the sheet's
     bottom, the window's tab bar stays. The bars at Accessibility 3 and 5.
  4. Move: the menu headed Move to Tag Set lists the other sets with their counts (No tags for an empty one); after a
     move the set shows without the tags and select mode ends; choose the other set: the tags are there. Offline:
     Couldn't Move Tags on Move, select mode and the selection kept. During the request (J-8; a slow network shows it
     longest): no loading view, the title, the list and the selection stay, a tap on a row changes nothing, a progress
     view stands where Move was, and Select All, Done and Delete are disabled; Move is back when the site answers.
  5. Delete: the confirmation's arrow points at Delete on iPad; its message names the count and the set; Delete Tags
     (Delete Tag for one) deletes; offline: Couldn't Delete Tags on Delete. During the request a progress view stands
     where Delete was, and Select All, Done and Move are disabled.
  6. VoiceOver: a row's actions offer Show Galleries and Remove; in select mode a selected row reads Selected once and
     no "Edits the tag." hint; Move and Delete read their labels; during a request the progress view reads Move or
     Delete and the other controls read as dimmed.
  7. After a move, look at a moved tag on a gallery's Detail: its My Tags symbol shows at once, in the target set's
     colour and state (G-1); with the device offline right after the move, the page shows no alert and stays on the
     set the tags left.
  8. Gallery Detail (J-9), on iPhone and in Detail's sheet on iPad, signed in and signed out: long-press a tag chip
     low on the screen; the menu opens above it and leads with Show Galleries (magnifyingglass), then Detail when the
     tag has one, and, signed in, the vote items, a divider and Add to or Remove from My Tags. Show Galleries pushes
     what a tap on the chip pushes (iPad: inside the sheet). Signed out, a tag without a translation detail now has a
     menu. VoiceOver: the chip's actions offer Show Galleries.
- The planner readings P-1 to P-17, G-1 and G-2, one line each, noting P-2, P-3, P-7, P-10, P-11, P-15, P-17 and G-2
  for the owner and the design session.
</output>
