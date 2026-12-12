# Feature Research

**Domain:** native iOS/iPadOS client for E-Hentai / ExHentai (browse, search, favorites, read, download), SwiftUI + TCA
**Milestone:** "New Platforms & Requested Features", the 15 in-scope items (macOS and visionOS are researched separately)
**Researched:** 2026-12-13
**Confidence:** HIGH for what the app does today (read from the code at the cited paths) and for the site forms I could load without signing in (image search, the favorites form, the placeholder images); MEDIUM for signed-in site behavior (home.php, exchange.php, favorites move, profile create), which no script could load and which is marked "unverified" where it matters.

The decisions in `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` are fixed and are not reopened. Section "Gaps and contradictions found" lists only places where the code or the site disagrees with a decision or leaves one underspecified.

Paths below are relative to the repository root; `AppPackage/Sources/` is abbreviated `S/`.

## Cross-cutting expectations (apply to every item)

| Concern | What the code already does | What every new feature must do |
|---|---|---|
| Context menus and VoiceOver | Tag menu, comment menu and download rows fill `.contextMenu` and `.accessibilityActions` from one builder, because SwiftUI does not expose context-menu items as VoiceOver actions (`S/GalleryFeature/GalleryView+Subviews.swift:526-541`, `S/DownloadsFeature/DownloadGalleryItem.swift:53-83`) | Copy submenu, title copy, heart menu, row favorites actions and multi-select actions each get the same builder in `.accessibilityActions`. A menu item with no action twin is a defect here. |
| Signed out | `@SharedReader(.didLogin)` gates account UI (`S/SettingFeature/AccountSetting/AccountSettingView.swift`); local blocking already works signed out (Blocked Users) | Favorites actions, image-limit row, profile clone, My Tags rules: hidden or absent, never disabled with no explanation. Own block rules, tag/title copy, image search on E-Hentai, volume paging, swipe-close, landscape width work signed out. |
| ExHentai vs E-Hentai | Every request takes `galleryHost`; `Defaults.URL.*(host:)` builds URLs | Copy-URL and favorites POST target the current host. Cookie scope differs: `igneous` only matters on ExHentai; an ExHentai request signed out returns the sad-panda or redirect, not a list. |
| Strings | 25 catalogs, about 1,150 keys, about 3,700 English words, 53 plural keys; `Scripts/catalog/check_catalogs.py` fails any key not `translated` in every `knownRegions` locale | Each feature lands with its keys in the six shipped locales. The 41 new locales are filled after the last string-adding feature (see MORE-LANGUAGES). |
| Design first | UI work is built from a design snapshot, with pointer, keyboard and accessibility contract from the behavior file | Items 3 to 7, 11, 12, 14 and 15 add UI. Each needs design coverage (a board, a state, an iPad variant) before code. Items 1, 2, 9, 10 and 13 are mostly behavior. |
| Persisted models | `Setting` is v2 and takes new fields as optional storage with no bump (`S/AppModels/Persistent/Setting.swift:195-213`, the webtoon preference precedent); new models carry `SchemaVersion` | Volume paging and landscape width are optional `Setting` fields. Block rules are a new `@Shared` model at v1, designed to be syncable later (sync is out of scope but the data list in the note names the filter keys). |
| Hover, pointer, keyboard | `interactiveHover(...)`, `cellRowHover()` wrappers on every control | Every new control uses them; secondary click is the context menu; judge hover from live input, not device idiom. |
| Haptics | `HapticsClient` exposes only `UIImpactFeedbackGenerator.FeedbackStyle` and notification feedback (`S/HapticsClient/HapticsClient.swift`) | Swipe-close needs intensity-controlled impact and selection ticks, so the client grows (see READER-SWIPE-CLOSE). |

## Feature Landscape

### Table Stakes (users expect these, the item is incomplete without them)

| Feature | Why expected | Complexity | Notes |
|---|---|---|---|
| READ-FLAG-THUMB: reader opened from a page thumbnail leaves the gallery in History with its page | Every entry point into the reader (Read, cover, double tap, thumbnail, deep link) should leave the same trace | LOW | Trace first; see F1 |
| READER-CURRENT-PAGE: first and last pages count as current when they are at the scroll edge | An animated page that never plays looks broken | LOW to MEDIUM | Vertical `AdvancedList` uses a centre anchor; see F2 |
| TAG-COPY: three Copy items | Parity with the tag menu in other clients; one Copy submenu, existing items untouched | LOW | See F3 |
| TITLE-COPY: long press title | iOS users expect to copy visible text | LOW | See F4 |
| TAG-SEARCH-IPAD: sheet grows while tag search is inside it | The issue is that search is unusable at form-sheet size | MEDIUM | UIKit bridge to the sheet; see F5 |
| READER-SWIPE-CLOSE: threshold, cancel, no trigger while zoomed, X button kept | A dismiss gesture that fires during pan or zoom is worse than none | MEDIUM | See F6 |
| FAVORITES-ACTIONS: Move through the site's Move action, Remove from any row | Moving must not wipe the note or the date | MEDIUM | See F7 |
| LANDSCAPE-WIDTH: percentage of screen, vertical direction only | Tall phones in landscape show a very wide page | MEDIUM | Reachability gap; see F8 |
| PROFILE-CLONE: copy the single existing profile into the EhPanda profile | New users lose their site settings the first time EhPanda creates a profile | MEDIUM | Writes to the account; see F9 |
| VOLUME-PAGING: setting, off by default, silent failure | Reader apps with this feature all gate it behind a setting | MEDIUM | Private API, device-only checks; see F10 |
| LOCAL-BLOCK-RULES: My Tags hidden flags, then own rules, on every site list | Other clients filter every list; the site filters only some | HIGH | Cross-reducer pipeline; see F11 |
| IMAGE-SEARCH: pick a photo, upload, show the result list | Every other E-Hentai client has it | MEDIUM to HIGH | See F12 |
| MORE-LANGUAGES: 47 locales, RTL checked for ar, he, ur | A language that is shipped but visually broken is worse than none | HIGH (volume, not difficulty) | See F13 |
| IMAGE-LIMIT: quota bar, GP, Credits, Reset or Unlock with a cost confirmation | The reader error today dead-ends | MEDIUM | Needs signed-in fixtures; see F14 |
| MULTI-SELECT: Favorites (move, remove) and Downloads (delete, pause, resume) | Bulk work on long lists | MEDIUM to HIGH | Grid layouts are not a `List`; see F15 |

### Differentiators (valuable, not required for the item to count as done)

| Feature | Value Proposition | Complexity | Notes |
|---|---|---|---|
| Block rules skip a gallery when the user's own search names the blocked tag | Avoids an empty list after tapping a tag | LOW | Site behavior for explicit searches is unverified |
| "N hidden" row with a reveal, mirroring the site's filtered-removal count | Users can tell filtering from a failed load | LOW to MEDIUM | The site has the same readout (`showFilteredRemovalCount` in `EhSetting`) |
| Image search sends a neutral file name | The site echoes the uploaded file name into the result URL (`fs_from`); photo library names would leak into the list header and History | LOW | Verified on the live site |
| Image search also accepts Files and clipboard images, and iPad drop | Screenshots live there | LOW to MEDIUM | Not requested; later |
| Swipe-close bubble follows Reduce Motion by dropping the morph, keeping the size cue | Accessibility parity with the rest of the reader (`reduceMotion` is read in `ReadingView.swift:25`) | LOW | Haptics stay |
| Favorites move preserves list position and scroll anchor | Rows leave in place | MEDIUM | `GalleryAnchoredList` anchors |
| Batch Move and Remove in one POST | One request, one failure surface | LOW | The site form takes many `modifygids[]` (verified in a fixture) |
| Image limit: show the clamped bar, and no regeneration countdown | Matches the decision; the site's wiki says the regeneration rate varies with load | LOW | Do not invent a rate |

