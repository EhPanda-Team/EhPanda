---
phase: "28"
slug: selecting-several-galleries
title: "Selecting Several Galleries"
status: approved
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2026-12-31"
design_coverage: "complete for the boards listed; open points in section 8"
platforms: "iOS, iPadOS, macOS"
created: "2026-12-31"
updated: "2026-12-31"
---

# Phase 28 - UI Design Contract

> Sizes, colours, materials and type live only in `../ehpanda-design/app/ehpanda-app.pen` (Updated 2026-12-31). This file is an index: it names boards, behaviour lines and contracts and repeats no token value. Open the board before building and again before calling the work done.

## 1. Coverage

| Requirement | Boards | Behaviour docs (`../ehpanda-design/app/`) | Status |
|---|---|---|---|
| SELECT-01 enter and leave, both layouts | `Favorites-Selection-iPhone`, `Favorites-Grid-Selection-iPhone`, `Favorites-Selection-iPad`, `Downloads-Selection-iPhone`, `Downloads-Grid-Selection-iPhone`, `Downloads-Selection-iPad` | `behavior/09-favorites.md` 167-172, `behavior/10-downloads.md` 210-215 | Ready; `Select` placement open (G-01) |
| SELECT-02 count, select all, clearing | the same six boards | `behavior/09-favorites.md` 172-174, 180; `behavior/10-downloads.md` 210-223 | Ready; strings missing |
| SELECT-03 move favorites | the Favorites boards; `Favorites-Selection-Mac` | `behavior/09-favorites.md` 175-178, 183-190 | Ready; mixed category open (G-04) |
| SELECT-04 remove favorites | `Favorites-Remove-Confirmation-iPhone`; `Favorites-Selection-Mac` | `behavior/09-favorites.md` 175-179, 183-190 | Ready; macOS alert not drawn (G-08) |
| SELECT-05 delete downloads | `Downloads-BatchDelete-Confirmation-iPhone`; `Downloads-Selection-Mac` | `behavior/10-downloads.md` 205, 210-223 | Ready; partial failure form open (G-05) |
| SELECT-06 pause and resume downloads | the Downloads boards | `behavior/10-downloads.md` 205, 210-223 | Ready |
| SELECT-07 gestures off, keyboard | all selection boards; `Favorites-Selection-Mac`, `Downloads-Selection-Mac` | `behavior/09-favorites.md` 174, 181, 183-190; `behavior/10-downloads.md` 205, 210-223; `behavior/08-library.md` 99-110 | Ready |

Components: `SelectionBadge`, `SelectionBadge/Unselected`, `SelectionToolbar`, `SelectionToolbar/Downloads`. Their code home is `AppPackage/Sources/GalleryListComponents/`.

Appearances drawn: light for every board; dark for Favorites list, grid, iPad and macOS; AX5 for the list and grid of both pages on iPhone.

## 2. Selection mode on iPhone and iPad

- **Selection bar.** Leading `Select All` or `Deselect All`; the count centred; trailing layout switch, then the icon-only confirm button (`Button(role: .confirm)`, no text label). With nothing selected the centre reads as the design's empty-selection title for that page.
- **Layout switch.** One tap. The glyph is the layout you switch to. The normal toolbar keeps its existing picker.
- **iPhone.** The boards show no search field and no tab bar while selecting. Content starts below the selection bar.
- **iPad.** The boards keep the sidebar and the search field and show no top tab bar. The ground of the top toolbar matches the grouped background.
- **Cells.** Badge at the bottom trailing corner of the cover in both layouts, ring around the cover when selected, category badge clear of both.
- **Action row.** Favorites: Move, Remove. Downloads: Pause, Resume, Delete. One line, capped type, Large Content Viewer. The edge behind it is the system scroll edge effect.
- **Confirmation.** A system confirmation dialog on the Remove or Delete control. Title, message and action state the count as drawn.

## 3. macOS

