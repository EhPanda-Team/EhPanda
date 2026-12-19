---
phase: 24-favorites-actions
plan: "04"
type: execute
subsystem: downloads-favorites-actions
tags: [favorites, downloads, tca, sharing, accessibility, cross-platform, verification]
requires:
  - phase: 24-01
    provides: FavoritesClient, FavoriteMark, @Shared(.favoriteMarks), Gallery.applying(favoriteMarks:user:)
  - phase: 24-02
    provides: 6-locale favorites copy, FavoriteCategoryPickerSheet, GalleryFavoritesMenuSection, GalleryFavoritesAccessibilityActions, Gallery Detail filled-heart menu
  - phase: 24-03
    provides: GalleryFavoritesReducer, View.galleryFavorites, live favorite-mark cells, unified GalleryList menus and AppReducer forwarding
provides:
  - Downloads list rows and grid cells with live favorite hearts next to DownloadBadgeLabel, favorites context menu items (Add to Favorites, or Change Category and Remove from Favorites) kept apart from the local Move to folder menu, and VoiceOver rotor actions
  - DownloadsReducer favorites scope reusing GalleryFavoritesReducer with toast, ErrorInfoView and FavoriteCategoryPickerSheet, signed-out omission, and confirmed-mutation forwarding through AppReducer
  - Downloads favorites unit tests and hosted UIKit accessibility tests
  - Full Phase 24 automated gate run and visual review of all 10 Phase 24 Pen boards
affects: [24-05, 28, 29]
actuals:
  tasks: 2 of 3 (Task 3, the FAV-11 signed-in checkpoint, is pending)
  commits: 3 plus this summary
key-files:
  created:
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsFavoritesTests.swift
    - AppPackage/Tests/HostedViewTests/DownloadsFavoritesAccessibilityTests.swift
    - .planning/phases/24-favorites-actions/24-04-SUMMARY.md
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsSwipeActionSourceTests.swift
key-decisions:
  - "Kept the Downloads Move to (folder symbol, local download folders) and the favorites Change Category (heart.fill, remote favorite categories) as separate menu sections so the two moves never read alike, visually or to VoiceOver"
  - "Fixed the two full-lint findings at the root by scoping the hosted test's row stores with scope(_:action:), the API DownloadsView already uses, instead of the deprecated scope(state:action:)"
  - "Ran Scripts/catalog/check_catalogs.py with Python 3.10 or later, as in 21-41 and 23-03: the default python3 of this machine (3.9.6) cannot compare Counter values; no script was changed"
  - "Recorded FavoriteCategoryPickerSheet as verified by hosted tests and source review, not by a device capture: it opens only from a VoiceOver Actions rotor action, which the simulator tooling could not drive"
requirements-completed: [FAV-04, FAV-05, FAV-06, FAV-07, FAV-08, FAV-10]
requirements-pending: [FAV-11]
design-updated: "2026-12-19"
completed: 2026-12-19
status: checkpoint-pending
---

# Phase 24 Plan 04: Downloads Favorites Actions and Phase 24 Verification

**Brought the Phase 24 favorites actions to Downloads rows and grid cells (live hearts, context menus kept apart from the local Move to folder menu, VoiceOver actions), ran every Phase 24 automated gate, and compared all 10 Phase 24 Pen boards with simulator captures. Plan status: checkpoint-pending. The blocking signed-in FAV-11 check (Task 3) still needs a human.**

## Commits

| Scope | Commit | Description |
| --- | --- | --- |
| Task 1 | `b9f5f53e1` | `feat(24-04): add favorites actions and live favorite hearts to Downloads` |
| Task 1 | `995cd03b8` | `test(24-04): add Downloads favorites reducer and hosted accessibility tests` |
| Task 2 | `15d92d36d` | `fix(24-04): scope the Downloads rows with the current TCA store API in the hosted test` |
| Summary | (recorded on commit) | `docs(24-04): record plan 24-04 summary pending the FAV-11 checkpoint` |

