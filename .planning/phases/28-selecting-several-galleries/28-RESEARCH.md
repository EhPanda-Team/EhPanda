# Phase 28: Selecting Several Galleries - Research

**Researched:** 2026-12-31
**Domain:** Multi-selection in Favorites and Downloads across iOS, iPadOS, macOS, and visionOS (`SELECT-01`..`SELECT-07`)
**Confidence:** HIGH (verified directly against current `AppPackage/Sources`, `AppPackage/Tests`, and `../ehpanda-design/app/` at Updated date `2026-12-30`)

## Summary

EhPanda already has three foundational pieces in place for Phase 28, but they live at different layers and have specific gaps and behavioral mismatches against `SELECT-01`..`SELECT-07`:

1. **Proven reducer-owned select-mode precedent (`SettingFeature/MyTags/`):** `MyTagsReducer`, `MyTagsReducer+SelectedTags.swift`, and `MyTagsView` establish the shipped pattern for `isSelecting`, `Select`/`Done`, `Select All`/`Deselect All`, dynamic count title, tab-bar/back-button hiding, single in-flight operation gating, progress replacement, and anchored `.confirmationDialog` placement. Because `FavoritesView` and `DownloadsView` render both `List` and `LazyVGrid` (which has no SwiftUI `List(selection:)` API), Phase 28 should use reducer-owned `isSelecting: Bool` and `selectedGIDs: Set<String>` uniformly across both layouts on all four platforms.
2. **Favorites batch backend & cache seam (Phase 24):** `ModifyFavoritesRequest` (`POST favorites.php` with `ddact=fav0`..`fav9` or `ddact=delete`, `modifygids[]`, `apply=Apply`, `attempts: 1`), `Parser.parseModifyFavoritesResponse`, `FavoritesClient` (`moveFavorites`, `removeFavorites`), `GalleryFavoritesReducer` (`.move(gids:slot:)`, `.remove(gids:)`, single-flight `inFlightGIDs`, `@Shared(.favoriteMarks)` updates, single diagnostic toast on failure), `GalleryListFavoriteActions.onChangeCategoryBatch`/`onRemoveBatch`, and `FavoritesReducer` cache sync (`applyMovedFavorites`, `applyRemovedFavorites`, `nextFocusTarget`) are already implemented and tested. `FavoritesReducer` and `FavoritesView` only lack selection-mode state, selection UI in `GalleryList` (`DetailList` + `GridList`), removal confirmation dialog, and clearing rules.
3. **Downloads batch seam (Phase 27 partial macOS implementation + gaps):** `DownloadsReducer` already owns `selectedGIDs: Set<String>` and batch helpers for macOS grid click/marquee selection, but has four critical gaps for `SELECT-01`..`SELECT-07`:
   - No `isSelecting` mode, toolbar `Select`/`Done`, bottom action bar, or selection UI in `DownloadRows` (list) or non-macOS grid.
   - `toggleDownloadsPause(gids:)` filters `canTogglePause` (which matches both `.active`/`.queued` and `.inactive`) and invokes `toggleDownloadPause`, which would invert mixed selections (`SELECT-06`). Separate explicit `pauseDownloads` and `resumeDownloads` actions with independent gating are required.
   - `deleteDownloads` swallows per-item errors (`catch { continue }`), clears all `gids` from `selectedGIDs` even on failure, and emits no toast or partial-failure summary (`SELECT-05`).
   - `binding` only prunes selection instead of clearing it when `folderFilter` or search changes (`SELECT-02`), and `DownloadGalleryItem` unconditionally attaches `.swipeActions`, `.contextMenu`, and item `.accessibilityActions` (`SELECT-07`).
4. **Design reconciliation needed before UI-SPEC & planning:** `../ehpanda-design/app/ehpanda-app.pen` (`STATUS.md` Updated `2026-12-30`), `09-favorites.md`, and `10-downloads.md` lack iOS/iPadOS/visionOS selection-mode boards and behavior specs, lack `Favorites` selection on macOS, and contain a direct conflict in `Downloads-Selection-Mac` (toolbar-less click/marquee + right-click batch context menu vs. `SELECT-01` toolbar `Select`/`Done` and `SELECT-07` disabled context menus while selecting).

---

## 1. Existing Select-Mode Precedent (`SettingFeature/MyTags/`)

Inspected files:
- `AppPackage/Sources/SettingFeature/MyTags/MyTagsReducer.swift`
- `AppPackage/Sources/SettingFeature/MyTags/MyTagsReducer+SelectedTags.swift`
- `AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift`
- `AppPackage/Sources/SettingFeature/MyTags/MyTagRow.swift`
- `AppPackage/Tests/SettingFeatureTests/MyTagsSelectTests.swift`
- `AppPackage/Tests/SettingFeatureTests/MyTagsDeleteTagsTests.swift`
- `AppPackage/Tests/SettingFeatureTests/MyTagsInFlightTests.swift`

### Proven Patterns to Reuse

- **Reducer-owned selection state & computed gates:**
  - `isSelecting = false`, `selectedTagIDs: Set<Int> = []`, `selectedTagsRequest: SelectedTagsRequest?` (`.move` / `.delete`).
  - `canStartSelecting` guards non-empty items and no conflicting background mutation.
  - `areAllTagsSelected` drives the leading `Select All` / `Deselect All` toggle (`SELECT-02`).
  - `canMoveTags` / `canDeleteTags` require `isSelecting && !selectedTagIDs.isEmpty && !isChangingSelectedTags`.
  - `endSelecting(&state)` resets `isSelecting = false`, `selectedTagIDs = []`, and `selectedTagsRequest = nil` in one helper.
- **In-flight mutation gating:**
  - While `selectedTagsRequest != nil`, `Select All`/`Deselect All`, `Done`, `Move`, `Delete`, and row selection input are disabled (`.selectionDisabled(store.isChangingSelectedTags)` on iOS/visionOS; `.disabled(store.isChangingSelectedTags)` on macOS).
  - The active bottom-bar button swaps to `ProgressView()` (`.controlSize(.small)` on macOS) with `.accessibilityLabel(...)`.
  - On failure, `isSelecting` and `selectedTagIDs` stay intact and the failure is surfaced without losing selection (`SELECT-04` parity).