- No new control. Selected galleries carry the border drawn on `Favorites-Selection-Mac` and `Downloads-Selection-Mac`; selecting moves nothing.
- Click, Command-click, Shift-click, double-click, Command-A, Edit > Select All, Escape, empty click and Return as in D-18.
- Favorites menu as drawn: Copy Link, Open in Browser, divider, Change Category, Remove from Favorites.
- Downloads menu in the order of `behavior/10-downloads.md` 205: Pause, Resume, Move to, favorites actions when signed in, `Delete N Downloads`.
- Default arrow pointer, no dragging of galleries.

## 4. When the selection changes by itself

| Event | iPhone and iPad | macOS |
|---|---|---|
| Layout switch, rotation, window resize | kept | kept |
| Category, folder, sort order, search query | cleared, mode ends | cleared |
| Tab, Library source, sidebar destination | cleared, mode ends | cleared |
| A gallery disappears from the loaded list | removed from the selection | removed from the selection |
| Batch failed | kept | kept |
| Batch succeeded | open (G-02) | galleries that left the list are gone |

## 5. Pointer and keyboard

| Input | iPad while selecting | macOS |
|---|---|---|
| Hover | highlights the cell or control | as today |
| Click | toggles | selects one |
| Command-click, Shift-click | as a click | toggles, selects a range |
| Double-click | toggles twice, never opens | opens |
| Secondary click | nothing | the menu for the selection |
| Tab, arrows | move between cells and controls | as today |
| Space, Return | toggle or activate | Return opens a single focused selection |
| Escape | ends selection mode | clears |

## 6. Accessibility

- Each cell stays one element with the selected trait when selected. Its default action toggles.
- Every count change is announced once, with the approved count string. Select All makes one announcement, not one per gallery.
- After a batch takes galleries away, focus goes to the next remaining gallery, else the previous one, else the empty state.
- AX sizes: stacked rows, one-column iPhone grid, category badge below the statistics.
- The selection bar stays at Large type, the action row at most at Extra Large. Both offer the Large Content Viewer.
- Reduce Motion: any movement for entering, leaving or selecting is replaced by no animation. The motion itself is not specified (G-11).
- State is never shown by colour alone: the badge has a checkmark.

## 7. Strings without approved copy

None of these exist in all six languages with approved wording. They come as `28-STRINGS.json`. The English of the boards is quoted so that the copywriter can find it; it is not the approved copy.

| ID | Where | On the board or in the behaviour text |
|---|---|---|
| S-01 | Selection bar, count | `2 Selected` (plural forms) |
| S-02 | Selection bar, Favorites, nothing selected | `Select Galleries` |
| S-03 | Selection bar, Downloads, nothing selected | `Select Downloads` |
| S-04 | Favorites confirmation, title | `Remove 2 Favorites?` and the singular |
| S-05 | Favorites confirmation, message | `These 2 galleries will be removed from your Favorites.` and the singular |
| S-06 | Favorites confirmation, action | `Remove 2 Favorites` and the singular |
| S-07 | Downloads confirmation, title | `Delete 2 Downloads?`; today's key has no singular and reads "Delete 1 Downloads?" |
| S-08 | Downloads confirmation, message with active downloads | `This will cancel active downloads and remove 2 galleries from this device.` and the singular |
| S-09 | Downloads confirmation, message without active downloads | not written anywhere (G-18) |
| S-10 | Downloads confirmation action and macOS menu item | `Delete 2 Downloads` and the singular |
| S-11 | Partial deletion | not written anywhere (G-05) |
| S-12 | Refused or partly refused Pause and Resume | not written anywhere (G-05) |
| S-13 | Spoken name of the confirm button | not written anywhere (G-13) |
| S-14 | Spoken name of the layout switch | not written anywhere (G-13) |
| S-15 | Title of the toast for a failed batch, if the single-gallery titles don't fit several | `favorites.change_category_failed` and `favorites.remove_failed` exist |

Approved wording that exists only inside `SettingFeature` and moves into the shared catalog unchanged once the copywriter confirms it fits here: `my_tags.select`, `my_tags.deselect_all`, `my_tags.move`, `my_tags.remove`. Already shared: `menu.select_all`, `change_category`, `remove_from_favorites`, `open_in_browser`, `menu.copy_link`, `cancel`, `delete`. Already in `DownloadsFeature`: `pause`, `resume`, `move_to_folder`.

## 8. Design gaps