### Anti-Features (commonly requested, deliberately not built here)

| Feature | Why requested | Why problematic | Alternative |
|---|---|---|---|
| Search, Block and original-name header on the tag menu (#466) | Parity with other clients | Decided: reject; tap already searches | Copy submenu only |
| Notes editing on favorites (#305) | Same issue asks for it | Decided: later | Move keeps the site note |
| Moving a favorite by re-posting the add call | One request already exists (`FavorGalleryRequest`) | Sends `favnote: ""`, wiping a note written on the site (`S/NetworkingFeature/Request+Account.swift:329-366`) | Site Move action (`ddact=favN`) |
| Page moving with the swipe-close drag | Feels more physical | Decided: the bubble is the only feedback | Bubble only |
| Persian (#442) | Requested | iOS does not run in Persian | Welcome a pull request (done) |
| Reversing the volume mapping, tap-zone layouts, crop borders, colour filters | Common reader asks | Decided: down is next, up is previous; R-5 skipped | None this milestone |
| Hiding commenters, regex rules | Natural extension of block rules | Commenters decided later; regex adds a performance and support risk for no stated need | Keyword, uploader, tag, namespace rules |
| Filtering Favorites, History, Downloads | Consistency | Decided: lists the user built are never hidden | None |
| Multi-select on browse lists | Consistency | Decided: Favorites and Downloads only | None |
| Showing an image-limit regeneration timer | Looks complete | The site shows none; wiki rate "typically 3 to 5 per minute" varies with load | Show used, limit, cost |
| Syncing block rules between devices | Natural | Sync is out of scope | Keep the model sync-ready |

## Per-feature specification

Each block: expected behavior, edge cases, code dependencies, unverified items.

### F1. READ-FLAG-THUMB (O-1), complexity LOW once traced

**Expected.** Opening the reader from any thumbnail leaves the gallery in History (most recent first, with its page), the same as Read.

**What the code does (HIGH).**
- History is written in three places: `GalleryReducer.handleOnPresented` sends `saveGalleryHistory` which calls `recordGalleryOpen` (moves the entry to the front and stamps the date) (`S/GalleryFeature/GalleryReducer+Actions.swift:132-146, 203-208`); `updateReadingProgress` upserts a front entry only when none exists and otherwise changes the page in place without moving it (`S/AppModels/Persistent/GalleryHistory+Operations.swift:41-62`); the reader flushes its page on dismissal (`S/ReadingFeature/ReadingReducer+Session.swift:96-111`).
- The inline thumbnail strip on Detail runs `updateReadingProgress` then `openReading` (`S/GalleryFeature/GalleryView.swift:188-191`). The all-previews grid does the same in `PreviewsReducer` (`S/GalleryFeature/Previews/PreviewsView.swift:43-44`, `PreviewsReducer.swift:97-105`).
- The list-row reader (`GalleryReadingReducer`, double tap, cover, Read) has no Detail beneath it and never calls `recordGalleryOpen`; it relies on the flush upsert (`S/GalleryFeature/GalleryReading/GalleryReadingReducer.swift`).

**Not reproducible by reading.** Detail has already recorded the open before any thumbnail is tapped, so from the code alone the thumbnail path does record. Candidate causes to trace on a device: (a) re-opening an existing entry from a thumbnail leaves its recency untouched (in-place update), so the gallery does not rise in History; (b) after the all-previews reader closes, Detail's own `readingProgress` is not re-read, because `GalleryReducer` re-reads it only when its own `.reading` destination dismisses (`GalleryReducer+Actions.swift:27-33`), so the Read button and ring show the old page; (c) the flush guard `state.gallery.id.isValidGID` or an empty token drops the write. The report says "appears in reading history", which points to (a) or (c). Unverified.

**Edge cases.** Token empty (deep link by gid only): upsert rejects a new entry without a token. 1,000-entry cap is applied at launch only. Download-sourced reader (`ContentSource.local`) must record the same way. Privacy: History is local only.

**Table stakes:** every reader entry records open date and page. **Differentiator:** none. **Anti-feature:** a second history store.

### F2. READER-CURRENT-PAGE (O-2), complexity LOW to MEDIUM

**Expected.** At the scroll edges the first or last page is the current page, so an animated image there plays, and the page indicator and saved progress agree.

**What the code does (HIGH).** Only the active page animates: `AnimatedImage(data:, isAnimating: .constant(isActive))` with `isActive: index == activeStackIndex` (`S/ReadingFeature/ReadingViewComponents.swift:429`, `ReadingView.swift:417`). The vertical strip reports the page under the scroll view's centre: `.scrollPosition($position, anchor: .center)` and `position.viewID` (`S/ReadingFeature/Support/AdvancedList.swift:108-125`). A short first or last page can sit at the edge and never reach the centre, so it never becomes current. The horizontal pager uses a 0.5 visibility threshold (`ReadingView.swift:612`), which a full-width page always meets, so the defect is a vertical-strip defect (unverified on device).

**Expected behavior and edge cases.**
- At offset zero the first page is current; at the maximum offset the last page is current, whatever their heights. Detect the edge from scroll geometry (`onScrollGeometryChange`, already used at `AdvancedList.swift:128`), not from a smaller threshold, which would make two pages current in the middle.
- Several short pages at the edge (a tail of three small pages): the rule must choose one, the one the reader's position source names. The reader has one position source (`ReaderPosition`, Phase 18); any fix feeds that source and must not add a second copy of the page.
- Slider drags and `scrollTo` commands must not fight the edge rule (the position code retries and holds commands while the strip animates).
- A webtoon read vertically uses the same strip.
- VoiceOver page announcements and the accessibility page rotor read the same position.

**Dependencies.** `AdvancedList`, `ReaderPosition`, the active-index plumbing in `ReadingView.swift`. UI tests that read page frames exist (`EhPandaUITests/ReaderRebuildUITests.swift`).

**Table stakes:** edge pages play. **Differentiators:** none. **Anti-features:** playing every visible animated page (battery, memory).

### F3. TAG-COPY (#466), complexity LOW

**Expected.** The tag context menu gains a Copy submenu with three items: original name, translation, the URL that starts the tag's search. Existing items (Detail, votes, My Tags) stay as they are.

**What the code does (HIGH).** Menu builder at `S/GalleryFeature/GalleryView+Subviews.swift:526-559`. The original name is `GalleryTag.searchKeyword`-style text (`S/AppModels/Gallery/GalleryState.swift:96-120`); `Content.myTagsName` gives `namespace:tag`. The translation is `translation?.displayValue`. `ClipboardClient.saveText` plus the "copied" toast and success haptic exist in `GalleryInfoReducer.copyText` (`S/GalleryFeature/GalleryInfo/GalleryInfoReducer.swift:44-52`); Detail's tag cell has no store action for it yet.

**Edge cases.**
- No translation (tag not in the database, translation language off, or the tag is only English): hide the item or show it disabled; the title copy decision uses disabled, so use the same rule here for consistency. Unresolved: the note does not say which.
- Temp namespace tags carry no namespace; `searchKeyword` already handles it.
- Which URL. Verified on the live E-Hentai site today: `https://e-hentai.org/tag/female:big+breasts` returns the tag listing directly, and `/?f_search=...` works too. The tag page needs no `$` quoting and reads well when shared. ExHentai needs the same path on `exhentai.org` and a signed-in browser; signed out it redirects to the forum sign-in (verified redirect). Build the URL from `galleryHost`.
- The app's own URL parser accepts only `/g/` and `/s/` and the app schemes (`S/AppTools/GalleryURLParser.swift:43-103`), so a copied tag URL does not open back in EhPanda. That is not part of #466; say so in the plan.
- VoiceOver: the three items become actions (cross-cutting rule). The menu is long on a tag with Detail, votes, My Tags and Copy; keep Copy as one submenu entry so the root stays short.
- Right-to-left: tag text is Latin or Japanese inside a mirrored menu; no custom layout needed. Dynamic Type: system menu.

**Table stakes:** three items, host-aware URL, toast. **Differentiators:** none. **Anti-features:** Search, Block, header (decided).

### F4. TITLE-COPY (#341), complexity LOW

**Expected.** Long press on the title offers Copy Original Title and Copy Japanese Title; tap keeps expanding or collapsing; the Japanese item is disabled when there is none.

**What the code does (HIGH).** The title is a `Button(action: showFullTitleAction)` (`S/GalleryFeature/GalleryView+HeaderSection.swift:431-440`). `title` is the displayed one: `displayTitle(prefersJapanese:)` of the detail's `title` and `jpnTitle` (`:80-85`). `jpnTitle` is filled on lists (every list calls gdata, `S/NetworkingFeature/Request+GalleryTitles.swift`) and on Detail.

**Edge cases.**
- Copy the full title, not the line-limited text and not `trimmedTitle` (which strips bracketed groups).
- "Original" means the site's English or romanized title (`galleryDetail.title`), not the one the "display Japanese title" setting picked; the setting decides what the header shows, not what the menu offers.
- Detail not yet loaded: use the seeded gallery's titles; `jpnTitle` may be nil until the detail arrives, so the item is disabled, then enables. The list gallery already has `jpnTitle` from gdata.
- A `Button` with `.contextMenu` is fine on iOS; keep the hover shape (`HoverTextButtonShape`).
- VoiceOver: add both items as actions on the title element; the title is already an element that toggles expansion.
- Dynamic Type: no change; titles can run to many lines at AX sizes, the menu is the system one.

**Table stakes:** two items, disabled state. **Differentiators:** none. **Anti-features:** a submenu for two items (decided).

### F5. TAG-SEARCH-IPAD (#434), complexity MEDIUM

**Expected.** On iPad, when Detail is in a sheet and a tag search is pushed, the sheet grows to the large size and returns to its size on Back. Close behavior is unchanged. If the sheet cannot resize smoothly the item goes back for a decision.

**What the code does (HIGH).** Two hosts present `GallerySheetView`: `S/AppFeature/View/TabBar/TabBarView.swift:50-55` (deep-link and app-level sheet) and `S/HomeFeature/HomeSheetView.swift:15,38`. The stack is `NavigationStack(path: $store.scope(\.path, ...))` inside the sheet (`S/GalleryFeature/GallerySheetView.swift:13-21`). No detents or sizing are set anywhere for the gallery sheet. Public API check (Apple docs, today): `presentationSizing(_:)` and `PresentationSizing` exist from iOS 18 and describe "how the presentation size adjusts to its content's size changing"; the note's simulator test chose a UIKit bridge instead, which stays the decision.

**Expected behavior and edge cases.**
- Rule for deeper stacks: grow when the first search enters the path, shrink when no search remains. Search then gallery then another tag search must not shrink or flicker in between. The note fixes "grows while tag search is pushed"; this is the precise rule it implies.
- Shrink after the Back transition finishes (the note names a one-frame empty strip at the right edge on Back).
- iPhone and compact width: no change (the sheet is already near full screen). Slide Over, Split View and Stage Manager windows can be compact or regular while the device is an iPad, so gate on the sheet's own size class, not the idiom.
- Landscape: the large sheet is about two thirds of the width and cannot grow (known limit).
- Rotation and window resize mid-search keep the large size.
- Reduce Motion: confirm the resize still animates acceptably (unverified).
- VoiceOver: the sheet change is silent; keep focus on the search screen's title after the grow.
- Right-to-left: the sheet is centred; the "empty strip at the right edge" glitch could appear on the other side; check in an RTL locale.
- Privacy mask wraps the sheet (`.privacyMask()`); the bridge must not break it.

**Dependencies.** `GallerySheetReducer` path state, both hosts. Tests: a UI test on the iPad plan (`UITests-iPad.xctestplan`).

**Table stakes:** grow, shrink, no flicker, keeps place. **Differentiators:** none. **Anti-features:** blocking swipe-down or outside-tap close while searching (the note says close is unchanged; the issue's "closes easily" complaint is only half answered by this).

### F6. READER-SWIPE-CLOSE (#479), complexity MEDIUM (gesture and bubble animation, conflict surface is large)

**Expected.** As in the note's design. Horizontal modes: swipe down on the page; vertical mode: swipe in from the left or right screen edge; both disabled while zoomed; bubble with an xmark; grows until the threshold, stops, pops on release at the threshold, shrinks and vanishes without popping when dragged back; can appear and vanish repeatedly in one drag; the page does not move; the X drag stays; haptics on appear, reshape, threshold, pop, disappear.

**What the code does (HIGH).** The reader is a `.fullScreenCover` (`S/GalleryFeature/GalleryView.swift:280`, `PreviewsView.swift:61`, `View+GalleryReading.swift:19`, `DownloadsView.swift:65`). The page area carries `highPriorityGesture(dragGesture.simultaneously(with: tapGesture))` with a zero-distance drag for pan (`S/ReadingFeature/ReadingView.swift:190`, `ReadingView+Gestures.swift:55-61`). Scrolling is disabled while `gestureHandler.scale != 1` (`ReadingView.swift:301,332`), which is the same condition as "zoomed". There is no VoiceOver escape action anywhere in the package (searched: no `accessibilityAction(.escape)`).

**Edge cases.**
- Conflicts: vertical strip scrolls vertically, so a down swipe cannot be the trigger there (hence the edge swipe); paged modes scroll horizontally, so a down swipe is free. In dual-page mode two pages are on screen, treat as one surface. Webtoon read vertically forced by setting uses the vertical rule.
- Edge swipe in vertical mode, iPad and iPhone: system edge gestures (Slide Over and Stage Manager edge, Control Center from the top, home indicator at the bottom) can claim touches near edges; the trigger region must be narrow and tolerate a cancelled touch (system takes over: treat as cancel with no pop).
- Start-state rules: a second finger or pinch beginning mid-drag cancels; a drag that began while the panel buttons were touched is not a page swipe; double tap and single tap must still work (the tap gesture is simultaneous).
- "Threshold" distance should scale with the container size and Dynamic Type must not change it (the drag is geometric); the xmark glyph inside may use `@ScaledMetric`.
- Accessibility: add `accessibilityAction(.escape)` (iOS 13+, "dismisses a modal view", verified in Apple docs) mapped to the same dismiss as X; the X button stays reachable by VoiceOver, Voice Control and Switch Control. Reduce Motion: no morph or pop animation, keep a size cue; haptics unchanged. VoiceOver users cannot swipe this way at all; the escape action is the equivalent.
- Haptics: `HapticsClient` only has impact styles and notification feedback. Light ticks that follow size need a selection or intensity-controlled generator; extend the client rather than call UIKit from the view. `sensoryFeedback` exists in the code base for simple triggers (`ReportFormView.swift:53`) but cannot express continuous reshape ticks.
- Bubble drawing: iOS 26+ Liquid Glass provides `GlassEffectContainer` (morphs shapes into one another) and `glassEffectID(_:in:)`, both iOS 26.0 (Apple docs, today); the reader already uses `.glassEffect(.regular.interactive())` (`ControlPanel.swift:178`). Whether they give the "liquid" edge-attached shape is a prototype question, not a research answer (unverified).
- Right-to-left: "from the left or right edge" is physical; the reader's panes already treat positions as physical (`ControlPanel.swift:97`). Keep both edges active regardless of layout direction.
- Pointer and keyboard on iPad: a mouse drag should not trigger the page gesture unless the design says so; Escape key closes (shared with the macOS research).

**Dependencies.** `GestureHandler`, `ReadingView`, `HapticsClient`, `AutomationIdentifiers` for UI tests. **Table stakes:** threshold and cancel, zoom guard, escape action, Reduce Motion. **Differentiators:** the bubble itself and the edge origin in vertical mode. **Anti-features:** moving the page, a velocity-only flick close, a swipe that works while the panel slider is dragged.

### F7. FAVORITES-ACTIONS (#305), complexity MEDIUM

**Expected.** Detail: long press on the filled heart lists the ten folders with a checkmark on the current one; another folder moves; the current folder removes; plain tap unchanged (unfavorites). Rows and grids on every page: Add when not a favorite (opens the same folder picker), Move and Remove when a favorite. Hidden signed out. Move uses the site's Move action, never the add call.

**Site facts (HIGH, from a bundled fixture, `S/TestingSupport/Resources/Parser/List/FavoritesExtendedList.html`).** The favorites page has `<form id="favform" method="post" action="">` with a hidden `ddact` field and checkboxes `modifygids[]`. The select offers `delete` ("Delete Selected") and, under the group "Change Category", `fav0` to `fav9`. The page's script sets `ddact` to the select value and submits; for `delete` it first shows a confirm dialog ("Are you sure ... This action cannot be undone."), for `favN` it submits directly. So Move is `POST favorites.php` with `ddact=favN` and one or many `modifygids[]`. The existing `UnfavorGalleryRequest` already posts the delete form this way (`Request+Account.swift:372-395`). Two things are unverified: that `ddact=favN` keeps date and note (the note says this is checked in the app on the simulator before Move ships), and the exact name of the submit field the site expects (the fixture button is `apply` with value `Confirm`; the shipped delete request sends `Apply`, which works).

**What the code does (HIGH).** Detail heart: a `Menu` of ten folders when not favorited, a plain `Button` that unfavorites when favorited, swapped by opacity (`GalleryView+HeaderSection.swift:223-257`). List rows are a `Button` plus `GalleryReadInteraction` with a context menu holding only Read (`S/GalleryListComponents/GalleryList.swift:307-311`); grid cells likewise. Rows already carry the favorite state parsed from the site (`Gallery.favoriteTagIndex`, `favoriteTagName`, `isFavorite`). There is no shared favorites store: Detail changes its own state (`GalleryReducer.swift:335-354`), so each hosting reducer must patch its rows after an action (Front page, Popular, Watched, Toplists, Search, GallerySearch, History, Downloads, Home sections, Favorites with its per-folder caches `rawGalleries[index]`).

**Edge cases.**
- Folder names are user-renamed (`user.getFavoriteCategory(index:)`, from `User.favoriteCategories`); show them, and fall back to "Favorites N". Ten entries plus a checkmark: system menu scales.
- Favorites page: Remove takes the row out of every cached folder list; Move takes it out of the current folder but not out of All; the target folder's cache is stale and must refetch or be invalidated. Counts in the folder picker change.
- Downloads and History rows hold a last-known state, possibly stale; after any action the row takes the site's answer. A failed action reverts and toasts; a gallery that cannot load (copyright takedown, parse failure) can still be removed, which is the stated reason for row actions.
- Folder full or site refusal: the site's error text is unknown (unverified); surface the failure as a toast and keep the row unchanged.
- Remove deletes the note irreversibly; the site confirms for bulk delete. Detail's heart has no confirmation today. The note says plain tap is unchanged; for row Remove and for multi-select Remove, a confirmation is the safer default (a decision for the design, since the note does not state it).
- Row menu on a grid cell: the Downloads grid uses a preview closure for the context menu; do the same for gallery grids.
- iPad and Mac: secondary click is the context menu; keyboard focus order and VoiceOver actions mirror it.
- RTL: none beyond the system menu; the checkmark is leading in the system menu.
- VoiceOver on the heart: the filled heart is a button labelled "Remove from favorites" with `isSelected` (`:244-250`); folder moves become custom actions on it.

**Dependencies.** New batch-capable request beside `UnfavorGalleryRequest`; `FavoritesReducer` per-index caches; a shared favorites-change signal (delegate or shared value) so every list updates; `MULTI-SELECT` reuses the same request. **Table stakes:** Move keeps note, current folder checked, rows update from the site's answer. **Differentiators:** one request for many. **Anti-features:** note editing, optimistic move before the site answers.

### F8. LANDSCAPE-WIDTH (#338), complexity MEDIUM

**Expected.** A Reading setting limits the page width as a percentage of the screen in landscape when the direction is vertical. Not offered for horizontal directions.

**What the code does (HIGH).** "Landscape" is `containerSize.width > containerSize.height` (`ReadingView.swift:57-59`), so an iPad window counts, not the device orientation. The vertical strip is `AdvancedList` with `LazyVStack`. Reading settings are a `Form` in `S/ReadingSettingFeature/ReadingSettingView.swift`; a direction picker and "Match screen orientation" live there.

**Reachability gap (see "Gaps").** With "Match screen orientation" on (the default), landscape uses `landscapeDirection`, which is a `HorizontalReadingDirection` (only right-to-left or left-to-right), and the reducer writes the direction on every rotation (`ReadingReducer+Layout.swift:27-35`, `ReadingOrientationPreferences.swift:19-23`). So vertical in landscape arises only when that toggle is off, or when a webtoon is forced vertical (`forcesVerticalReading`), which applies in any orientation.

**Edge cases.**
- Value range, step and default: percentage with 100 as no limit; a lower bound that keeps text readable; apply on live change.
- Page centred with the reader background on both sides; taps in the side bands should still turn or toggle the panel as on the page; zoom and pan work within the narrowed width, and pan limits use the narrowed frame.
- Dual-page spreads are horizontal-only; not affected. Webtoon read vertically: affected.
- Rotation and iPad window resize recompute; `AdvancedList` re-aligns its positioned page when the container width changes (`:128-131`), so the change must pass through that path or the page jumps.
- Swipe-close edge region (F6) sits in the side bands; they must stay active.
- Dynamic Type: the setting row uses the slider-row pattern (`ScaleFactorRow` switches to a stacked layout at accessibility sizes); follow it. VoiceOver reads the value as a percentage.
- RTL: symmetric, nothing mirrored.

**Dependencies.** `Setting` optional field, `ReadingSettingView`, the strip's width logic, UI-test fixtures. **Table stakes:** vertical only, live, persisted. **Differentiators:** a per-device default for tall phones. **Anti-features:** a width limit for paged modes (decided), a pixel value instead of a percentage.

### F9. PROFILE-CLONE (#350), complexity MEDIUM (account write)

**Expected.** When EhPanda creates its own profile and the account has exactly one profile, the app copies that profile's values into the new one; with more than one profile it does not copy.

**What the code does (HIGH).** Creation runs from `handleFetchEhProfileIndexDone` when the profile list has no "EhPanda" entry (`S/SettingFeature/SettingReducer+Helpers.swift:131-153`), as a fire-and-forget `.run` that ignores errors (`SettingReducer+Body.swift:125-137`). `EhProfileRequest` posts `profile_action=create` and returns the parsed `EhSetting`, which lists all profiles (`Request+Account.swift:161-193`). `SubmitEhSettingChangesRequest` already posts about 40 form fields from an `EhSetting`, so the clone can be: read the existing profile's `EhSetting`, create, select the new profile, submit the old values. The `sp` (selected profile) cookie decides which profile a settings POST changes; the app sets it from `ehpandaProfile?.value` (`SettingReducer+Body.swift:90-101`), so the order create, select, submit matters (the cookie rule is inferred from that code, unverified on the site).

**Edge cases.**
- Signed out: no profile call at all. Host: profiles are read through the host's `uconfig`; whether e-hentai.org and exhentai.org share profiles is unverified, so clone per host the creation runs for.
- Exactly one profile: `ehProfiles.count == 1`. More than one: skip silently (no ask), as decided.
- Partial failure: profile created, clone failed. On the next launch `ehpandaProfile` exists, so creation and clone never run again. Needs a persisted "clone pending" marker or a re-check, otherwise the user keeps a default profile with no notice.
- Round trip fidelity: the submit request sends only the fields `EhSetting` models. A form field EhPanda does not model resets to the site default in the new profile. Compare the model's parameter list with the site's full form once on a device (unverified; fixtures for the settings page exist in tests but the full live form was not loaded).
- Hath perks cap some values (`capable*` fields): copying from an existing profile of the same account stays within capability.
- Privacy and trust: this writes to the user's account; log without values, and do not run before the user has signed in on that host.
- No UI beyond, at most, a one-time notice. If a notice is shown it needs strings in every locale.

**Dependencies.** `EhSettingClient`, `SubmitEhSettingChangesRequest`, cookie writes through `CookieClient`. **Table stakes:** exactly-one rule, no copy otherwise, silent on failure with a retry path. **Differentiators:** none. **Anti-features:** choosing which profile to clone from, cloning on every launch, deleting the source profile.

### F10. VOLUME-PAGING (#467), complexity MEDIUM (private API, device behavior)

**Expected.** Reader setting "Turn pages with volume buttons", default off; reader only; down is next, up is previous; fails silently if the hook breaks. The spike found a private button hook plus a private HUD hide, with the volume restored about half a second later. EhPanda may use private API.

**What the code does (HIGH).** `ReadingView.turnPage(by:)` is the single turn path and works in logical directions (`ReadingView.swift:445-450`), so the volume key needs no reading-direction handling: down is `+1` in every direction, including right-to-left. There is no hardware keyboard handling in the reader today (no `keyboardShortcut` or `onKeyPress`).

**Edge cases the phase must test (stated in the note) and others.**
- Silent switch, wired and Bluetooth headphones, AirPlay, CarPlay: volume restore may cause an audible blip or change a headphone level for someone listening to music while reading.
- Another app's audio: do not take the audio session in a way that stops it (unverified what the private route needs).
- Battery on long reads (a hidden volume view or session kept alive).
- Reader lifecycle: hook on at presentation, off at dismissal, backgrounding, sheet over the reader, Live Text sheet; no leak that makes volume buttons dead in other screens.
- Volume at 0 or 100: public KVO fails here; that is why the private hook is used.
- VoiceOver on: volume keys are used for assistive features; check it does not make the reader unusable (unverified).
- iPad: same hook; no hardware volume on some models, so the setting still shows (cannot be hidden by idiom; hide only if the hook is absent, which also covers the silent failure).
- Distribution risk (gap): the project ships through marketplace notarization (AltStore PAL) as well as sideloaded IPAs. Whether notarization or any other build review rejects a private selector is unverified; the decision allows private API, but the phase should confirm with a PAL build before merging. See "Gaps".
- Setting copy must say what happens to the volume. Dynamic Type and RTL: ordinary toggle row.

**Dependencies.** `Setting` optional field, `ReadingSettingView`, reader lifecycle. **Table stakes:** off by default, reader only, silent failure, restores volume. **Differentiators:** none. **Anti-features:** an inverted mapping option, enabling outside the reader, public-API-only fallback that changes system volume visibly.

### F11. LOCAL-BLOCK-RULES (#321), complexity HIGH (touches every list reducer)

**Expected.** On-device filtering on Front page, Popular, Watched, Toplists, search and tag or uploader lists. My Tags hide flags first, then the app's own rules. Popular also needs minimum rating and page range on the device. Not Favorites, History, Downloads.

**What the code does (HIGH).** Every list request calls gdata through `galleriesWithTitles` (twelve call sites in `S/NetworkingFeature/Request+Gallery.swift`), which copies only `title` and `jpnTitle` back into the HTML-parsed galleries (`Request+GalleryTitles.swift:20-27`). The gdata response already contains the full tag list, uploader, category, rating and file count (`Request+GalleriesMetadata.swift:12-37, 62-65`), but list tags come from the HTML, which can be partial (it depends on the display mode the account uses). So the tag data needed for rules is already fetched: merging gdata tags is not a new request. My Tags are cached with all sets and flags (`User.myTags`, `S/AppModels/Tags/MyTags.swift`): only enabled sets take effect; `MyTagKind` has hidden and watched. `Filter` already holds minimum rating and page range (`S/AppModels/Persistent/Filter.swift:80-85`); Popular sends `globalFilter` fields the site ignores (note: site applies only categories there).

**Expected behavior and edge cases.**
- Rule kinds (from the note's description of other clients): title keyword, uploader, tag, namespace. Match rules: case-insensitive, whole tag text `namespace:tag`; decide wildcard syntax explicitly; no regex.
- Order: My Tags hidden first (enabled sets only), then own rules. Weights and the site's "tag filtering threshold" (`ft` in `EhSetting.tagFilteringThreshold`): the site's rule is more than a boolean flag. The note says hide flags; confirm whether weights matter signed in (unverified; the open signed-in Popular and Toplists check in the note is related).
- Pagination: a page can lose all its rows. Keep fetching until a visible minimum or the end, with a hard cap and a visible footer state, or the list looks empty while "load more" is still possible. Infinite-scroll cursor must stay on the unfiltered pages.
- "N hidden" disclosure and reveal (differentiator); and a per-rule toggle.
- Rules edited while a list is on screen re-filter the loaded rows without a refetch; this needs raw and visible galleries kept separately in each reducer (anchors in `GalleryAnchoredList` must not jump).
- Explicit search for a blocked tag should not return an empty list (differentiator; the site's own behavior for hidden tags in an explicit search is unverified).
- Home screen sections reuse list data (slideshow, cover wall); they are site lists too and need the same filter or the user sees blocked galleries on the first screen.
- Signed out: My Tags absent, own rules still apply. ExHentai vs E-Hentai: tags are the same data; rules are global, not per host.
- Empty state for the rules page (follow Blocked Users: `ContentUnavailableView` over a grouped list, `S/SettingFeature/BlockedUsers/BlockedUsersView.swift`), add, edit, delete, swipe and context menu, no confirmation on delete there.
- Dynamic Type: long keyword and tag names must wrap, not truncate; VoiceOver: each rule row reads kind and value.
- RTL: rule text is user input in any script; use natural alignment.

**Dependencies.** `Request+GalleryTitles`, every list reducer (`FrontPageReducer`, `PopularReducer`, `WatchedReducer`, `ToplistsReducer`, `SearchReducer`, `GallerySearchReducer`, `HomeReducer`), `User.myTags`, a new `@Shared` rules model, a new settings page. IMAGE-SEARCH results are a search list and should use the same pass. **Table stakes:** pass on all listed lists, tolerant pagination, rule UI with empty state. **Differentiators:** hidden count, explicit-search bypass. **Anti-features:** commenter hiding, filtering user-built lists, regex, server-side mimicry.

### F12. IMAGE-SEARCH (#254), complexity MEDIUM to HIGH

**Site behavior (HIGH, checked against the live site today).**
- The file search form is injected by the front page's script. Action is `ulhost + "image_lookup.php"` where `ulhost` is a page variable (`https://upld.e-hentai.org/` on E-Hentai today). It is `multipart/form-data` with fields `sfile` (the file), `f_sfile` (value `File Search`), `fs_similar` (checkbox, on by default) and `fs_covers` (checkbox). The older client code also sent `fs_exp`; the current form has no such field (public source, confirmed absent in the live script).
- A POST with no cookies at all answered `302` to `https://e-hentai.org/?f_shash=<sha1 of the file>&fs_from=<uploaded file name>` (checked with a tiny test image). The result is an ordinary list page, header "Showing galleries with file: <name>", with "No hits found" when empty. A search without similarity says so on the page: "Similarity Scan was disabled for this search. You must start a new search to alter this."
- Rate limit: a second search within a short time answered `200 text/plain`, body "Please wait a bit longer between each file search." That is not a redirect and not HTML.
- The exact-match key is the SHA-1 of the uploaded bytes, so re-encoding (HEIC to JPEG, resizing) changes the exact-file lookup. Similarity scan is for colour images. The accepted formats and size limit are unverified.
- ExHentai: the older public client used `https://exhentai.org/upload/image_lookup.php` and the sign-in cookies; the current ExHentai `ulhost` was not checked (unverified, needs a signed-in page).

**Expected behavior and edge cases.**
- Entry: a button in Search. A system photo picker (`PhotosPicker`, no library permission prompt, no Info.plist usage string); no photo access request.
- Neutral file name in the multipart part so photo library names do not reach the site or the result URL (differentiator, privacy).
- Options sheet: Use Similarity Scan (default on), Only Search Covers. Read `ulhost` from the front page or keep a constant with a fallback; the host can change (it already moved from the old upload subdomain).
- Result list: request `f_shash` and `fs_from` as the search source; next-page links keep `f_shash`, so the pagination code needs a second source kind beside the keyword (`SearchGalleriesRequest` takes a `keyword` and a `Filter` today, `Request+Gallery.swift:8-42`). The list pass for block rules and favorites row actions applies.
- States: uploading (progress, cancel), rate-limited (explain and retry later), no hits, network failure, a file the site refuses (type or size), signed-out ExHentai (sign-in prompt), a very large image (downscale only where it does not break the exact lookup).
- Edge: Live Photos and HEIC from the picker; transferable representation to `Data` costs memory for large originals; cap or stream.
- iPad: popover picker; drag and drop is a differentiator. VoiceOver: picker is system; the result header string is text, expose it as a heading.
- Dynamic Type and RTL: options sheet is a form; the result list is the shared list.
- Privacy: the upload sends the image to the site; say so in the entry's footer. History of image searches is not stored.

**Dependencies.** New request type (multipart), search routing (`S/SearchFeature/SearchRootReducer.swift`, `SearchReducer.swift`), `GalleryURLParser` unaffected, one new parser path only if the list HTML differs (it is the standard list). **Table stakes:** E-Hentai upload and list, no-hits and rate-limit states. **Differentiators:** neutral name, ExHentai, similarity toggle, drop and clipboard. **Anti-features:** storing uploaded images, a reverse search on third-party engines.

### F13. MORE-LANGUAGES, complexity HIGH in volume, LOW per string

**Scope (fixed by the note).** 47 locales (41 new), native-reading translations with standard terms, no Persian, RTL checks for ar, he, ur including the reader.

**What the code does (HIGH).**
- Six locales ship: `knownRegions` in `EhPanda.xcodeproj/project.pbxproj` (en, Base, ja, zh-Hans, ko, de, zh-Hant); `AppPackage/Package.swift` has `defaultLocalization: "en"`.
- `Scripts/catalog/check_catalogs.py` reads the shipped locales from `knownRegions`, so adding regions makes it demand every key in every new locale in state `translated`, with matching format specifiers. Its plural rule only compares en with de and forces ja, ko and zh to `other` only; new locales with other plural categories (Arabic six, Russian, Polish, Czech, Slovak, Slovenian, Croatian, Ukrainian, Lithuanian, Romanian, Hebrew) are not checked for completeness of their categories (gap: a missing `few` or `many` would pass the checker and render the wrong form).
- Six-locale lists are hard-coded in more places: `AppPackage/Tests/CatalogTextTests/CatalogTextTests.swift:16,232` (asserts the locale list), `Scripts/catalog/test_check_catalogs.py:12`, `Scripts/visual/run-regression.py:24` (locale to region map), `Scripts/visual/snapshot_precheck.py:59`, the snapshot matrix plan (`AppPackage/Tests/SnapshotMatrix.xctestplan`), and `EhPandaUITests/Support/LocalizedLaunch.swift` (a six-case enum). The visual regression matrix keys are per locale (the contract test names a 576-key matrix); 47 locales must not multiply that matrix blindly. Decide which locales join the pixel baselines (the three RTL ones plus the longest-text locales is the natural subset).
- Volume: about 1,150 keys across 25 catalogs, so about 47,000 new strings, 53 of them plural keys needing per-locale categories.

**RTL (ar, he, ur) expectations.**
- Layout mirrors by default in SwiftUI; the reader overrides layout direction on purpose: the horizontal pager sets `environment(\.layoutDirection)` from the reading direction and re-normalizes pages to left-to-right (`ReadingView.swift:603,617`), the control panel treats panes as physical and re-applies the text direction to its contents (`ControlPanel.swift:73,91,97`), and Home uses the physical fold (`HomeView.swift:49`). That is correct for reading direction but has never run under a system RTL language. Specific checks: slider direction when the reading direction is right-to-left and the UI language is also RTL (double flip risk), thumbnail strip order, tap zones (physical, turn direction corrected for reading direction), page indicator, swipe-close edges (physical), landscape width bands, the volume mapping (logical, unaffected).
- Mixed-direction text: gallery titles are Latin or CJK inside an RTL list. Check list alignment and bracket mirroring in titles like `[Artist] Title`; do not force alignment. Numerals: Arabic and Urdu may show Eastern Arabic digits via locale formatting; check page counts and the quota bar numbers.
- Urdu script needs taller lines; truncated or clipped text at the large Dynamic Type sizes is the likely failure.
- Existing evidence: the localized UI launch support and screenshot checks are six-language; the AX5 line-break audit method (`LocalizedLaunch`) should extend to ar, he, ur and the longest-text locales.

**Gap to confirm.** Persian was declined because iOS does not run in Persian. The same test applies to the other additions (`or`, `pa`, `kk`, `lt`, `bg`, `gu`, `kn`, `ml`, `mr`, `bn`, `ta`, `te`, `ms`, `hr`, `sl`, `sk`, `nb`, `ca`): a locale iOS cannot select as a system or per-app language is unreachable. This was not verified here; check each against the iOS 27 language list before translating.

**Dependencies.** Must land last among string-adding work (see ordering). Tag translations (EhTagTranslation, OpenCC) are separate from UI languages and unaffected. **Table stakes:** complete catalogs, RTL pass on the reader, plural forms correct. **Differentiators:** locale-specific store text. **Anti-features:** machine translation shipped without a native-reading review, Persian.

### F14. IMAGE-LIMIT (R-2), complexity MEDIUM (signed-in only, fixtures needed)

**Expected.** An Account settings row shows the quota as a clamped progress bar (used of limit), Gallery Points and Credits. Reset (account-based) or 24-hour Unlock (IP-based) shows the cost and asks before spending GP. The reader's limit error offers the same. Detect `509s.gif`.

**Site facts.**
- HIGH (public wiki, today): the limit is tracked by IP by default, switchable to account tracking with a donator perk, or unlockable for 24 hours for 20,000 GP, which sets a 10,000 limit that regenerates and is consumed normally; clearing cookies reverts to IP tracking; the regeneration rate (typically 3 to 5 per minute) varies with load; resetting costs GP and, when GP is short, Credits are auto-converted at the 24-hour high rate; "Force-reloading a failing image counts as 50 hits"; downloading an original image counts as 10 times its size in MB.
- HIGH (verified today): `509.gif` is 28,658 bytes with SHA-1 `f54b887b...ed9`, exactly the app's existing fingerprint; `509s.gif` is a different file, 1,009 bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`, served from both `ehgt.org/g/` and `exhentai.org/img/`. Where the small file appears (thumbnail and preview loads) was not determined (unverified).
- Unverified: home.php and exchange.php HTML (signed-in only; the note describes the box and the modes), the Reset and Unlock request forms and responses, whether home.php on e-hentai.org gives the same figures when the cookie jar is the ExHentai one.

**What the code does (HIGH).** `AppError.imageLimitReached` exists; the placeholder is recognised by byte count and SHA-1 (`S/AppModels/Support/ImagePlaceholderFingerprint.swift`) and by URL suffix for downloads (`S/DownloadClient/DownloadClient+Manager.swift:84-87`) and by page text in `Parser+ResponseError.swift:73-81`. GP and Credits are already parsed from the archive page (`Parser+User.swift:32-55`) and shown by `ArchiveFundsView`; `User.credits` and `galleryPoints` store them as strings. The Account screen has the host picker, Account section, Blocked Users row and cookie section (`AccountSettingView.swift`).

**Expected behavior and edge cases.**
- Modes: account-based (numbers, bar, Reset), IP-based unrestricted (no numbers, show state only), IP-based restricted (no numbers, offer 24-hour Unlock), donator or unlimited (no bar). Usage above the limit: clamp the bar, show the real numbers as text.
- Cost confirmation uses a system confirmation dialog stating the cost in GP and that Credits may be converted when GP is short; insufficient GP and Credits: disable and say why; a failed purchase leaves balances unchanged and shows the site's reason.
- Refresh on appear and after a purchase; stale numbers marked; a failed fetch shows an error row with retry, not zeros.
- Reader: today a limit placeholder becomes a failed page. Add Reset or Unlock to that error only when signed in and the mode allows it; retrying a page costs hits (50 for a forced reload), so do not auto-retry in a loop after a purchase; reload once.
- Downloads: the queue stops on `quotaExceeded`; after a Reset, a resume path should be offered (check how paused-by-limit downloads restart).
- Signed out: row absent. ExHentai vs E-Hentai: limits are account-wide; query one host, not per host (host choice unverified).
- Accessibility: the bar is a labelled `ProgressView`-style element with "used of limit" as its value; GP and Credits as text rows; Dynamic Type stacks the row; colours not the only signal (the clamp). RTL: the bar fills from the leading edge.
- Fixture risk: parsers need real signed-in HTML. Capture it on a device once, strip account data, and keep the fixtures free of cookies and identifiers.

**Dependencies.** New parsers and requests in `NetworkingFeature`/`ParserFeature`, `AccountSettingReducer`, the reader error view, `DownloadClient` limit handling, `ImagePlaceholderFingerprint` (second fingerprint). **Table stakes:** numbers, clamp, confirmation, no countdown. **Differentiators:** Reset from the reader error. **Anti-features:** auto-spending GP, background polling of home.php, a regeneration timer.

### F15. MULTI-SELECT (R-4), complexity MEDIUM to HIGH

**Expected.** Favorites: select several, then Move to a folder or Remove. Downloads: select several, then Delete, Pause or Resume. No other page.

**What the code does (HIGH).** Favorites rows come from `GalleryAnchoredList`, which is a native `List` (`S/GalleryListComponents/GalleryAnchoredList.swift:25-27`), so `List(selection:)` and `EditMode` apply; the grid layout (`GridList`) is a scroll view with custom layout and has no selection. Downloads row mode is the same anchored `List`; grid mode is `ScrollView` plus `LazyVGrid` (`DownloadsView.swift:120-125`). Downloads rows are per-row child reducers (`DownloadRowReducer`), with a per-row confirmation dialog for delete, `toggleDownloadPause(gid)` that reads the direction from the row state at request time, and queue operations (`DownloadsReducer.swift:229-235, 388-475`). The Downloads "Move" already means moving a download to a local folder, which is a different action from the favorites Move (name collision in menus and strings).

**Expected behavior and edge cases.**
- Enter selection from a toolbar Select or Edit control; leave on Done; a long press may start it. List mode uses native selection (iPad gets pointer and two-finger multi-select for free); grid mode needs an explicit selected overlay and the `isSelected` trait on each cell.
- Selection survives pagination and scroll (Favorites loads more pages into the same folder list); Select All means loaded rows only, as the site's own toggle selects the current page. Changing the folder, sort order or search clears the selection.
- Actions act on eligible items only: Downloads pause applies to `.active` rows, resume to `.inactive` rows (`canTogglePause`, `DownloadedGallery+SupportTypes.swift:68-76`); a mixed selection gets both or the menu disables what does not apply. A bulk pause or resume must not use the toggle blindly (a toggle on a mixed set inverts half).
- One confirmation for destructive actions, stating the count ("Delete 12 downloads?", "Remove 12 favorites?"). The site's own favorites delete confirms because notes are lost.
- Favorites bulk move and remove: one POST with all `modifygids[]` (verified form). Failure: the whole batch fails or succeeds on the site's side; show one toast and keep the selection. After success rows leave the current folder list and counts update.
- Downloads bulk delete runs per gid; a partial failure must say how many succeeded; rows already live-update from `observeDownloads`.
- Empty selection disables the actions; the count shows in the title or a bar ("3 selected") and is announced to VoiceOver on change.
- Dynamic Type: a bottom action bar or toolbar menu must not truncate at AX sizes; prefer a toolbar `Menu` that wraps. iPad: selection toolbar in the navigation bar; keyboard Cmd-A and Escape (design behavior file). RTL: system toolbar mirrors.
- Rotation and layout switch (row to grid) while selecting keep the selection.
- Swipe actions and context menus stay disabled in selection mode to avoid double paths.

**Dependencies.** FAVORITES-ACTIONS (batch request, per-folder cache updates), `DownloadsReducer`, both list layouts, strings. **Table stakes:** counts, eligibility, confirmation, one batch call for Favorites. **Differentiators:** select-all of loaded, range select with pointer. **Anti-features:** selection on browse lists, selecting across folders or pages not loaded.

## Feature Dependencies

```
READER-CURRENT-PAGE ──shares──> reader position source (ReaderPosition, AdvancedList)
READER-SWIPE-CLOSE ──needs──> HapticsClient extension, reader gesture surface
    └──interacts──> LANDSCAPE-WIDTH (edge bands stay active)
    └──interacts──> VOLUME-PAGING (both in ReadingView; no shared state)

FAVORITES-ACTIONS ──provides──> batch Move/Remove request, list-row update signal
    └──required by──> MULTI-SELECT (Favorites half)
MULTI-SELECT (Downloads half) ──independent──> DownloadsReducer

LOCAL-BLOCK-RULES ──needs──> gdata tag merge in Request+GalleryTitles, My Tags cache
    └──applies to──> IMAGE-SEARCH results, Home sections
IMAGE-SEARCH ──needs──> new search source kind (hash) in search/pagination

IMAGE-LIMIT ──needs──> signed-in fixtures, ImagePlaceholderFingerprint second entry
PROFILE-CLONE ──needs──> EhSettingClient, profile cookie selection

TAG-SEARCH-IPAD ──needs──> sheet bridge, both sheet hosts
TAG-COPY, TITLE-COPY ──need──> ClipboardClient + toast (exists)
READ-FLAG-THUMB ──needs──> trace on device first

MORE-LANGUAGES ──requires all string-adding features done──> catalogs complete in 6 locales
    └──requires──> checker, tests, visual and UI-launch locale lists extended
    └──requires──> RTL pass over reader features (swipe-close, landscape width, volume, image limit bar)
```

### Dependency Notes

- **MULTI-SELECT (Favorites) requires FAVORITES-ACTIONS:** both need the same favorites POST (`ddact`, `modifygids[]`) and the same per-folder cache update; build it once.
- **LOCAL-BLOCK-RULES touches the same reducers as FAVORITES-ACTIONS rows:** schedule them adjacent or both change each list reducer twice.
- **IMAGE-SEARCH consumes LOCAL-BLOCK-RULES:** results are a site list; order it after the filter pass exists or it needs a second wiring.
- **MORE-LANGUAGES conflicts with parallel string work:** every new key must exist in all 47 locales for the checker to pass, so it is the last step, or each feature carries a placeholder-state exemption (the checker has no skip list by design).
- **READER-SWIPE-CLOSE vs LANDSCAPE-WIDTH:** the narrowed page leaves side bands; the edge swipe trigger and the tap zones must still receive touches there.
- **VOLUME-PAGING, READER-SWIPE-CLOSE, READER-CURRENT-PAGE** all edit reader files; treat as one reader sequence to avoid merge churn in `ReadingView.swift`.

## Milestone Definition

### Launch with (the 15, in an order that respects the dependencies)

1. Small and independent: READ-FLAG-THUMB (after a trace), TAG-COPY, TITLE-COPY, READER-CURRENT-PAGE.
2. Reader group: LANDSCAPE-WIDTH, READER-SWIPE-CLOSE, VOLUME-PAGING (spike result already in).
3. Favorites group: FAVORITES-ACTIONS, then MULTI-SELECT.
4. List pipeline: LOCAL-BLOCK-RULES, then IMAGE-SEARCH.
5. Account group: IMAGE-LIMIT, PROFILE-CLONE (both need signed-in captures from a device).
6. iPad sheet: TAG-SEARCH-IPAD (independent; any time).
7. Last: MORE-LANGUAGES with the RTL pass.

### Add after validation

- Block rules for commenters; note editing on favorites; image search from Files, clipboard, drop; a "search this page's image" action in the reader.

### Future consideration

- Sync of block rules and filters (waits for the sync spike); inverted volume mapping; Mac keyboard parity for the reader (separate research).

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---|---|---|---|
| TAG-COPY | MEDIUM | LOW | P1 |
| TITLE-COPY | MEDIUM | LOW | P1 |
| READ-FLAG-THUMB | MEDIUM | LOW | P1 |
| READER-CURRENT-PAGE | MEDIUM | LOW to MEDIUM | P1 |
| FAVORITES-ACTIONS | HIGH | MEDIUM | P1 |
| MULTI-SELECT | HIGH | MEDIUM to HIGH | P1 |
| IMAGE-LIMIT | HIGH | MEDIUM | P1 |
| LOCAL-BLOCK-RULES | HIGH | HIGH | P1 |
| IMAGE-SEARCH | HIGH | MEDIUM to HIGH | P1 |
| READER-SWIPE-CLOSE | MEDIUM | MEDIUM | P2 |
| LANDSCAPE-WIDTH | MEDIUM | MEDIUM | P2 |
| VOLUME-PAGING | MEDIUM | MEDIUM | P2 |
| TAG-SEARCH-IPAD | MEDIUM | MEDIUM | P2 |
| PROFILE-CLONE | LOW to MEDIUM | MEDIUM | P2 |
| MORE-LANGUAGES | HIGH (reach) | HIGH (volume) | P1, last |

**Priority key:** P1 must ship in the milestone and gates others; P2 ships in the milestone, can slip within it. All 15 are in scope; this ranks risk and ordering, not inclusion.

## Competitor Feature Analysis

Source for other clients is the research recorded in the note plus one public check; marked where I verified it.

| Feature | Other E-Hentai clients | Our approach |
|---|---|---|
| Image search | All have it (note); one public client uploads multipart `sfile`, `f_sfile`, `fs_similar`, `fs_covers` to the site's upload host (verified in its public source and against the live form) | Same fields, neutral file name, standard list result |
| Local block rules | Title, uploader, tag and namespace rules on every list including toplists, tags fetched through gdata when missing, one also applies My Tags hide flags (note) | My Tags first, own rules second, tags from the gdata call the lists already make |
| Image limit | Quota display and reset exist in other clients (note); none verified here | Row in Account settings, clamp, no countdown |
| Favorites move | The site's own Move action (verified in the fixture) | Use it, in batch |
| Volume paging | Common in reader apps; the issue author built it in a fork with a hidden volume view | Private hook, setting off by default |

## Gaps and contradictions found

1. **LANDSCAPE-WIDTH reachability.** With the default "Match screen orientation", landscape direction is always horizontal and the reducer rewrites `readingDirection` on rotation; the landscape picker offers no vertical option. The new setting therefore applies only when that toggle is off, or to a webtoon forced vertical. The plan must say where the row sits (reader settings and app settings), whether it shows when it cannot apply, and add a footer saying when it takes effect. Not a contradiction with the decision, but without this the setting looks broken.
2. **O-1 cannot be reproduced from the code.** The thumbnail paths already pass through Detail's history write. Trace candidates are listed in F1; treat the item as "trace first", not as a known one-line fix.
3. **R-2 "no regeneration countdown" and the site wiki.** The wiki states a regeneration rate that varies with load; the decision not to show one stands. The wiki adds two cost rules the decision text does not mention: Credits convert when GP is short, and a forced reload of a failing image costs 50 hits. Both change the confirmation and the reader retry copy.
4. **VOLUME-PAGING and distribution.** The decision permits private API; the milestone still ships through a notarized marketplace build. Whether that review accepts a private selector is unverified and should be tested with a real marketplace build before the feature is merged.
5. **MORE-LANGUAGES checker and test coverage.** The catalog checker enforces presence and specifiers for any `knownRegions` locale but not plural-category completeness for new locales. Six-locale constants exist in tests, visual scripts and UI-launch helpers (listed in F13). The 41 new locales also need the iOS-selectable check applied to Persian.
6. **FAVORITES-ACTIONS Remove confirmation.** The decision leaves plain heart tap unchanged (no confirmation) and says nothing about row Remove. The site confirms because notes are lost; the plan should set this explicitly, at least for multi-select Remove.
7. **PROFILE-CLONE retry.** Creation and copy are one-shot by the current profile check; a copy that fails after the profile exists is never retried. Needs a pending marker.
8. **Signed-in fixtures.** F7 (Move response), F9 (profile create response and full form), F14 (home.php, exchange.php, Reset and Unlock) cannot be captured by script. The plan should include one device capture pass with identifiers stripped.

## Sources

- Repository code at the cited paths (HIGH).
- Bundled fixture `S/TestingSupport/Resources/Parser/List/FavoritesExtendedList.html` for the favorites form (HIGH).
- Live public E-Hentai checks, no sign-in: front page file search script (`ehg_index.c.js`: form fields, `ulhost`), an image lookup POST and its redirect and rate-limit text, `/tag/` URL responses, `509.gif` and `509s.gif` sizes and hashes on both hosts (HIGH, single observation each).
- E-Hentai wiki pages on My Home and image limits, and on Gallery Points (MEDIUM: community wiki, current as fetched).
- Public source of an earlier Android client for the multipart image lookup and its upload hosts (MEDIUM: dated).
- Apple developer documentation, fetched through its documentation data endpoints: `GlassEffectContainer` and `glassEffectID(_:in:)` (iOS 26.0), `presentationSizing(_:)` and `PresentationSizing` (iOS 18.0), `AccessibilityActionKind.escape` (iOS 13.0), `onScrollVisibilityChange(threshold:_:)` (iOS 18.0), `EditMode`, `SensoryFeedback` (HIGH). `PhotosPicker` documentation could not be fetched this way; its no-permission behavior is from general knowledge (MEDIUM).
- `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` for the decisions; `.planning/PROJECT.md` for the validated baseline.

---
*Feature research for: EhPanda requested features*
*Researched: 2026-12-13*
