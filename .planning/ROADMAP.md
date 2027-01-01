# Roadmap: EhPanda

## Milestones

- ✅ **v3.0.0 Dependency Reduction & Modernization** - Phases 1-20, with 18.1 inserted (shipped 2026-12-09)
- 🚧 **New Platforms & Requested Features** - Phases 21-34 (in progress)

## Phases

<details>
<summary>✅ v3.0.0 Dependency Reduction & Modernization (Phases 1-20, 18.1) - SHIPPED 2026-12-09</summary>

- [x] Phase 1: Isolated Dependency Modernization (9/9 plans), completed 2026-07-10
- [x] Phase 2: Native Masonry Grid Swap (spike-gated) (4/4 plans), completed 2026-07-11
- [x] Phase 3: Native Reader Paging Swap (spike-gated) (5/5 plans), completed 2026-07-12
- [x] Phase 4: Concurrency & Framework Migration (14/14 plans), completed 2026-07-12
- [x] Phase 5: Adaptive Layout & Universal Orientation (18/18 plans), completed 2026-07-13
- [x] Phase 6: GalleryList Rename (0/0 plans), completed 2026-07-13
- [x] Phase 7: Root Privacy Mask & Auto-Lock Removal (12/12 plans), completed 2026-07-14
- [x] Phase 8: Architecture Hygiene & Client Seams (18/18 plans), completed 2026-07-14
- [x] Phase 9: Correctness & Structured Error Handling (13/13 plans), completed 2026-07-16
- [x] Phase 10: UI Polish (12/12 plans), completed 2026-07-20
- [x] Phase 11: Infra Refactor & Lint Capstone (32/32 plans), completed 2026-07-22
- [x] Phase 12: Cloudflare Login Restoration (6/6 plans), completed 2026-07-23
- [x] Phase 13: Deep Link Hardening (10/10 plans), completed 2026-07-23
- [x] Phase 14: Analytics Instrumentation (TelemetryDeck) (18/18 plans), completed 2026-07-27
- [x] Phase 15: Continued Background Downloads (77/77 plans), completed 2026-08-19
- [x] Phase 16: Accessibility (Dynamic Type + Assistive Technology) (26/26 plans), completed 2026-09-23
- [x] Phase 17: Screenshot Automation, Visual Regression & OS 27 Modernization (13/13 plans), completed 2026-11-05
- [x] Phase 18: In-App 3.0 Readiness: Age Wall, Analytics Choice, Comment Moderation & Reader Rework (12/12 plans), completed 2026-11-06
- [x] Phase 18.1: Native report form (INSERTED) (5/5 plans), completed 2026-11-07
- [x] Phase 19: Visual Regression & Daily Live-Parsing Check (46/46 plans), completed 2026-12-08
- [x] Phase 20: 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks (15/15 plans), completed 2026-12-05

Full phase details: [milestones/v3.0.0-ROADMAP.md](milestones/v3.0.0-ROADMAP.md). Requirements: [milestones/v3.0.0-REQUIREMENTS.md](milestones/v3.0.0-REQUIREMENTS.md). Phase records: `milestones/v3.0.0-phases/`.

</details>

### 🚧 new-platforms-and-requested-features: New Platforms & Requested Features (In Progress)

**Milestone Goal:** Bring EhPanda to Mac and Apple Vision Pro as native apps, and ship the reader, gallery detail, favorites, list, account and language improvements chosen from the open GitHub issues, reported problems and other clients, while the load-bearing paths (fetch, parse, read, download) keep working on every platform.

**Overview:** The platform foundation comes first: the shared package and the app target build for macOS and the visionOS Simulator behind a CI gate, and the shared modules reach platform differences through one neutral vocabulary, so no later phase adds UIKit debt. Then come the iOS feature phases whose shared seams the Mac work reuses (gallery detail copy and the iPad tag-search sheet, the reader sequence, favorites actions with the shared row-action seam, then the list filters, which change the same list reducers), and in-app feedback, which the Mac and visionOS apps inherit. The Mac app follows as a shell phase and a reader and commands phase. Selection in Favorites and Downloads comes after the Mac phases so its Mac keys ship with it, and image search after the filters and favorites actions, whose rules and row actions its results reuse. The account phases (image limit, which needs the finished reader, and site profile copy) come next, then Mac distribution, placed late so the Developer ID certificate can be created meanwhile, then the visionOS app. The 41 new languages close the milestone, because the catalog checker fails any key missing in any shipped locale, and their right-to-left checks cover Mac and visionOS too.

Rules that hold for every phase (from `REQUIREMENTS.md`): no regression on iOS and iPadOS; every write to the site is attempted once and its response is checked, and a 2xx answer with the wrong page counts as a failure; new persisted settings are optional fields, so existing preferences survive an update. A phase marked with a UI hint builds from the latest design snapshot; when that snapshot does not cover the phase, the design is updated before the phase is planned. New strings are added in the six shipped locales in their own phase; Phase 34 adds the other 41.

**Phase Numbering:**

- Integer phases (21, 22, 23): planned milestone work, continuing from Phase 20
- Decimal phases (21.1, 21.2): urgent insertions (marked with INSERTED)

- [x] **Phase 21: Platform Foundation** - The package and app build for macOS and the visionOS Simulator in CI, shared code reaches platform differences through one neutral vocabulary, and iOS and iPadOS are unchanged (completed 2026-12-15)
- [x] **Phase 22: Gallery Detail Copy & iPad Tag Search** - Copy tag names, translations, search URLs and titles from a gallery page; the iPad gallery sheet grows while a tag search is pushed (completed 2026-12-18)
- [x] **Phase 23: Reader Improvements** - Thumbnail opens recorded in history, edge animations play, a landscape page width for vertical reading, swipe to close with the bubble, and volume-button paging (completed 2026-12-19)
- [x] **Phase 24: Favorites Actions** - Add, move and remove favorites from the heart menu and from any row or grid cell, keeping the favorite note (completed 2026-12-19)
- [x] **Phase 25: In-App Filters for Site Lists** - Title, uploader, tag and namespace rules plus My Tags Hidden flags hide galleries on every site list without stalling pagination (completed 2026-12-25)
- [x] **Phase 25.1: In-App Feedback and Crash Reports (INSERTED)** - Send Feedback in About sends an anonymous report to the project's AirFeedback inbox, and crash reports reach the same inbox next to the existing crash reporting (completed 2027-01-01)
- [x] **Phase 26: Mac App Shell** - A native Mac app with one sidebar window, pushed gallery pages, a Settings window, sign-in, downloads, links and sandboxed app data (completed 2026-12-28)
- [x] **Phase 27: Mac Reader, Commands & Pointer** - A resizable Mac reader with trackpad zoom and keyboard paging, menu bar commands, mouse equivalents of swipe actions, a save panel and Mac test plans (completed 2026-12-31)
- [x] **Phase 28: Selecting Several Galleries** - A selection mode in Favorites and Downloads to move, remove, delete, pause or resume several galleries at once (completed 2027-01-01)
- [ ] **Phase 29: Image Search** - Search the site by a picked photo and get an ordinary, filtered gallery list
- [ ] **Phase 30: Image Limit** - The image limit row with GP and Credits, Reset and 24-hour Unlock after a cost confirmation, the reader's limit error action and `509s.gif` detection
- [x] **Phase 31: Site Profile Copy** - The one existing site profile is copied into the EhPanda profile, with a retry and no duplicates (completed 2026-12-28)
- [ ] **Phase 32: Mac Distribution** - A notarized Developer ID DMG on GitHub and the website, Sparkle updates from an appcast, and a protected release job
- [ ] **Phase 33: visionOS App** - A native visionOS app for browsing, reading and downloading, released as an unsigned `.ipa` listed as its own entry in the existing source
- [ ] **Phase 34: More Languages** - 47 languages with reviewed native text, correct plurals, and right-to-left checks on iOS, Mac and visionOS
- [ ] **Phase 35: Skeleton Loading and Hero Transitions** - Initial-load skeleton placeholders (LOAD-01, never shown on manual refresh) and native hero transitions across iOS, iPadOS, macOS, and visionOS

