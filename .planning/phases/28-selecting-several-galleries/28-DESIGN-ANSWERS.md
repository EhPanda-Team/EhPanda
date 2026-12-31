# Phase 28 design answers

From the designer, 2026-12-31. Source of record: `ehpanda-design/app/behavior/09-favorites.md`, "Selection rules the boards do not draw", and the macOS lines in `09-favorites.md` and `10-downloads.md`. Every answer holds for Favorites and for Downloads. G-13 and G-18 are texts from the copywriter; all texts are in `28-STRINGS.json`, with glosses in `28-COPY.md`.

- **G-01:** `Select` is the first row of the overflow ("...") menu, in its own section, on iPhone and iPad (owner's answer, 2026-12-31: "put it inside the overflow menu"; it replaces the button in the bar). Favorites has that menu; Downloads gets one as its last bar item, with only Select in it for now. On Favorites the row is disabled while the page is empty or signed out. On Downloads the whole More button is disabled while the list is empty, because its menu has nothing else. The boards are drawn and posted; the owner's yes to them is still open.
- **G-02:** Pause and Resume keep selection mode and the selection. Move, Remove and Delete end selection mode once every gallery succeeded. After a partial failure selection mode stays and only the failed galleries stay selected.
- **G-03:** As on My Tags: a `ProgressView` takes the place of the pressed control and keeps its spoken name, the other bar controls and the cells are disabled, one request at a time.
- **G-04:** A category is checked and disabled only when every selected gallery is in it. With a mixed selection nothing is checked and all ten can be chosen.
- **G-05:** One persistent error toast that gives the count of galleries that failed and opens the same diagnostic details as every other failure. The same form for a refused Pause or Resume.
- **G-06:** The iPad tab bar is hidden while selecting. The Library sidebar stays.
- **G-07:** The same components as on iPhone. The confirmation is a popover whose arrow points at the button that opened it.
- **G-08:** System alert with the title, message and action of the iPhone confirmation. The Downloads menu on macOS keeps the order of the single-gallery menu: Copy Link, Open in Browser | Move to | Update, Pause, Resume | Add to Favorites, Change Category, Remove from Favorites (signed in only) | Delete N Downloads. An empty section is left out with its divider.
- **G-09:** Removing two or more favorites asks on every macOS page and in the Downloads menu. Removing a single gallery stays immediate.
- **G-10:** Both stay. Add to Favorites stands above Change Category while the selection holds a gallery that is not a favorite. Update stays while a selected gallery has a newer version.
- **G-11:** The system's own transitions for the bars and the badges, none under Reduce Motion.
- **G-12:** Entering selection mode closes the keyboard and keeps the query and its results. Leaving brings the field back with the same query. On iPad the field stays usable; editing it ends selection mode.
- **G-13:** The confirm button is `accessibility.done_selecting`. The layout switch is `accessibility.switch_to_grid` while the list is shown and `accessibility.switch_to_list` while the grid is shown.
- **G-14:** Pull to refresh is off while selecting on iPhone and iPad, as on My Tags, because it reloads only the first page and would drop galleries chosen further down. Seek to Date is not in the selection bar. On macOS, where selection is always on, both stay available and galleries that are no longer loaded leave the selection.
- **G-15:** The marquee and Command-C keep working as today.
- **G-16:** The same components in the available width. No bar button, confirmation or text lies on the iPhone Duo's fold: when the centered bottom bar would cross it, the whole bar moves to the half that holds more of the gallery list. Captures of iPhone landscape and of iPhone Duo open, half folded and closed go to the designer before the work is accepted.
- **G-17:** No `Select` control on visionOS.
- **G-18:** `downloads.delete_confirmation.message_inactive`.
