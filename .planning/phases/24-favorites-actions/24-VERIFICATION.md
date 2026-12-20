---
phase: 24-favorites-actions
verified: 2026-12-19T14:20:41Z
status: passed
score: 11/11 must-haves verified
covered_files:
  - .planning/phases/24-favorites-actions/24-01-PLAN.md
  - .planning/phases/24-favorites-actions/24-01-SUMMARY.md
  - .planning/phases/24-favorites-actions/24-02-PLAN.md
  - .planning/phases/24-favorites-actions/24-02-SUMMARY.md
  - .planning/phases/24-favorites-actions/24-03-PLAN.md
  - .planning/phases/24-favorites-actions/24-03-SUMMARY.md
  - .planning/phases/24-favorites-actions/24-04-PLAN.md
  - .planning/phases/24-favorites-actions/24-04-SUMMARY.md
  - .swiftlint.yml
  - AppPackage/Package.swift
  - AppPackage/Sources/AppComponents/AppAlertState.swift
  - AppPackage/Sources/AppComponents/FavoriteCategoryPickerSheet.swift
  - AppPackage/Sources/AppComponents/GalleryFavoritesMenu.swift
  - AppPackage/Sources/AppComponents/GalleryReadInteraction.swift
  - AppPackage/Sources/AppComponents/PreviewImageView.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppModels/Gallery/FavoriteMark.swift
  - AppPackage/Sources/AppModels/Gallery/Gallery.swift
  - AppPackage/Sources/AppModels/Gallery/GalleryDetail.swift
  - AppPackage/Sources/AppModels/Gallery/Language.swift
  - AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift
  - AppPackage/Sources/AppModels/Support/AppError+Context.swift
  - AppPackage/Sources/AppModels/Support/EhSetting.swift
  - AppPackage/Sources/AppTools/Defaults.swift
  - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
  - AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/FavoritesClient/.swiftlint.yml
  - AppPackage/Sources/FavoritesClient/FavoritesClient.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
  - AppPackage/Sources/GalleryFeature/GalleryFavoriteStatus.swift
  - AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift
  - AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer+Fetch.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView.swift
  - AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
  - AppPackage/Sources/HomeFeature/History/HistoryReducer.swift
  - AppPackage/Sources/HomeFeature/History/HistoryView.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
  - AppPackage/Sources/NetworkingFeature/Request+Account.swift
  - AppPackage/Sources/ParserFeature/Parser+Comment.swift
  - AppPackage/Sources/ParserFeature/Parser+Detail.swift
  - AppPackage/Sources/ParserFeature/Parser+Favorite.swift
  - AppPackage/Sources/ParserFeature/Parser+Greeting.swift
  - AppPackage/Sources/ParserFeature/Parser+Profile.swift
  - AppPackage/Sources/ParserFeature/Parser+Shared.swift
  - AppPackage/Sources/ParserFeature/Parser+Torrent.swift
  - AppPackage/Sources/ReadingFeature/ReadingView.swift
  - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
  - AppPackage/Sources/Resources/ResourceStringSymbols.swift
  - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
  - AppPackage/Sources/SearchFeature/SearchReducer.swift
  - AppPackage/Sources/SearchFeature/SearchView.swift
  - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
  - AppPackage/Sources/SettingFeature/SettingReducer.swift
  - AppPackage/Sources/SystemNotification/View+Toast.swift
  - AppPackage/Sources/TestingSupport/HTMLFilename.swift
  - AppPackage/Sources/TestingSupport/Resources/Parser/Other/AddFavoriteForm.html
  - AppPackage/Sources/TestingSupport/Resources/Parser/Other/AddFavoriteSuccess.html
  - AppPackage/Tests/AppComponentsTests/FavoritesComponentsTests.swift
  - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsFavoritesTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsSwipeActionSourceTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/GalleryFavoriteStateTests.swift
  - AppPackage/Tests/FavoritesClientTests/.swiftlint.yml
  - AppPackage/Tests/FavoritesClientTests/FavoritesClientTests.swift
  - AppPackage/Tests/FavoritesFeatureTests/FavoritesCacheMutationTests.swift
  - AppPackage/Tests/FeatureTests.xctestplan
  - AppPackage/Tests/GalleryFeatureTests/GalleryDetailFavoritesTests.swift
  - AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesReducerTests.swift
  - AppPackage/Tests/HomeFeatureTests/GalleryListFavoritesWiringTests.swift
  - AppPackage/Tests/HomeFeatureTests/PaginationContinuationTests.swift
  - AppPackage/Tests/HostedViewTests/AccessibilityElements.swift
  - AppPackage/Tests/HostedViewTests/ContextMenuItems.swift
  - AppPackage/Tests/HostedViewTests/DownloadsFavoritesAccessibilityTests.swift
  - AppPackage/Tests/HostedViewTests/GalleryListFavoritesAccessibilityTests.swift
  - AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift
  - AppPackage/Tests/HostedViewTests/HeaderSectionFavoriteAccessibilityTests.swift
  - AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift
  - AppPackage/Tests/ParserFeatureTests/Other/FavoritesResponseParserTests.swift
  - AppPackage/Tests/SearchFeatureTests/AnalyticsEmissionTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsShowGalleriesTests.swift
  - AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibrarySnapshotTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/FavoritesViewSnapshot.swift
  - Scripts/visual/README.md
