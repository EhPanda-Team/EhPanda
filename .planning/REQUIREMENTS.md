# Requirements: EhPanda - New Platforms & Requested Features

**Defined:** 2026-12-13
**Core Value:** The load-bearing paths (fetch, parse, read, download) keep working on every platform; new features never regress iOS and iPadOS behavior.

> This milestone has no version number. Its sources are `.planning/PROJECT.md` (Current Milestone), `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (decided scope) and `.planning/research/` (SUMMARY, FEATURES, PLATFORMS, PITFALLS, ARCHITECTURE, STACK). Decided scope is kept as recorded: what the notes accept is in, what they decline is under Out of Scope.
>
> Unless a requirement says otherwise, "no regression on iOS and iPadOS" is an implicit criterion for all of them. Every write to the site is attempted once and its response is checked; a 2xx answer with the wrong page counts as a failure. Items marked *Signed-in check* need a signed-in account to verify (site pages that no script can load). Items marked *Device check* need a physical device. Items marked *Spike* start with a bounded experiment whose result can send the item back for a decision.

## Milestone Requirements

### PLAT - Platform foundation

- [x] **PLAT-01**: iOS and iPadOS users see no change in behavior or appearance after the package is made to build for macOS and visionOS.
  - The existing unit, UI and visual-regression gates pass unchanged on iOS and iPadOS.
- [x] **PLAT-02**: Every pull request is checked by CI builds of the package and the app for macOS and for the visionOS Simulator.
  - A change that adds UIKit-only code to a shared module fails the matching build.
  - Whether the CI runner image has the visionOS platform installed is checked first.
- [x] **PLAT-03**: The shared modules reach the platform differences (image, color, haptic style, interface style, pasteboard, background processing, app and device values) through one neutral vocabulary instead of direct UIKit types.
  - New features in this milestone use the vocabulary, not new direct UIKit calls, in shared modules.

### MAC - Native macOS app

- [x] **MAC-01**: User can run EhPanda as a native macOS app built from the same multiplatform app target as iOS.
  - It is not a Mac Catalyst build and not the iPad app running on Mac.
  - The share extension stays iOS-only; the Mac app has none.
- [x] **MAC-02**: User can move between Home, Search, Favorites and Downloads from a sidebar in one main window.
  - The main window is a single instance; opening a link reuses it.
- [x] **MAC-03**: User can open gallery details from any list as a pushed page in the content column, never as a modal sheet.
  - Covers Home, Search, Favorites, Downloads, History, deep links and the clipboard gallery link.
- [x] **MAC-04**: User can open Settings from the app menu or with Command-comma in a Settings window, and Settings is not a sidebar item on Mac.
- [x] **MAC-05**: User can sign in to E-Hentai or ExHentai on Mac, including the Cloudflare challenge and the comment report form. *Signed-in check.*
  - Cookies are seeded before the first load and the session web view does not persist data, as on iOS.
  - Starts with a spike on the SwiftUI web view; a native representable is the fallback.
- [x] **MAC-06**: User can read a gallery on Mac in a resizable reader with trackpad pinch zoom, in paged, dual-page and vertical modes.
  - The first stage presents the reader over the main window; a separate reader window ships only if its spike (one app store, one window per gallery) passes.
- [x] **MAC-07**: User can turn pages and leave the reader from the keyboard.
  - Left and right arrows turn pages and are reversed for right-to-left reading; Space goes forward.
  - Escape and Command-W close the reader; Control-Command-F toggles full screen.
- [x] **MAC-08**: User can reach common actions from the menu bar with shortcuts.
  - Tabs on Command-1 to Command-4; Reload; Download, Favorite, Open in Browser and Copy Link for the current gallery; Open Gallery From Clipboard; Check for Updates.
- [x] **MAC-09**: User with a mouse can reach every action that iOS offers as a swipe action through the secondary-click menu or a visible button.
- [x] **MAC-10**: User can download galleries on Mac, and the Mac stays awake while the queue runs.
  - Quitting while downloads are active asks for confirmation.
  - No system progress card is shown; downloads run in the foreground path.
- [x] **MAC-11**: User can save a page image on Mac through a save panel.
  - No Photos entitlement is requested.
- [x] **MAC-12**: User can show the downloads folder and the logs in Finder from Settings.
- [x] **MAC-13**: User does not see the alternate app icon setting on Mac.
- [x] **MAC-14**: User opens `ehpanda://` links and supported gallery links on Mac and lands in the existing window.
- [x] **MAC-15**: User gets app data in the app container: downloads, logs and caches stay inside the sandbox container, not in the user's own Documents or Library folders.
  - Fallback if the Sparkle sandbox spike fails: unsandboxed with one file-location seam that namespaces under the bundle identifier (owner decision at that point).