## What Was Built

### Task 1: Downloads Favorites Actions and Live Hearts (`b9f5f53e1`, `995cd03b8`)

- `DownloadGalleryItem` shows the live `@Shared(.favoriteMarks)` heart next to `DownloadBadgeLabel` in list rows and grid cells.
- Row and grid context menus: Details, Read | Download Status, Move to (folder) | Add to Favorites, or Change Category and Remove from Favorites | Delete. Signed out, the favorites section is omitted with no disabled item and no empty divider.
- VoiceOver rotor actions offer Add to Favorites, Change Category and Remove from Favorites, which open `FavoriteCategoryPickerSheet` where a category is needed.
- `DownloadsReducer` reuses `GalleryFavoritesReducer`: no optimistic switch, error haptic, persistent action-titled toast that opens `ErrorInfoView`, and removal straight from the GID (expunged or unloadable galleries need no detail fetch). `AppReducer` forwards confirmed mutations to the other surfaces.
- Tests: `DownloadsFavoritesTests` (4 tests / 6 runs) and `DownloadsFavoritesAccessibilityTests` (5 tests / 6 runs), plus updated `DownloadsSwipeActionSourceTests`.

### Task 2: Phase 24 Gates and Visual Review (`15d92d36d`)

- The full lint gate found 2 deprecation warnings (one source line plus its `#require` macro expansion) in `DownloadsFavoritesAccessibilityTests.swift`: `scope(state:action:)`. Fixed at the root with `scope(_:action:)`. No rule or test was suppressed.

## Verification Results

All runs used Xcode 27.3, iOS 27.3 Simulator `EhPanda iPhone Air`, `FeatureTests` plan, serialized through `/tmp/br-73/fairlock.sh`.

1. **Task 1 tests re-run:** 34 tests / 38 runs passed, 0 failed, 0 skipped (`** TEST SUCCEEDED **`).
   - `AppToolsTests/PointerHoverAuditTests` 5/5, `DownloadsFavoritesTests` 4/6, `DownloadsPauseFailureTests` 5/5, `DownloadsSwipeActionSourceTests` 9/10, `DownloadRowConfirmationTests` 6/6, `HostedViewTests/DownloadsFavoritesAccessibilityTests` 5/6.
2. **All 13 targeted test bundles:** 1732 tests / 2836 runs. 1725 passed, 6 expected failures (existing `withKnownIssue` guards in `DownloadsFeatureTests`), 0 skipped, 1 failed.
   - Per bundle (tests / runs): `AppModelsTests` 201/402, `GalleryFeatureTests` 296/545, `AppComponentsTests` 8/10, `DownloadsFeatureTests` 573/681, `HomeFeatureTests` 91/189, `GalleryListComponentsTests` 16/21, `FavoritesFeatureTests` 28/30, `AppToolsTests` 73/203, `NetworkingFeatureTests` 167/223, `ParserFeatureTests` 142/250, `HostedViewTests` 99/243, `FavoritesClientTests` 11/12, `SearchFeatureTests` 27/27.
   - The one failure: `HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit()` (content 692.67 pt in 692.67 pt of room, so it does not scroll). It fails again when run alone. Phase 24 does not touch the Report form, its strings or its layout. The same test also fails on the Phase 24 base commit `4a5913791` (run alone in a detached worktree on the same simulator and Xcode), so the failure predates Phase 24 and is not fixed here. It needs its own follow-up.
   - After the lint fix, `HostedViewTests/DownloadsFavoritesAccessibilityTests` re-ran alone: 5 tests / 6 runs passed, no deprecation warning.