covered_digest: "v4:sha256:4809d5641ab3d17c300459277d09d6b2cb7d393bece8bf384d9ccb514b0630e3"
behavior_unverified: 0
overrides_applied: 0
behavior_unverified_items: []
---

# Phase 24: Favorites Actions Verification Report

**Phase Goal:** Signed-in users can add, move and remove favorites in place, from the gallery page's heart and from any gallery row or grid cell, without losing their favorite notes.
**Verified:** 2026-12-19T14:20:41Z
**Status:** passed
**Re-verification:** Yes. The first signed-in check (24-04 Task 3) passed FAV-11 and most of FAV-01 to FAV-10 but found three defects. They were fixed test-first in `4e2dd7f39`, `47f25dc55` and `6e77a09a2`, and the defect paths were then checked again on a signed-in simulator.
**Branch / HEAD:** `develop` at `38c423108` (code and tests; this report is committed on top of it)

## Summary Verdict

- All 11 requirements (FAV-01 to FAV-11) are implemented, wired and checked: by unit, reducer and hosted tests, by the visual review of the 10 Phase 24 boards, and by two signed-in simulator sessions on a live account.
- The three defects of the first signed-in check are fixed at their root and pinned by tests that failed before the fix:
  1. Every add from the app failed with "Couldn't Add to Favorites" although the site had added the gallery.
  2. A row's context menu kept offering Add to Favorites after a pull to refresh had found the gallery favorited (filled heart, stale menu) until the app was relaunched.
  3. FAV-08: the Gallery Detail heart stayed filled after the gallery was removed from a Detail Search row.
- The account used for the signed-in checks ended exactly as it started (same favorites, categories, notes and favorited times), confirmed by reading the site's favorites list before and after.
- Not checked on a device: the last step of a VoiceOver keyboard action (VoiceOver+Space did nothing on the simulator), moving Full Keyboard Access focus onto a row (its focus would not move on the simulator, in Settings too), and the error haptic. Every Favorites action was run through the accessibility tree the system exposes and read back from the site; the other former items were checked on a simulator in Re-check 2 (see "Not Checked on a Device").

## Defects Found by the First Signed-In Check and Their Fixes

| # | Defect | Root cause | Fix | Tests (failed before the fix) |
| --- | --- | --- | --- | --- |
| 1 | Add to Favorites always reported a failure although the site added the gallery | The site's success popup wraps its "Close Window" link and completion script in an empty `<form id="galpop">`. `Parser.parseAddFavoriteResponse` rejected any page with a form, so the real success page read as the add form. | `4e2dd7f39`: success is told from the add form by the form's own controls (the `favcat` radios and the `favnote` field). A page without them succeeds when it has the completion script or the site's no-JavaScript "requested action has been performed" notice. Login wall, error box, navigation bar and empty pages still fail. | `FavoritesResponseParserTests`: the real success page (sanitised fixture `AddFavoriteSuccess.html`) passes, the real add form (`AddFavoriteForm.html`) fails, plus two inline popup variants. 3 cases failed on the base. |
| 2 | Row and tile context menus went stale after a favorite changed | `GalleryRowContextMenuContent` received a `Gallery` with the live favorite marks already applied, and `Gallery ==` compares the gid only. The changed copy compared equal, so SwiftUI kept the menu it had built while the heart (which reads the marks itself) changed. This held for every `GalleryList` surface in rows and grids. | `47f25dc55`: the menu reads `@SharedReader(.favoriteMarks)` itself, the source the heart reads. Downloads already built its menu in the item that reads the marks and was not affected. | `GalleryListFavoritesAccessibilityTests.menuAndActionsFollowAFavoriteThatChangesWhileTheRowIsShown` (row and grid, with and without refreshed galleries; all 4 failed on the base) and `DownloadsFavoritesAccessibilityTests.contextMenuFollowsAFavoriteThatChangesWhileTheItemIsShown` (pins Downloads). The menu is read the way a long press opens it. |
| 3 | FAV-08: the Gallery Detail heart was not live | The header read `galleryDetail.isFavorited`, the detail page's own reading of the site; the session's marks reached the page only when it was presented. | `6e77a09a2`: `GalleryFavoriteStatus` decides what the page shows and acts on: the live mark, then the detail page's reading, then the list item it was opened from. The header reads the marks through `@SharedReader`; the category picker and Change Category start from the same status. | `GalleryDetailFavoritesTests` (status precedence; a mark written by another screen outranks the page's reading) and `HeaderSectionFavoriteAccessibilityTests` (the hosted heart flips both ways while shown; 2 failed on the base). |