- **Navigation chrome during select mode:**
  - Dynamic `.navigationTitle`: when selecting, shows `"Select Tags"` when count is 0 and `"%#@count@ Selected"` when `> 0`, with `.toolbarTitleDisplayMode(store.isSelecting ? .inline : .automatic)`.
  - `.platformNavigationBarBackButtonHidden(store.isSelecting)` and `#if !os(macOS) .toolbar(store.isSelecting ? .hidden : .automatic, for: .tabBar) #endif`.
- **Anchored confirmation dialog:**
  - `.confirmationDialog($store.scope(\.$deleteTagsDialog, action: \.deleteTagsDialog))` is attached directly to `deleteButton` in the toolbar (per `AGENTS.md` Confirmation dialog and alert placement), and `DeleteTagsDialog` snapshots explicit IDs (`tagIDs: [Int]`) at tap time so confirmation re-validates cleanly.
- **Selection pruning & teardown:**
  - On page refresh (`fetchTagSetDone`), `selectedTagIDs` is intersected with still-present items; on full reload (`fetchMyTags`) or session expiration/failure, `endSelecting(&state)` clears selection.
- **Accessibility:**
  - Selected rows carry `.accessibilityAddTraits(isSelected ? .isSelected : [])`.
  - Note: `MyTagsView` relies on SwiftUI `List(selection:)` + `EditMode` on iOS/visionOS and custom row buttons with `.checkmarkCircleFill`/`.circle` on macOS (`Form`).

### Why Phase 28 Diverges from `EditMode` / `List(selection:)`

- `GalleryList` and `DownloadsView` support both `List` (`DetailList` / `DownloadRows`) and `LazyVGrid` (`GridList` / grid) across iOS, iPadOS, macOS, and visionOS.
- `LazyVGrid` has no `List(selection:)` or `EditMode` support.
- `SELECT-01` requires keeping the exact selection across a layout switch (`List` <-> `LazyVGrid`) and rotation.
- Therefore, as noted in `.planning/ROADMAP.md` (Phase 28 Notes), **reducer-owned selection (`isSelecting: Bool`, `selectedGIDs: Set<String>`) driving custom row/tile tap behavior and visual selection chrome in both `List` and `LazyVGrid` is the required unified architecture.**

---

## 2. Favorites Batch Seams (`SELECT-01`..`SELECT-04`, `SELECT-07`)

### 2.1 Networking & Parser (`NetworkingFeature`, `ParserFeature`, `FavoritesClient`)

Inspected files:
- `AppPackage/Sources/NetworkingFeature/Request+Account.swift`
- `AppPackage/Sources/ParserFeature/Parser+Favorite.swift`
- `AppPackage/Sources/FavoritesClient/FavoritesClient.swift`
- `AppPackage/Tests/ParserFeatureTests/Other/FavoritesResponseParserTests.swift`

Phase 24 already shipped the exact batch request, parser validation, and client surface required for `SELECT-03` and `SELECT-04`:

- **Endpoint & Form-POST Parameters (`ModifyFavoritesRequest`):**
  - Target URL: `Defaults.URL.favorites(host: host)` (`<host>/favorites.php` for `.ehentai` or `.exhentai`).
  - Method: `POST`, `Content-Type: application/x-www-form-urlencoded`.
  - Body fields (`URLQueryItem` encoded via `formURLEncodedString()`):
    - `ddact`: `"fav0"`..`"fav9"` (`ModifyFavoritesAction.move(favIndex)`) or `"delete"` (`ModifyFavoritesAction.delete`).
    - `modifygids[]`: one entry per `gid` in `gids` (validated non-empty and `isPositiveNumericGID`).
    - `apply`: `"Apply"`.
  - Note on `favcat` context: `ModifyFavoritesRequest` posts directly to `favorites.php` without a `favcat` query parameter. E-Hentai processes `ddact` + `modifygids[]` across the signed-in account's favorites regardless of which `favcat` is viewed and preserves favorite notes and favorited dates (`FAV-07`, `FAV-11`).
  - **Single-attempt policy:** `fetch(request, in: urlSession, attempts: 1)`, followed by `try requireSuccessStatus(response)`.
- **Response Validation & Atomic vs Partial Behavior (`Parser.parseModifyFavoritesResponse`):**
  - Rejects `parseResponseError(doc:)`, login walls (`-> .loginRequired`), `//div[@class='d']` error boxes (`-> .parseFailed`), and any 2xx HTML lacking both `//form[@id='favform']` + `//select[@id='favsel']` and all 10 `.fp` category boxes (`favorites.php?favcat=`).
  - Because `favorites.php` executes one server-side form POST per batch, `FavoritesClient.moveFavorites(host, gids, favIndex)` and `FavoritesClient.removeFavorites(host, gids)` are **atomic in the client**: either the response passes validation (`Void`) or the call throws `AppError` (attempts = 1).
- **Client API (`FavoritesClient`):**
  - `moveFavorites: (GalleryHost, [String], Int) async throws(AppError) -> Void`
  - `removeFavorites: (GalleryHost, [String]) async throws(AppError) -> Void`

### 2.2 Shared State & Cache Sync (`GalleryFavoritesReducer`, `FavoritesReducer`, `TabBarReducer`)

Inspected files:
- `AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift`
- `AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift`
- `AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift`
- `AppPackage/Sources/FavoritesFeature/FavoritesView.swift`
- `AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift`
- `AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesReducerTests.swift`
- `AppPackage/Tests/FavoritesFeatureTests/FavoritesCacheMutationTests.swift`

Already implemented in `GalleryFavoritesReducer`:
- `.move(gids: [String], slot: Int)` and `.remove(gids: [String])`:
  - Guard `state.inFlightGIDs.isDisjoint(with: Set(gids))` and insert all `gids` into `inFlightGIDs`.
  - On success: update `@Shared(.favoriteMarks)` (`marks[gid] = .favorited(slot)` / `.notFavorited`), emit `.delegate(.didMove(gids: gids, slot: slot))` or `.delegate(.didRemove(gids: gids))`, and trigger `.success` haptic.
  - On failure: leave `@Shared(.favoriteMarks)` untouched, trigger `.error` haptic, and present one persistent diagnostic toast (`AppAlertState.favoritesFailure(.changeCategory / .remove, gid: gids.joined(separator: ","), error: error)`). Note: `AppError+Context.favoritesFailure` omits `.gid` when `gid` contains commas, so batch failure diagnostics stay clean without parsing errors.

