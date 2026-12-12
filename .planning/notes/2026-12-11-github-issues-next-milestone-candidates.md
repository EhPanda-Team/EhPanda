---
date: "2026-12-11T08:25:00Z"
promoted: false
---

# GitHub issues: task candidates for the next milestone

Which open GitHub issues are worth implementing, discussed one by one, with the outcome recorded here
as task candidates for the next milestone, followed by features other E-Hentai clients have.

State when recorded: 13 open issues on EhPanda-Team/EhPanda, all labelled or reading as feature
requests; no bug reports open (last bug #465 closed 2026-11-30).

Findings below come from reading `develop` at `3447dc887` (3.2.0 (172)); nothing was built or run
unless an item says so. Items marked "unverified" need a check against the site before planning.

## Scope of this note

This note records candidates only. It creates no phase and changes no ROADMAP, STATE or
requirements. The next milestone is planned from it; source changes start only from that plan.

## Reported candidates (not GitHub issues)

Recorded as reported; cause not yet traced in code.

### O-1. Opening the reader from a thumbnail doesn't mark the gallery as read

- Report: opening the reader directly by tapping a page thumbnail should record the read flag too,
  so the gallery appears in reading history, as opening it with Read does.
- Candidate: READ-FLAG-THUMB. Size: to be traced (likely S).
- Decision: candidate for the next milestone.

### O-2. Short top/bottom pages aren't detected as the current page; animations don't play

- Report: in the reader, pages at the very top or bottom are hard to register as the current page,
  especially short ones. Because of that, animated pages there are shown as still images.
- Candidate: READER-CURRENT-PAGE. Size: to be traced (current-page detection in the reader; likely the
  visibility threshold at the scroll edges).
- Decision: candidate for the next milestone.

## Discussion log

Each item: what the issue asks, what the app does today, the recommendation, and the decision.

### 1. #466 Tag long-press menu (2026-10-09)

- Asks: long-press a tag in gallery details for Search, Copy original name / full search expression,
  Copy translation, Show definition, Block/Unblock.
- Today: a context menu already exists on tags (`GalleryView+Subviews.swift:526-559`): Detail (wiki
  definition, when the translation has one), vote buttons (signed in), Add/Edit/Remove in My Tags.
  Tap already pushes a search. Hidden state in My Tags is effectively Block. `ClipboardClient.saveText`
  exists. Already listed under ROADMAP "Future milestones" as "Tag context menu actions".
- Size: S. No site risk.
- Recommendation: Search is redundant (tap already searches the original namespace:name via
  `serachKeyword(tag:)`); Copy translation has weak use; keep Copy original name, an original-name
  menu header, and Hide/Unhide.
- Decision: accept in part. Add a **Copy** submenu to the tag menu with three items: original tag
  name, translation, and the URL that starts that tag's search. Reject every other request in the
  issue (Search item, Block/Hide item, original-name header, other changes). Existing menu items
  (Detail, votes, My Tags) stay as they are.
- Candidate: TAG-COPY. Size S.

### 2. #341 Copy the gallery title (2023-08)

- Asks: the gallery title can't be copied; tap only expands/collapses, long press does nothing.
- Today: title is a `Button` that toggles expansion (`GalleryView+HeaderSection.swift:431-436`), no
  context menu or text selection. Copy is possible only from Gallery Info (tap a value row).
- Size: S.
- Decision: accept. Long-press on the title gets two plain items, Copy Original Title and Copy
  Japanese Title, with no submenu (only two items). Copy Japanese Title is shown disabled when the
  gallery has no Japanese title. Tap keeps expanding/collapsing.
- Candidate: TITLE-COPY. Size S.

### 3. #434 Cramped tag search on iPad (2025-12-27)

- Asks: tapping a tag opens search in a cramped floating card that closes easily on iPad; wants
  full-screen search or a bigger card.
- Today: tag tap pushes `.gallerySearch` onto the current NavigationStack. When gallery details is
  itself shown in a sheet (`GallerySheetView`, e.g. deep-link sheet `TabBarView.swift:50-55`), the
  search is pushed inside that sheet, which is the "card".
- Size: M.
- Rejected flow: closing the card and pushing the gallery and the search onto the tab underneath;
  dismissing the card breaks the expected Back.
- Options: A, the card grows to near full screen while tag search is pushed inside it and shrinks on
  Back; B, search full screen over the card with its own Back and Close.
- Decision: A. Card close behaviour unchanged. If the card cannot resize smoothly, B goes back for a
  decision rather than being assumed.
- Simulator test: passes. The card grows to the standard large size over about 0.5 s as tag search
  slides in, shrinks on Back, no flicker, keeps place, rotation fine. Needs a small UIKit bridge to
  the sheet. Limit: in landscape the large card is about two thirds of the screen width at nearly full
  height and cannot go wider. Glitch to fix in the build: an empty strip at the right edge for a split
  second on Back; time the shrink after the Back slide.
- Candidate: TAG-SEARCH-IPAD. Size M.

### 4. #479 Swipe to leave the reader (2026-12-02)

- Asks: swipe to exit the reader instead of only tapping X.
- Today: reader is a `.fullScreenCover`; the only dismiss gesture is a downward drag on the X button
  (`ReadingView+Gestures.swift:55-61`, `ControlPanel.swift:179-188`).
- Size: S to M. Conflicts with vertical scrolling, zoom pan and paging.
- Decision: build it, with this design:
  - Horizontal paging modes: swipe down on the page to close.
  - Vertical mode: swipe in from the left or right screen edge to close.
  - Both disabled while zoomed in.
  - Feedback: a liquid, fluid bubble with an xmark inside. Vertical mode: it emerges from the edge
    being swiped from. Horizontal modes: it emerges from the finger that started the swipe.
  - Dragging toward closing grows the bubble; it stops growing at the dismissal threshold. Releasing at
    the threshold pops the bubble and the reader closes right after.
  - Dragging back before releasing shrinks the bubble until it disappears without popping (cancel).
  - While the finger stays down, the bubble can appear and disappear any number of times.
  - The page itself does not move with the drag (the bubble is the only feedback); the existing drag
    on the X button stays.
  - Haptics on every bubble event: appears, reshapes (growing or shrinking), reaches the threshold,
    pops, disappears. Build interpretation: light ticks that follow the size change while reshaping,
    and a distinct, stronger tap for each of the other four, with the pop the strongest.
- Candidate: READER-SWIPE-CLOSE. Size M (custom gesture plus fluid bubble animation).

### 5. #305 Edit a favorite in place (2022-12)

- Asks: change a favorite's category (and note) without removing and re-adding, which loses the date.
- Today: filled heart only unfavorites; the category menu shows only when not favorited
  (`GalleryView+HeaderSection.swift:223-257`). `FavorGalleryRequest` already posts `update=1` with
  `favnote: ""` hard-coded (`Request+Account.swift:329-366`). No note UI; no move action in Favorites.
- Size: S for moving category, M for notes. Unverified: that re-posting with a new `favcat` moves
  the gallery and keeps the date.
- Finding: reusing the add-favorite call would wipe a note written on the website (it sends an empty
  note). The site's favorites page has its own Move to folder action that keeps the note.
- Decision: build it, broader than the issue:
  - Gallery page: a context menu on the filled heart listing the favorites folders. Tapping another
    folder moves the gallery there; tapping the current folder removes it from favorites. Current
    folder shown with a checkmark. Plain tap on the heart unchanged.
  - Gallery rows and grids on every page that shows them get context-menu actions: Add to Favorites
    (when not a favorite), Move to Folder and Remove from Favorites (when a favorite). This also lets
    the user remove a favorite when the gallery page can't load (load failure, parse failure,
    copyright takedown).
  - List pages already read the favorite mark from the site, so rows know the state. Downloads and
    History rows use the last known state, which may be out of date; after any favorites action the
    row updates from the site's answer. Hidden when signed out. On the Favorites page, Remove takes
    the row out and Move takes it out of the current folder (stays in All). Add from a row opens the
    same folder picker as the gallery page.
  - Move must use the site's Move to folder action (keeps the note), never the add call (wipes it).
  - Date check: not verifiable on the site by automation (Cloudflare blocks automated sign-in). It is
    verified in the app on the simulator during the milestone build, before Move ships; if the site
    resets the date, the item goes back for a decision.
  - Notes: later.
