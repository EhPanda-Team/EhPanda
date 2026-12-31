# Phase 28: Selecting Several Galleries - Context

**Gathered:** 2026-12-31
**Status:** Ready for execution. Tasks that need new copy or a design answer name the gate they wait for.

<domain>
## Phase Boundary

Select several galleries on the Favorites page and on the Downloads page and act on them together.

- iPhone and iPad: a selection mode with a selection bar at the top, a badge on every cover and a one-line action row at the bottom. Favorites offers Move and Remove. Downloads offers Pause, Resume and Delete.
- macOS: the existing Finder-style selection and the existing context menu for several galleries, brought in line with the design. No selection mode and no new selection UI.
- Not in this phase: selection on any other list, sharing or exporting a selection, new batch actions on iPhone and iPad beyond the five above, a visionOS selection design.

Requirements: SELECT-01 to SELECT-07.
</domain>

<decisions>
## Implementation Decisions

### Platforms and controls

- **D-01:** On macOS, moving and deleting several galleries updates the existing context menu. No selection UI is added there: no `Select` button, no confirm button, no checkboxes, no changed toolbar. Selection is Finder-style.
- **D-02:** On iPhone and iPad, selection mode ends with an icon-only confirm button made with `Button(role: .confirm)`. It has no "Done" text label.
- **D-03:** On iPad, the ground of the top toolbar matches the page below it: the grouped background over the list, the system background over the grid, which keeps it (designer, 2026-12-31, card 26321). The bottom edge uses the real system scroll edge effect, never a drawn gradient and never a solid footer. The gradient on the boards stands in for the system effect.
- **D-04:** The bottom action row stays on one line, with its type capped at Extra Large as drawn. The AX5 layouts are built as drawn.

### Selection mode on iPhone and iPad

- **D-05:** `Select`, the first row of the overflow menu in a section of its own, starts selection mode (design answer G-01). `Select` in a gallery's press-and-hold menu and VoiceOver actions starts it with that gallery selected (G-20). The overflow row is disabled while the page has no gallery, and on Favorites also while signed out. A layout switch or a rotation keeps the mode and the selection.
- **D-06:** The selection bar holds `Select All` at the leading edge (`Deselect All` once every loaded gallery is selected), the count as a centred headline, and the layout switch and the confirm button at the trailing edge. The layout switch is one tap and shows the layout it switches to. It offers only List and Grid: the sort order cannot be changed while selecting (G-19). The bar's text is left to iOS, as in the normal bar (design answer 26172, 2026-12-31): where there is no room, the count is left out and `Select All` stays whole.
- **D-07:** Both cells (list and grid) show the selection badge at the bottom trailing corner of the cover, and a ring in the tint colour around the cover when selected. Badge and ring never cover the category badge and never move the layout.
- **D-08:** While selecting, a tap or click on a cell toggles it and never opens or reads. Swipe actions, context menus and the row's custom accessibility actions are absent.
- **D-09:** Changing the category or folder, the sort order (Favorites), the search query or the active tab clears the selection and ends selection mode. Sending the same value again does neither.
- **D-10:** The action row takes the place of the tab bar on iPhone and floats centred at the bottom of the detail column on iPad. The iPad keeps its tabs in a regular width and hides them in a compact one (G-06).
- **D-26:** Outside selection mode, Favorites on iPhone and iPad has one bar button for the layout and the sort order (G-19).

### Batch actions

- **D-11:** Favorites: Move sends one request for all selected galleries and keeps their notes. Remove asks once, in a confirmation that states the count, and then sends one request.
- **D-12:** Downloads: Pause applies to active and queued downloads only, Resume to paused and failed downloads only. A mixed selection is never inverted. Each control is disabled while it applies to nothing. Delete asks once, in a confirmation that states the count.
- **D-13:** A failed batch is attempted once, keeps the selection, plays the error haptic and shows one toast.
- **D-14:** When only some downloads could be deleted, the app says how many could not be deleted (design answer G-05) and keeps the failed ones selected.

### Accessibility and input

- **D-15:** VoiceOver hears every change of the count and the selected state of each cell. After a batch takes galleries away, focus moves to the next remaining gallery or to the empty state.
- **D-16:** At accessibility sizes list rows stack and the iPhone grid becomes one full-width column with the category badge below the statistics, as drawn. Every control of the action row supports the Large Content Viewer.
- **D-17:** iPad with a pointer and keyboard: hover highlights, a click toggles, secondary click does nothing, Tab and the arrow keys move, Space and Return toggle, Escape ends selection mode.

### macOS

- **D-18:** On the Favorites and Downloads pages a click selects one gallery, Command-click toggles, Shift-click selects a range, a double-click opens, Command-A and Edit > Select All select every loaded gallery, and Escape or a click on empty space clears. Return opens a single focused selection. Changing the category, folder, order, search or sidebar destination clears. Other browse pages keep their click behaviour.
- **D-19:** The Favorites menu for several galleries is Copy Link, Open in Browser, a divider, Change Category and Remove from Favorites. Change Category sends one request. Remove asks in one alert that states the count. Add to Favorites stays above Change Category while a selected gallery is not a favorite (G-10).
- **D-20:** The Downloads menu for several galleries keeps the order of the single-gallery menu (design answer G-08, 2026-12-31, replaces the earlier order): Copy Link, Open in Browser | Move to | Update, Pause, Resume | the favorites actions when signed in | `Delete N Downloads`, which asks in one alert that states the count.