- [x] **MAC-16**: The Mac app is covered by a macOS unit test plan and a macOS UI test plan (window, sidebar, reader keyboard) that pass.
  - The pixel baseline stays iOS and iPadOS only for this milestone.

### MACDIST - Mac distribution

- [ ] **MACDIST-01**: User can open the downloaded Mac app without a Gatekeeper warning because it is signed with a Developer ID Application certificate, hardened runtime on, notarized and stapled.
  - Checked with `spctl --assess` on the final DMG. *Blocked until the account holder creates the certificate; prepared with ad-hoc signing and a dry-run flag.*
- [ ] **MACDIST-02**: User can download the Mac app as a DMG from the GitHub release and from the website; a zip is also attached to the release.
- [ ] **MACDIST-03**: User can check for updates from the app menu and the app checks automatically, using Sparkle 2.10.x with EdDSA-signed updates and an appcast kept in the repository.
  - Sparkle is linked only into the Mac build; iOS, iPadOS and visionOS builds do not include it.
- [ ] **MACDIST-04**: User on one release receives and installs the next release end to end through Sparkle, with release notes shown in the update dialog. *Needs the real certificate.*
  - Spike first: Sparkle as a transitive binary framework in a sandboxed app signed by the Developer ID export, and whether the existing App Store Connect key can call the notary service.
- [ ] **MACDIST-05**: The Mac release is built and published by a job in a protected environment with a required reviewer, using the same marketing version and build number as the iOS release.
  - The signed build is never re-stamped after signing.

### VISION - Native visionOS app

- [ ] **VISION-01**: User can run EhPanda as a native visionOS app built from the same multiplatform target, not as the iPad app in compatibility mode.
- [ ] **VISION-02**: User can browse Home, search, open gallery details and use Favorites and Downloads in visionOS windows.
- [ ] **VISION-03**: User can read a gallery on visionOS with look-and-tap page turning, dual-page and vertical modes, and pinch zoom.
- [ ] **VISION-04**: User can sign in on visionOS, including the Cloudflare challenge. *Signed-in check.*
- [ ] **VISION-05**: User can download galleries on visionOS while the app is open, without the continued-processing system card.
- [ ] **VISION-06**: User does not see settings or actions that cannot work on visionOS: volume-button paging, haptic feedback options, alternate app icons and Live Text translation.
- [ ] **VISION-07**: The visionOS app builds and its unit plan and a small UI test plan pass on the visionOS Simulator.
  - There is no pixel baseline for visionOS in this milestone; UI test screenshots are kept as artifacts only.
  - A headset check happens only if a device becomes available.
- [ ] **VISION-08**: User can download an unsigned visionOS `.ipa` from the GitHub release, built from the same commit, marketing version and build number as the other platforms.
- [ ] **VISION-09**: User can install the visionOS app from its own entry in the existing EhPanda source, next to the iOS entry. The entry has its own bundle identifier (a source holds one app per identifier), and its name and description make it unmistakable on an iPhone that it is for Vision Pro only. The iOS entry is unchanged.
  - Install through the source is checked on the platform's sideloading path only if a device is available.

### READER - Reader improvements

- [x] **READER-01**: User who opens the reader by tapping a page thumbnail finds the gallery in reading history, as when opening it with Read.
  - Cause is not yet traced in code; trace on a device first, then fix. *Device check.*
- [x] **READER-02**: User sees an animated page that is short, and sits at the very top or bottom of the vertical reader, play its animation.
  - The meaning of "current page" is unchanged, so resume and reading progress behave as today; a separate "visible enough to animate" rule drives playback.
- [x] **READER-03**: User can set the page width as a percentage of the screen for vertical reading in landscape, in Reading settings.
  - 100 percent means no limit; the change applies live and is saved.
  - The page is centered with the reader background on both sides; taps in the side bands still turn pages or toggle the panel; zoom and pan use the narrowed width.
- [x] **READER-04**: User does not see the page width setting for horizontal reading directions, and sees a note saying when it takes effect.
  - Vertical reading in landscape occurs when "Match screen orientation" is off or a webtoon is forced vertical.