The recommendation is a proposal for the answer, not a decision. Answers go into `28-DESIGN-ANSWERS.md`.

| ID | Open point | Recommendation | Needed by |
|---|---|---|---|
| G-01 | Form, place and order of `Select` in the normal toolbar of both pages (drawn on no board) | A text button as on My Tags, first of the trailing group | 28-01, 28-04 |
| G-02 | Whether selection mode ends or stays with an empty selection after a batch succeeded | Stays after Pause and Resume with the selection kept; ends after Move, Remove and Delete | 28-03, 28-04 |
| G-03 | Look of the action row while a batch runs | As on My Tags: a progress view in place of the pressed control, the rest disabled | 28-03, 28-04 |
| G-04 | Which category the picker marks when the selection spans several | Mark and disable a category only when every selected gallery is in it | 28-03 |
| G-05 | Form of the report for a partial deletion and for a refused Pause or Resume | One toast with the count; diagnostic details as for other failures | 28-02 |
| G-06 | The iPad top tab bar while selecting: absent on the boards, while the text replaces the tab bar on iPhone only | Follow the boards and hide it | 28-03, 28-04 |
| G-07 | No iPad board for the confirmations, for the Favorites list or for the Downloads grid | Same components; the dialog anchors to the control that opened it | 28-03, 28-04 |
| G-08 | No board for the macOS alerts and none for the Downloads menu | System alert with the text of the iPhone confirmation; menu order from the behaviour text | 28-06, 28-07 |
| G-09 | Whether Remove for several galleries also asks on the other macOS browse pages and in the Downloads menu | Ask everywhere, because the same menu would behave differently by page | 28-06, 28-07 |
| G-10 | Update and Add to Favorites exist in today's macOS menus for several galleries and are missing from the design | Keep both where they apply | 28-06, 28-07 |
| G-11 | Motion for entering, leaving and selecting | System default transitions, none under Reduce Motion | 28-01 |
| G-12 | Search field hidden on iPhone while selecting: what happens to an active query and an open keyboard | Keep the query, close the keyboard | 28-01, 28-04 |
| G-13 | Spoken names of the confirm button and the layout switch | From the copywriter (S-13, S-14) | 28-01 |
| G-14 | Refresh and date seek while selecting | Allow both; drop galleries that are no longer loaded | 28-03 |
| G-15 | The macOS marquee and Command-C exist and are not in the design | Keep both unchanged | 28-06, 28-07 |
| G-16 | iPhone landscape and iPhone Duo while selecting are not drawn | Same components in the available width; show the result before it is accepted | 28-08 |
| G-17 | No visionOS design | No `Select` control on visionOS; the build stays clean | 28-01, 28-04 |
| G-18 | Delete message when no selected download is active | From the copywriter (S-09) | 28-02 |

## 9. Verification index

| Board | Built by | Live check |
|---|---|---|
| `Favorites-Selection-iPhone` | 28-01, 28-03 | 28-01 Task 1, 28-03 Task 3, 28-09 |
| `Favorites-Grid-Selection-iPhone` | 28-01, 28-03 | 28-01 Task 2, 28-03 Task 3, 28-09 |
| `Favorites-Remove-Confirmation-iPhone` | 28-03 | 28-03 Task 3, 28-09 |
| `Favorites-Selection-iPad` | 28-01, 28-03 | 28-03 Task 3, 28-09 |
| `Downloads-Selection-iPhone` | 28-04 | 28-04 Task 3, 28-09 |
| `Downloads-Grid-Selection-iPhone` | 28-04 | 28-04 Task 3, 28-09 |
| `Downloads-BatchDelete-Confirmation-iPhone` | 28-02 (state), 28-04 | 28-04 Task 3, 28-09 |
| `Downloads-Selection-iPad` | 28-04 | 28-04 Task 3, 28-09 |
| `Favorites-Selection-Mac` | 28-06 | 28-06 Task 3, 28-09 |
| `Downloads-Selection-Mac` | 28-07 | 28-07 Task 2, 28-09 |
| `SelectionBadge`, `SelectionBadge/Unselected`, `SelectionToolbar`, `SelectionToolbar/Downloads` | 28-01 | 28-01 Tasks 2 and 3 |