Already implemented in `FavoritesReducer`:
- `.favorites(.delegate(.didRemove(let gids)))` -> `applyRemovedFavorites(gids: gids, recordFocus: true, state: &state)`:
  - Removes all `gids` from every cached category in `rawGalleries`.
  - Marks `emptyFavoritesIndices` (if `keyword.isEmpty`) or `.failed(.notFound)` (if searching) when a category becomes empty with no `nextCursor`.
  - Triggers `.fetchMoreGalleries` if the active `favoritesIndex` emptied while `hasNextPage() == true`.
  - Computes `pendingVoiceOverFocus` via `nextFocusTarget(removing:from:)`.
- `.favorites(.delegate(.didMove(let gids, let slot)))` -> `applyMovedFavorites(gids: gids, slot: slot, recordFocus: true, state: &state)`:
  - Updates `favoriteTagIndex` and `favoriteTagName` for moved GIDs in `rawGalleries[-1]` (All, `-1`).
  - Removes moved GIDs from all specific categories `0...9` except `targetSlot`.
  - Invalidates `targetSlot` cache (`invalidateCategoryCache(targetSlot)`).
  - Triggers `.fetchMoreGalleries` if viewing a specific category (`favoritesIndex != -1 && favoritesIndex != targetSlot`) that emptied while `hasNextPage() == true`.
- `TabBarReducer` forwards `FavoritesReducer` and `DownloadsReducer` `GalleryFavoritesReducer.Delegate` actions to keep `FavoritesReducer` caches synced cross-tab (`externalFavoritesRemoved`, `externalFavoritesMoved`).

### 2.3 Favorites Gaps to Implement in Phase 28

1. **Selection state & confirmation in `FavoritesReducer`:**
   - Add `isSelecting = false`, `selectedGIDs = Set<String>()`, `@Presents public var confirmationDialog: ConfirmationDialogState<Dialog>?`, and `pendingBatchAction: BatchAction?` (or derive in-flight state from `favorites.inFlightGIDs` / `isMutatingSelection`).
   - Note: `FavoritesReducer` must disable selection controls while `favorites.inFlightGIDs` is non-empty for the active batch, keep `isSelecting` and `selectedGIDs` on batch failure (`SELECT-04`), and exit selection mode (`isSelecting = false`, `selectedGIDs = []`) on `.favorites(.delegate(.didMove))` / `.favorites(.delegate(.didRemove))` when triggered from selection mode.
   - `Move to` / `Change Category` menu in Favorites selection mode:
     - When `favoritesIndex != -1` (viewing a specific category `0...9`), the current category (`favoritesIndex`) should be checked and disabled (or excluded), matching single-item `Change Category` behavior (`Favorites-ContextMenu-States`).
     - When `favoritesIndex == -1` (viewing `All`), selected rows may span multiple categories: if all selected rows share one `favoriteTagIndex`, check/disable that slot; otherwise show no checkmark and enable all 10 slots (matching `GalleryGridBatchContextMenu` lines 47-60!).
   - `Remove` confirmation (`SELECT-04`):
     - Single `.confirmationDialog` anchored on the Remove button (per `AGENTS.md`), stating the exact count of selected galleries (including count = 1 when in selection mode).
     - `Dialog` enum snapshots `gids: [String]` at tap time so background updates cannot retarget confirmation.
2. **Selection clearing & pruning rules (`SELECT-02`):**
   - Clear selection (`isSelecting = false` or `selectedGIDs.removeAll()` - clarify with design whether folder/sort/search change clears `selectedGIDs` only or also exits `isSelecting`; clearing `selectedGIDs` at minimum, and note `MyTagsReducer` calls `endSelecting` on full fetch/failure) when:
     - Folder changes: `.setFavoritesIndex` (when index actually changes).
     - Sort order changes: `.selectSortOrder` (when order changes and triggers reload).
     - Search changes: on search submit (`.fetchGalleries(keyword:)` / `.onSubmit(of: .search)` / QuickSearch selection / DateSeek selection), and consider whether clearing search text (`keyword` -> `""`) or modifying `keyword` clears `selectedGIDs`. Note `FavoritesView` uses `.searchable(text: $store.keyword)` where site search runs on submit, unlike Downloads' live-as-you-type filter; check `SELECT-02` wording ("when the folder, order or search changes") so both committed search changes and clearing search reset selection cleanly.
     - Sign-out / session loss (`!didLogin` or `.loginRequired`): exit selection mode and clear `selectedGIDs`.
   - On pagination (`fetchMoreGalleriesDone`) or single-page refresh (`fetchGalleriesDone` without context change): keep `isSelecting` and prune `selectedGIDs` against currently loaded `galleries` (if a refresh dropped items, intersect with `Set(galleries.map(\.gid))`).
   - Layout switch (`Setting.galleryListPresentation[.favorites]`) and rotation: `isSelecting` and `selectedGIDs` live in `FavoritesReducer.State`, so they persist unchanged (`SELECT-01`).
3. **UI wiring in `FavoritesView` & `GalleryList`:**
   - Pass `isSelectionActive: store.isSelecting` (already accepted by `GalleryList`!) plus `selectedIDs: store.selectedGIDs` and `onToggleSelection: { store.send(.toggleSelection($0)) }`.
   - When `store.isSelecting` is true, `GalleryList` disables `.contextMenu` and item `.accessibilityActions` (`SELECT-07`), and `DetailList`/`GridList` intercept tap to toggle selection instead of navigating or triggering `GalleryReadInteraction`.

---

## 3. Downloads Batch Seams (`SELECT-01`..`SELECT-02`, `SELECT-05`..`SELECT-07`)

