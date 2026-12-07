---
quick_id: 261207-xav
status: complete
commits:
  - 43e7529a7
---

# Quick 261207-xav: Edit in My Tags in the gallery tag menu

A tag the selected tag set already holds now has Edit in My Tags in the My Tags group of its context menu, first after
the divider, with Remove from My Tags second and last, still destructive. Edit opens the My Tags Edit Tag editor for the
tag. The same builder fills the VoiceOver Actions, so the item is an action too. A tag not in My Tags still shows only
Add to My Tags; Detail and the vote items stay above the divider.

## Changes

- `GalleryReducer.swift`: action `editTagInMyTagsTapped(tagID:)`.
- `GalleryReducer+MyTags.swift`: the action finds the tag in the tag set last chosen on My Tags and presents
  `MyTagEditorReducer.State(editing:tagSet:apiuid:apikey:)`, the initializer My Tags' own `tagTapped` uses. Nothing opens
  when the cache holds no such set or tag, when the member id is not a number or when the gallery reducer holds no key. The editor
  already writes an accepted edit into the cached My Tags (`updating(_:inTagSet:)`), so the chip's highlight follows
  with no code of the gallery reducer's own. The editor's saved delegate showed "Added to My Tags", which was right for Add only; the
  toast now shows when the editor was adding. My Tags shows no toast for a saved edit, so none is added for Edit.
- `GalleryView+Subviews.swift`, `GalleryView.swift`: `editInMyTagsAction` through `TagsSection` and `TagRow`, as Remove's
  is; `myTagsItem` shows Edit (`square.and.pencil`) before Remove.
- `Resources/Localizable.xcstrings` (GalleryFeature): key `my_tags.edit_in_my_tags`, all six locales translated.
- `GalleryMyTagsTests.swift`: three tests, below.

## Decisions

- Credentials. My Tags reads `apiuid` and `apikey` from the My Tags page's inline script and keeps them in memory. The
  gallery page carries a key of its own in its script and the gallery reducer already holds it (`apiKey`) and the member id from the
  cookie; tag votes and comment votes send that pair to the same API. Edit uses it, so it opens at once, costs no
  request and needs no copy for a failed read. The alternative, a read of the tag set's page on each tap to take the My
  Tags page's own pair, was rejected for the delay and the new failure copy it would need.
- Label source: the copywriter's sheet for the six app languages, applied as given (en "Edit in My Tags", de "In „Meine
  Tags“ bearbeiten", ja "マイタグを編集", ko "내 태그에서 편집", zh-Hans "在我的标签中编辑", zh-Hant "在我的標籤中編輯"),
  every state `translated`, no dash in any string. The key follows the shipped sibling `my_tags.add_to_my_tags` in the
  same catalog.
- The design behavior file (`13-gallery-detail.md`, `GalleryDetail-TagMenu-iPhone`) lists Add and Remove only; the
  order and symbol are the designer's ruling and still have to be written into it.

## Verification

- `GalleryFeatureTests` on an iPhone Air simulator (iOS 27.2), `FeatureTests` plan, `-only-testing:GalleryFeatureTests`:
  268 passed, 0 failed, 0 skipped. `GalleryMyTagsTests` is 8 tests, 3 new: Edit opens the editor in edit mode with the
  tag's id, name, state, colour, weight, tag set and this page's credentials; nothing opens without a cached set, without
  the tag in the chosen set, without a key or without a member id; an accepted edit sent through the editor leaves the
  cached My Tags updated and shows no "Added" toast (Add's toast is still pinned by the existing test). Two earlier runs
  failed to build or on a wrong expectation of mine (a line over 120 characters, a missing `import CookieClient`, an
  expectation that the sheet is already gone, which a non-exhaustive test store does not apply); all fixed before the
  commit. After the Detail to Gallery rename landed in develop (module `GalleryFeature`, tests `GalleryFeatureTests`),
  the feature was moved onto it by hand (two conflicts: the reducer's doc comment and the test's imports and store
  state) and the suite and the lint gate were run again on the result: 268 passed, 0 failed, 0 skipped, and
  `GalleryMyTagsTests` 8 tests.
- `python3 Scripts/lint/lint_check.py --cloned-packages` (clean build of every plan, SwiftLint over every module,
  app-storage rule): no compiler warning, no violation.
- Pictures (iPhone Air, English, tag already in My Tags), `/tmp/eh-tagedit/shots/`: `before-light-menu`,
  `before-dark-menu` (develop tree, built and run in its own derived data), `after-light-menu`, `after-dark-menu`,
  `after-light-editor`, `after-dark-editor`. Drawn by a temporary UI test and a temporary My Tags stub route, neither
  committed. The menu shows Vote Up, Vote Down, a divider, Edit in My Tags, and Remove from My Tags in red; the editor
  opens as Edit Tag with the tag's own state, colour and weight.

## Not proven

- That the site accepts the gallery page's key for `setusertag`. Every fixture carries a placeholder key, so it needs a
  signed-in account; a refusal would show the editor's "Couldn’t Save Tag" alert with the site's reason, and the fix would
  be to read the tag set's page for the My Tags key.
- A saved edit through the live site; the tests use a stubbed `updateTag`.
- No view-level test: the gallery page has none for the tag menu. The menu's order, symbol and colour are shown by the pictures only.
- iPad and VoiceOver were not run; the Actions rotor is the same builder (`accessibilityActions` beside `contextMenu`).
- The advisory snapshot report: the matrix draws views in process and does not open a context menu.