Capturing `FavoriteCategoryPickerSheet` (section 3) found a fourth, visual defect, fixed in `352827ef1`: the sheet drew the category names in the accent colour and its rows taller than the system row. The full FeatureTests plan (section 4) found that the SettingFeatureTests bundle crashed since 24-03: a test pushed the gallery search with no cookie client, and the search now reads whether the user is signed in. The test was fixed in `38c423108`; the app was not affected.

## Verification Status Breakdown

### 1. Signed-In Simulator Check, First Session (24-04 Task 3)

Live account, iPhone Air and iPad Pro 11-inch (M5) simulators, iOS 27.3, all actions through Device MCP. Screenshots are local only (`.capture/phase-24/24-04/fav11/shots/`, gitignored).

- **FAV-11: pass.** A favorite with a note and an older favorited time was moved three times, including from the Gallery Detail heart menu and with Change Category from a Favorites row. The note and the favorited time were unchanged after each move.
- **FAV-01: pass** on iPhone (shot 11) and inside the iPad gallery sheet (`ipad-10`).
- **FAV-02: pass** (12).
- **FAV-03: pass.** Removing through the checked category (21) and with a plain tap on the filled heart (24); a plain tap on the unfilled heart opens the add menu (22).
- **FAV-04 and FAV-05: pass** on Front Page, Favorites rows and grid, Search rows and grid, Detail Search, History, Downloads rows and grid, and the iPad Front Page grid. With one download folder, Downloads hides Move to, by design.
- **FAV-06: pass.** Removing by gid from Front Page, Detail Search, History and Downloads rows.
- **FAV-07: pass** (as FAV-11).
- **FAV-08:** the add-failure toast was shown, including over the iPad gallery sheet. This session found defects 1 to 3 above (shots 23, 54, 55, 56 and 67).
- **FAV-09: pass.**
- **FAV-10: pass** signed out (100 to 106).
- **Reduce Motion: pass.**

### 2. Signed-In Re-Check of the Fixes (Second Session)

The fixed build (`6e77a09a2`), on a new iPhone Air simulator, iOS 27.3, signed in through the app's own login page, all actions through Device MCP. Only galleries that were not already favorites were used. Screenshots are local only (`.capture/phase-24/24-fix/shots/`, gitignored).

| Check | Result | Evidence |
| --- | --- | --- |
| Add from a Front Page row (Favorites 3) | Pass. No error toast, the heart filled, the site listed the gallery in Favorites 3. | 10, 11 |
| The same row's menu after the add | Pass. Read, Change Category, Remove from Favorites. | 12 |
| Front Page: favorite a row in the app, pull to refresh, open its menu | Pass. Change Category and Remove from Favorites, no relaunch. | 14 |
| Front Page: favorite a gallery on the site, pull to refresh in the app, open its menu | Pass. The row read as favorited and its menu offered Change Category and Remove from Favorites, no relaunch. The first refresh still showed the site's older page; the next one carried the favorite. | 15, 16 |
| Add from Gallery Detail (Favorites 3) | Pass. No error, the heart filled in the category's colour and reads Remove from Favorites with the value Favorites 3; the site listed it. | 17, 18 |
| Remove from a Detail Search row (uploader search opened from that detail page), then go back | Pass. The row lost its heart, and the detail page's heart was empty and read Add to Favorites; the site no longer listed it. | 19, 20, 21 |
| Remove from Library Favorites rows (clean-up of the temporary favorites) | Pass. The rows left the list with no error. | 22 |
| Downloads row add | Not run: the new simulator had no download. Downloads uses the same add request and parser as the other surfaces, and its menu is pinned by the hosted test above. | |

After the clean-up the site's favorites list matched the starting state exactly (same galleries, categories, notes and favorited times). The app was then signed out (23).

### 3. FavoriteCategoryPickerSheet Capture