Inspected files:
- `AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift`
- `AppPackage/Sources/DownloadsFeature/DownloadsView.swift`
- `AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift`
- `AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift`
- `AppPackage/Sources/DownloadsFeature/DownloadRowReducer.swift`
- `AppPackage/Sources/DownloadsFeature/AppError+ActionFailureToast.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+PublicAPI.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Scheduling.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Execution.swift`
- `AppPackage/Sources/AppModels/Download/DownloadedGallery+SupportTypes.swift`
- `AppPackage/Tests/DownloadsFeatureTests/DownloadsSelectionTests.swift`

### 3.1 Existing Phase 27 Infrastructure & Exact Gaps

`DownloadsReducer.State` already contains `selectedGIDs: Set<String>`, `selectionAnchorGID: String?`, `confirmationDialog: ConfirmationDialogState<Dialog>?`, `toast: AppAlertState<Never>?`, and batch actions (`.selectGallery`, `.selectAllVisible`, `.clearSelection`, `.updateMarqueeSelection`, `.moveDownloads`, `.toggleDownloadsPause`, `.updateDownloads`, `.addFavorites`, `.deleteDownloadsButtonTapped`, `.deleteDownloads`, `.deleteDownloadsDone`).

However, Phase 27 built those solely around macOS click/Shift-click/Cmd-click/marquee + right-click context menu. Comparing against `SELECT-01`..`SELECT-07` exposes five specific seams to fix or extend:

1. **Missing explicit `isSelecting` state & cross-platform controls (`SELECT-01`, `SELECT-07`):**
   - `DownloadsReducer.State` has no `isSelecting: Bool`.
   - `DownloadGalleryItem.row` unconditionally attaches `.swipeActions(edge: .leading)`, `.swipeActions(edge: .trailing)`, `.contextMenu`, and `.accessibilityActions`.
   - `DownloadGalleryItem.grid` unconditionally attaches `.contextMenu` and item `.accessibilityActions`.
   - In SwiftUI, `.swipeActions` has no `isEnabled` flag; wrap `.swipeActions` in a conditional modifier (or `if !isSelectionActive` branch) so swipe actions are completely absent while `isSelecting` is true (`SELECT-07`). Same for `.contextMenu` (reuse/share `OptionalContextMenuModifier` / `OptionalPreviewContextMenuModifier` or equivalent) and `.accessibilityActions`.
   - In selection mode, tapping a row (`DownloadListRow`) or grid tile (`DownloadGalleryItem.grid`) must toggle `gid` in `selectedGIDs` instead of opening detail or reader.
2. **Mixed-selection Pause / Resume bug (`SELECT-06`):**
   - `DownloadsReducer.toggleDownloadsPause(let gids)` currently computes:
     `state.downloads.filter({ gids.contains($0.gid) && $0.canTogglePause })`
   - `DownloadedGallery.canTogglePause` is `true` for `.active`, `.inactive`, AND `.queued` (`DownloadedGallery+SupportTypes.swift:66-73`).
   - Calling `toggleDownloadsPause` on a mixed selection containing both active/queued and paused items would pause active items AND resume paused items, **inverting the mixed selection** in violation of `SELECT-06`.
   - **Required fix:**
     - Split into explicit `pauseDownloads(gids: [String])` (filtering `displayStatus == .active || displayStatus == .queued`) and `resumeDownloads(gids: [String])` (filtering `displayStatus == .inactive`).
     - Compute independent toolbar button enablement from `selectedDownloads`:
       - `canPauseSelected`: `selectedDownloads.contains(where: { $0.displayStatus == .active || $0.displayStatus == .queued })`
       - `canResumeSelected`: `selectedDownloads.contains(where: { $0.displayStatus == .inactive })`
       - On a mixed selection (e.g., 1 active + 1 paused + 1 completed), **both** Pause and Resume are enabled: tapping Pause pauses ONLY the active/queued subset; tapping Resume resumes ONLY the paused subset; completed/error items are untouched.
     - **TOCTOU safety check in `DownloadClient`:** `DownloadClient` currently exposes only `togglePause(String)`, not separate `pause(String)` / `resume(String)` endpoints (`DownloadCoordinator` already implements `pause(gid:)` and `resume(gid:)` + `ensureContinuedSession()`, but `DownloadClient` wraps only `togglePause`). Adding explicit `pause` / `resume` or checking state inside `DownloadCoordinator` prevents a race if an active gallery finishes or a queued gallery transitions between the tap and coordinator execution. Also aggregate batch pause/resume refusal into at most one toast if any item fails, instead of firing duplicate toasts.
3. **Batch Delete confirmation & partial-failure reporting (`SELECT-05`):**
   - `DownloadCoordinator.delete(gid:)` cancels any active task for `gid`, calls `removeGalleryFolders(gid:token:)` (removing **every** folder of that gallery per `AGENTS.md` download-folder invariant), clears queue/session/index state on success, and leaves the record intact (reloading and releasing scheduling) on failure.
   - `DownloadsReducer.deleteDownloadsButtonTapped(let gids)` currently routes `validGIDs.count == 1` to `DownloadRowReducer.deleteButtonTapped` (whose title is `"Delete Download?"` without a count). In selection mode (`SELECT-05`), confirmation must state the exact count (`"Delete %#@count@ Downloads?"` or localized singular/plural), anchored on the toolbar Delete button (`DownloadsReducer.confirmationDialog`).
   - `DownloadsReducer.deleteDownloads(let gids)` currently catches errors silently (`catch { continue }`) and `deleteDownloadsDone` runs `state.selectedGIDs.subtract(gids)` for ALL `gids`, showing **no feedback** on failure.
   - **Required fix:**
     - Return `(deletedGIDs: [String], failedGIDs: [String], firstError: AppError?)` (or equivalent) from `deleteDownloads`.
     - Subtract ONLY `deletedGIDs` from `state.selectedGIDs` (keeping failed items visible and still selected, or reporting clearly so the user sees which failed).
     - When `failedGIDs` is non-empty:
       - Partial failure (`!deletedGIDs.isEmpty`): show an error/warning toast explicitly stating how many were deleted (`SELECT-05`, e.g. `"Deleted %#@deleted@ of %#@total@ downloads"`), keep selection mode active with remaining `failedGIDs` selected, and play `.error` haptic.
       - Total failure (`deletedGIDs.isEmpty`): show error toast (e.g. `firstError?.actionFailureToast` or `"Deleted 0 of %#@total@ downloads"`), keep selection, and play `.error` haptic.
     - When all succeed (`failedGIDs.isEmpty`): exit selection mode (`isSelecting = false`, `selectedGIDs = []`).
     - Note: Check `DownloadManifest` SSOT invariant (`AGENTS.md`): batch delete operates solely through `downloadClient.delete(gid)` which reconciles disk folders + `downloadIndex` + `queueStore` + `backgroundTaskStore` + continued-processing session atomically per gallery.