- [x] **READER-05**: User can swipe down on the page in the horizontal paging modes to close the reader.
- [x] **READER-06**: User can swipe in from the left or right screen edge in vertical mode to close the reader.
- [x] **READER-07**: User cannot start the close swipe while the page is zoomed in, and a second finger or pinch during the drag cancels it.
- [x] **READER-08**: User sees a liquid bubble with an xmark grow as the swipe moves toward closing, stop growing at the threshold, and pop when released there, after which the reader closes.
  - Vertical mode: the bubble emerges from the edge being swiped from. Horizontal modes: it emerges from the finger that started the swipe.
- [x] **READER-09**: User can drag back before releasing to shrink the bubble until it disappears without popping, which cancels the close; the bubble can appear and disappear any number of times in one touch.
  - The page does not move with the drag; the existing drag on the X button stays.
- [x] **READER-10**: User feels haptics for each bubble event: appears, reshapes (light ticks that follow the size), reaches the threshold, pops (strongest) and disappears.
  - *Device check.*
- [x] **READER-11**: User of VoiceOver, Voice Control or Switch Control can close the reader with the escape action or the X button, and with Reduce Motion on sees a size cue without the morph or pop animation.
- [x] **READER-12**: User can turn on "Turn pages with volume buttons" in Reading settings; it is off by default.
  - With it on, volume up goes to the next page and volume down to the previous page in every reading direction, in the reader only.
- [x] **READER-13**: User keeps normal volume behavior: the volume is restored after a press, the volume buttons work normally outside the reader and after closing it, and if the hook stops working the reader fails silently. *Device check.*
  - The phase tests the silent switch, wired and Bluetooth headphones, battery on long reads, VoiceOver on, and a call or sheet over the reader. The hook is isolated in an iOS-only module.
  - Spike result is already recorded (private button hook plus private HUD hide, volume restored about half a second later).

### DETAIL - Gallery detail

- [x] **DETAIL-01**: User can long-press a tag in gallery details and choose Copy, a submenu with three items: the original tag name, the translation, and the URL that starts that tag's search.
  - The URL uses the current host (E-Hentai or ExHentai); the translation item is unavailable when the tag has no translation.
- [x] **DETAIL-02**: User sees the existing tag menu items (Detail, votes, My Tags actions) unchanged, with the Copy submenu added as one entry.
  - No Search, Block or Hide item and no original-name header are added.
- [x] **DETAIL-03**: User gets a confirmation toast after each Copy, and VoiceOver users get the same items as actions.
- [x] **DETAIL-04**: User can long-press the gallery title to choose Copy Original Title or Copy Japanese Title, as two plain items without a submenu.
  - The original title is the full site title, not the shortened or setting-dependent display title.
- [x] **DETAIL-05**: User sees Copy Japanese Title disabled when the gallery has no Japanese title, and tapping the title still expands and collapses it.
- [x] **DETAIL-06**: User on iPad sees the gallery sheet grow to the large size while a tag search is pushed inside it, and shrink again after Back.
  - Growth starts when the first search enters the path; shrink happens after the Back transition ends, with no flicker and no empty strip at the sheet edge; rotation and place in the list are kept.
  - The way the sheet closes is unchanged. If the sheet cannot resize smoothly, the alternative (full-screen search over the card with its own Back and Close) goes back for a decision rather than being assumed.
  - Gated on the sheet's own size class, not the device idiom; compact width is unchanged.

### FAV - Favorites actions

- [x] **FAV-01**: User (signed in) can long-press the filled heart on a gallery page to see the favorites folders with a checkmark on the current one.
  - Folder names are the user's own names, falling back to "Favorites N".
- [x] **FAV-02**: User can tap another folder in that menu to move the gallery there, keeping its favorite note.
- [x] **FAV-03**: User can tap the current folder in that menu to remove the gallery from favorites; a plain tap on the heart behaves as it does today.
- [x] **FAV-04**: User (signed in) can use Add to Favorites in the row or grid context menu of a gallery that is not a favorite, which opens the same folder picker as the gallery page.
- [x] **FAV-05**: User (signed in) can use Move to Folder and Remove from Favorites in the context menu of a favorite gallery in rows and grids on every page that shows them.
  - The same actions are available as VoiceOver actions.