The sheet opens only from a VoiceOver custom action, which the simulator tooling cannot pick, so it had no device capture. It is now a snapshot matrix scenario, `favorites-category-picker`: Favorites (row layout) with the sheet presented for Change Category on a gallery in Favorites 1 (`changeDisablingCurrent(1)`). That adds 1 scenario and 144 coordinates, all expected. Its committed heights come from measuring runs over all 6 languages, both themes, 3 text sizes and both orientations on the iPhone Air and the iPad Pro 11-inch (M5) (0 findings), and `snapshot_heights.py check-sources` passes.

The first capture, compared with the board `Favorites-CategoryPicker-iPhone` (both images opened side by side), showed two differences from the board and from 24-UI-SPEC section 4:

- **The category names were drawn in the accent colour.** A button in a list row draws its label in the tint, and the hierarchical `.primary` on the text resolved against that tint. The sheet now sets the button's tint to the primary colour, so the names are plain text and the system still dims the disabled current category. The checkmark keeps the accent colour.
- **The rows were about 74 pt tall at the large size,** because an explicit 44 pt minimum frame sat inside the list's own row insets. Without it the rows take the system row height (52 pt at the large size).

After the fix the candidate captures match the board on iPhone (en large light and dark, de accessibility5) and on iPad (portrait and landscape, a centred form sheet over Library). Matching: inline title "Choose Favorite Category", leading close button, one inset grouped list of Favorites 0 to 9, the current category greyed with the trailing accent checkmark. The rows are 52 pt where the board draws 44 pt; 52 pt is the system row height at the large size on iOS 27. The matrix picture shows the iPhone sheet at its large detent, while the board shows the medium detent over Library; the sheet declares both detents as the spec asks.

### 4. Automated Gates

All runs used Xcode 27.3 and an iPhone Air simulator with iOS 27.3, one at a time through the local build lock.