- Candidate: FAVORITES-ACTIONS. Size M (row menus across pages plus move action).

### 6. #338 Landscape page width (2023-07)

- Asks: a Reading setting for side padding / page width in landscape on tall iPhones.
- Today: no such setting (`Setting.swift:187-247`).
- Size: M.
- Decision: do it. Landscape with the vertical reading direction gets a Reading setting that limits
  the page width as a percentage of the screen. Not offered for the horizontal directions.
- Candidate: LANDSCAPE-WIDTH. Size M.

### 7. #350 Copy the user's site profile into the EhPanda profile (2023-09)

- Asks: when EhPanda creates its "EhPanda" site profile, copy the user's current settings.
- Today: `.createDefaultEhProfile` posts `profile_action=create` with no settings copy
  (`SettingReducer+Body.swift:124-137`).
- Size: M. Writes to the user's site account. Unverified: what the site puts in a new profile.
- Decision: do it. When EhPanda creates its own profile and the account has only one profile,
  EhPanda copies that profile's values into the new one itself (a manual clone). With more than one
  profile, no copy: it can't know which one to follow.
- Candidate: PROFILE-CLONE. Size M. Writes to the user's site account.

### 8. #467 Volume buttons turn pages (2026-10-22)

- Asks: volume down = next page, up = previous. The author built it in a fork on 2.8.1 (hidden
  `MPVolumeView` + volume KVO).