- [x] **FAV-06**: User can remove a favorite from its row even when the gallery page cannot load (load failure, parse failure, copyright takedown).
- [x] **FAV-07**: User's favorite note survives a Move, because Move uses the site's Move-to-folder action of the favorites form and never the add call.
- [x] **FAV-08**: User sees the row update from the site's answer after any favorites action; a failed action leaves the row unchanged and shows a toast, and the request is attempted once.
  - Downloads and History rows use their last known state until the action answers.
- [x] **FAV-09**: User on the Favorites page sees Remove take the row out of the list, and Move take it out of the current folder while it stays in All.
- [x] **FAV-10**: User who is signed out sees no favorites actions in menus (hidden, not disabled).
- [x] **FAV-11**: Move is verified on the simulator, signed in, to keep the favorited date before it ships. *Signed-in check.*
  - If the site resets the date, the item goes back for a decision.

### SELECT - Selecting several galleries

- [x] **SELECT-01**: User can enter a selection mode on the Favorites page and on the Downloads page from a toolbar control on iPhone and iPad, and leave it with the icon-only confirm button.
  - Works in both list and grid layouts; a layout switch or rotation keeps the selection.
  - On macOS both pages select Finder-style without a mode; the existing context menu acts on the selection.
- [x] **SELECT-02**: User sees how many galleries are selected, announced to VoiceOver when it changes, and can select all loaded rows.
  - Actions are disabled when nothing is selected; selection is cleared when the folder, order or search changes.
- [x] **SELECT-03**: User can move the selected favorites to another folder with one request.
- [x] **SELECT-04**: User can remove the selected favorites after one confirmation that states the count.
  - A failed batch shows one toast and keeps the selection; the request is attempted once.
- [x] **SELECT-05**: User can delete the selected downloads after one confirmation that states the count.
  - A partial failure says how many could not be deleted.
- [x] **SELECT-06**: User can pause the selected downloads that are active or queued and resume the selected downloads that are paused or failed, without inverting the state of mixed selections.
- [x] **SELECT-07**: User sees swipe actions and context menus disabled while in selection mode on iPhone and iPad.
  - On macOS, Command-A selects all and Escape clears the selection.

### FILTER - In-app filters for site lists

- [x] **FILTER-01**: User can manage filter rules on a settings page beside Blocked Users: add, edit and delete, with an empty state.
  - Long keywords wrap at large text sizes; each rule row reads its kind and value to VoiceOver.
- [x] **FILTER-02**: User can add a rule that hides galleries whose title contains a keyword (case-insensitive).
- [x] **FILTER-03**: User can add a rule that hides galleries by uploader.
- [x] **FILTER-04**: User can add a rule that hides galleries carrying one tag (`namespace:tag`).
- [x] **FILTER-05**: User can add a rule that hides galleries carrying any tag of one namespace.
- [x] **FILTER-06**: User no longer sees hidden galleries on Front Page, Popular, Watched, Toplists, search results and tag or uploader lists, nor in the Home sections built from them.
  - Tags come from the gallery metadata call the lists already make, so tags missing from list HTML are still matched.
- [x] **FILTER-07**: User (signed in) gets the Hidden flags of enabled My Tags sets applied first, then the app's own rules.
  - Whether the site already hides Hidden tags on Popular and Toplists is checked when planning; hiding twice is harmless. *Signed-in check.*
- [x] **FILTER-08**: User sees the Popular list and the Popular section on Home honor the filter's minimum rating and page range, applied on the device.
- [x] **FILTER-09**: User sees no filtering on Favorites, History or Downloads.
- [x] **FILTER-10**: User scrolling a list where a whole page is hidden still gets more galleries, the end of the list, or (once the skip cap is reached) a filtered-empty view that explains the filters hid everything checked so far and offers Load More to check further pages; never a blank list.
  - The skip is capped; an empty first page is not shown as "not found".
  - The filtered-empty view does not link to Filter Rules: its cause can also be My Tags Hidden or the Popular minimum rating and page range.
- [x] **FILTER-11**: User who is signed out still gets own rules applied (My Tags rules need sign-in).
- [x] **FILTER-12**: User sees edited rules apply to lists already on screen without a reload and without the list jumping.

### FEED - In-app feedback and crash reports

- [x] **FEED-01**: User can open Send Feedback from About, beside the website and community links.
  - The row and its page exist only in builds that carry the App Key.
- [x] **FEED-02**: User can pick one or more topics and add a note; a topic alone is enough to send.
- [x] **FEED-03**: User sees the exact device details (app version and build, device model, system version, language and region) before choosing to send with or without them.
- [x] **FEED-04**: User's report carries only what was chosen or typed. It is words only: the page can't attach a picture and the app has no code that sends one.
  - It never adds gallery titles, links, tags, search words, account data, cookies, error texts, logs or an identifier that repeats from one report to the next.