4. **Clearing selection vs live observation ticks (`SELECT-02`):**
   - Currently `DownloadsReducer` `.binding` only calls `pruneSelection(state: &state)`.
   - `SELECT-02` requires clearing selection when the **folder** or **search** changes:
     - When `folderFilter` changes (check `oldValue != newValue`), clear `selectedGIDs` and `selectionAnchorGID`.
     - When `keyword` changes (note `DownloadsView` filters live on every keystroke via `$store.keyword` and `Clear Filters` sets `keyword = ""` and `folderFilter = .all`), clear `selectedGIDs` and `selectionAnchorGID` whenever `keyword` actually changes.
   - Contrast with `observeDownloadsDone` / `fetchDownloadsDone`: live download progress updates emit full snapshots continuously. Those **must only prune** GIDs that left `filteredDownloads` (e.g., deleted externally or on refresh) and **must never clear** selection on progress ticks.
   - Switching `Setting.galleryListPresentation[.downloads]` (`List` <-> `Grid`) or rotating keeps `isSelecting` and `selectedGIDs` in `DownloadsReducer.State` (`SELECT-01`).
5. **Downloads `Move to` & `Favorites` in selection mode:**
   - `DownloadsReducer.moveDownloads(gids:folderName:)` already filters `$0.displayStatus != .active && $0.folderName != folderName`. Ensure the `Move to` action in the bottom bar is enabled only when at least one selected download can move (`!moveTargetFolders.isEmpty`), and that any failure surfaces cleanly (currently `moveDownloadDone` is silent because the row stays in its folder).

---

## 4. Shared `GalleryList` & Cross-Platform Integration (`iOS`, `iPadOS`, `macOS`, `visionOS`)

Inspected files:
- `AppPackage/Sources/GalleryListComponents/GalleryList.swift`
- `AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift`
- `AppPackage/Sources/GalleryListComponents/GalleryGridSelectionMenu.swift`
- `AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift`
- `AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift`
- `AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift`
- `AppPackage/Sources/AppComponents/LibraryTitleMenu.swift`
- `AppPackage/Sources/AppFeature/View/Library/LibraryView.swift`
- `AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift`
- `AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift`
- `AppPackage/Sources/AppFeature/View/Mac/MacFocusedValues.swift`
- `AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift`
- `AppPackage/Sources/AppFeature/View/Mac/Platform/MacSelectAllMonitor.swift`
- `AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift`
- `AppPackage/Sources/AppTools/MacGridSelection.swift`
- `AppPackage/Sources/AppTools/View+PlatformToolbar.swift`
- `AppPackage/Sources/AppTools/Platform/MacMarqueeBackdrop+AppKit.swift`
- `AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift`

### 4.1 `GalleryList` (`DetailList`, `GridList`, `GalleryGridTile`)

- `GalleryList` already accepts `isSelectionActive: Bool = false` (Phase 24 seam), which sets `hasContextMenu = !isSelectionActive && ...` in `DetailList` and `GalleryGridTile` and gates `.accessibilityActions { if !isSelectionActive { ... } }`.
- Missing pieces on `GalleryList`:
  - Parameters for `selectedIDs: Set<String> = []` and `onToggleSelection: ((String) -> Void)? = nil` (or binding).
  - **`DetailList`:** When `isSelectionActive` is true, tap should call `onToggleSelection?(gallery.id)` (never `navigateAction?(gallery)`), disable `GalleryReadInteraction` double-tap/read action, render a selection indicator (e.g., circle / checkmark badge per `@design`), and apply `.accessibilityAddTraits(isSelected ? .isSelected : [])`.
  - **`GridList` & `GalleryGridTile`:**
    - Non-macOS `GridList` currently ignores selection (`isSelected` is hardcoded `false` outside `#if os(macOS)`). Needs `isSelected`, selection tap handling (`onToggleSelection?(gallery.id)` when `isSelectionActive`), visual selection chrome (per `@design`), and `.accessibilityAddTraits(isSelected ? .isSelected : [])`.
    - macOS `GridList` currently keeps `@State private var selectedIDs = Set<String>()` locally inside the view (`GalleryList.swift:481`). For `Favorites`, that local `@State` cannot drive toolbar `Done`, `Move`/`Remove` buttons, count title, `Select All` over all loaded rows in `FavoritesReducer`, or clearing on category/sort/search change (`SELECT-02`). `Favorites` needs reducer-owned selection (`selectedGIDs` in `FavoritesReducer.State`), while browse grids (`FrontPage`, `Popular`, `Watched`, `Toplists`, `History`, `SearchResults`, `GallerySearch`) keep `GridList`'s Phase 27 macOS local multi-select for `Copy Link` / `Open in Browser` / batch favorites context menu (`MAC-09`).
    - When `isSelectionActive` is true on `GalleryGridTile`, `hasContextMenu` must be `false` even if `usesMacBatchContextMenu` would otherwise be true (`SELECT-07`: right now `GalleryGridTile.hasContextMenu` line 44 returns `true` for `usesMacBatchContextMenu` without checking `!isSelectionActive`!).

### 4.2 Library Root & Navigation Chrome (`iOS`, `iPadOS`, `macOS`, `visionOS`)