## Phase Details

### Phase 21: Platform Foundation

**Goal**: The shared package and the app target build for macOS and the visionOS Simulator, checked on every pull request, while iPhone and iPad users see no change.
**Depends on**: Nothing (first phase of this milestone; continues from Phase 20)
**Requirements**: PLAT-01, PLAT-02, PLAT-03
**Success Criteria** (what must be TRUE):

  1. iPhone and iPad users see no change in behavior or appearance after the package and the app target are made to build for macOS and visionOS: the existing unit, UI and visual-regression gates pass unchanged on iOS and iPadOS.
  2. Every pull request runs CI builds of the package and the app for macOS and for the visionOS Simulator, set up after a check that the CI runner image has the visionOS platform installed.
  3. A change that adds UIKit-only code to a shared module fails the matching macOS or visionOS build.
  4. The shared modules reach images, colors, haptic styles, the light or dark style, the pasteboard, background processing and app and device values through one platform-neutral vocabulary, so their public APIs name no UIKit type.

**Notes**:

- The app target becomes one multiplatform target (iOS, iPadOS, macOS, visionOS) that compiles everywhere; Phase 26 makes it a usable Mac app and Phase 33 a usable visionOS app.
- The macOS compile of the upper feature modules is estimated, not proven, and the visionOS compile stopped at `ReadingFeature` and `HomeFeature` during research, so the gate must cover `GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature` and `AppFeature`.
- Every later phase runs this gate; new features use the vocabulary instead of direct UIKit calls in shared modules (PLAT-03).

**Plans**: 41/41 plans complete
Plans:
**Wave 1**

- [x] 21-01-PLAN.md - Package and app target opened to macOS and visionOS, share extension kept iOS-only, iOS parity baseline recorded (tests, lint, PR checks, release archives, visual gates)

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 21-02-PLAN.md - The gate's build script, its tests and the red baseline on macOS and visionOS
- [x] 21-03-PLAN.md - AppTools vocabulary: image, color, system colors, interface style, cache triggers, device idiom

**Wave 3** *(blocked on Wave 2 completion)*

- [x] 21-04-PLAN.md - AppTools wrapper modifiers, the hover helper's macOS branch and the scroll-edge policy text; AppTools green

**Wave 4** *(blocked on Wave 3 completion)*

- [x] 21-05-PLAN.md - Neutral haptic API and the no-op haptics and continued-processing values off iOS
- [x] 21-06-PLAN.md - Animated images and the pasteboard on PlatformImage, with a real AppKit pasteboard
- [x] 21-07-PLAN.md - Application and device clients, the style setting and the rating tint on the vocabulary

**Wave 5** *(blocked on Wave 4 completion)*

- [x] 21-08-PLAN.md - Image and library clients on PlatformImage
- [x] 21-09-PLAN.md - Live Text translation seam on visionOS and the Live Text font and drawing twins
- [x] 21-10-PLAN.md - Reading settings and date seek on the wrappers

**Wave 6** *(blocked on Wave 5 completion)*

- [x] 21-11-PLAN.md - AppComponents views on the image and color vocabulary

**Wave 7** *(blocked on Wave 6 completion)*

- [x] 21-12-PLAN.md - AppComponents representables and font measurement into Platform with neutral APIs

**Wave 8** *(blocked on Wave 7 completion)*

- [x] 21-13-PLAN.md - Remaining AppComponents files on the wrappers; AppComponents green

**Wave 9** *(blocked on Wave 8 completion)*

- [x] 21-14-PLAN.md - Toast and gallery list components green
- [x] 21-15-PLAN.md - Filters and quick search green
- [x] 21-16-PLAN.md - Tag editor green

**Wave 10** *(blocked on Wave 9 completion)*

- [x] 21-17-PLAN.md - Reader on the vocabulary and wrappers; ReadingFeature green
- [x] 21-18-PLAN.md - Gallery reducers, tag links, colors and moderation views
- [x] 21-19-PLAN.md - Settings web views into Platform, the settings reducers and ten settings views

**Wave 11** *(blocked on Wave 10 completion)*

- [x] 21-20-PLAN.md - Gallery views on the wrappers; GalleryFeature green
- [x] 21-21-PLAN.md - Home pane sheet into Platform and the Home colors
- [x] 21-22-PLAN.md - Debug capture support and the app delegate twins behind Platform

**Wave 12** *(blocked on Wave 11 completion)*

- [x] 21-23-PLAN.md - Remaining Home views; HomeFeature green
- [x] 21-24-PLAN.md - Search, Favorites and Downloads green
- [x] 21-25-PLAN.md - Remaining settings views; SettingFeature green

**Wave 13** *(blocked on Wave 12 completion)*

- [x] 21-26-PLAN.md - Last AppFeature views, the whole app green on macOS and visionOS, iOS parity against the baseline (tests, lint, PR checks, release archives, visual gates)

**Wave 14** *(blocked on Wave 13 completion)*

- [x] 21-27-PLAN.md - The uikit_boundary SwiftLint rule, its test and the AGENTS.md rule

**Wave 15** *(blocked on Wave 14 completion)*

- [x] 21-28-PLAN.md - The D-15 advisory report over every scenario

**Wave 16** *(blocked on Wave 15 completion)*

- [x] 21-29-PLAN.md - The Platforms workflow, the first hosted run with hosted test parity, the D-21 observation, the check-name hand-over, the owner's ruleset and signed marketplace steps, and the simulator cleanup