3. **String catalogs (`Scripts/catalog/check_catalogs.py`):** `0 problems in 25 catalogs, 1170 keys` (exit 0, Python 3.15). With the default Python 3.9.6 the script stops on `TypeError: '<=' not supported between instances of 'Counter' and 'Counter'`, the known environment issue recorded in 21-41.
4. **App-storage isolation (`Scripts/lint/app_storage_isolation.py check`):** exit 0, `0 break(s) of the app-storage isolation rule.`
5. **macOS build (`Scripts/lint/platform_build_check.py`, AppFeature + EhPanda):** exit 0. No compiler warning or error, no AppKit type in a shared public API, Info.plist keys correct.
6. **visionOS Simulator build (`Scripts/lint/platform_build_check.py`, AppFeature + EhPanda):** exit 0. No compiler warning or error, no UIKit type in a shared public API, Info.plist keys correct.
7. **Full lint (`Scripts/lint/lint_check.py`):**
   - First run: exit 1, 2 findings (the deprecation above).
   - After `15d92d36d`: exit 0, 0 findings across all 7 test plans, SwiftLint over every module, app-storage isolation, public API guard and Info.plist keys.
8. **Snapshot advisory report (`Scripts/visual/snapshot_advisory.py`):** not run in this plan. It remains to be run for the phase verification.

## Visual Review Against the 10 Phase 24 Pen Boards

Boards exported from `ehpanda-app.pen` (Updated 2026-12-19). Captures taken through Device MCP on two throwaway simulators: an iPhone Air and an iPad Pro 11-inch (M5) in landscape, both iOS 27.3. The app ran with the UI-test stub network, signed-in fixture cookies, fixtures patched so the gallery and library rows read as favorited in Favorites 1, and four completed fixture downloads. Both simulators were deleted afterwards.

Side-by-side images (board on the left, captures to the right) are under `.capture/phase-24/visual/compare/` (gitignored). Boards are in `.capture/phase-24/visual/boards/` and raw captures in `.capture/phase-24/visual/captures/`.

| Board | Captures | Result |
| --- | --- | --- |
| FrontPage-ContextMenu-iPhone | frontpage-row-menu, frontpage-row-menu-add-submenu, frontpage-row-menu-signedout | Match. Read, then Add to Favorites with the 10-category submenu. Signed out: Read only. |
| FrontPage-Grid-ContextMenu-iPad | frontpage-grid-menu-ipad | Match. Lifted card, Read and Add to Favorites. The system places the menu below the card where the board shows it beside the card. |
| Favorites-ContextMenu-iPhone | favorites-row-menu, favorites-row-menu-change-submenu | Match. Read, Change Category (current category checked and disabled), destructive Remove from Favorites. |
| Favorites-Grid-ContextMenu-iPhone | favorites-grid-menu, favorites-grid-menu-dark, favorites-grid-change-submenu-dark | Match in light and dark. |
| Favorites-ContextMenu-States | frontpage-row-menu, favorites-row-menu, frontpage-row-menu-signedout, favorites-after-remove, downloads-row-menu-ax5-scrolled2 | Match: non-favorite, favorite, signed out, failure toast, AX5 (native menu scrolls, wraps labels, drops symbols). |
| Favorites-CategoryPicker-iPhone | none | Not captured on device (see below). Structure matches by source and hosted tests. |
| Downloads-ContextMenu-iPhone | downloads-row-menu-favorite, downloads-row-menu-nonfavorite, downloads-row-menu-add-submenu | Match. Move to (folder) stays apart from Change Category (heart.fill) and Remove from Favorites. |
| Downloads-Grid-ContextMenu-iPad | downloads-grid-menu-ipad | Match. Download Status, Move to, Change Category, Remove from Favorites, Delete, lifted card. |
| GalleryDetail-FavoriteMenu-iPhone | detail-favorite-menu-iphone, detail-move-failure-toast-iphone, detail-signedout-iphone | Match. Anchored 10-category menu, leading checkmark, no dimming. Failure toast "Couldn't Change Category". Signed out: heart disabled. |
| GalleryDetail-FavoriteMenu-iPad | detail-favorite-menu-ipad, detail-move-failure-toast-ipad, detail-errorinfo-ipad | Match inside the iPad gallery sheet. The toast opens ErrorInfoView over the sheet. |