- [x] **FEED-05**: User sees progress while sending, a confirmation when the report arrived, and, when it failed, the same report ready for another try; closing the page with something typed asks first.
- [x] **FEED-06**: User is told on the page that feedback is anonymous and can't be answered.
- [x] **FEED-07**: Crashes of release builds reach the AirFeedback inbox next to the existing crash reporting, with the same start rule and the same text cleaning, and with readable function names.
  - Crash reports may start before the age wall is answered, as today (AGE-18-01).
- [x] **FEED-08**: Debug builds, test runs, builds from source and forks send no feedback and no crash reports.
- [x] **FEED-09**: The sender and the crash files form one self-contained module with its own tests; app values (key, text cleaning, topics) are passed in.
- [x] **FEED-10**: The privacy manifest, the marketplace listing's privacy answers and the website's privacy text match what is sent before a build with this feature is released.

### ISEARCH - Image search

- [ ] **ISEARCH-01**: User can start an image search from a button in Search, choosing a photo with the system photo picker.
  - No photo library permission is requested.
- [ ] **ISEARCH-02**: User gets the site's result as an ordinary gallery list for the chosen image on E-Hentai.
- [ ] **ISEARCH-03**: User can switch Use Similarity Scan (on by default) and Only Search Covers before searching.
- [ ] **ISEARCH-04**: User's photo file name is not sent to the site or shown in the result header; the upload uses a neutral file name.
- [ ] **ISEARCH-05**: User sees clear states: uploading with progress and cancel, no hits, the site's rate-limit message with advice to retry later, a refused file (type or size), and a network failure.
- [ ] **ISEARCH-06**: User can load further result pages, which keep the image search source.
- [ ] **ISEARCH-07**: User sees result lists with the same filter rules and favorites row actions as other site lists.
- [ ] **ISEARCH-08**: User is told in the entry's footer that the image is sent to the site; searched images are not stored and image searches are not added to search history.
- [ ] **ISEARCH-09**: User signed in to ExHentai can search by image against ExHentai. *Signed-in check (upload host and cookies are unverified).*

### LIMIT - Image limit

- [ ] **LIMIT-01**: User (signed in) sees an image limit row in Account settings with used and limit numbers and a progress bar. *Signed-in check (page fixtures need a device capture).*
  - Usage above the limit clamps the bar and shows the real numbers as text; the bar is labelled "used of limit" for VoiceOver and colour is not the only signal.
- [ ] **LIMIT-02**: User sees Gallery Points and Credits in the same section.
- [ ] **LIMIT-03**: User on IP-based tracking sees the mode (unrestricted or restricted) without numbers, and no bar for unlimited accounts.
- [ ] **LIMIT-04**: User sees no regeneration rate or countdown anywhere, because the site shows none.
- [ ] **LIMIT-05**: User on account-based tracking can Reset the limit after a confirmation that shows the cost in GP and says Credits may be converted when GP is short.
  - The cost is re-read from the site just before the confirmation; GP is never spent without that confirmation, from any retry or automated path.
- [ ] **LIMIT-06**: User on IP-based tracking can use 24-hour Unlock after the same kind of confirmation.
- [ ] **LIMIT-07**: User with too little GP and Credits sees the purchase disabled with the reason, and a failed purchase leaves balances unchanged and shows the site's reason.
- [ ] **LIMIT-08**: User sees the numbers refresh when the row appears and after a purchase; a failed fetch shows an error row with retry, never zeros.
- [ ] **LIMIT-09**: User who hits the limit in the reader sees Reset or Unlock offered on the error when signed in and the mode allows it, and the page reloads once after a purchase.
- [ ] **LIMIT-10**: User is shown the limit error for the small `509s.gif` placeholder as well as `509.gif`, in the reader, the downloader and page detection.
- [ ] **LIMIT-11**: User sees the row absent when signed out.

### PROFILE - Site profile copy

- [x] **PROFILE-01**: User (signed in) whose account has exactly one site profile gets that profile's values copied into the "EhPanda" profile EhPanda creates. *Signed-in check (profile create response and full settings form need a device capture).*
- [x] **PROFILE-02**: User whose account has more than one site profile gets no copy, because the app cannot know which to follow.
- [x] **PROFILE-03**: User whose copy failed after the profile was created gets the copy retried on a later launch of the profile check, and sees no duplicate profiles.
- [x] **PROFILE-04**: User who is signed out triggers no profile call.

