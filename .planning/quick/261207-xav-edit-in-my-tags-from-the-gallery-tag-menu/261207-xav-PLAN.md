---
quick_id: 261207-xav
type: quick
files_modified:
  - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer+MyTags.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
  - AppPackage/Sources/GalleryFeature/GalleryView.swift
  - AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings
  - AppPackage/Tests/GalleryFeatureTests/GalleryMyTagsTests.swift
---

# Quick 261207-xav: Edit in My Tags in the gallery tag menu

Request: a tag that is already in My Tags can only be changed on the gallery page by removing it and adding it again. The tag menu
gets an item that opens the My Tags editor for it.

Design: the app snapshot `1796435169-76f7`, section Gallery Detail (`GalleryDetail-TagMenu-iPhone`) and
`app/behavior/13-gallery-detail.md`; Edit Tag from `app/behavior/21-my-tags.md`. The behavior file lists Add to My Tags and
Remove from My Tags and not an edit item; the ruling below is the designer's and is not yet written into the behavior file.

Ruling (binding):

1. For a tag the selected tag set holds, the My Tags group (after the divider) is Edit in My Tags first and Remove from My
   Tags second and last, still destructive. This is the order of the My Tags page's own tag menu (Edit, then Remove).
2. Symbol `square.and.pencil` (`SFSafeSymbols` `.squareAndPencil`), the one Edit has on the My Tags page.
3. Nothing else changes: Detail and the vote items stay above the divider; a tag not in My Tags shows only Add to My Tags;
   the item is also a VoiceOver action (one builder fills the menu and the Actions rotor).
4. Label: a new catalog key `my_tags.edit_in_my_tags` in the GalleryFeature catalog. English "Edit in My Tags" stands in
   until the copywriter's label for every app language arrives; no other locale is written before that.

## How the editor gets its credentials

`MyTagEditorReducer.State(editing:tagSet:apiuid:apikey:)` is the one initializer My Tags uses (`tagTapped`). My Tags reads
`apiuid` and `apikey` from the My Tags page's inline script and keeps them in memory (`MyTagsReducer.State`). The gallery
page carries the same pair in its own script: the gallery reducer already holds `apiKey` from it and takes the member id from the
cookie, and sends tag votes and comment votes to the same API with them (`voteTag`, `voteComment`). Edit in My Tags uses
that pair, so it opens at once, costs no extra request and needs no new copy for a failed read. Whether the site accepts
the gallery page's key for `setusertag` is the one thing that cannot be proven without a signed-in account; a refusal
shows the editor's own "Couldn't Save Tag" alert with the site's reason. Recorded in the SUMMARY as not proven.

## Task 1: the reducer

`GalleryReducer.swift`: action `editTagInMyTagsTapped(tagID: Int)`, beside Add and Remove.

`GalleryReducer+MyTags.swift`: it finds the tag in the tag set last chosen on My Tags and opens
`.myTagEditor(State(editing:tagSet:apiuid:apikey:))`; nothing when the cache holds no such set or tag, when the member id
is not a number or when the page gave no key. The editor already writes an accepted edit into the cached My Tags
(`MyTagEditorReducer.updateDone`), so the chip's highlight updates without the gallery reducer doing anything.

The editor's saved delegate shows the "Added to My Tags" toast today, which is right for Add and wrong for Edit. The toast
now follows the editor's mode: shown for Add only. My Tags' own flow shows no toast for a saved edit, so none is added.

## Task 2: the menu

`GalleryView+Subviews.swift`: `myTagsItem` gains a closure `editInMyTagsAction: (Int) -> Void`
(through `TagsSection` and `TagRow`, as Remove's is); the in-My-Tags branch becomes Edit then Remove. `GalleryView.swift`
passes `store.send(.editTagInMyTagsTapped(tagID: $0))`.

## Task 3: tests

`GalleryMyTagsTests`: the action opens the editor in edit mode with the tag's own values (id, name, kind, colour, weight,
tag set, credentials) and the editor's saved delegate after an accepted edit leaves the cached My Tags updated and shows
no toast; nothing opens without a cached set, without the tag, or without credentials; Add's saved toast stays. A source
check pins the menu order (Edit before Remove, Remove destructive, the symbol) if the Gallery tests have a place for one.

verify: `GalleryFeatureTests`, the repository's lint gate (`Scripts/lint/lint_check.py --cloned-packages`), zero
first-party warnings, and pictures of the opened tag menu on a tag already in My Tags and of the editor opened from it,
iPhone light and dark, before and after.