### Phase 22: Gallery Detail Copy & iPad Tag Search

**Goal**: Users can copy a tag's name, translation or search URL and the gallery's titles from a gallery page, and tag search on iPad gets a full-size sheet while it is open.
**Depends on**: Phase 21
**Requirements**: DETAIL-01, DETAIL-02, DETAIL-03, DETAIL-04, DETAIL-05, DETAIL-06
**Success Criteria** (what must be TRUE):

  1. User can long-press a tag in gallery details and choose Copy, a submenu with the original tag name, the translation (unavailable when the tag has none) and the URL that starts that tag's search on the current host, while the existing items (Detail, votes, My Tags actions) stay unchanged and no other item is added.
  2. User sees a confirmation toast after each Copy, and VoiceOver users find the same copy items among the tag's actions.
  3. User can long-press the gallery title and choose Copy Original Title (the full site title, not the display title) or Copy Japanese Title, which is disabled when the gallery has none; tapping the title still expands and collapses it.
  4. User on iPad sees the gallery sheet grow to the large size when a tag search is pushed inside it and shrink after the Back transition ends, with no flicker and no empty strip at the sheet edge, keeping rotation and place in the list; compact width and the way the sheet closes are unchanged.

**Notes**:

- Experiment: if the sheet cannot resize smoothly, the alternative (full-screen search over the card with its own Back and Close) goes back for an owner decision rather than being assumed (DETAIL-06).
- The growth is gated on the sheet's own size class, not the device idiom; it needs iPad checks on a simulator and a device.

**Plans**: TBD
**UI hint**: yes

### Phase 23: Reader Improvements

**Goal**: Reading is more forgiving: opening from a thumbnail counts as reading, short animated pages at the edges play, vertical reading in landscape can be narrowed, a swipe closes the reader, and the volume buttons can turn pages.
**Depends on**: Phase 21
**Requirements**: READER-01, READER-02, READER-03, READER-04, READER-05, READER-06, READER-07, READER-08, READER-09, READER-10, READER-11, READER-12, READER-13
**Success Criteria** (what must be TRUE):

  1. User who opens the reader by tapping a page thumbnail finds the gallery in reading history, as with Read, and a short animated page at the very top or bottom of the vertical reader plays its animation while resume and reading progress behave as today.
  2. User can set the page width as a percentage of the screen for vertical reading in landscape in Reading settings (100 percent means no limit), applied live and saved, with the page centered, taps in the side bands still turning pages or toggling the panel, and zoom and pan using the narrowed width; the setting is hidden for horizontal directions and a note says when it takes effect.
  3. User can close the reader by swiping down in the horizontal paging modes or in from the left or right edge in vertical mode: a liquid bubble with an xmark grows toward the threshold, pops on release there and the reader closes; dragging back shrinks it away and cancels, any number of times in one touch; the swipe cannot start while zoomed in, a second finger or pinch cancels it, and each bubble event has its haptic.
  4. User of VoiceOver, Voice Control or Switch Control can close the reader with the escape action or the X button, and with Reduce Motion on sees a size cue without the morph or pop animation.
  5. User can turn on "Turn pages with volume buttons" in Reading settings (off by default): volume up goes to the next page and volume down to the previous page in every reading direction, in the reader only; the volume is restored after a press, the buttons work normally outside the reader and after closing it, and a broken hook fails silently.

**Notes**:

- **Owner decision:** every build ships the same features from the same code. If a review rejects the private-API volume hook, the feature is removed from every build, not compiled out of one flavor, unless the owner later decides to split the code.
- Order inside the phase (one sequence, since the items share the reader files): READER-01, READER-02, the page width, swipe to close, volume paging last.
- Device checks: READER-01 is traced on a device before the fix; READER-10 (haptics) and READER-13 (silent switch, wired and Bluetooth headphones, battery on long reads, VoiceOver on, a call or sheet over the reader) need a physical iPhone. The volume spike result is already recorded; the hook sits in an iOS-only module.
- READER-02 keeps the meaning of "current page"; a separate "visible enough to animate" rule drives playback.

**Plans**: 5/5 plans complete
**UI hint**: yes

Plans:

**Wave 1**

- [x] 23-01-PLAN.md - Thumbnail open reading history (`READER-01`)

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 23-02-PLAN.md - Vertical edge animations (`READER-02`)

**Wave 3** *(blocked on Wave 2 completion)*

- [x] 23-03-PLAN.md - Landscape vertical page width (`READER-03`, `READER-04`)

**Wave 4** *(blocked on Wave 3 completion)*

- [x] 23-04-PLAN.md - Swipe-to-close liquid bubble, haptics, and accessibility (`READER-05`..`READER-11`) *(paused at Task 3 checkpoint: physical test iPhone haptics/gesture verification pending; dark-mode armed bubble contrast resolved in `737de7a69`)*

**Wave 5** *(blocked on Wave 4 completion)*

- [x] 23-05-PLAN.md - Volume-button paging and isolated `VolumeButtonClient` (`READER-12`, `READER-13`) *(automated code & Device MCP checks passed; 6 physical-only Task 5 checks pending owner verification)*

### Phase 24: Favorites Actions

**Goal**: Signed-in users can add, move and remove favorites in place, from the gallery page's heart and from any gallery row or grid cell, without losing their favorite notes.
**Depends on**: Phase 21
**Requirements**: FAV-01, FAV-02, FAV-03, FAV-04, FAV-05, FAV-06, FAV-07, FAV-08, FAV-09, FAV-10, FAV-11
**Success Criteria** (what must be TRUE):

  1. Signed-in user can long-press the filled heart on a gallery page to see the favorites folders (their own names, falling back to "Favorites N") with a checkmark on the current one, tap another folder to move the gallery there with its note, or tap the current folder to remove it; a plain tap on the heart behaves as today.
  2. Signed-in user can choose Add to Favorites (the same folder picker) in the context menu of a gallery that is not a favorite, and Move to Folder or Remove from Favorites in the context menu of a favorite, in rows and grids on every page that shows them and as VoiceOver actions, including a favorite whose gallery page cannot load.
  3. User sees the row update from the site's answer after any favorites action: on the Favorites page Remove takes the row out and Move takes it out of the current folder while it stays in All; a failed action leaves the row unchanged, shows a toast and is attempted once; Downloads and History rows keep their last known state until the answer.
  4. A moved favorite keeps its note and its favorited date, because Move uses the site's Move-to-folder action of the favorites form and never the add call, verified signed in on the simulator before Move ships.
  5. Signed-out user sees no favorites actions in any menu.

**Notes**:

- **Owner decision:** a single-row Remove (FAV-05, FAV-06) removes at once, without a confirmation, like the plain heart tap. Only removing several at once asks first (SELECT-04, SELECT-05).
- Check: if the simulator check of FAV-11 shows that the site resets the favorited date, Move goes back for an owner decision.
- Builds the shared row-action seam of the gallery lists and a batch-capable favorites request; Phase 28 (selection) and Phase 29 (image search results) reuse both.
- Signed-in captures used as fixtures have account identifiers removed before they are committed.

**Plans**: TBD
**UI hint**: yes

### Phase 25: In-App Filters for Site Lists

**Goal**: Users can hide galleries they never want to see from every site list with their own rules, applied after the Hidden flags of their My Tags sets.
**Depends on**: Phase 21 (follows Phase 24, which changes the same list reducers)
**Requirements**: FILTER-01, FILTER-02, FILTER-03, FILTER-04, FILTER-05, FILTER-06, FILTER-07, FILTER-08, FILTER-09, FILTER-10, FILTER-11, FILTER-12
**Success Criteria** (what must be TRUE):

  1. User can add, edit and delete filter rules on a settings page beside Blocked Users, with an empty state: a title keyword (case-insensitive), an uploader, one tag (`namespace:tag`) or every tag of a namespace; long keywords wrap at large text sizes and each rule row reads its kind and value to VoiceOver.
  2. User no longer sees matching galleries on Front Page, Popular, Watched, Toplists, search results and tag or uploader lists, nor in the Home sections built from them, including tags missing from list HTML; Favorites, History and Downloads are never filtered.
  3. Signed-in user gets the Hidden flags of enabled My Tags sets applied first, then the app's own rules; a signed-out user still gets the own rules; Popular honors the filter's minimum rating and page range on the device.
  4. User scrolling a list where a whole page is hidden still gets more galleries, the end of the list, or (once the skip cap is reached) a filtered-empty view that explains the filters hid everything checked so far and offers Load More to check further pages; never a blank list. The skip is capped, an empty first page is not shown as "not found", and the filtered-empty view does not link to Filter Rules.
  5. User sees edited rules apply to lists already on screen without a reload and without the list jumping.

**Notes**:

- Open decision landing here: whether the rules are stored through the shared app storage keys or as their own versioned shared model (either keeps them out of `Setting`); decided while planning.
- Signed-in check while planning: whether the site already hides My Tags Hidden tags on Popular and Toplists (hiding twice is harmless).
- Phase 29's image search results inherit these rules.

**Plans**: 15/15 plans complete
**UI hint**: yes

Plans:

**Wave 1**

- [x] 25-01-PLAN.md - Filter rule store, filter engine, tag keys and skip helper (`FILTER-02`, `FILTER-03`, `FILTER-04`, `FILTER-05`, `FILTER-07`, `FILTER-08`, `FILTER-10`, `FILTER-11`)

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 25-02-PLAN.md - Tag and uploader enrichment from gallery metadata, and a filter rules launch preset for tests (`FILTER-03`, `FILTER-04`, `FILTER-05`, `FILTER-06`)
- [x] 25-04-PLAN.md - Shared list states: filtered-empty view, skip-cap footer and in-place re-filtering (`FILTER-06`, `FILTER-10`, `FILTER-12`)

**Wave 3** *(blocked on Wave 2 completion)*

- [x] 25-03-PLAN.md - Filter Rules page and its Account row (`FILTER-01`, `FILTER-07`, `FILTER-09`, `FILTER-11`)
- [x] 25-06-PLAN.md - Front Page and Watched filtering with the skip cap and live re-filtering (`FILTER-06`, `FILTER-07`, `FILTER-10`, `FILTER-11`, `FILTER-12`)
- [x] 25-07-PLAN.md - Search and Detail Search filtering, and the Favorites, History and Downloads exclusion audit (`FILTER-06`, `FILTER-09`, `FILTER-10`, `FILTER-12`)
- [x] 25-08-PLAN.md - Popular with on-device rating and page range, and per-period Toplists filtering (`FILTER-06`, `FILTER-08`, `FILTER-10`, `FILTER-12`)
- [x] 25-09-PLAN.md - Home data: carousel fill, Front Page dedupe order, empty-Popular crash fix and section visibility (`FILTER-06`, `FILTER-07`, `FILTER-08`, `FILTER-12`)

**Wave 4** *(blocked on Wave 3 completion)*

- [x] 25-05-PLAN.md - New Rule and Edit Rule sheets with validation, suggestions, keyboard and VoiceOver (`FILTER-01`, `FILTER-02`, `FILTER-03`, `FILTER-04`, `FILTER-05`)
- [x] 25-10-PLAN.md - Home view: emptied sections left out and Home's filtered-empty view (`FILTER-06`, `FILTER-08`, `FILTER-12`)

**Wave 5** *(blocked on Wave 4 completion)*

- [x] 25-11-PLAN.md - Home at accessibility sizes, part 1: section headers, Toplists and More (`FILTER-06`, UI-SPEC section 8)
- [x] 25-13-PLAN.md - Visual snapshot scenarios for the new pages and states (`FILTER-01`..`FILTER-06`, `FILTER-10`)

**Wave 6** *(blocked on Wave 5 completion)*

- [x] 25-12-PLAN.md - Home at accessibility sizes, part 2: the carousel card (`FILTER-06`, UI-SPEC section 8)

**Wave 7** *(blocked on Wave 6 completion)*

- [x] 25-14-PLAN.md - Measured snapshot heights and matrix totals (`FILTER-01`, `FILTER-06`, `FILTER-10`)

**Wave 8** *(blocked on Wave 7 completion)*

- [x] 25-15-PLAN.md - Phase verification gate (`FILTER-01`..`FILTER-12`)

### Phase 25.1: In-App Feedback and Crash Reports (INSERTED)

**Goal**: Users can tell the project about a problem or an idea from inside the app without an account or an email, and crashes reach the same inbox, so a report and its crash can be read in one place.
**Depends on**: Phase 21 (independent of Phase 25: research, design, copy and code can run beside it)
**Requirements**: FEED-01, FEED-02, FEED-03, FEED-04, FEED-05, FEED-06, FEED-07, FEED-08, FEED-09, FEED-10
**Success Criteria** (what must be TRUE):

  1. User can open Send Feedback from About, pick one or more topics, add a note if wanted, and send; a topic alone is enough. The report reaches the project's AirFeedback inbox holding exactly what was chosen.
  2. User sees the exact device details before deciding to include them, and a report sent without them carries none. The page says that feedback is anonymous and can't be answered, and the report never carries gallery titles, links, tags, search words, account data, cookies, error texts or logs that the user did not type.
  3. User whose report can't be sent keeps everything typed and can try again; closing the page with something typed asks first; a sent report is confirmed.
  4. A crash of a release build arrives in the AirFeedback inbox and in the existing crash reporting, cleaned by the same rules, with readable function names. Debug builds, test runs, builds from source and forks send neither crashes nor feedback, and show no Send Feedback row.
  5. The privacy manifest, the marketplace listing's privacy answers and the website's privacy text name what is sent before a build with this phase is released.