- **Tests written first.** Each new test of the three fixes failed on the code before its fix and passed after it: the parser cases (3 failed before), the row and grid menu cases (all 4 argument combinations stale before) and the hosted header cases (2 failed before). The four suites of the fixes then passed 30 of 30, and `ParserFeatureTests` with `NetworkingFeatureTests` passed 311 of 311.
- **Full `FeatureTests` plan (the plan AGENTS.md names), at the final code:** 3087 tests. 2931 passed, 9 expected failures (existing `withKnownIssue` guards), 146 skipped by the plan, 1 failed: `HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit()` (content 692.67 pt in 692.67 pt of room). That failure predates Phase 24, as 24-04-SUMMARY records (it also fails on the Phase 24 base commit); Phase 24 does not touch the Report form. The first full run also had 169 failures, all in `SettingFeatureTests`. They came from the bundle crash fixed in `38c423108`, a test that 24-04's 13 targeted bundles did not include.
- **SwiftLint, strict, with the repository's `.swiftlint.yml`, on every changed Swift file:** no violation.
- **Full lint gate (`Scripts/lint/lint_check.py`), at the final code:** exit 0. It built all 7 test plans in a fresh folder, ran SwiftLint over every module, the app-storage isolation rule, the home-path scan, the public API check of the shared modules and the Info.plist keys: no compiler warning or error and no finding.
- **Snapshot heights (`Scripts/visual/snapshot_heights.py check-sources`):** 135 states, heights read back. `snapshot_matrix.py --totals`: 135 scenarios, 19,440 coordinates, 360 not applicable, 19,080 expected pictures.
- **Not re-run after the fixes:** `Scripts/catalog/check_catalogs.py`, `app_storage_isolation.py` on its own and the macOS and visionOS `platform_build_check.py` builds passed in 24-04. The fixes add no string and no platform-specific code; the full lint gate above covers the public API guard. The snapshot advisory report was not run in this phase.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
| --- | --- | --- | --- |
| 1 | A long press on the filled Gallery Detail heart opens the 10 categories with the current one checked (FAV-01) | ✓ VERIFIED | First session shots 11 and `ipad-10`; `GalleryDetailFavoritesTests`, `HeaderSectionFavoriteAccessibilityTests` |
| 2 | Choosing another category moves the gallery and keeps its note (FAV-02, FAV-07) | ✓ VERIFIED | First session (12, FAV-11 moves); `FavoritesClientTests` (Move uses the favorites form's move action) |
| 3 | Choosing the current category removes; plain taps keep their old behaviour (FAV-03) | ✓ VERIFIED | First session 21, 22, 24 |
| 4 | Add to Favorites in row and grid menus of non-favorites opens the category picker (FAV-04) | ✓ VERIFIED | First session on every surface; second session row add with the fixed parser (11) |
| 5 | Change Category and Remove in row and grid menus of favorites on every page that shows them (FAV-05), and the menu follows a change made while the row is shown | ✓ VERIFIED | First session on every surface; `47f25dc55` with its hosted tests; second session 12, 14, 16 |
| 6 | Remove works from a row when the gallery page cannot load (FAV-06) | ✓ VERIFIED | Removal by gid on four surfaces in the first session; `GalleryFavoritesReducer` tests. The expunged case itself is not checked on a device. |
| 7 | Rows and the Gallery Detail heart update from the site's answer; a failure leaves them unchanged and shows a toast; one attempt (FAV-08) | ✓ VERIFIED | Fixes `4e2dd7f39` and `6e77a09a2`; second session 11, 18, 21; first session failure toasts (92, 93, `ipad-11`, `ipad-12`); reducer tests for no optimistic switch and a single request |
| 8 | Favorites page: Remove takes the row out, Move takes it out of the category and keeps it in All (FAV-09) | ✓ VERIFIED | First session (16, 17, 18); `FavoritesFeatureTests` |
| 9 | Signed out, no favorites actions appear (FAV-10) | ✓ VERIFIED | First session 100 to 106; hosted signed-out tests |
| 10 | Move keeps the favorited date, checked signed in (FAV-11) | ✓ VERIFIED | First session FAV-11 moves |
| 11 | Full automated verification and the visual review against the 10 Phase 24 boards pass | ✓ VERIFIED | Section 4; 24-04-SUMMARY visual review; picker sheet capture in section 3 |

**Score:** 11/11 truths verified

### Required Artifacts

| Artifact | Expected | Status | Details |
| --- | --- | --- | --- |
| `AppPackage/Sources/ParserFeature/Parser+Favorite.swift` | Add and modify response parsing | ✓ EXISTS + SUBSTANTIVE | Accepts the real success page, rejects the add form, login wall, error box and empty pages |
| `AppPackage/Sources/GalleryListComponents/GalleryList.swift` | Shared row and grid favorites menu | ✓ EXISTS + SUBSTANTIVE | `GalleryRowContextMenuContent` reads the live marks |
| `AppPackage/Sources/GalleryFeature/GalleryFavoriteStatus.swift` | Gallery Detail favorite status | ✓ EXISTS + SUBSTANTIVE | Live mark, then detail reading, then list item |
| `AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift` | Live heart | ✓ EXISTS + SUBSTANTIVE | Reads `@SharedReader(.favoriteMarks)` |
| `AppPackage/Sources/AppComponents/FavoriteCategoryPickerSheet.swift` | Category picker sheet | ✓ EXISTS + SUBSTANTIVE | Plain-text names, system row height, current category checked and disabled for Change Category |
| `AppPackage/Sources/DownloadsFeature/*` | Downloads favorites actions (24-04) | ✓ EXISTS + SUBSTANTIVE | See 24-04-SUMMARY |
| `AppPackage/Tests/VisualSnapshotTests` `favorites-category-picker` | Picker sheet in the snapshot matrix | ✓ EXISTS + SUBSTANTIVE | Section 3 |

### Key Link Verification

| From | To | Via | Status |
| --- | --- | --- | --- |
| `GalleryRowContextMenuContent` | `@Shared(.favoriteMarks)` | `@SharedReader` in the menu view | ✓ WIRED |
| `GalleryView+HeaderSection` | `@Shared(.favoriteMarks)` | `@SharedReader`, `GalleryFavoriteStatus` | ✓ WIRED |
| `GalleryReducer` picker and Change Category | `GalleryFavoriteStatus` | `State.favoriteStatus` | ✓ WIRED |
| `FavoritesClient.addFavorite` | `Parser.parseAddFavoriteResponse` | the add request in `Request+Account.swift` | ✓ WIRED |

## Requirements Coverage

| Requirement | Status |
| --- | --- |
| FAV-01 to FAV-11 | ✓ SATISFIED (see Observable Truths) |

**Coverage:** 11/11 requirements satisfied

## Not Checked on a Device

Re-check 2 and its follow-up checked the pointer secondary click, the move and remove failure toasts, removing an expunged gallery and adding from a Downloads row on simulators, and ran every Favorites accessibility action through the accessibility tree. These remain open; none blocks the phase:

- **The last step of a VoiceOver action from the keyboard.** VoiceOver keyboard commands moved focus to a row and picked Add to Favorites in the Actions rotor, but no activation key (VoiceOver+Space and variants) did anything on the simulator, and touch double taps run the default action instead. The actions themselves were run through the accessibility tree and are covered by the hosted accessibility tests.
- **Full Keyboard Access on a row or the heart.** Full Keyboard Access took commands on the simulator, but its focus stayed on the whole list (and stopped after one move in Settings), so Actions reported "No actions available" and the contextual-menu command did nothing. The same context menu passed with an iPad pointer; the actions are covered as above.
- **The error haptic** on a failed action. Covered by reducer tests that record the haptic call.

## Gaps Summary

**No gaps found.** The phase goal is achieved; the items above stay open as device checks.

## Re-check 2: Open Device Checks

A third signed-in session went after the items of "Not Checked on a Device" at `eeade5f38` (no code change since). New iPhone Air and iPad Air 11-inch (M4) simulators, iOS 27.3, signed in through the app's own login page. Actions went through Device MCP and, where it could not reach, through a scratch XCUITest step runner that was never committed and is deleted. Every favorites change was read back from the site's gallery page. Screenshots are local only (`.capture/phase-24/24-recheck/shots/`, gitignored). No defect was found and no code changed.

| Check | Result | Evidence |
| --- | --- | --- |
| Downloads row: download a two-page gallery, then Add to Favorites, Change Category and Remove from Favorites from its row menu | Pass. The non-favorite menu offered Add to Favorites with the 10 categories; the add showed no error and the site read Favorites 3. The menu then offered Change Category (Favorites 3 checked and disabled) and Remove; the move read Favorites 4 on the site and the remove read "Add to Favorites". | 01 to 08 |
| Change Category failure | Pass. The session cookie was made invalid in Settings > Account. Moving a Favorites 3 gallery showed the persistent toast "Couldn't Change Category" with the site's "Log in to view this content."; the row kept Favorites 3 and the site still read Favorites 3. | 30, 31, 32 |
| Remove failure | Pass. Same setup: "Couldn't Remove from Favorites", the row stayed, the site still listed the gallery. | 33 |
| Add failure (Gallery Detail) | Pass. "Couldn't Add to Favorites", the heart stayed empty, the site did not list the gallery. The original cookie was then restored and checked equal to the one before. | 34 |
| Remove an expunged gallery from the Favorites list | Pass. A gallery the site marks "Visible: No (Expunged)" was favorited on the site; its Favorites row offered Read, Change Category and Remove from Favorites, and Remove took it out of the list and off the site. | 40, 41, 42 |
| iPad pointer secondary click on a Favorites row | Pass. A right click opened Read, Change Category and Remove from Favorites; Change Category listed the 10 categories with the current one checked and disabled; choosing Favorites 5 moved the gallery on the site. | 50, 51, 52 |
| iPad pointer secondary click on a Front Page row | Pass. Read and Add to Favorites; adding to Favorites 6 filled the row's heart and the site read Favorites 6. A second right click offered Change Category and Remove; Remove emptied the heart and the site read "Add to Favorites". | 53 to 57 |
| iPad pointer secondary click on the Gallery Detail heart | Pass. The 10 categories with the current one (Favorites 5) checked; choosing Favorites 3 moved the gallery on the site and the heart took the Favorites 3 colour. | 58, 59 |
| VoiceOver actions rotor on a Front Page row | Pass for the rotor. The row reads as one button with "Actions available"; swiping down steps through Activate, Read and Add to Favorites. | 10, 10a, 10b, 10c, 60, 61 |
| VoiceOver actions rotor on a Downloads row (favorited, downloaded) | Pass for the rotor. Read, Download Status, Delete, Change Category and Remove from Favorites. | 65 |
| VoiceOver on the Gallery Detail heart | Pass for the rotor. Focus reads "selected, Remove from Favorites, Favorites 3, Button, Pop up button"; the actions are Activate and Change Favorite Category. | 20, 21 |
| Running a chosen VoiceOver action on the simulator | Superseded by the follow-up below: the actions were run through the accessibility tree, and VoiceOver keyboard commands reached the Actions rotor. Original finding: could not be done. Both tools reach VoiceOver's touch handling but not its double tap: after Add to Favorites was chosen, the synthesized double tap first moved focus to the element under the finger and then ran that element's default activation. On the focused row it opened Gallery Detail (62); with the finger over another row it opened that row instead, which a real VoiceOver double tap never does. XCUITest has no API to run a custom action (its VoiceOver service offers enable, disable, focus moves and the spoken output only). The handlers VoiceOver would call are the `UIAccessibilityCustomAction` objects that `GalleryListFavoritesAccessibilityTests`, `DownloadsFavoritesAccessibilityTests` and `HeaderSectionFavoriteAccessibilityTests` find in the hosted view tree and run; those tests check that Add and Change Category open the category picker and Remove removes. | 62 |
| Full Keyboard Access | Superseded by the follow-up below. Original finding: could not be done. Full Keyboard Access was on (70) with its default commands. XCUITest key events reach the app's text input (typing into the Front Page filter worked) but not Full Keyboard Access: Tab, Tab, Tab, Space on the Front Page drew no focus ring and activated nothing (71), and VoiceOver keyboard commands sent the same way did not move its focus either. Device MCP key presses did not move the focus in Settings. This Xcode has no Simulator app, so a Mac keyboard cannot be attached to the simulator. Full Keyboard Access lists the same custom actions as the VoiceOver rotor, which the rows above and the hosted tests cover. | 70, 71 |
| Error haptic | Covered by tests, not observable on a simulator. `GalleryFavoritesReducerTests.failuresClearInFlightLeaveMarksUnchangedPlayErrorHapticAndPresentErrorInfo` (add, change category and remove), `GalleryDetailFavoritesTests.failuresLeaveStateUnchangedShowActionTitledPersistentToastAndPresentErrorInfo` and `DownloadsFavoritesTests.failedActionLeavesStateUnchangedPlaysErrorHapticAndOpensErrorInfo` record the haptic client and expect exactly `[.error]`. `GalleryFavoritesReducer` sends `generateNotificationFeedback(.error)` on each failure, which the live haptics client plays as `UINotificationFeedbackGenerator` `.error`. | |

Clean-up: every temporary favorite was removed, and a full read of the site's favorites list afterwards matched the starting state exactly (137 favorites, 134, 2 and 1 in the three categories used, no notes, no gallery added, removed or moved). Both apps were signed out, and both simulators, with the download, were deleted.

After this session the open device items were running a chosen VoiceOver custom action and Full Keyboard Access. The follow-up below narrows both.

### Follow-up: Accessibility Tree, VoiceOver Keyboard and Full Keyboard Access

A fourth signed-in session on a new iPhone Air simulator (iOS 27.3) went after the two rows above, with the same build and no code change. Every favorites change was read back from the site's gallery page. Screenshots are in the same local folder.

| Check | Result | Evidence |
| --- | --- | --- |
| Front Page row actions run through the accessibility tree | Pass. Xcode's device window exposes the simulator's accessibility tree to macOS accessibility, where a row's custom actions are named actions; running one calls the same `UIAccessibilityCustomAction` handler VoiceOver and Full Keyboard Access call. A non-favorite row offered Read and Add to Favorites. Add to Favorites opened the category picker; Favorites 6 filled the heart and the site read Favorites 6. The row then offered Read, Change Category and Remove from Favorites. Change Category opened the picker with Favorites 6 checked and disabled; Favorites 2 moved it on the site. Remove from Favorites emptied the heart and the site read "Add to Favorites". | 80 to 85 |
| Gallery Detail heart through the accessibility tree | Pass. Pressing the empty heart opened the 10 categories; Favorites 4 read on the site. The heart then read "Remove from Favorites", value Favorites 4, with the action Change Favorite Category, which opened the picker with Favorites 4 checked and kept enabled (as the UI spec says); Favorites 7 moved it on the site. | 86 to 89 |
| Downloads row through the accessibility tree | Pass. The favorited row offered Change Category and Remove from Favorites; Change Category opened the picker and Favorites 1 read on the site; Remove from Favorites took the heart off the row and the site read "Add to Favorites". | 90 to 93 |
| VoiceOver keyboard commands | Partly done. Device MCP key presses never reached VoiceOver. XCUITest key events with the hardware keyboard attached did: VoiceOver+Right moved focus from Back through the toolbar and the Filter field to the first row, read as "Button, Actions available"; VoiceOver+Command+Right turned the rotor (Characters, Words, Speaking Rate, Containers, Headings, Actions); with the rotor on Actions, VoiceOver+Command+Down read Read, then Add to Favorites. VoiceOver took VoiceOver+Space, VoiceOver+Return, VoiceOver+Shift+Space and VoiceOver+Command+Space but none ran the action: no picker opened and the site did not change. | 63, 63a, 64, 64a |
| Full Keyboard Access | Could not reach a row. Device MCP key presses went straight to the app: Full Keyboard Access first refused them ("hardware keyboard not attached, and not using simulated keyboard"), and after its automation keyboard setting was turned on it drew its ring but still never acted on them. Messages sent through the simulator's older HID client never reached the system. XCUITest key events did reach it and were logged as its commands. XCUITest cannot hold Tab, so Actions, Contextual menu and Move forward were remapped to Control-Z, Control-M and Control-N in its Commands. In the app its ring stayed around the whole list while the arrow keys went to the list's own focus, which highlighted a row: Actions showed "No actions available", Contextual menu did nothing, and Move forward was logged as "Move to next element in (null)" without moving the ring. Gallery Detail behaved the same. In Settings, Move forward moved once (Commands to Auto-Hide) and then stopped, so this simulator's Full Keyboard Access cannot show whether a device would reach the row. | 72 to 79d |
| Downloads row accessibility actions | Found here, fixed in `17d73c08c` (see "Fix: Downloads Row Actions Read Twice" below). On iOS 27.3 the row listed Download Status and Delete twice: Change Category, Remove from Favorites, Delete, Download Status, Read, Download Status, Delete. Signed out it read Delete, Download Status, Read, Download Status, Delete, so the Favorites actions did not cause it. Those two come from the row's swipe actions, which Phase 24 did not change; Phase 16-19 measured each action once on iOS 26.5. | 90, 94 |

Clean-up: every temporary favorite was removed, and a full read of the site's favorites list afterwards matched the starting state exactly (137 favorites, 134, 2 and 1 in the three categories used, no notes). The download was deleted, the app was signed out, and the simulator was deleted.

After the follow-up, every Favorites action has run end to end on a simulator through the accessibility tree, the pointer menu or the touch menu. What remains for a physical device is the final VoiceOver activation key and Full Keyboard Access focus on a row or the heart.

### Fix: Downloads Row Actions Read Twice

The follow-up's last finding is fixed in `17d73c08c`, test first. The UI spec asks that a Downloads row's swipe actions surface as native accessibility actions alongside the queue operations and the signed-in Favorites actions, each once.

- **Root cause.** On iOS 27.3 the SwiftUI accessibility element of a `List` row carries the row's `.swipeActions` as its own custom actions, and the UIKit list cell adds the same swipe actions to the element again. VoiceOver reads both lists. A scratch hosted probe (never committed) showed it outside the app: a plain text row with one leading and one trailing swipe action read Trail, Lead, Lead, Trail; the same row with no swipe actions read nothing extra. The grid has no swipe actions and was not affected.
- **Fix.** `DownloadGalleryItem` gives VoiceOver an accessibility representation of the row's content, which keeps the queue and Favorites actions and leaves out the swipe actions. The cell's native swipe actions are then their one source. The swipe actions, context menu and confirmation are unchanged.
- **Tests.** `DownloadsFavoritesAccessibilityTests.voiceOverReadsEachActionOnceInRotorOrder` reads the actions VoiceOver reads (the element's own and the cell's) for rows and grids, signed in (favorite and not) and signed out, and expects each name once in rotor order. Its 3 row cases failed before the fix (for example Delete, Move, Download Status, Read, Download Status, Move, Delete signed out) and its 3 grid cases passed. `voiceOverDownloadStatusOpensTheInspectorAndDeleteArmsTheConfirmation` runs the two actions in both layouts. After the fix the Downloads accessibility, row confirmation and swipe action suites passed 25 tests in 34 runs.
- **Gates at `17d73c08c`.** Full `FeatureTests` plan on `EhPanda iPhone Air` (iOS 27.3): 3089 tests, 2933 passed (4769 runs across dynamic parameters), 9 expected failures (existing `withKnownIssue` guards), 146 skipped by the plan, 1 failed (`HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit()`, the same pre-existing failure noted in section 4, content 692.67 pt in 692.67 pt of room), 0 runtime warnings. Full lint gate (`Scripts/lint/lint_check.py`): exit 0 across all 7 test plans, SwiftLint over every module, app-storage isolation, home-path scan, public API check and Info.plist keys (0 warnings, 0 errors, 0 findings).
- **Simulator, iPhone Air, iOS 27.3, accessibility tree.** Before the fix the list row read Add to Favorites, Delete, Move, Download Status, Read, Download Status, Move, Delete signed in, and Delete, Move, Download Status, Read, Download Status, Move, Delete signed out; the grid tile read Read, Download Status, Move, Add to Favorites, Delete and Read, Download Status, Move, Delete. After the fix, signed out, the row and the tile both read Read, Download Status, Move, Delete. Download Status opened the Download Status sheet and Delete showed the Delete Download confirmation anchored to the row or tile, which was dismissed. The signed-in state after the fix is covered by the hosted tests only: the simulator's pasteboard did not take the sign-in credentials in this session. No favorite was changed, the app stayed signed out, and the simulator was deleted.
- **Outside Phase 24, not fixed.** The same duplicate shows wherever a `List` row has swipe actions on iOS 27.3. The Folders sheet rows read Rename Folder, Delete, Delete, Rename Folder. The comments, torrents, My Tags, blocked users and quick search lists use swipe actions too and are likely affected; they were not measured.