### How the work is done

- **D-21:** Every new or changed user-facing string comes from the approved six-language pack `28-STRINGS.json` in this folder. No plan writes, translates or shortens a string. The pack is complete (18 keys, 2026-12-31). Where the English on a board differs from it, the pack wins. Section 7 of `28-UI-SPEC.md` names the plan that adds each key.
- **D-22:** A design gap is answered before the task that needs it. Answers are recorded in `28-DESIGN-ANSWERS.md` in this folder, one `- **G-NN:** ...` line each. No plan picks an answer by itself.
- **D-23:** "On physical iPhones and iPads, use Device MCP only. Never run a UI test there, not even as a fallback. If Device MCP can't do something, stop, show the owner what you tried, and wait for his yes before using any other tool or anything that brings up a passcode prompt. Put this rule in every helper's brief. No brief may make an exception."
- **D-24:** The reducers own the selection, in one shared value type used by both pages and both layouts. Views hold no copy of it.
- **D-25:** A page is done only when the running app has been compared with its board by eye, element by element, on the simulator or in the macOS app. Tests and measurements do not replace that comparison.

### Claude's Discretion

- File names inside the new `Selection` folder, private helper names, test fixtures and the order of commits within a plan.
- How the batch pause and resume report per-gallery results internally, as long as D-12 and D-13 hold.
</decisions>

<specifics>
## Specific Ideas

- The accepted design has more than once not been built as designed. Each plan therefore names its boards and behaviour lines, and its live check lists what to look at.
- My Tags already has a selection mode (`AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift`). It is the code precedent for hiding the tab bar, the inline title and the in-flight look. The boards of this phase win where they differ.
- The explicit pause and resume calls exist to make D-12 true at the moment of the call: the status is read inside the download actor, not in the view.
</specifics>

<canonical_refs>
## Canonical References

Read these before planning or building.

- `28-UI-SPEC.md`: boards, behaviour lines, contracts, the strings and who adds them, and design gaps.
- `28-RESEARCH.md`: architecture and seams. Where it disagrees with this file, this file wins (see "Research corrections" below).
- `../ehpanda-design/app/ehpanda-app.pen` and `../ehpanda-design/app/STATUS.md` (Updated 2026-12-31): the boards.
- `../ehpanda-design/app/behavior/09-favorites.md` lines 167 to 190, `../ehpanda-design/app/behavior/10-downloads.md` lines 205 to 223, `../ehpanda-design/app/behavior/08-library.md` lines 99 to 110.
- `AGENTS.md`: confirmation placement (line 31), scroll edges (line 54), strings, platform boundaries.
- `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`: the scroll host rows of Favorites, Library and Downloads.

### Research corrections

- Its macOS advice (a toolbar `Select` and Done, context menus switched off) is replaced by D-01, D-18, D-19 and D-20.
- Its section on missing boards is out of date. The boards exist since the 2026-12-31 update.
- It says Resume covers paused downloads only. The design says paused or failed (D-12).
- It says success ends selection mode. The design does not say that (gap G-02).
- It does not mention that a plain click opens a gallery on the macOS Favorites page, that `togglePause` refuses a failed download, or that the delete message counts paused downloads as active.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets

- `AppPackage/Sources/AppTools/MacGridSelection.swift`: pure rules for toggle, range and marquee.
- `AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift`: `.move(gids:slot:)` and `.remove(gids:)` already send one request, show one toast and play haptics.
- `AppPackage/Sources/AppComponents/FavoriteCategoryPickerSheet.swift`: the category picker.
- `AppPackage/Sources/GalleryListComponents/GalleryGridSelectionMenu.swift`: the macOS menu for several galleries (`GalleryGridBatchContextMenu`).
- `AppPackage/Sources/AppTools/`: `.platformScrollEdgeEffect`, `.interactiveHover`, the glass wrappers.

### Established Patterns

- Confirmations hang on the stable control that triggers them.
- Downloads state comes from `observeDownloads`; the manifest on disk is the single source of truth.
- Strings live in the module's catalog, or in `AppPackage/Sources/Resources` with a hand-written accessor in `ResourceStringSymbols.swift`.

### Integration Points

- `AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift` (tab and Library source changes), `AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift` (sidebar changes), `AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift` (Select All).
- `AppPackage/Sources/DownloadClient/`: explicit pause and resume beside `togglePause`.
</code_context>

<deferred>
## Deferred Ideas

- Selection on Front Page, Popular, Watched, Toplists, History and search results on iPhone and iPad.
- Move for several downloads on iPhone and iPad. The design draws three actions only.
- A selection design for visionOS (gap G-17).
</deferred>