- Today: nothing. `turnPage(by:)` exists, so wiring is easy; the input side is not.
- Size: M. No clean public API for a reader; `AVCaptureEventInteraction` targets camera capture; the
  KVO trick hides the system volume HUD.
- Decision: spike first. EhPanda may use any API, documented or private. The spike finds the most
  reliable way to catch the volume buttons and what it costs (system volume display, volume changing).
- Spike on a test iPhone: works through a private button hook plus a private HUD hide; the volume is
  restored about 0.5 s later. The public camera-button route and volume KVO alone failed.
- Decision after the spike: in the next milestone. Reader setting "Turn pages with volume buttons",
  default off; reader only; down = next, up = previous; fail silently if the hook breaks. The phase
  must test the silent switch, headphones, and battery on long reads.
- Candidate: VOLUME-PAGING. Size M.

### 9. #321 Toplist filters (2023-01)

- Asks: apply search filters (categories, blocked tags) to toplists.
- Today: toplist requests take only host, category index and page (`Request+Gallery.swift:385-448`).
- Research: EhPanda applies no filter on the device (every Filter field goes into URL params; toplists
  send none). Other E-Hentai clients apply local block rules (title / uploader / tag / namespace) to
  every list including toplists, fetching tags via gdata when missing; one also applies My Tags hide
  flags.
- Site check (signed out): toplist.php applies nothing; popular applies f_cats only (ignores min
  rating, page range, f_search); front page, watched and search apply all. Favorites: EhPanda sends no
  filter, the site takes f_search only.
- Decision: in-app filtering on all site lists (Front page, Popular, Watched, Toplists, search,
  tag/uploader lists); not Favorites, History, Downloads. Popular also needs min rating and page range
  on the device. My Tags hide flags first, then the app's own rules. Hiding commenters is a possible
  later, smaller item.
- Open: whether the site applies signed-in Hidden tags on Popular and Toplists. Forum sign-in is behind
  a Cloudflare challenge, so it could not be checked by script. It doesn't change the plan (on-device
  hiding of Hidden tags is harmless if the site already does it); verify signed in when planning the
  phase.
- Candidate: LOCAL-BLOCK-RULES. Size M.

### 10. #246 Search sorting / language-only (2022-04)

- Asks: sort search, tag and uploader results by rating or views; a "Chinese only" button.
- Today: `Filter` has no sort or language picker; language works as the `language:` keyword.
- Site check: the search form has no sort parameter (only f_srdd min rating and similar). Language-only
  already works through the `language:` keyword or the site's excluded languages (EhPanda site
  settings). No other client sorts search results.
