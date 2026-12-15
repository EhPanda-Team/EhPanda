# Phase 22: Gallery Detail Copy & iPad Tag Search - Context

**Gathered:** 2026-12-15
**Status:** Ready for planning

<domain>
## Phase Boundary

From a gallery's detail page, people can copy a tag's original name, its translation or the link to its search, and copy the gallery's original or Japanese title. On iPad, when the gallery detail is shown in a sheet and a tag search is pushed inside it, the sheet grows to the large page size and returns to its size after Back.

Requirements: DETAIL-01 to DETAIL-06 (`.planning/REQUIREMENTS.md`, section "DETAIL - Gallery detail"). Scope was fixed on the GitHub issues #466, #341 and #434 (`.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` sections 1 to 3). Nothing else from those issues is in scope.

</domain>

<decisions>
## Implementation Decisions

### Tag Copy submenu (DETAIL-01, DETAIL-02, DETAIL-03)
- **D-01:** The tag's context menu gains exactly one new entry, a **Copy** submenu with three items in this order: original name, translation, search link. Every existing item (Detail, the vote items, the My Tags item) keeps its text, order and conditions. No Search, Block or Hide item and no original-name header (decided on #466).
- **D-02 (product decision):** The original-name item copies `namespace:name` with the full namespace the site uses, for example `female:big breasts`. This is the form the site's search and My Tags understand, and it covers the issue's "full search expression" request. A temporary tag has no namespace and copies its name alone. Not the abbreviated `f:"big breasts$"` search keyword and not the translated text.
- **D-03 (product decision):** The translation item copies the translated name as plain text (the same text the chip shows, without markdown or images). It is available only when the chip shows a translation. When the tag has no translation, when tag translation is switched off in Settings, or in a language without a tag database, the item is shown **disabled**, the same rule as Copy Japanese Title. No translation data is loaded for this when the person has translation turned off.
- **D-04 (product decision):** The search-link item copies the site's own tag page on the current host: `https://e-hentai.org/tag/female:big+breasts`, or the same path on `exhentai.org` when ExHentai is the chosen host. It must be byte-for-byte the link the site's gallery page itself uses for that tag (spaces as `+`, the rest percent-encoded the way the site does). Not the `/?f_search=` link. Research verifies the exact encoding against the live gallery page for: a namespace tag, a name with spaces, a name with `$` or other punctuation, a non-ASCII name, and a temporary tag. A copied tag link does not reopen in EhPanda (the app's link parser accepts only gallery and page links); that stays as it is.
- **D-05:** Every copy goes through `ClipboardClient.saveText`, shows the existing "Copied to Clipboard" success toast and plays the success haptic, the same way Gallery Info and Torrents do it, through a new `copyText` action on the gallery detail reducer.
- **D-06:** VoiceOver gets the copy items as the tag's own actions, flattened (a nested menu is not an accessibility action) and named in full ("Copy Original Name", "Copy Translation", "Copy Search Link" or the wording the UI spec settles). A disabled item is not offered as an action, following the precedent in `CommentModerationMenu.swift`. The one menu builder keeps feeding both the menu and the actions, so an action can never exist without its menu item.

### Title copy (DETAIL-04, DETAIL-05)
- **D-07:** A long press on the gallery title opens a menu with two plain items, Copy Original Title and Copy Japanese Title, with no submenu (decided on #341). A tap still expands and collapses the title, and the hover shape stays.
- **D-08:** Copy Original Title copies the full site title (`GalleryDetail.title`), whatever the "display Japanese title" setting shows and never the shortened `trimmedTitle`. Copy Japanese Title copies `GalleryDetail.jpnTitle` and is disabled when it is missing or empty after trimming, the same test `displayTitle(prefersJapanese:)` uses.
- **D-09:** Same toast and haptic as D-05. VoiceOver gets both as actions on the title element, the disabled one left out.

### iPad tag search sheet (DETAIL-06)
- **D-10:** Option A from #434: the gallery sheet itself grows while a tag search is in its stack. The way the sheet closes does not change.
- **D-11:** Growth is driven from the sheet's navigation path state in one place: it grows when the first search screen enters the path and stays large while any search screen remains (search, then a gallery, then another search must not shrink or flicker in between). It shrinks only after the Back transition that removes the last search has finished, never on a fixed delay and never with `asyncAfter`. Reason: the earlier test showed an empty strip at the sheet edge for about 100 ms when the shrink started with the pop.
- **D-12:** Gated on the sheet's own horizontal size class being regular, not on the device idiom, so Split View, Slide Over and Stage Manager windows behave by their real width. Compact width changes nothing.
- **D-13:** "Large" is the page sheet size. On iPad landscape that is about two thirds of the screen width at nearly full height and cannot go wider; this limit was accepted on #434.
- **D-14:** Mechanism, from the #434 simulator prototype (Xcode 27.2, iOS 27.2, iPad Pro 13-inch): every SwiftUI sizing modifier (`presentationSizing` `.page`, `.fitted`, a custom `PresentationSizing`, with or without animation) is read only when the sheet is presented, and `preferredContentSize` is overwritten by SwiftUI's hosting controller. What worked is a zero-size UIKit bridge in the sheet root that reaches the presented controller's `sheetPresentationController` and runs `animateChanges { prefersPageSizing = … }`: 580 x 660 to 928 x 968 in landscape over about 0.55 s, same controller and state, survives rotation, real taps and the system Back button. Wrapping the modifiers in `if`/`else` rebuilds the NavigationStack and loses its state and transitions; do not do that. The bridge lives in a `Platform/` folder with a non-iOS twin, per the Phase 21 `uikit_boundary` lint rule (Phase 21 D-08, D-09).
- **D-15:** The Duo's two-pane Home keeps its own pane sheet size: `HomePaneSheet` sets its size on purpose, so growth applies to the app-level gallery sheet only, and `HomePaneSheet`'s sizing is not touched (Pitfall 20).
- **D-16:** If the sheet cannot resize smoothly (flicker, an empty strip, a lost scroll position, or a broken push or pop transition that cannot be fixed), stop and bring option B (a full-screen search over the sheet with its own Back and Close) back to the owner for a decision. Do not switch to it on our own.
- **D-17:** Checks for the sheet: rotation and window resizing while a search is open, Stage Manager, right-to-left layout (the empty strip could appear on the other edge), Reduce Motion, VoiceOver focus staying on the search screen after the grow, the privacy mask still covering the sheet, and the deep-link sheet. iPad simulator and an iPad device (ROADMAP note).

### Strings
- **D-18:** New labels go into the GalleryFeature string catalog in all six catalog languages (de, en, ja, ko, zh-Hans, zh-Hant): the Copy submenu title, its three items, the two title items, and the VoiceOver action names where they differ from the menu labels. Each language is written natively for its screen, not translated from the English, and read by a reviewer who has not seen the English. The existing `copied_to_clipboard` toast string is reused. No em dash in any of them.

### Planner's Discretion
- Where the Copy submenu sits among the existing items (for example its own section after the My Tags item), and its SF Symbol, as long as D-01 holds; the UI spec settles it.
- The URL builder's home (`URLUtil` or a sibling), the reducer action shape, and how the bridge observes the end of the pop transition.
- Exact English wording of the labels, through the UI spec.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and decisions
- `.planning/REQUIREMENTS.md` section "DETAIL - Gallery detail" (DETAIL-01 to DETAIL-06) and the out-of-scope rows for #466 and #341.
- `.planning/ROADMAP.md` "Phase 22: Gallery Detail Copy & iPad Tag Search": success criteria and the option B note.
- `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` sections 1 (#466), 2 (#341) and 3 (#434): the decisions and the simulator result.

### Research for this milestone
- `.planning/research/FEATURES.md` F3 (tag copy), F4 (title copy), F5 (iPad tag search): code locations, edge cases, the verified tag page URL.
- `.planning/research/PITFALLS.md` Pitfall 20 (sheet sizing) and Pitfall 22 (copy actions).
- `.planning/research/ARCHITECTURE.md` rows for the copy action, the URL builder and the sheet bridge (its mention of medium and large detents is superseded by D-14).
- `.planning/research/STACK.md` rows on the UIKit bridge next to `AppComponents/WindowDeviceObservation.swift`.
- `.planning/research/SUMMARY.md` phase 22 summary.
- `.planning/PLATFORMS.md` (tag search on macOS pushes in the content column, so DETAIL-06 does not apply there).

### Platform rules from Phase 21
- `.planning/phases/21-platform-foundation/21-CONTEXT.md` D-08, D-09 (UIKit only under `Platform/`, allow-list) and D-25 (`platform`-prefixed wrappers).
- `.swiftlint.yml` the `uikit_boundary` rule.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `ClipboardClient.saveText` (`AppPackage/Sources/ClipboardClient/ClipboardClient.swift`), with UIKit and AppKit pasteboard twins under `ClipboardClient/Platform/`.
- The copy pattern in `GalleryInfo/GalleryInfoReducer.swift` (`copyText`: toast `.copiedToClipboardSucceeded`, `clipboardClient.saveText`, success haptic) and `Torrents/TorrentsReducer.swift`.
- `AppAlertState.copiedToClipboardSucceeded` and the `copied_to_clipboard` string in six languages (`AppComponents/Resources/Localizable.xcstrings`).
- `GalleryState.swift` tag model: `rawNamespace`, `text`, `myTagsName` (`namespace:name`), `serachKeyword(tag:)` (the in-app search keyword, not the copied link).
- `TagTranslationLookup.translation` and `displayValue` (`TagTranslationFeature/TagTranslation+Markdown.swift`), nil when there is no translation or translation is off.
- `URLUtil` and `GalleryHost` (`AppModels/Utilities/URLUtil.swift`, `AppModels/Persistent/Setting.swift`).
- `HomePaneSheet` (`HomeFeature/Platform/HomePaneSheet.swift`): the existing `UIViewControllerRepresentable` sheet bridge with a non-iOS `EmptyView` twin, the model for the new bridge.

### Established Patterns
- `TagRow.tagContextMenu` in `GalleryView+Subviews.swift` feeds both `.contextMenu` and `.accessibilityActions`.
- `CommentModerationButtons(isReversed:)` in `Moderation/CommentModerationMenu.swift`: accessibility actions declared in reverse order and disabled items dropped.
- `GalleryReducer` already owns `toast` and `hapticsClient`; it needs the `clipboardClient` dependency.

### Integration Points
- Tag menu: `GalleryView+Subviews.swift` (`TagsSection`, `TagRow`), wired in `GalleryView.swift`.
- Title: `GalleryView+HeaderSection.swift` (the title `Button` and `titleLineLimit`).
- Sheet: `AppFeature/View/TabBar/TabBarView.swift` `.sheet(item:)` presenting `GallerySheetView`; the path lives in `GallerySheetReducer`, pushes via `GalleryNavigation.nextScreen` and `appendGuardingDuplicate`.
- Tests: `Tests/GalleryFeatureTests/GalleryMyTagsTests.swift` (toast assertions), `Tests/AppModelsTests/FilterSearchURLTests.swift` (URL builder tests), the gallery snapshot scenarios, `EhPandaUITests/CommentModerationUITests.swift` (long-press menu pattern) and the iPad UI test plan.

</code_context>

<specifics>
## Specific Ideas

- The copied tag link must equal the `href` the site's own gallery page puts on that tag, so a pasted link behaves exactly like clicking the tag on the website.
- The shrink waits for the Back slide to finish; the grow runs alongside the push.

</specifics>

<deferred>
## Deferred Ideas

None. The discussion stayed within the phase scope.

</deferred>

---

*Phase: 22-gallery-detail-copy-ipad-tag-search*
*Context gathered: 2026-12-15*