- **Compact iPhone (`LibraryView` with `LibraryTitleMenu`):**
  - `LibraryNavigationTitle` sets `.navigationTitle(menu == nil ? title : "Library")`, `.navigationSubtitle(...)`, `.toolbarRole(.browser)`, and puts `LibraryTitleMenu` in `ToolbarItem(placement: .title)`.
  - During selection mode (`isSelecting == true`), `LibraryTitleMenu` must not allow switching Favorites <-> Downloads, and the title should show the selection prompt/count (`"Select Galleries"` / `"%#@count@ Selected"`), tab bar should hide (`#if !os(macOS) .toolbar(store.isSelecting ? .hidden : .automatic, for: .tabBar) #endif`), and leading/trailing toolbar items should show `Select All`/`Deselect All` and `Done`, mirroring `MyTagsView.swift`.
  - Ensure `FavoritesView` / `DownloadsView` toolbar disables `GalleryLayoutPicker` and `Filters` / `Sort Order` / `Overflow` controls (or replaces them with `Select All` / `Done`) while `isSelecting` is true. Note: if `@design` allows `GalleryLayoutPicker` while selecting (`SELECT-01`: "a layout switch or rotation keeps the selection"), clarify where the layout switch sits during selection mode (either layout picker stays accessible or user switches before/after and selection persists across layout toggle; `MyTagsView` replaces normal toolbar items with `Select All` / `Done`, whereas keeping `GalleryLayoutPicker` accessible or switching via iPad/toolbar needs an explicit `@design` call).
- **iPad (`LibrarySidebarView`):**
  - `LibraryCategoriesList` selects categories (`-1..<10`) and download folders in the sidebar.
  - Selecting another category or folder in the sidebar updates `FavoritesReducer.favoritesIndex` / `DownloadsReducer.folderFilter`, which clears selection (`SELECT-02`) cleanly if sidebar stays enabled (or exits selection mode).
- **macOS (`TabBarView`, `MacCommands`, `MacWindowBridge`, `MacSelectAllMonitor`):**
  - `MacWindowBridge` (`MacMainWindowRootView`) hosts `MacSelectAllMonitor` (`NSEvent.addLocalMonitorForEvents(matching: .keyDown)`).
  - Currently (`MacWindowBridge.swift:102-119`), `⌘A` checks `store.state.canSelectAllMacGalleryGrid` and routes `.downloads` to `.macCommandSelectAllDownloads` -> `.downloads(.selectAllVisible)` and everything else to `MacGridActiveActionDispatcher.performSelectAllInKeyWindow()`.
  - `MacSelectAllMonitor` already guards `isKeyWindow && !hasAttachedSheet && !(window.firstResponder is NSText)` so `⌘A` inside the search field selects text rather than galleries!
  - **Phase 28 updates needed for `⌘A` and `Escape` (`SELECT-07`):**
    1. `AppReducer+MacCommands.swift`: add `canSelectAllMacFavorites` / `macCommandSelectAllFavorites` (or unify `Favorites` + `Downloads` reducer-owned `selectAllVisible`), gated appropriately when `isSelecting` is active (or reconciled with `Downloads-Selection-Mac` per `@design`), and guard `!hasBlockingMacModal` + `confirmationDialog == nil`.
    2. `FavoritesView` & `DownloadsView`: `.onExitCommand` on macOS (when `!store.isSelecting` is false and no sheet/popover/search editing intercepts it) must send `.selectDoneTapped` / exit selection mode (`isSelecting = false`, `selectedGIDs = []`), not only clear `selectedGIDs`! Also note `DownloadsReducer.State.hasBlockingMacModal` in `AppReducer+MacCommands.swift:160-161` currently checks `state.destination != nil` for `favorites` and `downloads`, and does **not** check `state.confirmationDialog != nil` or `rows.contains(where: { $0.confirmationDialog != nil })` - check this so `⌘1`-`⌘4` / `⌘R` / `⌘A` cannot fire behind an open confirmation popover.
    3. `MacCommands` `Edit` menu: consider whether `Edit > Select All` (`⌘A`) should also be enabled via responder chain or `CommandGroup(after: .pasteboard)` / `MacSelectAllMonitor` so clicking `Edit > Select All` in the menu bar also works (right now `MacSelectAllMonitor` handles the `⌘A` keystroke directly, while `MarqueeBackdropNSView` handles `selectAll(_:)` only when it is first responder).
- **visionOS (`TabBarView` / `LibraryView`):**
  - Uses shared `FavoritesView` / `DownloadsView` via `AppTools` platform wrappers (`platformTopBarLeading`, `platformTopBarTrailing`, `platformBottomBar`, `platformNavigationBarBackButtonHidden`).
  - Note: `ToolbarSpacer(.flexible, placement: .platformBottomBar)` must remain `#if !os(visionOS)` (same guard as `MyTagsView.swift:118-120`).
  - Zero `UIKit` or `AppKit` imports or public type mentions in shared modules (`AGENTS.md` `PLAT-03`, enforced by `Scripts/lint/platform_build_check.py` and SwiftLint `uikit_boundary`).

### 4.3 Accessibility & Localization

- **VoiceOver count announcement (`SELECT-02`):**
  - Codebase pattern (verified in `SystemNotification/View+Toast.swift`, `ReportFormView.swift`, `FilterRuleEditorView.swift`, `FeedbackView.swift`): post `AccessibilityNotification.Announcement(String(localized: ...)).post()` directly from the view (no separate `AccessibilityAnnouncerClient` dependency exists).
  - Trigger `.onChange(of: store.selectedGIDs.count)` while `store.isSelecting` is true (using a localized count string such as `"%#@count@ selected"`), avoiding spurious announcement when leaving selection mode (`isSelecting` transitions to `false`).
  - Also announce batch completion / partial deletion errors if not already covered by `ToastMessageView` (which already posts `AccessibilityNotification.Announcement(toast.announcement)`).
- **VoiceOver traits, actions & focus:**
  - Every selectable row/tile gets `.accessibilityAddTraits(isSelected ? .isSelected : [])` and `.accessibilityIdentifier(...)`.
  - While `isSelectionActive` is true, item-level `.accessibilityActions` (Read, Favorites, Queue, Delete) are omitted (`SELECT-07`), and row tap toggles selection cleanly.
  - When batch remove/move removes items from Favorites or batch delete removes items from Downloads, restore VoiceOver focus via `pendingVoiceOverFocus` (`nextFocusTarget` in `FavoritesReducer`, and equivalent `focusedRowID` restoration in `DownloadsView`) or to the navigation bar / empty state if none remain.