**Notes**:

- Placed before the Mac phases so that the page is built once on the shared platform vocabulary and Mac and visionOS inherit it.
- Feedback is words only. Screenshots of this app often show adult content, and no check on the device can keep that out reliably, so the page takes no pictures.
- Not in this phase: asking for feedback automatically after a crash or repeated failures, a device proof (it would tie one person's reports together), and replies to a report. The community links in About stay the way to get an answer.
- The App Key follows the crash reporting key: only the release workflows supply it.
- Existing crash reporting stays; this phase adds a second receiver and replaces nothing.

**Plans**: 12/12 plans complete
**UI hint**: yes

Plans:

**Wave 1** *(04 waits for the README's finished text in six languages)*

- [x] 25.1-01-PLAN.md - The AirFeedback module and the captured request (`FEED-04`, `FEED-09`)
- [x] 25.1-02-PLAN.md - The App Key, the one start rule and the release workflows (`FEED-08`)
- [x] 25.1-03-PLAN.md - Privacy manifest (`FEED-10`)
- [x] 25.1-04-PLAN.md - README in six languages (`FEED-10`)

**Wave 2** *(05 waits for 01; 06 waits for 01 and 02, and for quick task 261222-pz4 to be merged)*

- [x] 25.1-05-PLAN.md - The feedback page: strings, topics, state and a first plain view (`FEED-02`, `FEED-03`, `FEED-05`)
- [x] 25.1-06-PLAN.md - The second crash receiver beside the existing one (`FEED-07`, `FEED-08`)

**Wave 3** *(all three wait for 05 and build on its state, client interface and package edges; 12 also waits for 02)*

- [x] 25.1-07-PLAN.md - The page as designed: note, messages, keyboard, VoiceOver (`FEED-02`, `FEED-03`, `FEED-05`, `FEED-06`)
- [x] 25.1-08-PLAN.md - Send Feedback in About, a Debug preset, the sheet with its measured size, the toast (`FEED-01`, `FEED-05`, `FEED-06`, `FEED-08`)
- [x] 25.1-12-PLAN.md - The live client that sends (`FEED-04`, `FEED-08`)

**Wave 4** *(waits for 07, 08 and 12: it walks the finished page)*

- [x] 25.1-09-PLAN.md - UI tests, comparison with every board, accessibility (`FEED-01`, `FEED-02`, `FEED-03`, `FEED-05`, `FEED-06`)

**Wave 5** *(waits for 09, whose layout is final, and for plans 25-13 to 25-15 to be merged: its totals are theirs plus nine)*

- [x] 25.1-10-PLAN.md - Visual snapshot scenarios with measured heights (`FEED-01`, `FEED-02`, `FEED-03`, `FEED-05`, `FEED-06`)

**Wave 6** *(waits for 03, 04, 06 and 10: it checks the final code and texts)*

- [x] 25.1-11-PLAN.md - Verification with a real crash and a real report from the test iPhone (`FEED-01` to `FEED-10`)

### Phase 26: Mac App Shell

**Goal**: Mac users can run EhPanda as a native app: one main window with a sidebar, gallery pages pushed in place, a Settings window, sign-in, downloads and links, with app data kept inside the sandbox container.
**Depends on**: Phase 21
**Requirements**: MAC-01, MAC-02, MAC-03, MAC-04, MAC-05, MAC-10, MAC-12, MAC-13, MAC-14, MAC-15
**Success Criteria** (what must be TRUE):

  1. User can run EhPanda as a native macOS app built from the same multiplatform target as iOS (not Mac Catalyst, not the iPad app) and move between Home, Search, Favorites and Downloads from a sidebar in one main window; `ehpanda://` links and supported gallery links land in that existing window.
  2. User opens gallery details from Home, Search, Favorites, Downloads, History, deep links and the clipboard gallery link as a pushed page in the content column, never as a modal sheet.
  3. User can open Settings from the app menu or with Command-comma in a Settings window (not a sidebar item), show the downloads folder and the logs in Finder from it, and does not see the alternate app icon setting.
  4. User can sign in to E-Hentai or ExHentai on Mac, including the Cloudflare challenge and the comment report form, with cookies seeded before the first load and a session web view that keeps no data.
  5. User can download galleries while the Mac stays awake, is asked to confirm quitting while downloads are active, sees no system progress card, and finds downloads, logs and caches inside the app's sandbox container rather than in their own Documents or Library folders.

**Notes**:

- **Design-review checkpoint (blocking gate before planning or building):** Do not plan or build the macOS app (Phases 26 and 27) until the macOS design boards and behavior docs — including the macOS gallery detail route (push vs. sheet under MAC-03) — have been presented for review and explicitly approved.
- Open decision landing here: the macOS gallery detail route. MAC-03 sets push, but the design proposal (a sheet) and the code plan (push) differ; a design pass settles the design before the phase is planned.
- Spike: MAC-05 starts with SwiftUI's web view; a native representable is the fallback.
- MAC-15 ships sandboxed here. Its fallback (unsandboxed, with one file-location seam that namespaces under the bundle identifier) depends on the Sparkle sandbox spike in Phase 32 and is an owner decision at that point.
- Signed-in check for MAC-05. The share extension stays iOS-only; the Mac app has none.
- Phase 21 review, iteration 2, IN-05 (macOS half): trim `App/Info-macOS.plist` of the keys that describe nothing on macOS (background task identifiers, scene manifest, launch screen, orientations, alternate icons, `LSRequiresIPhoneOS`, `UIRequiredDeviceCapabilities`, `CADisableMinimumFrameDurationOnPhone`, `UIApplicationSupportsIndirectInputEvents`).

**Plans**: TBD
**UI hint**: yes

### Phase 27: Mac Reader, Commands & Pointer

**Goal**: Mac users can read with the trackpad and the keyboard, reach common actions from the menu bar, and do with a mouse everything iOS offers by swipe.
**Depends on**: Phase 26
**Requirements**: MAC-06, MAC-07, MAC-08, MAC-09, MAC-11, MAC-16
**Success Criteria** (what must be TRUE):

  1. User can read a gallery on Mac in a resizable reader with trackpad pinch zoom, in paged, dual-page and vertical modes.
  2. User can turn pages with the left and right arrows (reversed for right-to-left reading) and Space, close the reader with Escape or Command-W, and toggle full screen with Control-Command-F.
  3. User can reach common actions from the menu bar with shortcuts: the tabs on Command-1 to Command-4, Reload, Download, Favorite, Open in Browser and Copy Link for the current gallery, and Open Gallery From Clipboard.
  4. User with a mouse can reach every action that iOS offers as a swipe action through the secondary-click menu or a visible button, and can save a page image through a save panel with no Photos entitlement requested.
  5. The macOS unit test plan and the macOS UI test plan (window, sidebar, reader keyboard) pass; the pixel baseline stays iOS and iPadOS only.

**Notes**:

- Spike: the first stage presents the reader over the main window; a separate reader window ships only if its spike (one app store, one window per gallery) passes (MAC-06).
- MAC-08 also lists Check for Updates; that menu item comes with the updater in Phase 32 (MACDIST-03) and is verified there.
- Phase 21 review, iteration 2, IN-02: run `AppToolsTests` and `AppComponentsTests` in `Build macOS` (the macOS results so far are one-time local runs), and carry the one-time results of `FirstLineCapMetricsTests`, `PlatformImageTests` and the macOS leg of `QuickSearchListEditingTests` into this phase's verification.

**Plans**: TBD
**UI hint**: yes

### Phase 28: Selecting Several Galleries

**Goal**: Users can select several galleries at once in Favorites and Downloads and move, remove, delete, pause or resume them together.
**Depends on**: Phase 24 (row-action seam and batch favorites request), Phase 26 (the Mac keys)
**Requirements**: SELECT-01, SELECT-02, SELECT-03, SELECT-04, SELECT-05, SELECT-06, SELECT-07
**Success Criteria** (what must be TRUE):

  1. On iPhone and iPad, user can enter a selection mode on the Favorites page and on the Downloads page from a toolbar control and leave it with the icon-only confirm button, in list and grid layouts, keeping the selection through a layout switch or rotation; swipe actions and context menus are disabled meanwhile. On macOS both pages select Finder-style without a mode, the existing context menu acts on the selection, Command-A selects all and Escape clears.
  2. User sees how many galleries are selected, announced to VoiceOver when it changes, can select all loaded rows, finds the actions disabled when nothing is selected, and sees the selection cleared when the folder, order or search changes.
  3. User can move the selected favorites to another folder with one request, and remove them after one confirmation that states the count; a failed batch shows one toast, keeps the selection and is attempted once.
  4. User can delete the selected downloads after one confirmation that states the count (a partial failure says how many could not be deleted), and pause the selected active or queued downloads or resume the selected paused or failed ones without inverting the state of mixed selections.

**Notes**:

- Placed after the Mac phases so the Mac keys of SELECT-07 ship and are verified with it.
- Research recommends reducer-owned selection in both layouts (the grid has no selection API); a `List(selection:)` spike is optional.

**Plans**: 10/10 plans complete in 6 waves

**Wave 1**

- [x] 28-01-PLAN.md - selection value, shared texts, badge and cells, with selection mode on Favorites from Select to confirm
- [x] 28-02-PLAN.md - explicit pause and resume, and batch pause, resume and delete with one result each

**Wave 2**

- [x] 28-10-PLAN.md - selection bar with Select All and the layout switch, action row, and checks for D-01, D-02 and D-04

**Wave 3**

- [x] 28-03-PLAN.md - Favorites on iPhone and iPad: move, remove, clearing, VoiceOver, keyboard and pointer
- [x] 28-04-PLAN.md - Downloads on iPhone and iPad: pause, resume and delete a selection

**Wave 4**

- [x] 28-05-PLAN.md - leaving a page ends the selection, and Select All in the macOS menu bar
- [x] 28-06-PLAN.md - macOS Favorites: Finder-style clicks, the updated context menu, one alert
- [x] 28-07-PLAN.md - macOS Downloads: the updated context menu and its alert

**Wave 5**

- [x] 28-08-PLAN.md - UI tests, snapshot scenarios and the advisory report

**Wave 6**

- [x] 28-09-PLAN.md - final verification of all gates and all ten boards

**UI hint**: yes

### Phase 29: Image Search

**Goal**: Users can find galleries by picking a photo and get the site's result as an ordinary gallery list.
**Depends on**: Phase 24 (row actions), Phase 25 (filter rules)
**Requirements**: ISEARCH-01, ISEARCH-02, ISEARCH-03, ISEARCH-04, ISEARCH-05, ISEARCH-06, ISEARCH-07, ISEARCH-08, ISEARCH-09
**Success Criteria** (what must be TRUE):

  1. User can start an image search from a button in Search, choose a photo with the system photo picker without any photo library permission, switch Use Similarity Scan (on by default) and Only Search Covers, and is told in the entry's footer that the image is sent to the site.
  2. User gets the site's result for the image on E-Hentai as an ordinary gallery list that loads further pages with the same image source and has the same filter rules and favorites row actions as other site lists.
  3. User sees clear states: uploading with progress and cancel, no hits, the site's rate-limit message with advice to retry later, a refused file (type or size), and a network failure.
  4. The photo's file name is never sent to the site or shown in the result header (the upload uses a neutral name); searched images are not stored and image searches are not added to search history.
  5. User signed in to ExHentai can search by image against ExHentai.

**Notes**:

- Open decision landing here: the upload host and fields. The host is read from the page or kept as one constant with a fallback; the fields follow the live form; the ExHentai endpoint is unverified (ISEARCH-09 is a signed-in check).

**Plans**: TBD
**UI hint**: yes

### Phase 30: Image Limit

**Goal**: Signed-in users can see how much of their image limit they used and reset or unlock it after a confirmation that states the GP cost, from Account settings and from the reader's limit error.
**Depends on**: Phase 23 (the reader's limit error)
**Requirements**: LIMIT-01, LIMIT-02, LIMIT-03, LIMIT-04, LIMIT-05, LIMIT-06, LIMIT-07, LIMIT-08, LIMIT-09, LIMIT-10, LIMIT-11
**Success Criteria** (what must be TRUE):

  1. Signed-in user sees an image limit row in Account settings with used and limit numbers and a progress bar (clamped above the limit with the real numbers as text, read as "used of limit" by VoiceOver, colour not the only signal), with Gallery Points and Credits in the same section; IP-based tracking shows its mode without numbers, unlimited accounts show no bar, no regeneration rate or countdown appears anywhere, and the row is absent when signed out.
  2. User on account-based tracking can Reset the limit, and on IP-based tracking use 24-hour Unlock, only after a confirmation that shows the cost in GP, re-read from the site just before it, and says Credits may be converted when GP is short; GP is never spent from a retry or an automated path.
  3. User with too little GP and Credits sees the purchase disabled with the reason, a failed purchase leaves balances unchanged and shows the site's reason, and the numbers refresh when the row appears and after a purchase, with a failed fetch shown as an error row with retry, never as zeros.
  4. User who hits the limit in the reader sees Reset or Unlock offered on the error when signed in and the mode allows it, and the page reloads once after a purchase.
  5. User is shown the limit error for the small `509s.gif` placeholder as well as `509.gif`, in the reader, the downloader and page detection.

**Notes**:

- Signed-in check: the account and exchange pages and the Reset and Unlock forms need a device capture, with account identifiers removed before fixtures are committed.

**Plans**: TBD
**UI hint**: yes

### Phase 31: Site Profile Copy

**Goal**: Signed-in users whose account has one site profile get its settings in the "EhPanda" profile without doing anything.
**Depends on**: Phase 21
**Requirements**: PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04
**Success Criteria** (what must be TRUE):

  1. Signed-in user whose account has exactly one site profile gets that profile's values copied into the "EhPanda" profile EhPanda creates.
  2. User whose account has more than one site profile gets no copy.
  3. User whose copy failed after the profile was created gets the copy retried on a later launch of the profile check, and never ends up with duplicate profiles.
  4. Signed-out user triggers no profile call.

**Notes**:

- Signed-in check: the profile create response and the full site settings need a device capture, with identifiers removed before fixtures are committed.
- Independent of the other feature phases; it can move earlier.

**Plans**: TBD

### Phase 32: Mac Distribution

**Goal**: Mac users can download a notarized EhPanda from GitHub or the website and keep it current through Sparkle updates.
**Depends on**: Phase 26, Phase 27
**Requirements**: MACDIST-01, MACDIST-02, MACDIST-03, MACDIST-04, MACDIST-05
**Success Criteria** (what must be TRUE):

  1. User can download the Mac app as a DMG from the GitHub release and from the website (a zip is also attached to the release) and open it without a Gatekeeper warning: signed with a Developer ID Application certificate, hardened runtime on, notarized and stapled, passing `spctl --assess` on the final DMG.
  2. User can check for updates from the app menu, and the app checks automatically, through Sparkle 2.10.x with EdDSA-signed updates and an appcast kept in the repository; iOS, iPadOS and visionOS builds do not include Sparkle.
  3. User on one release receives and installs the next release end to end through Sparkle, with the release notes shown in the update dialog.
  4. The Mac release is built and published by a job in a protected environment with a required reviewer, with the same marketing version and build number as the iOS release, and the signed build is never re-stamped after signing.

**Notes**:

- External blocker: MACDIST-01 and MACDIST-04 need the Developer ID Application certificate, which the account holder creates; until then the job is prepared with ad-hoc signing and a dry-run flag.
- Spike first (MACDIST-04): Sparkle as a transitive binary framework in a sandboxed app signed by the Developer ID export, and whether the existing App Store Connect key can call the notary service. If the sandboxed path fails, MAC-15's unsandboxed fallback goes back for an owner decision.
- Placed late so the certificate can be created meanwhile; it can run any time after Phase 27.
- Website step: the website's Download page offers the Mac download, going live with the release that ships it. This phase hands the website the lowest supported macOS version, the DMG's file name and where it is hosted (the GitHub release asset URL pattern), and the appcast URL.

**Plans**: TBD
**UI hint**: yes

### Phase 33: visionOS App

**Goal**: Apple Vision Pro users can browse, read and download galleries in a native visionOS app, installed from its own entry in the existing EhPanda source.
**Depends on**: Phase 21 (follows Phase 23, whose volume and haptic settings it hides)
**Requirements**: VISION-01, VISION-02, VISION-03, VISION-04, VISION-05, VISION-06, VISION-07, VISION-08, VISION-09
**Success Criteria** (what must be TRUE):

  1. User can run EhPanda as a native visionOS app built from the same multiplatform target (not the iPad app in compatibility mode), and browse Home, search, open gallery details and use Favorites and Downloads in visionOS windows.
  2. User can read a gallery with look-and-tap page turning, dual-page and vertical modes and pinch zoom, and can sign in, including the Cloudflare challenge.
  3. User can download galleries while the app is open, without the continued-processing system card, and does not see volume-button paging, haptic feedback options, alternate app icons or Live Text translation.
  4. The visionOS app builds, and its unit plan and a small UI test plan pass on the visionOS Simulator, with UI test screenshots kept as artifacts only (no pixel baseline).
  5. User can download an unsigned visionOS `.ipa` from the GitHub release, built from the same commit, marketing version and build number as the other platforms, and install it from a second entry in the existing EhPanda source, whose name and description make clear it is for Vision Pro only, while the iOS entry is unchanged.

**Notes**:

- **Design-review checkpoint (blocking gate before planning or building):** Do not plan or build the visionOS app (Phase 33) until the visionOS design boards and behavior docs have been presented for review and explicitly approved.
- The visionOS compile has not reached the upper feature modules yet; expect more platform gaps once Phase 21's gate covers them.
- A headset check, and an install through the source on the platform's sideloading path, happen only if a device becomes available. VISION-04 is a signed-in check.
- Owner decision: no separate source. The visionOS build is a second entry in the existing source, and visitors pick the right one themselves. Because a source holds one app per bundle identifier, the visionOS build gets its own identifier. The entry's name and description use approved copy.
- Website step: the website's Download page offers the Vision Pro entry next to the iPhone and iPad one, going live with the release that ships it. This phase hands the website the lowest supported visionOS version, the source URL and entry name, and the install tools for the headset (an on-device sideloader that reads AltStore-format sources, and SideStore's visionOS port, confirmed when the phase runs).

**Plans**: TBD
**UI hint**: yes

### Phase 34: More Languages

**Goal**: Users can use EhPanda in 47 languages, with right-to-left languages laid out and read correctly on iOS, Mac and visionOS.
**Depends on**: Phases 22 to 33 (every phase that adds strings; LOCALE-09 needs the Mac and visionOS apps)
**Requirements**: LOCALE-01, LOCALE-02, LOCALE-03, LOCALE-04, LOCALE-05, LOCALE-06, LOCALE-07, LOCALE-08, LOCALE-09
**Success Criteria** (what must be TRUE):

  1. Each of the 41 new languages is confirmed selectable on iOS before its translation starts; a language iOS cannot select goes back for an owner decision instead of shipping unreachable.
  2. User can choose EhPanda's language from the 47 listed languages and sees every string, the app name and permission strings included, as reviewed native text with standard terms and correct plural forms; the catalog checker passes with all 47 locales and verifies the plural categories each language needs.
  3. User of Arabic, Hebrew or Urdu sees lists, gallery details and Settings mirrored correctly with readable mixed-direction titles and numerals, and can read in every reader mode with the slider, thumbnail order, tap zones, page indicator and swipe-close edges following reading direction without double flipping, with the same reader page-key and layout behavior on Mac and visionOS as on iOS.
  4. User of Arabic, Hebrew, Urdu and the longest-text languages sees no clipped text at large Dynamic Type sizes in the core flows.
  5. The test and visual-regression language lists cover a chosen subset (the three right-to-left languages and the longest-text languages), not an automatic multiplication of the pixel baseline.

**Notes**:

- Last, because the catalog checker fails any key missing in any shipped locale; every other phase finishes its strings first.
- Experiment: LOCALE-07 runs before translation; Persian stays declined for that reason. Plural categories come from CLDR for the Xcode version in use.

**Plans**: TBD
**UI hint**: yes

### Phase 35: Skeleton Loading and Hero Transitions
**Goal:** Add initial-load skeleton placeholders (promoting LOAD-01) and native SwiftUI hero transitions across gallery lists, gallery detail, and reader entry on iOS, iPadOS, macOS, and visionOS.
**Depends on:** Phase 34
**Requirements:** LOAD-01 (plus hero transition requirements TBD in planning)
**Success Criteria** (what must be TRUE):
  1. Initial loading states with no galleries or detail content loaded yet show matched-layout skeleton placeholders that respect Reduce Motion; manual refresh (pull-to-refresh or toolbar refresh) keeps existing content visible and never reverts the UI back to skeleton placeholders.
  2. Opening gallery detail and reader surfaces uses native hero transitions where supported on iOS, iPadOS, macOS, and visionOS with clean dismissal and Reduce Motion fallback.
**Plans:** 0 plans
**UI hint**: yes

Plans:
- [ ] TBD (run /gsd-plan-phase 35 to break down)

## Future candidates

Deferred items and their reasons are listed under Future Requirements in `REQUIREMENTS.md`. In short: sync between devices (waits for the picked-folder sync spike on a test iPhone), loading skeletons (LOAD-01), a hidden-galleries count with reveal, hiding commenters, editing favorite notes, more image search sources, Mac drag and drop, a Mac share extension and a user-chosen download folder, Mac and visionOS pixel baselines, and inverted volume mapping. The native My Tags page (TAG-01) shipped with the #462 port; the tag menu (TAG-02) shipped in part and is extended by DETAIL-01 to DETAIL-03.

## Progress

**Execution Order:**
Phases execute in numeric order: 21 → 22 → 23 → 24 → 25 → 25.1 → 26 → 27 → 28 → 29 → 30 → 31 → 32 → 33 → 34 → 35. Phase 21 comes first and Phase 34 last. Phases 22, 23, 24, 25, 25.1, 26 and 31 depend only on Phase 21; the other dependencies are listed in each phase's details.

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 1. Isolated Dependency Modernization | v3.0.0 | 9/9 | Complete | 2026-07-10 |
| 2. Native Masonry Grid Swap (spike-gated) | v3.0.0 | 4/4 | Complete | 2026-07-11 |
| 3. Native Reader Paging Swap (spike-gated) | v3.0.0 | 5/5 | Complete | 2026-07-12 |
| 4. Concurrency & Framework Migration | v3.0.0 | 14/14 | Complete | 2026-07-12 |
| 5. Adaptive Layout & Universal Orientation | v3.0.0 | 18/18 | Complete | 2026-07-13 |
| 6. GalleryList Rename | v3.0.0 | 0/0 | Complete | 2026-07-13 |
| 7. Root Privacy Mask & Auto-Lock Removal | v3.0.0 | 12/12 | Complete | 2026-07-14 |
| 8. Architecture Hygiene & Client Seams | v3.0.0 | 18/18 | Complete | 2026-07-14 |
| 9. Correctness & Structured Error Handling | v3.0.0 | 13/13 | Complete | 2026-07-16 |
| 10. UI Polish | v3.0.0 | 12/12 | Complete | 2026-07-20 |
| 11. Infra Refactor & Lint Capstone | v3.0.0 | 32/32 | Complete | 2026-07-22 |
| 12. Cloudflare Login Restoration | v3.0.0 | 6/6 | Complete | 2026-07-23 |
| 13. Deep Link Hardening | v3.0.0 | 10/10 | Complete | 2026-07-23 |
| 14. Analytics Instrumentation (TelemetryDeck) | v3.0.0 | 18/18 | Complete | 2026-07-27 |
| 15. Continued Background Downloads | v3.0.0 | 77/77 | Complete | 2026-08-19 |
| 16. Accessibility (Dynamic Type + Assistive Technology) | v3.0.0 | 26/26 | Complete | 2026-09-23 |
| 17. Screenshot Automation, Visual Regression & OS 27 Modernization | v3.0.0 | 13/13 | Complete | 2026-11-05 |
| 18. In-App 3.0 Readiness: Age Wall, Analytics Choice, Comment Moderation & Reader Rework | v3.0.0 | 12/12 | Complete | 2026-11-06 |
| 18.1. Native report form (INSERTED) | v3.0.0 | 5/5 | Complete | 2026-11-07 |
| 19. Visual Regression & Daily Live-Parsing Check | v3.0.0 | 46/46 | Complete | 2026-12-08 |
| 20. 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks | v3.0.0 | 15/15 | Complete | 2026-12-05 |
| 21. Platform Foundation | New Platforms & Requested Features | 41/41 | Complete    | 2026-12-15 |
| 22. Gallery Detail Copy & iPad Tag Search | New Platforms & Requested Features | 3/3 | Complete    | 2026-12-18 |
| 23. Reader Improvements | New Platforms & Requested Features | 5/5 | Complete    | 2026-12-19 |
| 24. Favorites Actions | New Platforms & Requested Features | 4/4 | Complete    | 2026-12-19 |
| 25. In-App Filters for Site Lists | New Platforms & Requested Features | 15/15 | Complete    | 2026-12-25 |
| 25.1. In-App Feedback and Crash Reports (INSERTED) | New Platforms & Requested Features | 12/12 | Complete    | 2027-01-01 |
| 26. Mac App Shell | New Platforms & Requested Features | 8/8 | Complete    | 2026-12-28 |
| 27. Mac Reader, Commands & Pointer | New Platforms & Requested Features | 8/8 | Complete    | 2026-12-31 |
| 28. Selecting Several Galleries | New Platforms & Requested Features | 10/10 | Complete    | 2027-01-01 |
| 29. Image Search | New Platforms & Requested Features | 0/TBD | Not started | - |
| 30. Image Limit | New Platforms & Requested Features | 0/TBD | Not started | - |
| 31. Site Profile Copy | New Platforms & Requested Features | 5/5 | Complete    | 2026-12-28 |
| 32. Mac Distribution | New Platforms & Requested Features | 0/TBD | Not started | - |
| 33. visionOS App | New Platforms & Requested Features | 0/TBD | Not started | - |
| 34. More Languages | New Platforms & Requested Features | 0/TBD | Not started | - |
| 35. Skeleton Loading and Hero Transitions | New Platforms & Requested Features | 0/TBD | Not started | - |