Differences judged as fixture, copy or system behavior, not defects:

- The Downloads menu reads "Details" (the existing shared string) where the board label says "Detail".
- "Remove from Favorites" wraps to two lines on iPhone in the native menu width; the board shows one line.
- The Downloads list has no language column because the manifest fixture has no language.
- Failure toasts appear because the stub network has no answer for the favorites POST. This is expected and exercised the failure path (no optimistic switch, action-titled toast, ErrorInfoView on iPhone and over the iPad sheet).

No real visual defect was found, so no UI code changed in Task 2.

**FavoriteCategoryPickerSheet:** it opens only from a VoiceOver Actions rotor action. VoiceOver could be switched on through Device MCP, but rotor action selection could not be driven (swipes did not move between actions, and the double tap ran the default action). The sheet is therefore checked against the board by source review (inline "Choose Favorite Category" title, leading close button, inset grouped list of the 10 custom names, trailing tinted checkmark on the current category, current row disabled for Change Category, medium and large detents in compact width) and by the hosted tests `HeaderSectionFavoriteAccessibilityTests` and `DownloadsFavoritesAccessibilityTests`. A device capture remains for the FAV-11 session.

## Pending: Task 3, FAV-11 Signed-In Checkpoint (blocking)

Plan status stays `checkpoint-pending` until a human runs these steps on a signed-in simulator and replies "approved" with a sanitized FAV-11 result (note preserved pass or fail, timestamp preserved pass or fail, observations).

1. **FAV-11 (blocking): note and timestamp survive a move.**
   - Pick a favorited gallery with a non-empty note and an older favorited timestamp. Record both.
   - Move it to another category from Gallery Detail's long-press filled-heart menu.
   - Reload `favorites.php` sorted by Favorited Time. Confirm the note and the original timestamp are both unchanged.
   - Move it again with Change Category from a Favorites or Front Page row context menu. Confirm both are still preserved.
   - If the site resets the timestamp or drops the note, stop and escalate (D-11).
2. **FAV-01 to FAV-03 (Gallery Detail heart).**
   - A long press or secondary click on the filled heart opens an anchored 10-category menu: no backdrop dimming, custom names, checkmark on the current category.
   - Choosing the checked category removes. A plain tap on the filled heart removes. A plain tap on the unfilled heart opens the add menu.
3. **FAV-04 to FAV-06 (row and grid menus).**
   - Check row and grid menus on Front Page, Favorites, History, Search Results, Detail Search and Downloads. On Downloads, Move to stays distinct from Change Category and Remove from Favorites.
   - Removing an expunged or unloadable gallery from a Favorites, History or Downloads row works without opening detail.
4. **FAV-08 and FAV-09.**
   - Favorites: Remove takes the row out immediately. Move removes it from the specific category but keeps it in All (-1) and refreshes the target. The empty state appears when the last item leaves.
   - History and Downloads hearts update immediately and clear on sign-out.
   - On failure (offline): no optimistic switch, an error haptic, a persistent action-titled toast, and tapping it opens ErrorInfoView, including over the iPad gallery sheet.
5. **FAV-10 (signed out).** All row and grid menus and VoiceOver actions drop the favorites items, with no disabled items and no empty divider. The Gallery Detail heart is disabled and has no menu.
6. **Accessibility and Reduce Motion.**
   - VoiceOver: the "Change Favorite Category" rotor action on the detail heart, and Add, Change Category and Remove on GalleryList and Downloads rows and grids, open FavoriteCategoryPickerSheet and restore focus on dismiss.
   - Reduce Motion: the heart and the Favorites row removal switch instantly, with no animation.

After approval, `24-VERIFICATION.md` is written and this summary moves to `complete`.