- **Voice Control, Dynamic Type & Reduce Motion:**
  - Every toolbar button (`Select`, `Done`, `Select All`, `Deselect All`, `Change Category`, `Remove`, `Move to`, `Pause`, `Resume`, `Delete`) uses explicit `LocalizedStringResource` labels (no empty or hardcoded strings; passes SwiftLint `accessibility_hardcoded_string`).
  - Selection indicators and text adapt cleanly from `xSmall` to `AX5`; list/grid membership animations respect `@Environment(\.accessibilityReduceMotion)` (`reduceMotion ? nil : .default`).
- **Localization (`Scripts/catalog/check_catalogs.py`):**
  - All 6 shipped locales in `EhPanda.xcodeproj/project.pbxproj` (`knownRegions` minus `Base`): `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`.
  - Shared strings (e.g. `Select`, `Done`, `Select All`, `Deselect All`, `Select Galleries`, `%#@count@ Selected`) can live in `AppPackage/Sources/Resources/Localizable.xcstrings` with labeled forwarders in `ResourceStringSymbols.swift` (or module-local catalogs `FavoritesFeature/Resources/Localizable.xcstrings` / `DownloadsFeature/Resources/Localizable.xcstrings`).
  - **Plural rule (`AGENTS.md` + `check_catalogs.py`):**
    - Module-local catalogs MUST use named `%#@count@` substitutions (never bare `%lld`, which triggers `bare-numeric`).
    - `en` and `de` must declare identical plural category sets (e.g. `one` + `other`), while `ja`, `ko`, `zh-Hans`, `zh-Hant` MUST declare ONLY `other` (`plural-categories` rule).
    - Note existing reusable keys: `DownloadsFeature/Resources/Localizable.xcstrings` already has `delete_downloads_count` (`"Delete %#@count@ Downloads?"` - note its `en` and `de` currently have only `other`; if `1` is used, verify `one` vs `other` consistency or add singular/plural `one`+`other`), `delete_active_download`, `move_to_folder`, `pause`, `resume`; `Resources` already has `delete`, `cancel`, `change_category`, `remove_from_favorites`, `delete_downloaded_gallery`.

---

## 5. Design Gaps for `../ehpanda-design`

Reference: `../ehpanda-design/app/STATUS.md` (Updated `2026-12-30`), `../ehpanda-design/app/behavior/09-favorites.md`, `../ehpanda-design/app/behavior/10-downloads.md`, and `../ehpanda-design/app/ehpanda-app.pen`.

Before `28-UI-SPEC.md` and implementation planning can proceed, the design pass in `../ehpanda-design` needs to close the following gaps:

### 5.1 Missing Boards & Behavior in `09-favorites.md` and `ehpanda-app.pen`

1. **iOS & iPadOS Selection Mode (`Favorites`):**
   - No selection boards exist yet (suggested boards: `Favorites-Selection-iPhone`, `Favorites-Selection-Grid-iPhone`, `Favorites-Selection-RemoveConfirmation-iPhone`, `Favorites-Selection-iPad`).
   - Need exact specification for:
     - **Entry point:** Where `Select` sits in the trailing toolbar (separate icon/text button vs inside `Favorites-CategoryMenu-iPhone` overflow menu) on compact iPhone (with `LibraryTitleMenu`) and on iPad split detail.
     - **Selection-mode bars:** Leading `Select All`/`Deselect All`, title (`"Select Galleries"` / `"%#@count@ Selected"`), trailing `Done`, tab bar visibility (`hidden` on iOS/iPadOS), and whether `GalleryLayoutPicker` stays available during selection mode or selection preserves across pre-entered layout state (`SELECT-01`).
     - **Bottom action bar:** Exact order, symbols, labels, disabled states when count == 0, and in-flight `ProgressView` replacement for `Change Category` (10-category menu; current-category disabled rule when viewing `0...9` vs `All -1`) and `Remove` (destructive + `.confirmationDialog` stating exact count).
     - **Row & grid selection chrome:** Visual indicator on `GalleryDetailCell` (list row) and `GalleryThumbnailCell` (grid tile) when `isSelectionActive == true` (selected vs unselected states, checkmark/circle placement, border/overlay, Dynamic Type AX5 behavior).
     - **iPad sidebar (`LibraryCategoriesList`):** Behavior when tapping another category in the sidebar while selecting (clears selection and switches category vs exits selection mode).
2. **macOS (`Favorites`):**
   - `09-favorites.md` (`Library-Mac`) has no selection-mode specification and `ehpanda-app.pen` has no `Favorites-Selection-Mac` board. Needs reconciled `Select`/`Done` + `⌘A`/`Escape` behavior matching `Downloads` below.

### 5.2 Missing Boards & Reconciliation in `10-downloads.md` and `ehpanda-app.pen`

1. **iOS & iPadOS Selection Mode (`Downloads`):**
   - No selection boards exist yet (suggested boards: `Downloads-Selection-List-iPhone`, `Downloads-Selection-Grid-iPhone`, `Downloads-Selection-DeleteConfirmation-iPhone`, `Downloads-Selection-iPad`).
   - Need exact specification for:
     - **Entry point:** `Select` placement beside `GalleryLayoutPicker` and `Filters` (`dial.low`), disabled state when list is empty.
     - **Selection-mode bars & bottom action bar:** Leading `Select All`/`Deselect All`, title (`"Select Galleries"` / `"%#@count@ Selected"`), trailing `Done`, and exact bottom bar items, symbols, and ordering for:
       - `Pause` and `Resume` (separate controls vs menu/group; independent enablement on mixed selections per `SELECT-06`).
       - `Delete` (destructive, anchored `.confirmationDialog` stating exact count including `count == 1`, and partial-failure toast wording per `SELECT-05`).
       - Whether `Move to` (local folders) and/or `Update` / signed-in `Favorites` actions are also included on the iOS/iPadOS bottom bar or toolbar overflow.
     - **Row & grid selection chrome:** Shared with `GalleryList` (`GalleryDetailCell` + `GalleryThumbnailCell`) when `isSelectionActive == true`.