### LOCALE - More languages

- [ ] **LOCALE-01**: User can choose EhPanda's language from 47 languages: ar, bg, bn, ca, cs, da, de, el, en, es, fi, fr, gu, he, hi, hr, hu, id, it, ja, kk, kn, ko, lt, ml, mr, ms, nb, nl, or, pa, pl, pt-BR, ro, ru, sk, sl, sv, ta, te, th, tr, uk, ur, vi, zh-Hans, zh-Hant.
  - 41 are new; the six shipped today are de, en, ja, ko, zh-Hans, zh-Hant.
- [ ] **LOCALE-02**: User sees every string in each new language, read as native text with standard terms.
  - The catalog checker passes with all 47 locales, including the app name and permission strings in `App/InfoPlist.xcstrings`.
  - Translations are reviewed for native reading; machine output is not shipped unreviewed.
- [ ] **LOCALE-03**: User sees correct plural forms in each language.
  - The checker verifies the plural categories each language needs (CLDR categories for the Xcode version in use), not only presence.
- [ ] **LOCALE-04**: User of Arabic, Hebrew or Urdu sees lists, gallery details and Settings mirrored correctly, with mixed-direction titles and numerals readable.
- [ ] **LOCALE-05**: User of Arabic, Hebrew or Urdu can read in every reader mode: slider, thumbnail order, tap zones, page indicator and swipe-close edges follow reading direction without double flipping.
- [ ] **LOCALE-06**: User of Arabic, Hebrew, Urdu and the longest-text languages sees no clipped text at large Dynamic Type sizes in the core flows.
- [ ] **LOCALE-07**: Each added language is confirmed selectable on iOS before translation starts. A language iOS cannot select goes back for a decision instead of shipping unreachable (the reason Persian is declined).
- [ ] **LOCALE-08**: The test and visual-regression language lists cover the new languages in a chosen subset (the three right-to-left languages and the longest-text languages), not an automatic multiplication of the pixel baseline.
- [ ] **LOCALE-09**: User of a right-to-left language on Mac and visionOS gets the same reader page-key and layout behavior as on iOS.

## Future Requirements

Deferred, with the reason:

- **Sync between devices** (history, quick search words, filters, settings): waits for the picked-folder sync spike on a test iPhone; built-in iCloud is impossible for sideloaded builds.
- **Loading skeletons (LOAD-01)**: carried candidate, not requested in this milestone.
- **Hidden-galleries count with reveal, and explicit-search exemption for a blocked tag**: nice extensions of FILTER; not part of the decided scope.
- **Hiding commenters**: possible later, smaller item after the filter rules.
- **Editing favorite notes**: decided as "later" in the notes.
- **Image search from Files, the clipboard, drag and drop, or "search this page's image" in the reader**: after image search is validated.
- **Mac drag and drop of a gallery URL or image, a Mac share extension, a user-chosen download folder on Mac**: not needed for the first Mac release.
- **Mac pixel baseline and visionOS pixel baseline**: need a separate capture path decision.
- **Inverted volume mapping and sync of filter rules**: not requested.
- **TAG-01 and TAG-02 carried candidates**: TAG-01 and the main part of TAG-02 already shipped; the remaining part is DETAIL-01 to DETAIL-03.

## Out of Scope

Explicit exclusions:

| Feature | Reason |
|---------|--------|
| Mac Catalyst, or the iPad app running on Mac | Decided: a native Mac app only. |
| Mac App Store, TestFlight, or any new Apple record for the Mac or visionOS apps | Decided: Developer ID outside the store; visionOS ships as an unsigned sideloaded `.ipa`. |
| visionOS immersive spaces | No reader or browse need; windows are enough. |
| Search sorting by rating or views, and a "Chinese only" button (#246) | Declined: the site's search form has no sort parameter; language-only works through the `language:` keyword or excluded languages; no other client sorts search results. |
| Download file naming or extension rules, export and import (#484) | Declined: download folders are the single source of truth; files are visible in the Files app. |
| Persian translation (#442) | Declined: iOS does not run in Persian; a pull request would be welcome. |
| Favorites kept on the device | The site's ten folders follow signed-in users; downloads keep galleries on the device. |
| Reader tap-zone layouts, crop borders, colour filter | Skipped for this milestone. |
| Other toplists (Uploader, Tagging, Hentai@Home, EHTracker, Cleanup, Rating and Reviewing) | Skipped for this milestone. |
| Search, Block or Hide item and original-name header on the tag menu (#466) | Decided: only the Copy submenu is accepted; tap already searches and My Tags covers hiding. |
| A submenu for the two title copy items (#341) | Decided: two plain items. |
| Moving the page with the close swipe, a velocity-only flick close, a close swipe that works while zoomed | Decided: the bubble is the only feedback and zoom disables the gesture. |
| A width limit for the horizontal reading directions (#338) | Decided: vertical reading in landscape only. |
| Profile copy when the account has more than one profile | Decided: the app cannot know which profile to follow. |
| Volume paging outside the reader, or a public-API-only fallback | Decided: reader only, private hook allowed, fails silently. |
| Multi-select on browse lists | Decided: Favorites and Downloads only. |
| Filtering of Favorites, History or Downloads, regex rules, user-built lists | Decided: site lists only; regex adds cost and risk with no stated need. |
| Image limit regeneration timer, background polling of the site's home page, auto-spending GP | The site shows no countdown; GP is spent only after an explicit confirmation. |
| Storing uploaded search images, or reverse search on third-party engines | Privacy; the site's own search is the decided scope. |
| Shipping unreviewed machine translation | Translations must read natively. |

## Open Decisions for Planning

These came out of research and are not settled by the notes:

- Whether the marketplace build keeps the private-API volume hook if its review objects. Keeping "same features everywhere" and compiling the hook out of that flavor conflict; needs an owner decision before the reader phase closes.
- Whether row Remove (single) asks for confirmation. Multi-select Remove and Delete do (SELECT-04, SELECT-05); the heart tap stays without one.
- Whether block rules are stored through the shared app storage keys or as their own versioned shared model (either keeps them out of `Setting`).
- Mac gallery detail route (sheet versus push) is set to push by MAC-03; the design proposal and code plan differ and need a designer pass.
- Image search host and fields: the upload host is read from the page or kept as one constant with a fallback; the ExHentai endpoint is unverified.

## Traceability

Coverage: 125 of 125 milestone requirements are mapped to Phases 21 to 34; none is unmapped and none is mapped twice.

| Requirement | Phase | Status |
|-------------|-------|--------|
| PLAT-01 | Phase 21 | Complete |
| PLAT-02 | Phase 21 | Complete |
| PLAT-03 | Phase 21 | Complete |
| MAC-01 | Phase 26 | Complete |
| MAC-02 | Phase 26 | Complete |
| MAC-03 | Phase 26 | Complete |
| MAC-04 | Phase 26 | Complete |
| MAC-05 | Phase 26 | Complete |
| MAC-06 | Phase 27 | Complete |
| MAC-07 | Phase 27 | Complete |
| MAC-08 | Phase 27 | Complete |
| MAC-09 | Phase 27 | Complete |
| MAC-10 | Phase 26 | Complete |
| MAC-11 | Phase 27 | Complete |
| MAC-12 | Phase 26 | Complete |
| MAC-13 | Phase 26 | Complete |
| MAC-14 | Phase 26 | Complete |
| MAC-15 | Phase 26 | Complete |
| MAC-16 | Phase 27 | Complete |
| MACDIST-01 | Phase 32 | Pending |
| MACDIST-02 | Phase 32 | Pending |
| MACDIST-03 | Phase 32 | Pending |
| MACDIST-04 | Phase 32 | Pending |
| MACDIST-05 | Phase 32 | Pending |
| VISION-01 | Phase 33 | Pending |
| VISION-02 | Phase 33 | Pending |
| VISION-03 | Phase 33 | Pending |
| VISION-04 | Phase 33 | Pending |
| VISION-05 | Phase 33 | Pending |
| VISION-06 | Phase 33 | Pending |
| VISION-07 | Phase 33 | Pending |
| VISION-08 | Phase 33 | Pending |
| VISION-09 | Phase 33 | Pending |
| READER-01 | Phase 23 | Complete |
| READER-02 | Phase 23 | Complete |
| READER-03 | Phase 23 | Complete |
| READER-04 | Phase 23 | Complete |
| READER-05 | Phase 23 | Complete |
| READER-06 | Phase 23 | Complete |
| READER-07 | Phase 23 | Complete |
| READER-08 | Phase 23 | Complete |
| READER-09 | Phase 23 | Complete |
| READER-10 | Phase 23 | Complete |
| READER-11 | Phase 23 | Complete |
| READER-12 | Phase 23 | Complete |
| READER-13 | Phase 23 | Complete |
| DETAIL-01 | Phase 22 | Complete |
| DETAIL-02 | Phase 22 | Complete |
| DETAIL-03 | Phase 22 | Complete |
| DETAIL-04 | Phase 22 | Complete |
| DETAIL-05 | Phase 22 | Complete |
| DETAIL-06 | Phase 22 | Complete |
| FAV-01 | Phase 24 | Complete |
| FAV-02 | Phase 24 | Complete |
| FAV-03 | Phase 24 | Complete |
| FAV-04 | Phase 24 | Complete |
| FAV-05 | Phase 24 | Complete |
| FAV-06 | Phase 24 | Complete |
| FAV-07 | Phase 24 | Complete |
| FAV-08 | Phase 24 | Complete |
| FAV-09 | Phase 24 | Complete |
| FAV-10 | Phase 24 | Complete |
| FAV-11 | Phase 24 | Complete |
| SELECT-01 | Phase 28 | Complete |
| SELECT-02 | Phase 28 | Complete |
| SELECT-03 | Phase 28 | Complete |
| SELECT-04 | Phase 28 | Complete |
| SELECT-05 | Phase 28 | Complete |
| SELECT-06 | Phase 28 | Complete |
| SELECT-07 | Phase 28 | Complete |
| FILTER-01 | Phase 25 | Complete |
| FILTER-02 | Phase 25 | Complete |
| FILTER-03 | Phase 25 | Complete |
| FILTER-04 | Phase 25 | Complete |
| FILTER-05 | Phase 25 | Complete |
| FILTER-06 | Phase 25 | Complete |
| FILTER-07 | Phase 25 | Complete |
| FILTER-08 | Phase 25 | Complete |
| FILTER-09 | Phase 25 | Complete |
| FILTER-10 | Phase 25 | Complete |
| FILTER-11 | Phase 25 | Complete |
| FILTER-12 | Phase 25 | Complete |
| FEED-01 | Phase 25.1 | Complete |
| FEED-02 | Phase 25.1 | Complete |
| FEED-03 | Phase 25.1 | Complete |
| FEED-04 | Phase 25.1 | Complete |
| FEED-05 | Phase 25.1 | Complete |
| FEED-06 | Phase 25.1 | Complete |
| FEED-07 | Phase 25.1 | Complete |
| FEED-08 | Phase 25.1 | Complete |
| FEED-09 | Phase 25.1 | Complete |
| FEED-10 | Phase 25.1 | Complete |
| ISEARCH-01 | Phase 29 | Pending |
| ISEARCH-02 | Phase 29 | Pending |
| ISEARCH-03 | Phase 29 | Pending |
| ISEARCH-04 | Phase 29 | Pending |
| ISEARCH-05 | Phase 29 | Pending |
| ISEARCH-06 | Phase 29 | Pending |
| ISEARCH-07 | Phase 29 | Pending |
| ISEARCH-08 | Phase 29 | Pending |
| ISEARCH-09 | Phase 29 | Pending |
| LIMIT-01 | Phase 30 | Pending |
| LIMIT-02 | Phase 30 | Pending |
| LIMIT-03 | Phase 30 | Pending |
| LIMIT-04 | Phase 30 | Pending |
| LIMIT-05 | Phase 30 | Pending |
| LIMIT-06 | Phase 30 | Pending |
| LIMIT-07 | Phase 30 | Pending |
| LIMIT-08 | Phase 30 | Pending |
| LIMIT-09 | Phase 30 | Pending |
| LIMIT-10 | Phase 30 | Pending |
| LIMIT-11 | Phase 30 | Pending |
| PROFILE-01 | Phase 31 | Complete |
| PROFILE-02 | Phase 31 | Complete |
| PROFILE-03 | Phase 31 | Complete |
| PROFILE-04 | Phase 31 | Complete |
| LOCALE-01 | Phase 34 | Pending |
| LOCALE-02 | Phase 34 | Pending |
| LOCALE-03 | Phase 34 | Pending |
| LOCALE-04 | Phase 34 | Pending |
| LOCALE-05 | Phase 34 | Pending |
| LOCALE-06 | Phase 34 | Pending |
| LOCALE-07 | Phase 34 | Pending |
| LOCALE-08 | Phase 34 | Pending |
| LOCALE-09 | Phase 34 | Pending |