- Decision: decline. A reply was posted and the issue closed as not planned.

### 11. #254 Image search (2022-05)

- Asks: the site's search by image.
- Today: not supported.
- Size: L (photo picker, multipart upload to two hosts, sign-in cookie for the second).
- Other E-Hentai clients all have it.
- Decision: include in the next milestone.
- Candidate: IMAGE-SEARCH. Size L.

### 12. #484 Download file naming / extension (2026-12-10)

- Asks: a naming rule that sets the saved file extension (e.g. .png) so files don't go missing when
  backed up or moved.
- Today: pages are saved as the original bytes, named `{gid}_{token}_{index}.{ext}`
  (`DownloadStore.swift:457-463`); the page scan relies on that prefix (`:229-248`). No export action;
  downloads are visible through the Files app.
- Decision: decline. Download folders are the single source of truth; export and import mean moving
  folders; no other format unless it solves a real problem. A reply asking for the files that fail to
  back up was posted and the issue closed as not planned.

### 13. #442 Persian translation (2026-05-07)

- Asks: a Persian version.
- Today: the app ships en, de, ja, ko, zh-Hans, zh-Hant; no right-to-left language.
- Decision: decline Persian (iOS doesn't run in Persian). A reply welcoming a pull request was posted
  and the issue closed as not planned.
- Separate candidate: add a batch of new languages, 47 in all: ar bn ca cs da de el en es fi fr gu he
  hi hr hu id it ja kn ko ml mr ms nb nl or pa pl pt-BR ro ru sk sl sv ta te th tr uk ur vi zh-Hans
  zh-Hant, plus bg, kk and lt. Right-to-left checks (ar, he, ur) including the reader. Translations
  native-reading, with standard terms.
- Candidate: MORE-LANGUAGES.

## Features from other E-Hentai clients

The research behind these is kept outside the repository.

### R-1. Sync between devices

- Research: built-in iCloud is impossible for AltStore Classic/Beta, SideStore and the GitHub IPA
  (AltSign/SideSign drop iCloud entitlements; free accounts have none). PAL is likely but unproven and
  needs an iCloud container at Apple. A Files folder the user picks (security-scoped bookmark) and
  WebDAV work in every build.
- Data to sync lives in UserDefaults (`AppSharedKeys.swift`): galleryHistory (+readingProgress, cap
  1000), quickSearchWords, historyKeywords, setting, searchFilter/globalFilter/watchedFilter.
- Decision: research and a spike first. The spike tests picked-folder sync on a test iPhone (the
  bookmark survives restart and the AltStore 7-day re-sign; iCloud Drive downloads the file on
  demand). No AltStore iCloud test.
- Status: waiting on the spike; decide after.

### R-2. Image limit: include

- Spec: a new row in Account settings showing the image limit quota with a progress indicator, plus
  Gallery Points and Credits.
- Data: home.php "Image Limits" box (used / limit; reset cost; modes account-based / IP-based
  unrestricted / IP-based restricted; IP-based shows no numbers), exchange.php (GP in kGP, Credits).
  Usage can exceed the limit: clamp the bar. The site has no regeneration rate or countdown: don't show
  one.
- Reset: include. Reset (account-based) / 24-hour Unlock (IP-based) shows the cost and asks before
  spending GP. The reader's limit error offers the same.
- Also: detect the small 509s.gif (EhPanda only knows 509.gif today).
- Candidate: IMAGE-LIMIT. Size S, signed-in only.

### R-3. Favorites kept on the device: skip

- The site's ten folders already follow signed-in users; #305 is in the milestone; downloads keep
  galleries on the device.

### R-4. Select several galleries at once: include

- Favorites page (move to another folder, remove) and Downloads page (delete, pause, resume). Not the
  browse lists.
- EhPanda has no multi-select anywhere today.
- Candidate: MULTI-SELECT. Size M.

### R-5. Reader extras (tap-zone layouts, crop borders, colour filter): skip

### R-6. Other toplists (Uploader, Tagging, Hentai@Home, EHTracker, Cleanup, Rating & Reviewing): skip