2. **Reconciling `Downloads-Selection-Mac` with `SELECT-01` & `SELECT-07`:**
   - Current `10-downloads.md` (`Downloads-Selection-Mac`, lines 203-213) specifies: click/Shift-click/Cmd-click/marquee directly on the grid, **"no cover checkboxes and no toolbar change (the normal Downloads toolbar stays unchanged)"**, and right-clicking a selected cell opens a batch context menu.
   - `SELECT-01` requires entering selection mode from a **toolbar control** and leaving with **Done**, and `SELECT-07` requires **context menus disabled while in selection mode**, with `⌘A` selecting all and `Escape` leaving selection mode.
   - **Designer decision needed:** Reconcile how macOS `Select`/`Done` mode works on both `Favorites` and `Downloads` (e.g., `Select` button in toolbar enters selection mode with `Select All`, `Done`, batch action controls in toolbar/action bar, `⌘A` selecting all, `Escape` leaving selection mode, and context menus disabled during selection mode per `SELECT-07`; and decide whether Phase 27's non-toolbar Cmd/Shift/marquee selection outside `Select` mode is retained as a pointer convenience when not in `Select` mode or unified into `Select` mode).
3. **visionOS (`Library-Vision`):**
   - Add selection-mode behavior (`Select`/`Done`, batch action placement, gaze/pinch selection) to `09-favorites.md` and `10-downloads.md` under `Library-Vision`.

---

## 6. Testing & Verification Plan

### Unit & Reducer Tests (`FeatureTests` & `FeatureTests-macOS`)

- **`AppPackage/Tests/FavoritesFeatureTests/`** (add `FavoritesSelectionTests.swift`):
  - Enter/exit selection mode (`selectTapped`, `selectDoneTapped`), `Select All` (all loaded rows) / `Deselect All`, action gating when 0 selected (`SELECT-01`, `SELECT-02`).
  - Selection cleared on folder change (`setFavoritesIndex`), sort order change (`selectSortOrder`), search submit/clear, and sign-out (`SELECT-02`); pruned on refresh/pagination.
  - Layout toggle (`setting.galleryListPresentation[.favorites]`) preserves `isSelecting` and `selectedGIDs` (`SELECT-01`).
  - Batch Move (`SELECT-03`): single `FavoritesClient.moveFavorites` call (`attempts: 1`), updates `@Shared(.favoriteMarks)`, removes from specific category `0...9` while keeping in `All (-1)` with updated slot, invalidates target cache, triggers `fetchMoreGalleries` if emptied with `nextCursor`, exits selection mode.
  - Batch Remove (`SELECT-04`): single `.confirmationDialog` stating exact count, single `FavoritesClient.removeFavorites` call (`attempts: 1`), updates `@Shared(.favoriteMarks)`, updates all cached categories; failure keeps selection & `isSelecting`, plays `.error` haptic, shows single diagnostic toast.
- **`AppPackage/Tests/DownloadsFeatureTests/`** (extend `DownloadsSelectionTests.swift`):
  - Enter/exit `isSelecting`, `Select All` over `filteredDownloads` (respecting active folder/search filter), action gating when 0 selected (`SELECT-01`, `SELECT-02`).
  - Selection cleared on `folderFilter` or `keyword` change (`SELECT-02`), while preserved (only pruned for removed IDs) across live `observeDownloadsDone` progress snapshots.
  - Layout toggle (`setting.galleryListPresentation[.downloads]`) preserves `isSelecting` and `selectedGIDs` (`SELECT-01`).
  - Mixed selection Pause/Resume (`SELECT-06`): mixed `[.active, .queued, .inactive, .completed, .error]` enables both Pause and Resume; Pause acts ONLY on `[.active, .queued]`; Resume acts ONLY on `[.inactive]`; never inverts mixed state.
  - Batch Delete (`SELECT-05`): confirmation states exact count (including `1`), removes all folders per gallery via `downloadClient.delete`, handles partial failure (e.g., 2 deleted of 3: subtracts only deleted GIDs from `selectedGIDs`, retains failed item, shows toast stating `"2"` deleted).
- **`AppPackage/Tests/GalleryListComponentsTests/` & `AppPackage/Tests/HostedViewTests/`**:
  - `isSelectionActive` disables `.contextMenu`, `.swipeActions`, and item `.accessibilityActions` (`SELECT-07`), applies `.isSelected` accessibility trait, announces count changes via `AccessibilityNotification.Announcement` (`SELECT-02`), and passes Dynamic Type / Reduce Motion pins.
- **`AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift`**:
  - `⌘A` selects all loaded items on both Favorites and Downloads (ignoring when search field `NSText` is first responder or modal/dialog is open); `Escape` exits selection mode (`SELECT-07`).

### UI & Visual Tests

- **`EhPandaUITests` (`UITests`, `UITests-iPad`) & `EhPandaMacUITests` (`UITests-macOS`):**
  - Enter/exit selection mode in Favorites & Downloads (list + grid), Select All, layout switch keeping selection, disabled swipe/context menu during selection, Mac `⌘A` & `Escape`.
- **`VisualSnapshotTests` (`SnapshotMatrix` & `Scripts/visual/snapshot_advisory.py`):**
  - Add selection-mode scenarios to `FavoritesViewSnapshot.swift` and `DownloadsViewSnapshot.swift`, register in `ScenarioCatalog.providers` and `scenarios.json`, measure `PageHeights` via `--measure-heights` / `snapshot_heights.py`, and run `python3 Scripts/visual/snapshot_advisory.py --groups favorites,downloads`.

### Required Gate Commands

- `Scripts/lint/fast_check.sh` (repo check, `check_catalogs.py` across all 6 shipped locales, script tests, cookie audit, Ruff, ShellCheck, shfmt, actionlint)
- `python3 Scripts/lint/lint_check.py --swiftlint all` (and full `lint_check.py` before completion)
- `python3 Scripts/lint/platform_build_check.py --platform macos --output <dir>`
- `python3 Scripts/lint/platform_build_check.py --platform visionos --output <dir>`
- `xcodebuild test` on `FeatureTests` (iOS + iPadOS), `FeatureTests-macOS` (macOS), and `UITests` / `UITests-iPad` / `UITests-macOS`
