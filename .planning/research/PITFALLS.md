# Pitfalls Research

**Domain:** Adding 15 reader, favorites, filtering, account, search and localization features to an existing SwiftUI + TCA client for a signed-in, cookie-authenticated, HTML-scraped site (EhPanda, milestone "New Platforms & Requested Features")
**Researched:** 2026-12-13
**Confidence:** HIGH for pitfalls grounded in the app's code (every such claim cites a file); MEDIUM for site behaviour taken from public sources (marked); LOW where marked "unverified"

Scope: the 15 items of the milestone brief (O-1, O-2, #466, #341, #434, #479, #305, #338, #350, #467, #321, #254, MORE-LANGUAGES, R-2, R-4). macOS and visionOS are out of this file.

Phase names below are suggested groupings for the roadmapper, not decisions:
**P-FOUNDATION** (write-safe request layer, persisted-model additions, catalog checker for new locales), **P-READER** (O-1, O-2, #479, #338, #467), **P-DETAIL** (#466, #341, #434), **P-FAVORITES** (#305, R-4 Favorites half), **P-DOWNLOADS-SELECT** (R-4 Downloads half), **P-FILTER** (#321), **P-ACCOUNT** (#350, R-2), **P-IMAGE-SEARCH** (#254), **P-LANGUAGES** (MORE-LANGUAGES, last).

## Critical Pitfalls

### Pitfall 1: Site write actions go through a request layer that retries every failure four times

**What goes wrong:**
A timed-out POST that the site already processed is sent again. For a GP Reset or 24-hour Unlock that is a second charge; for `profile_action=create` it is a second "EhPanda" profile; for image search it is up to four uploads of the same photo; for a Move it is harmless only if the action is idempotent.

**Why it happens:**
`Request.fetch(_:in:attempts:)` in `AppPackage/Sources/NetworkingFeature/Request.swift` defaults to `attempts: 4` and retries on any error except cancellation. It was written for GETs. Every existing write (`FavorGalleryRequest`, `EhProfileRequest`, `SubmitEhSettingChangesRequest`) calls it with the default, and a new write request copied from them inherits the retry.

**How to avoid:**
Give every new write request `attempts: 1` (or a separate `performWrite` that never retries), and make the reducer decide what a failure means. After an ambiguous failure (timeout, connection lost after send) re-read state from the site (GP and quota page, profile list, favorites page) before offering another attempt. Add a unit test per write request that a thrown `URLError` produces exactly one outgoing request.

**Warning signs:**
A write request type that does not pass `attempts:`; a spinner that ends in "failed" while the site shows the change applied; two profiles named EhPanda.

**Phase to address:** P-FOUNDATION (the write path), checked again in P-ACCOUNT, P-FAVORITES and P-IMAGE-SEARCH.

---

### Pitfall 2: A write "succeeds" because nothing checks the answer

**What goes wrong:**
The heart turns filled, the favorite is "moved", the profile is "copied", the limit is "reset", and the site had refused (Cloudflare challenge page, full folder, expired session, a form field the site renamed). The user then trusts a state that is not true.

**Why it happens:**
`FavorGalleryRequest.response()` and `UnfavorGalleryRequest.response()` (`NetworkingFeature/Request+Account.swift`) end with `_ = try await fetch(...)`: no status check, no body check. `fetch` does not call `requireSuccessStatus`. `GalleryReducer.favorGalleryDone` (`GalleryFeature/GalleryReducer+Fetch.swift:175`) then marks the favorite as soon as the call did not throw. This is tolerable for one heart button and wrong for batches and for money.

**How to avoid:**
For each new write, define the success signal from the response body and parse it: the favorites page that the Move/Remove POST returns (it lists the galleries, so the moved gid can be checked), the profile list after create, the home page quota after Reset. Treat a 2xx whose body is the wrong page as `.parseFailed`, not success. Update the local row from the site's answer, never from the request alone (the milestone note already asks for this for #305).

**Warning signs:**
A new `*Request` whose `response()` returns `Void`; a reducer `*Done` action that flips state on `.success` of a `Void` result; fixtures for the success page but none for the refusal page.

**Phase to address:** P-FOUNDATION (response-verifying helper), then each write feature.

---

### Pitfall 3: Move implemented with the add-favorite call wipes the favorite note and may reset the date

**What goes wrong:**
Re-posting `favcat` through the add call replaces the note with an empty string; a removal followed by an add loses the favorited date. The user loses data that exists only on the site and that EhPanda never displays.

**Why it happens:**
`FavorGalleryRequest` hard-codes `"favnote": ""` and `"update": "1"` (`Request+Account.swift`, around line 329). The note is stored on the site and the app never reads it (the popup form is expected to pre-fill it, which is unverified), so a client that posts an empty note overwrites it. Whether a re-post keeps the date is unverified (the note says so too).

**How to avoid:**
Use the favorites page's own bulk action for Move and Remove, which keeps the note: a POST to the favorites page with `ddact=fav0` to `fav9` (move) or `ddact=delete`, one `modifygids[]` per gallery, and `apply=Apply`. This form is confirmed in the public source of an EhViewer fork (`EhEngine.kt`, `modifyFavorites`) and the app's `UnfavorGalleryRequest` already uses the delete half. Never route Move through `FavorGalleryRequest`. Two code traps: `[String: String]` params cannot carry repeated `modifygids[]` keys and `dictString()` emits in dictionary order, so build a `[URLQueryItem]` and call `formURLEncodedString()` directly; and the date check must be run in the app on the simulator before Move ships, as the note requires, with the result recorded.

**Warning signs:**
`favnote` or `FavorGalleryRequest` appearing in a Move code path; a batch request built from a dictionary; a Move test that only asserts the request was sent.

**Phase to address:** P-FAVORITES (single and batch move), with the date check as a gate before the phase closes.

---

### Pitfall 4: Favorites state is copied in many places and goes stale after a move

**What goes wrong:**
After Move or Remove, the Favorites page still shows the row in the old folder, the "All" list and the destination folder disagree, a History or Download row keeps a filled heart for a removed favorite, or a folder renamed on the site shows its old name.

**Why it happens:**
`FavoritesReducer.State` keeps per-folder caches (`rawGalleries`, `rawPageNumber`, `rawLoadingState`, `emptyFavoritesIndices`, keyed by folder index, `FavoritesReducer.swift:47-80`). `Gallery.favoriteTagIndex` and `favoriteTagName` are persisted in History and Download entries (`AppModels/Gallery/Gallery.swift:121`). `isFavorite` is true when either is set. A folder's name is mutable, its index is not.

**How to avoid:**
Key every favorites decision on the slot index, never the name. After a successful action: remove the row from the source folder cache and from "All" if it was a removal; insert nothing optimistically into a destination cache that is not loaded (invalidate it instead); clear `emptyFavoritesIndices` for the destination; update the gallery detail, History and Download rows from the answer. Add one reducer test per cache transition.

**Warning signs:**
A Move that edits only `galleries` (the computed property of the current folder); a test that checks one folder only; the empty state ("nothing saved here yet") showing for a folder that just received a gallery.

**Phase to address:** P-FAVORITES.

---

### Pitfall 5: Spending Gallery Points or Credits without informed consent

**What goes wrong:**
The user taps Reset or Unlock and is charged more than the sheet said, or Credits (real currency) are spent although the user thought only GP was involved, or a charge happens from the reader's limit error without a deliberate second step.

**Why it happens:**
Public site documentation (EHWiki "Image Limits" page, fetched 2026-12-13) says a reset costs GP and "if no GP is available, Credits will be converted at the 24-hour 'high' rate to cover the cost", and that the 24-hour account-based unlock costs 20,000 GP. The reset cost also depends on current usage, so the number on screen can be out of date by the time the user confirms. The app already stores GP and Credits as display strings from the archive page (`GalleryFeature/Archives/ArchivesReducer.swift`, `user.credits`), and the exchange page shows GP in kGP, so a unit or comma-formatting slip changes the meaning of "enough GP" by a factor of 1,000.

**How to avoid:**
1. Re-read the cost from the site immediately before showing the confirmation, and again after confirm, comparing before sending; if it changed, show the dialog again.
2. The dialog states the exact cost, the balance after, and in plain words whether Credits would be used. If GP is lower than the cost, do not offer the action, or require a separate explicit Credits confirmation; never default-focus the spend button.
3. Parse GP with an explicit unit model (GP, kGP) in a typed value, with parser tests for comma, decimal and kGP fixtures. Do not reuse the archive screen's strings.
4. The spend is reachable only from a user tap: never from launch automation, deep links, `onAppear`, or a retry loop. The reader's error offers the same dialog, not a one-tap button.
5. One write attempt (Pitfall 1), then re-read the quota and GP, and report what the site says.
6. Show the confirmation as a system confirmation dialog with VoiceOver text that reads the cost.

**Warning signs:**
A `resetImageLimit` action sent from anywhere except the confirmation's destructive-role action; GP held in a `String` or `Int` without a unit; a confirmation whose text is a static localized string with no cost argument; a UI test that reaches the spend path against a stub without asserting the dialog came first.

**Phase to address:** P-ACCOUNT (R-2). The consent contract belongs in the phase's success criteria.

---

### Pitfall 6: The 509 placeholder detector has three parallel copies, and 509s.gif is a different file

**What goes wrong:**
The small limit placeholder `509s.gif` is accepted as a real page or thumbnail, cached, and shown; or a fix in one of the three detectors leaves the other two blind.

**Why it happens:**
`509.gif` is recognized by exact byte count and SHA-1 in `AppModels/Support/ImagePlaceholderFingerprint.swift` (28,658 bytes, `f54b887b...`), by URL suffix list in `DownloadClient/DownloadClient+Manager.swift` (`imageLimitReachedImageURLSuffixes`), and by byte-count gates in `DownloadClient+ResponseValidationHelpers.swift:141` and `DownloadClient+ResponseValidation.swift:290`. All of them key on the one size. Downloading the public file on 2026-12-13 gave `https://ehgt.org/g/509s.gif`: 1,009 bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`; `509.gif` matched the existing constants exactly. A new fingerprint added to the enum alone does not reach the download path's size gates and URL list.

**How to avoid:**
Add `509s` as a third `ImagePlaceholderFingerprint` case (or a list of fingerprints per case) and make the URL suffixes and size gates derive from that one list, so there is a single place. Match on URL suffix plus size plus hash together to avoid a false positive on an unrelated 1,009-byte image. Keep the stale-cache purge in `ImageClient` (it already purges cached placeholders). Add tests with the real bytes as fixtures (public site assets, no account data) for both the reader fetch and the download validator. Confirm on a device that the reader actually receives 509s in a thumbnail or page context before relying on it (unverified where the site serves it).

**Warning signs:**
`509s` appearing in only one of the three files; a fingerprint test for the reader but none for the downloader.

**Phase to address:** P-ACCOUNT (R-2 detection), with the shared-list refactor first.

---

### Pitfall 7: Profile clone rebuilds a settings form from a partial model and can write to the wrong profile

**What goes wrong:**
The EhPanda profile gets default values for every setting the app does not model (a checkbox that is absent from the POST turns off), the user's original profile is overwritten by the copy, favorites folder names are lost, or a failure leaves a half-copied profile.

**Why it happens:**
`SubmitEhSettingChangesRequest` (`Request+Account.swift`, around line 245) rebuilds the whole uconfig form from the parsed `EhSetting`. It sends only the fields the app parses. Anything else on the site's form is omitted, and an omitted checkbox is submitted as off (for example only `xn_0` is sent for the thumbnail selector; the site's other namespace and per-profile controls are not modeled; whether more exist is unverified). Favorites folder names are in the same form (`favorite_0` to `favorite_9`), so they are per profile. A uconfig POST applies to the profile selected by the `sp` cookie (`Defaults.Cookie.selectedProfile`), which `handleFetchEhProfileIndexDone` sets from the profile list. `createDefaultEhProfile` today is fire-and-forget: it discards the response, does not select the new profile, and is re-sent whenever the list lacks the name (`SettingReducer+Helpers.swift:150`).

**How to avoid:**
1. Clone only when `EhSetting.ehProfiles` (from `parseEhSetting`, not `parseProfileIndex`, which does not list profiles) has exactly one profile. Read that profile's form first and keep its parsed values.
2. Create the profile (one attempt, Pitfall 1), read the profile list, find the new id, set the selected-profile cookie to it, and only then submit the clone. Assert the page you got back reports that profile as selected before submitting.
3. Prefer replaying the raw form: parse every named `input`, `select`, `textarea` of the source page into pairs and post those, so fields the app does not model are carried. The typed `EhSetting` path is the fallback.
4. Compare after submit: re-read the new profile and diff the pairs; on any difference, report and leave the profile as the site made it. Never touch the source profile.
5. Respect capability-gated values (`capable*` fields): a value the account cannot use must not be posted.

**Warning signs:**
A clone test that round-trips `EhSetting` through itself (it would pass while dropping fields); no test where the cookie points at the source profile; the clone running on a launch path that can re-run.

**Phase to address:** P-ACCOUNT (#350). The site's behaviour on a new profile is unverified and needs an on-device check.

---

### Pitfall 8: Adding a required field to `Setting` resets every preference, including the age wall and analytics consent

**What goes wrong:**
The reading setting for landscape page width, the volume paging toggle, or the filter rules is added as a non-optional stored property. Every existing user's persisted `Setting` fails to decode, the shared default replaces it, and all preferences are lost, including `ageDeclarationVersion` and `analyticsLevel`, so the age wall and the analytics choice reappear.

**Why it happens:**
`Setting.init(currentFrom:)` (`AppModels/Persistent/Setting.swift`, lines 98 to 146) decodes almost every field with `decode`, not `decodeIfPresent`, and the file's own comment says a failed decode "resets to the key default" and "a field added later must stay optional so old blobs keep decoding". The type is at schema version 2, and a newer-version blob is rejected on decode, so a user who installs a newer build and then an older one (common with sideloaded builds) also loses settings.

**How to avoid:**
Add each new field with `decodeIfPresent` and a default, and put it in `CodingKeys`. If a shape change is unavoidable, append a `VersionedSchema` (v3) with a migration and a real migration test, and delete the corresponding throwaway mock per the note in `SchemaMigrationTests.swift`. Put the local block rules in their own `@Shared` key with their own `SchemaVersioned` model rather than in `Setting`. Add a test that decodes a v2 JSON blob captured from the current build and expects every old field preserved.

**Warning signs:**
A diff that adds `public var` to `Setting` and a `decode(` line in `init(currentFrom:)`; a test fixture that has the new key in it.

**Phase to address:** P-FOUNDATION (a rule that every phase adding a setting follows), then P-READER (#338, #467) and P-FILTER.

---

### Pitfall 9: Local block rules empty a page and stall the list

**What goes wrong:**
A page whose galleries are all hidden shows an empty list with no way to load the next page, or shows "not found", or fires an unbounded chain of page fetches against a site that rate-limits, or hides a tag search whose own query names the blocked tag.

**Why it happens:**
1. The list reducers already know that "a fetch that added no new gallery" can stop the list: `fetchMoreGalleriesDone` continues only when `appendNew(...)` added nothing and `PageNumber.advances(from:)` holds (`HomeFeature/Watched/WatchedReducer.swift:199-211`, `AppModels/Gallery/Gallery+Paging.swift`, `AppModels/Support/Misc.swift:141`). If filtering is done in the view (a computed `filteredGalleries`, as `PopularReducer.State` does for its keyword at line 35), `appendNew` still returns more than zero, the next-page trigger (`onScrollVisibilityChange` on the last row in `GalleryListComponents/GalleryList.swift`) never fires because no new row becomes visible, and the list stops.
2. There are seven reducers with their own copy of this logic (GallerySearch, Favorites, Toplists, Watched, History, FrontPage, Search), Popular with no paging, and the Home sections that fetch Popular, Front Page and Toplists separately (`HomeReducer+Body.swift:198-280`). Missing one leaves a list that is not filtered.
3. `fetchGalleriesDone` sets `loadingState = .failed(.notFound)` for an empty first page, which a filtered-empty page would trigger.
4. Minimal display mode parses no tags (`ParserFeature/Parser+List.swift:11`) and Thumbnail mode shows few, so tag rules silently under-apply. Filling tags through gdata is limited by the site: 25 entries per request, 4 to 5 sequential requests before waiting about 5 seconds (EHWiki "API" page, 2026-12-13).
5. Tag spellings differ between list pages (abbreviated namespaces, quoted names with `$`, see `GalleryTag.searchKeyword`) and gdata (`namespace: 1`, full names).

**How to avoid:**
Filter in the reducer, before storing, in one shared pure function (`[Gallery] -> (kept, hiddenCount)`) used by every list; advance the cursor from the unfiltered page. Treat "kept is empty and the page has a next page" exactly like the existing "nothing new" case and fetch on, with a hard cap on consecutive fully hidden pages (for example 3), after which the list shows a footer such as "N hidden, load more" instead of looping. Keep the first-page empty case out of `.failed(.notFound)`: a separate "everything on this page is hidden" state with a way to show them. Apply rules to the Home sections too. Exempt a list whose own query names the blocked tag or uploader (a tag page for a hidden tag must not be empty; whether the site itself exempts it is unverified). Normalize tags to one canonical `namespace:name` form before matching. Fetch missing tags in chunks of 25 with a pause after four calls, off the main path, and never block the first paint on them. Document in the Settings row that Minimal mode cannot use tag rules. Do not reuse the names `disableTags`, `disableUploader`, `disableLanguage` (they are the site's own filter parameters in `Filter`).

**Warning signs:**
A filter written as a `ForEach` modifier or a computed property; a test that only checks the visible count; the same filter code pasted into several reducers; infinite spinner on Popular after adding a rule; a request storm in the logs.

**Phase to address:** P-FILTER. The shared pure function and its tests come first.

---

### Pitfall 10: A new reader gesture breaks scrolling, paging, zoom, Live Text taps or VoiceOver

**What goes wrong:**
Swipe-to-close fires during a page turn or a scroll, blocks vertical scrolling, steals the touch from the double-tap zoom, closes the reader from a diagonal pan, cannot be used with VoiceOver or Switch Control, or leaves a bubble stuck on screen.

**Why it happens:**
The reader's gesture stack is already delicate (`ReadingFeature/ReadingView.swift:176-215`, `ReadingView+Gestures.swift`): a whole-surface `tapGesture` (enabled only at scale 1), a `MagnifyGesture`, a `highPriorityGesture(drag.simultaneously(with: tap))` enabled only when zoomed, a per-page `.gesture` inside `AdvancedList`, `PageTapGesture` on Live Text controls (the file records that a `Button` there never received the touch), `.scrollDisabled(scale != 1)` on both pagers, and a `SpatialEventGesture` on the slider. A `DragGesture` added with `.gesture` on a view over a `ScrollView` can take the scroll away; one added at the wrong level never sees the touch; toggling `isEnabled:` changes gesture identity and can drop state mid-touch. The vertical reader scrolls on the same axis as the "swipe down" the design assigns to horizontal modes, and its edge swipe starts where the horizontal pan can begin.

**How to avoid:**
1. Decide the recognizer by mode: horizontal modes track a downward drag with a direction lock (vertical component dominant by a clear ratio, and a minimum start distance) attached with `simultaneousGesture` so the pager's pan is unaffected; vertical mode starts only from a thin edge band and requires horizontal dominance. The recognizer must never run while `gestureHandler.scale != 1` or a pinch is in progress, or when `showsSliderPreview` is true.
2. Keep one state machine (idle, tracking, armed at threshold, popped, cancelled) in the reader's own state, driven by drag values, and unit test it with synthetic drags, including the case of leaving and re-entering the threshold with the finger down (the design requires this).
3. The page must not move (design), so no `offset` is applied; the bubble is an overlay with `allowsHitTesting(false)`.
4. Provide a non-gesture route for VoiceOver, Switch Control and Voice Control: an `accessibilityAction(.escape)` on the reader that calls the same dismiss, in addition to the existing Close button. Reduce Motion: replace the fluid animation with a non-moving state change and keep the haptics decision explicit.
5. Edge-in swipes use physical edges (the tap zones in `GestureHandler.onSingleTapGestureEnded` are physical); on iPad also check Split View and Slide Over edge behavior.
6. Haptics: `HapticsClient.generateFeedback` builds a new `UIImpactFeedbackGenerator` per call without `prepare()`, so a tick per size change is late and uneven. Keep one prepared generator for the gesture's duration (add a `prepare` seam to the client) and rate-limit the ticks.
7. Existing UI tests drive the reader with swipes and drags (`EhPandaUITests/Support/ReaderPageProbe.swift` `scrollForward`, `ReaderPageSyncUITests`, `ReaderRebuildUITests`); the new gesture must not trigger on them, and new UI tests must cover each mode (paged LTR, paged RTL, vertical, zoomed, with panel shown).

**Warning signs:**
Vertical scroll feels sticky after the change; the page turn needs two swipes; double-tap zoom is delayed; `ReaderPageSyncUITests` fail or flake; the reader closes while a diagonal page turn is under way; no escape action in the accessibility audit.

**Phase to address:** P-READER (#479). Gesture tests are part of the phase's exit gate.

---

### Pitfall 11: Fixing current-page detection (O-2) by moving the page anchor breaks resume, progress and the slider

**What goes wrong:**
Moving the vertical list's anchor or the "current page" rule so that short top and bottom pages count makes the reader resume on the wrong page, jump on rotation, mis-report progress, or desynchronize the indicator and slider.

**Why it happens:**
The vertical list names the current page as the one under the screen center (`AdvancedList`: `.scrollPosition($position, anchor: .center)`), programmatic positioning uses an `.top` anchor, and its long header comment records several measured iOS 27 behaviors and a known limitation. The reader's current page is one source of truth by design (`ReaderPosition`, Phase 18). Only the page with `index == activeStackIndex` receives `isActive` and so animates (`ReadingViewComponents.swift:429`, `ReadingView.swift:417`); the page that is on screen but not under the center is paused, which is the reported bug.

**How to avoid:**
Do not change what "current page" means. Add a separate, derived set, "pages visible enough to animate" (for example any page whose visible fraction passes a threshold, plus the first or last page when the scroll is at an edge), used only for `isActive` of animated images, with a cap on how many animate at once for CPU and battery. Leave `positionedID`, the anchors and `reportSettle` alone. Keep the page-agreement UI tests as the regression net (`ReaderPageSyncUITests`, `ReaderRebuildUITests`) and add a case with a short last page.

**Warning signs:**
A change in `AdvancedList` anchors or in `ReaderPosition`; resume test failures; the indicator showing a page different from the one the slider names.

**Phase to address:** P-READER (O-2).

---

### Pitfall 12: "Opens the reader from a thumbnail counts as read" overwrites the resume page or records nothing useful

**What goes wrong:**
Tapping the 40th thumbnail sets the saved resume page to 40 for a gallery the user was reading at page 3, or the history entry is created with no token (rejected) so nothing is recorded, or the gallery jumps to the front of History for a mere peek.

**Why it happens:**
`PreviewsView` sends `.updateReadingProgress(page)` and then `.openReading(page)` (`GalleryFeature/Previews/PreviewsView.swift:42`). `updateReadingProgress` upserts in place or inserts a fresh front entry, and rejects a new entry without a token (`AppModels/Persistent/GalleryHistory+Operations.swift:40-65`); `recordGalleryOpen` is the call that moves an entry to the front and stamps recency. They have different semantics and the history list is capped at 1,000 by a launch-time prune only.

**How to avoid:**
Decide what "read" means in one sentence before coding (recency, resume page, or both) and call the matching mutator once per open, from the one place every reader entry shares, not from each entry point. Cover the entry points: gallery Read button, thumbnail in the gallery page, the Previews screen, row double tap and cover tap, Downloads, deep link with page. A test per entry point asserts the history entry (token present, recency, resume page).

**Warning signs:**
The fix added in `PreviewsView` only; an entry point that still bypasses history; the resume ring on the gallery page showing the thumbnail's page.

**Phase to address:** P-READER (O-1).

---

### Pitfall 13: The private volume-button hook breaks silently, crashes, or changes the user's audio

**What goes wrong:**
An iOS update changes the private class or selector, the app crashes with "unrecognized selector" (and the crash is reported to Sentry), the system volume stays changed, the HUD flashes, the user's music is interrupted, or the hook keeps running after the reader closes.

**Why it happens:**
The spike used a private button hook and a private HUD hide (note, item 8), and the volume is restored about 0.5 s later. Nothing in CI can exercise it: it works only on a physical device, and the unit and UI test plans run on simulators. The repo's one existing private-API use is the Share extension's `LSApplicationWorkspace` handoff, approved for lack of a public alternative; earlier records state "no new private API". Whether the AltStore PAL marketplace notarization or any build scan objects to private symbols is unverified; the repo's release scan (`Scripts/visual/verify-release.py`) is about capture isolation, not private API.

**How to avoid:**
1. Put the hook behind one client (`VolumeButtonsClient` with `liveValue`, `noop`, `testValue`) so the reducer is tested with synthetic events.
2. Resolve every private class and selector at runtime with `NSClassFromString` and `responds(to:)`, build the names so they are not plain string literals scattered through the code, and on any miss return "unavailable" and let the Settings toggle show disabled with a note. Never `perform` a selector that was not checked.
3. Install the hook only while the reader is on screen and the setting is on; remove it in every exit path (dismiss, scene inactive, app background, Reduce to Picture in Picture). Restore the volume in the same path, and compare the restored value with the value before so a user-initiated change is not undone.
4. Do not change the audio session category in a way that stops other audio; use a category that mixes with others and does not activate unless needed (verify on device).
5. The phase's device checklist from the note: silent switch, headphones (wired and Bluetooth), battery on a long read, Control Center volume slider while the reader is open, a call, rotation, Stage Manager on iPad.
6. Keep the setting default off and ship it in a way a later release can disable remotely or by a version guard if an iOS update breaks it (a plain constant is enough).

**Warning signs:**
`perform(` or `value(forKey:)` on private names without a guard; the volume HUD visible for a frame; the hook active after the reader closes; no entry in the device checklist for one of the listed cases.

**Phase to address:** P-READER (#467), device verification as an explicit gate.

---

### Pitfall 14: Image search uploads through a path that was built for small form posts

**What goes wrong:**
The upload fails with SNI bypass on, is sent several times, leaks photo metadata, fails on HEIC, or the results cannot be paged.

**Why it happens:**
1. The request layer retries four times (Pitfall 1), so a slow upload is sent up to four times.
2. The domain-fronting path reads the whole body into memory (`NetworkingFeature/DFExtensions.swift:110-143`, `HTTPBody()`), and `ResolvableDomain` (`DomainResolver.swift`) lists no upload host, so with "bypass SNI filtering" on the upload host cannot be resolved the way other hosts are (behaviour on an unlisted host is unverified).
3. Public client sources use `image_lookup.php` on a host that has changed over time (`upload.e-hentai.org`, `upld.e-hentai.org`) and, for ExHentai, a path under `exhentai.org`; the form fields are `sfile` (JPEG), `fs_similar`, `fs_covers`, `fs_exp` and `f_sfile=File Search`, with Referer and Origin headers set. These are from public GitHub sources and are not verified against the live site (it needs a session).
4. The Photos picker returns HEIC, large JPEGs or live photos. The site's accepted formats and size limit are unverified.
5. Result paging uses a `f_shash` style query on a later URL, not the upload URL, so the page cursor must come from the final response URL (after redirect).

**How to avoid:**
Send one attempt. Use `PhotosPicker`/`PHPickerViewController` (no permission prompt), downscale to a bounded size and re-encode as JPEG so EXIF location and camera data are dropped and the body is small; never write the photo to disk or log its name or size at a revealing precision. Put the upload host and path in one constant per gallery host, and make it overridable from a single place because the host has changed before. Route the upload through a plain `URLSession` (or add the host to the fronting resolver and test the multipart body) and test both with bypass on and off. Build the multipart body with a tested builder (boundary, CRLF, content type) and unit test its bytes. Parse the response with the existing list parser, keep `response.url` for paging, and show a distinct "no similar galleries" state. Add the ExHentai cookie requirements (`igneous`) for the second host and test signed out, signed in and ExHentai. Do not add this POST to the daily live check (it is GET-only by test, `Scripts/live-check/test_request_allowlist.py`).

**Warning signs:**
A multipart builder with no byte-level test; the same photo uploaded twice in the logs; a result list whose "load more" returns page one again.

**Phase to address:** P-IMAGE-SEARCH.

---

### Pitfall 15: The string-catalog checker and plural rules are written for six locales

**What goes wrong:**
New languages pass the checker with grammatically wrong plurals (Russian "2 pages" using the `one` form), or fail it for correct data (`one` in Thai), or 47 locales are added with machine-translated placeholders that the checker treats as done.

**Why it happens:**
`Scripts/catalog/check_catalogs.py` reads shipped locales from `knownRegions` in `EhPanda.xcodeproj/project.pbxproj`, so adding a region turns on the "every key has every locale" rule at once. Its plural rules are hard-coded: `en` and `de` must have equal category sets, and only `ja`, `ko`, `zh-Hans`, `zh-Hant` are "other only" (`OTHER_ONLY_LOCALES`). It checks that `other` exists, and that specifiers agree, but not that a locale carries the categories CLDR requires for it. The 47-language list needs: `other` only for th, vi, id, ms (and the four above); `one`/`other` for most; `one`/`few`/`many`/`other` for ru, uk, pl, cs (also `many` for cs), sk, hr, lt; `one`/`two`/`few`/`other` for sl; `zero`/`one`/`two`/`few`/`many`/`other` for ar; `one`/`two`/`other` for he; `one`/`few`/`other` for ro; and French, Spanish, Portuguese, Italian and Catalan have a `many` category in current CLDR. The exact sets must be taken from CLDR plural rules for the Xcode version in use, not from this list (treat this list as unverified). The checker also requires `state: translated` for every unit, so an untranslated placeholder cannot be parked with `needs_review`.

**How to avoid:**
Extend the checker first: a per-locale table of required plural categories (from CLDR via `Locale`/ICU data checked into a test), "other only" set widened to the languages that need it, and tests in `test_check_catalogs.py` for each family. Generate plural variants with Xcode's "Vary by Plural" so the required categories are created, then have a native-reading reviewer check them. Keep the rule from `AGENTS.md`: numeric arguments go through named `%#@variable@` substitutions, strings stay positional, and non-translated keys still carry every locale.

**Warning signs:**
A plural entry for ar, ru or pl with only `one` and `other`; the checker green with no change to it; `shouldTranslate: false` keys missing in new locales.

**Phase to address:** P-FOUNDATION (checker), applied in P-LANGUAGES.

---

### Pitfall 16: Adding 47 locales while 14 features are still adding strings

**What goes wrong:**
Every feature commit after the region list grows fails the checker until all new keys exist in all 47 locales, or translations are written against strings that later change, or the matrix of screenshots and measurements becomes unrunnable.

**Why it happens:**
The repository has about 1,150 catalog keys across 26 catalogs in 6 locales (counted 2026-12-13); 47 locales is roughly 54,000 entries to fill. The checker, the catalog text measurement (`CatalogTextTests`, every key at Large and AX5 in every locale), the snapshot matrix (18 configurations in `AppPackage/Tests/SnapshotMatrix.xctestplan`: 6 locales times 3 text sizes) and the acceptance pass (1,048 pictures per language per orientation, captured serially, per `Scripts/visual/README.md`) all scale with the locale count. For 41 new languages the acceptance pass alone is on the order of 43,000 pictures at portrait only.

**How to avoid:**
Land the feature phases first with the six existing locales, freeze the string set, then add the 41 locales in one language phase (sequenced last). Before that, make every new feature view RTL-safe and locale-neutral during its own phase (Pitfall 17). Decide in advance which sample of languages gets the full acceptance pass (the catalog text measurement already picks the widest, the tallest and the right-to-left one) and record the decision; do not try to run 41 full passes. Add new locales to `SnapshotMatrix.xctestplan` only for the sampled ones, and note that `--with-picks` skips a pick without a configuration. Watch other localized files that the checker does not cover: `READMEs/*.md` (five translated files), `ReleaseNotes/`, `App/InfoPlist.xcstrings`, store listing metadata, and the website. Beware Xcode rewriting whole catalogs on open (large noisy diffs): make catalog edits by script and review by key count.

**Warning signs:**
`knownRegions` changed in a feature branch; a PR that touches 26 catalogs; the `lint.yml` run exceeding its time budget; "missing-locale" counts in the thousands.

**Phase to address:** P-LANGUAGES, ordering decision in the roadmap.

---

### Pitfall 17: Right-to-left mirroring fails in the reader and in cells that place from the left

**What goes wrong:**
In Arabic, Hebrew or Urdu the reader's slider is mirrored while the pages are not (or the reverse), the thumb hit test is wrong, the page-number labels swap, edge-swipe and bubble origins feel reversed, and list cells draw from the wrong side.

**Why it happens:**
1. `Scripts/visual/README.md` records that the Front Page cell "is not right-to-left safe yet (its fields are placed from the left edge and do not mirror)" and that its hosted pin will fail for the first RTL language.
2. The reader forces the paging axis direction itself (`HorizontalPager` sets `layoutDirection` to RTL only for `.rightToLeft` reading and to LTR otherwise, and re-normalizes pages to LTR, `ReadingView.swift:600-617`), so the system language does not flip the pages. The control panel instead re-applies the environment direction to the lower panel (`ControlPanel.swift:73`, `:91`) and uses `isReversed` with `rotationEffect(180)` and a thumb hit test that assumes the track is laid out left to right (`SliderThumb.contains`, `ControlPanel.swift:283-296`). With a system RTL language and an LTR reading direction the stock `Slider` mirrors and the `isReversed` logic does not know (SwiftUI's mirroring of `Slider` under RTL is expected but unverified here; test it).
3. Tap zones and edges are physical (`GestureHandler`), which is correct, but new code (swipe edge, bubble origin, selection checkmark, menu placement) tends to use `.leading`/`.trailing` for some and `x < width/2` for others.
4. Numbers: `Text(page, format: .number)` shows Arabic-Indic digits in `ar` and `ur`; any code that parses displayed text back, or compares formatted strings, breaks. Latin titles inside RTL text need explicit isolation.
5. The Home view already overrides direction in several places (`HomeView.swift:11-49`, `HomePaneSheet.swift`), so a fix in one place can double-flip another.

**How to avoid:**
Define the reader contract once: pages follow the reading direction setting only; the panel's slider direction follows the reading direction only; everything else follows the system. Write a hosted pin per direction pair (system LTR or RTL times reading LTR or RTL, paged and vertical) that places the thumb and checks the hit test. Test each new feature view in Xcode's right-to-left pseudolanguage during its own phase (not just at the end). Use `leading` and `trailing` for layout and physical coordinates only for hit testing, and write that rule in the phase's plan. Fix the Front Page cell before the first RTL language, as the README says. Run the manual RTL review of every scenario that the README requires for the first RTL language, in portrait and landscape.

**Warning signs:**
A new `HStack` with `.padding(.leading)` next to a `x < width / 2` test; the slider thumb jumping when touched in `ar`; hosted pins for Front Page failing the first time an RTL locale is added.

**Phase to address:** Each feature phase (RTL-safe by construction), final check in P-LANGUAGES.

---

### Pitfall 18: UI changes break committed screenshot heights, the scenario inventory, UI tests and the iPad test plan

**What goes wrong:**
A feature adds a row, a toolbar, a menu or a mode, and the snapshot matrix reports `page-height: needs N pt, committed M pt`, the inventory test fails because a state has no factory, the iPad UI plan loses a test, a stub-backed UI test hits an endpoint no fixture covers, or the accessibility audit fails on an unlabeled control.

**Why it happens:**
There are no stored baseline pictures: `Scripts/visual/README.md` states that the matrix stores nothing between runs, compares base against head in one run (the advisory report), and fails a picture whose page is taller than its committed `PageHeights` value. What breaks is therefore: committed heights in `AppPackage/Tests/VisualSnapshotTests/Snapshots/*ViewSnapshot.swift`; `scenarios.json` versus `ScenarioCatalog.providers` (`ScenarioInventoryTests`); `NativeVisualPolicyUITests` methods that the iPad plan selects by name (a repository test fails when one is missing); UI tests that run once with zero failures and zero repetition nodes as the gate; the UI-test stub protocol (`AppFeature/UITestSupport/UITestStubURLProtocol.swift`) that serves fixtures for known endpoints; `AccessibilityAuditUITests`; and the rule that every UI-changing phase includes one advisory report over the screen groups it touched.

**How to avoid:**
For each UI feature: list the scenarios it touches in the plan, add provider states for new modes (selection mode, folder picker, limit row, bubble at threshold), re-measure heights with `snapshot_heights.py` when a page grows, run the advisory report on the touched groups and attach it to the verification, add the new UI test method names to the iPad plan where it should run, add stub fixtures for every new endpoint (including the refusal page), and add accessibility identifiers in `AutomationIdentifiers`. Treat the live check as GET-only: do not add write endpoints, and do not point a live check at the new account pages without its allowlist update.

**Warning signs:**
A feature branch with no change under `AppPackage/Tests/VisualSnapshotTests`; a new view with no accessibility identifier; a UI test that passes only because the stub returns the default HTML.

**Phase to address:** every UI phase; checked in the phase verification.

---

### Pitfall 19: Fixtures for new site pages carry account data or are invented

**What goes wrong:**
A saved `home.php`, `exchange.php`, favorites or profile page is committed to the public repository with a member id, user name, email fragment, GP balance, cookie value or gallery ids of the user's favorites; or a parser is "tested" against a page invented from memory that the real site never serves.

**Why it happens:**
The repository is public, signing in is behind a Cloudflare challenge for scripts, and the existing precedent is mixed: My Tags fixtures are synthetic "in the site's markup of 2026-11-22: invented tags and credentials", and `HTMLFilename.myTagsTagSet3`'s comment admits "No page with that control has been read". Fixtures for the image limit box, exchange page, uconfig clone, and the favorites move response all need real markup.

**How to avoid:**
Capture the pages once in the app on the simulator signed in, scrub identifiers by script (member id, name, email, GP and Credit values replaced by round numbers, favorite gallery ids replaced), and diff the scrubbed file against the original for leftovers before committing. Mark every synthetic fixture as synthetic in the file name or enum comment and list it in the phase's verification as "not read from the live site". Use the daily live check only for GET pages that need no sign-in.

**Warning signs:**
A numeric string in a fixture that looks like a member id; a fixture with `ipb_member_id` or `igneous`; a parser test whose fixture was written after the parser.

**Phase to address:** P-ACCOUNT, P-FAVORITES, P-FILTER (gdata and My Tags fixtures).

---

### Pitfall 20: Tag-sheet growth on iPad fights the existing sheet hosts

**What goes wrong:**
The sheet flickers, shows an empty strip on Back, jumps to the wrong detent after rotation or Stage Manager resize, shrinks before the Back slide finishes, or does nothing in the Home split layout.

**Why it happens:**
There are two sheet hosts for the gallery sheet: the SwiftUI `.sheet` in `AppFeature/View/TabBar/TabBarView.swift:50-55` and the UIKit `HomePaneSheet` bridge in `HomeFeature/HomePaneSheet.swift`, which forces `preferredContentSize` to half the viewport in split layout inside `viewWillLayoutSubviews`. Growing a sheet means changing `UISheetPresentationController` detents or `selectedDetentIdentifier`, which this controller's layout pass also touches. The note's simulator test passed with a small UIKit bridge, and records a known glitch (empty strip at the right edge for a split second on Back) and a landscape limit (about two thirds of the width).

**How to avoid:**
Drive growth from state (the search destination being present in the sheet's path), not from view lifecycle callbacks, in one place that both hosts share. In `HomePaneSheet` leave the split layout's explicit width alone and only change the detent (or skip growth there and document why). Delay the shrink until the pop transition finishes (animation completion, not a fixed delay). Respect Reduce Motion. Test rotation, Stage Manager resize, and a deep-link sheet. If smooth resize is not achievable the note says Option B returns for a decision; do not ship a flickering Option A.

**Warning signs:**
A `DispatchQueue.main.asyncAfter` for the shrink; the bridge touching `preferredContentSize`; flicker visible in a screen recording.

**Phase to address:** P-DETAIL (#434), iPad verification on simulator and a device.

---

### Pitfall 21: Multi-select breaks the row gestures, the Downloads snapshot stream and toggle semantics

**What goes wrong:**
Tapping a row in selection mode opens the gallery or reads it, rows disappear from the selection when the downloads stream re-emits, "Pause" on a mixed selection resumes the active ones, delete runs N times with N dialogs or no dialog, grid mode has no selection, and a deleted selection leaves the focus on a missing row.

**Why it happens:**
1. Rows carry a high-priority tap gesture (`AppComponents/GalleryReadInteraction.swift`: double tap reads, cover tap reads, other tap opens detail), which takes precedence over a `List` row's selection tap. The grid layouts are `LazyVGrid` inside a `ScrollView`, not a `List`, so native `List(selection:)` with edit mode does not cover them (`DownloadsFeature/DownloadsView.swift`, `GalleryListComponents/GalleryList.swift`).
2. `observeDownloads` re-emits the whole list as pages land (comment in `DownloadsView.swift:93`), and the downloads animation is keyed on row identity.
3. `DownloadsReducer` exposes `toggleDownloadPause(gid)`, per-row confirmation dialogs (`DownloadRowReducer`) and one `deleteDownload(gid)`. Batch intent needs explicit pause and resume actions, a status check per item at execution time (an item may have completed meanwhile), and one confirmation for the batch.
4. Favorites rows arrive from paged, per-folder caches (Pitfall 4).

**How to avoid:**
Model selection as `Set<gid>` in reducer state, pruned against the current ids on every emit. In selection mode pass `readAction: nil` to `GalleryReadInteraction` and render selection explicitly for both list and grid. Define batch actions as pure functions of (selection, current statuses) that skip inapplicable items and report counts ("3 paused, 1 skipped"). One confirmation for delete with the count, and a result summary on partial failure. Exit selection mode on tab switch, folder change, or the list becoming empty. Provide VoiceOver equivalents (selection state in the accessibility value, Select All, a visible Done) and keyboard and pointer behavior per the UI gate.

**Warning signs:**
A selection stored in the row's own state; a batch implemented as `for gid in selection { send(.toggleDownloadPause(gid)) }`; selection tests only on the list layout.

**Phase to address:** P-DOWNLOADS-SELECT and P-FAVORITES.

---

### Pitfall 22: Copy actions: submenu in accessibility actions, empty translations, wrong search URL

**What goes wrong:**
The Copy submenu does not appear for VoiceOver users, "Copy translation" copies the English name in 41 of 47 languages, the copied search URL does not open the tag, the Japanese title item is enabled when the title is missing, or a long press on the title also toggles expansion.

**Why it happens:**
The tag menu builder is shared by `.contextMenu` and `.accessibilityActions` (`GalleryFeature/GalleryView+Subviews.swift:526-559`, with the comment that an action can never exist without its menu item); a nested `Menu` is not an accessibility action. Tag translation exists only for five languages (`AppModels/Tags/TranslatableLanguage.swift`; `current` is `nil` otherwise), and `jpnTitle` is known only after the detail loads (`Gallery.titleMatches`, `displayTitle`). The title is a `Button` that toggles expansion (`GalleryView+HeaderSection.swift:431`). The app's own `searchKeyword` abbreviates namespaces and quotes names (`GalleryState.swift:118-121`), which is correct for the search field but is a different string from the site's tag page path.

**How to avoid:**
Flatten the Copy items into the accessibility actions with explicit names ("Copy Original Name", "Copy Translation", "Copy Search URL"); hide or disable Copy Translation when no translation exists; build the URL from the selected gallery host (`setting.galleryHost`) with percent-encoding of the keyword, and test it for a namespace, a name with spaces, a name with `$` and a temp tag. Use `ClipboardClient.saveText` and give feedback (toast or haptic) so the user knows it worked. Test with the Japanese title absent and present. Verified: the clipboard link detector (`GalleryURLParser`) only accepts gallery (`g`) and image (`s`) paths, so a copied search URL does not trigger an "open link" prompt.

**Warning signs:**
A `Menu` inside `accessibilityActions`; a copied URL that works in the app's search but not in a browser; a Copy Translation item in a locale without a tag database.

**Phase to address:** P-DETAIL (#466, #341).

---

### Pitfall 23: The landscape width setting changes layout math in the vertical reader and every width-dependent path

**What goes wrong:**
Limiting page width changes the width the list is positioned and measured against, so resume lands on the wrong page after rotation, the vertical list re-estimates heights, zoom anchors and taps use the wrong container, and Live Text boxes drift.

**Why it happens:**
`AdvancedList` re-positions on every width change (`onScrollGeometryChange` of `containerSize.width`) and documents measured failures when the width changes, `gestureHandler.containerSize` drives tap zones, zoom anchors and the pager seed (`PagerSeed.isReadingArea`), and Live Text overlays are laid out against the page frame (`LiveTextView`).

**How to avoid:**
Apply the limit as a horizontal inset or a centered max-width on the page content inside each row, not on the scroll view or the container, so the scroll view's width and `containerSize` stay as they are. Keep it off for horizontal directions (the decision). Add a Setting field with `decodeIfPresent` (Pitfall 8), a default of "full width", and a bounded range. Add UI tests for rotation with the setting on, and a hosted pin for the width at several values.

**Warning signs:**
A `.frame(maxWidth:)` on the `ScrollView` itself; `ReaderPageSyncUITests.testTurningTheDeviceKeepsTheResumedPageAtTheTop` failing.

**Phase to address:** P-READER (#338).

---

### Pitfall 24: Design coverage and the UI gate are skipped for new surfaces

**What goes wrong:**
Code is written for the bubble, the folder picker, the selection mode, the limit row and the filter rules editor with no design snapshot covering them, and the work is redone or stopped at review.

**Why it happens:**
The repository's UI-work rules (the UI Work section that `AGENTS.md` points to) require a design snapshot that covers the section before planning UI work, a pointer, keyboard and accessibility contract from the behavior files, and a phase UI-SPEC that is an index into the design. The milestone note carries behavior text (for example the bubble spec) that is not a design snapshot.

**How to avoid:**
At roadmap time, list each new surface and check it against the latest snapshot's sections; any gap goes to the design step before its phase is planned. Make the design check the first step of each UI phase.

**Warning signs:**
A phase plan with no snapshot version id; a UI phase with no UI-SPEC.

**Phase to address:** Roadmap creation (gates every UI phase).

---

## Technical Debt Patterns

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| Reuse `FavorGalleryRequest` for Move | One request type, no new parser | Wipes favorite notes, maybe the date (Pitfall 3) | Never |
| Filter lists in the view (computed property) | No reducer changes, one place per list | Pagination stalls, wrong counts, Home sections unfiltered (Pitfall 9) | Never |
| Default-arg `fetch` for writes | Copy a working request | Double charges and duplicate profiles (Pitfall 1) | Never |
| Add a non-optional field to `Setting` | Matches the file's style | Whole-settings reset for every user (Pitfall 8) | Never |
| Add 41 locales before the string set freezes | Early translation work | Every feature commit blocked or incomplete (Pitfall 16) | Only for a locale subset behind a branch, not on `develop` |
| Copy the checker's six-locale plural assumptions | No checker work | Wrong grammar passes CI (Pitfall 15) | Never |
| Typed `EhSetting` round-trip for profile clone | Reuses the existing submit | Drops unmodeled fields silently (Pitfall 7) | Only as a fallback after a raw-form replay and a diff |
| Hard-code the image-search host | Works today | Breaks when the site moves it again (Pitfall 14) | Acceptable if in one constant with a test |
| One haptic generator per call | Existing client already works | Late and uneven ticks in the bubble (Pitfall 10) | Acceptable for one-shot events, not for ticks |
| Skip the advisory report "because pictures are not stored" | Faster phase | Undetected `page-height` and layout changes (Pitfall 18) | Never for a UI phase |

## Integration Gotchas

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| Favorites page POST | Single-key dictionary params; one gid per request | `[URLQueryItem]` with repeated `modifygids[]`, `ddact=fav0...9` or `delete`, `apply=Apply`; verify from the returned page |
| Gallery favorite popup | Posting `favnote: ""` | Move via the favorites page; if the popup is ever used, read the existing note first |
| `uconfig` profile POST | Assuming the POST targets the profile you just created | Set the selected-profile cookie, re-read, then post, then diff |
| `home.php` image limit box | Showing a number in IP-based modes; treating usage as at most the limit | Parse the three modes; clamp the bar; show no regeneration figure the note excludes (the wiki says the rate varies with server load); no countdown |
| Image Limits cost | Quoting GP only | State when Credits would cover a shortfall (wiki, 2026-12-13); re-read cost before confirm |
| Force reload in the reader | Offering "Reload all" next to the limit row | The wiki says force-reloading a failing image counts as 50 hits; warn, and do not auto-retry on limit errors |
| `gdata` for tags | Fan-out of parallel calls | Chunks of 25, at most 4 to 5 sequential calls then a pause of about 5 s (wiki API page) |
| `image_lookup.php` | Retrying the upload; large HEIC bodies | One attempt; downscaled JPEG; host in one constant (hosts changed over time) |
| Domain fronting (`DFURLProtocol`) | Assuming every host and large bodies work | Check `ResolvableDomain` and test the multipart body with bypass on |
| Photos | Requesting library permission | Use the system picker, which needs none |
| Sentry crash reports | A private-API selector miss reported as a crash | Guard every private call and fail closed (Pitfall 13) |
| Clipboard link detection | Copying a URL the detector can parse | Search URLs are not parsed today (verified); recheck if the parser gains tag paths |
| Live check | Adding new pages to the daily check | GET-only allowlist; no signed-in pages, no writes |

## Performance Traps

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|----------------|
| Animating every visible page for O-2 | CPU and battery spike in the reader, dropped frames | Cap simultaneous animated pages, only visible-enough pages | A gallery of animated pages in vertical mode |
| Per-tick `UIImpactFeedbackGenerator` creation | Late, uneven haptics, extra CPU | One prepared generator per gesture, rate limit | During a fast drag |
| Re-evaluating rules over the full list on every progress emit | Downloads and Watched lists stutter | Filter once per page into reducer state | History 1,000 entries or Downloads with thousands of rows |
| gdata tag fills on first paint | Slow first list, 429-style waits | Background fill, cache by gid, pause after 4 calls | More than 100 galleries without tags |
| Whole-body multipart in memory (fronting path) | Memory warning on upload | Bound the image size before upload | Photos over a few MB |
| 41 locales in measurement and snapshot tests | CI exceeds time budget | Sample locales for pictures; keep the checker full | The first branch with all regions |
| Selection set rebuilt from the whole downloads snapshot | Jank during active downloads | Keep a `Set<String>` and prune by intersection | Hundreds of downloads |

## Security Mistakes

| Mistake | Risk | Prevention |
|---------|------|------------|
| Spending GP or Credits from a path without a deliberate user step | Unauthorized charge (real money through Credits) | Pitfall 5: confirmation with live cost, never from automation |
| Logging or analytics events that include the picked photo, its size, or GP balances | Privacy leak (the project's analytics levels are strict) | Do not log; add no analytics event for image search content, the cost or the balance |
| Keeping the searched photo in the cache or tmp | Sensitive photo left on disk | In-memory only; cancel and drop on dismiss |
| EXIF metadata in the upload | Location and device leak to a third-party site | Re-encode the JPEG without metadata |
| Committing real account pages as fixtures | Member id and balances in a public repo | Scrub and diff; Pitfall 19 |
| Writing the user's favorites, profile or GP into crash breadcrumbs | Sensitive data in Sentry | Keep write results out of breadcrumbs; the crash scrubber exists, but new strings must be reviewed |
| Private API use without a runtime guard | Crash after an iOS update | Pitfall 13 |
| Copying a different profile than intended | Writes to the user's site account | Pitfall 7: one profile only, verify the selected id |

## UX Pitfalls

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| A page that is entirely hidden shows an error or spinner | The user thinks the app is broken | A distinct "N galleries hidden by your rules" state with a reveal control |
| A hidden tag page is empty after tapping the tag | Confusing | Exempt the list whose query names the tag (decide in the phase) |
| Heart context menu without a visible hint | Feature never discovered | Keep plain tap unchanged (decided); put the folder list in an accessibility action too |
| Row context menu shown when signed out | Dead menu | Hide when signed out (decided) |
| Bubble without a non-gesture alternative | VoiceOver and Switch Control users cannot close except via the button | Escape action and the existing Close button |
| Volume paging that cannot be adjusted by the user's volume slider | Users cannot change volume while reading | Setting default off, a clear description, and a quick way out |
| Selection mode with no visible way to exit or count | Users stuck | Done button, selected count, Select All |
| Unit-less GP numbers | Wrong decisions (kGP versus GP) | Typed units, labeled "GP", with the cost and balance both shown |
| Locale fallback for tag translation | Copy Translation copies English | Hide the item when no translation exists |
| Persian absent from the list, other RTL languages untested in the reader | Mirrored controls wrong | Pitfall 17 |

## "Looks Done But Isn't" Checklist

- [ ] **Favorites Move:** often missing the note and date check and the source and destination cache updates; verify the favorites page after the action, with a note set on the site, on the simulator.
- [ ] **Favorites Remove from a row:** often missing History and Download rows' stale heart; verify the row state from the site answer.
- [ ] **Local block rules:** often missing the Home sections, Toplists, Watched, tag and uploader lists; verify each of the seven list reducers plus Popular and Home with one test each, with a page that is fully hidden.
- [ ] **Local block rules:** often missing the Minimal display mode warning and the explicit-query exemption; verify with the five display-mode fixtures.
- [ ] **Image limit row:** often missing IP-based modes with no numbers and the signed-out hide; verify all three modes with fixtures.
- [ ] **Reset or Unlock:** often missing the second read of the cost and the Credits statement; verify by changing the stubbed cost between sheet and confirm.
- [ ] **509s detection:** often missing in the downloader; verify both paths with the real bytes.
- [ ] **Profile clone:** often missing the selected-profile cookie and favorites names; verify by re-reading the new profile and diffing every form pair.
- [ ] **Image search:** often missing HEIC conversion, bypass-SNI-on, ExHentai, and paging; verify each.
- [ ] **Swipe to close:** often missing zoomed, panel shown, RTL, vertical edge and VoiceOver; verify each mode with a UI test and the accessibility audit.
- [ ] **Volume paging:** often missing teardown on every exit path and the volume restore; verify on a device with the checklist.
- [ ] **Landscape width:** often missing rotation resume; verify with the existing rotation UI test and the setting on.
- [ ] **Tag and title copy:** often missing VoiceOver actions and locale-less translation; verify with the accessibility actions list and a locale with no tag database.
- [ ] **Languages:** often missing plural categories, `shouldTranslate: false` entries, README and release-note files, and `InfoPlist` strings; verify with the extended checker.
- [ ] **RTL:** often missing the reader panel and the Front Page cell; verify with the RTL pseudolanguage in portrait and landscape.
- [ ] **Every UI phase:** often missing the advisory report, new scenario states and heights, iPad plan entries and stub fixtures; verify against the phase's verification record.

## Recovery Strategies

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| Duplicate GP charge | HIGH | Cannot be undone by the app; disable the action behind a remote-less guard in a patch release; document the charge for the user; fix Pitfall 1 before re-enabling |
| Favorite notes wiped | HIGH | No client-side restore (the note is only on the site); stop shipping Move through the add call at once |
| Settings reset after a release | HIGH | Ship a patch that decodes the old shape tolerantly; the data of users already reset cannot be restored |
| Pagination stall from filters | MEDIUM | Ship a patch with a rule kill switch (all rules off); fix the shared filter function |
| Volume hook breakage after an iOS update | LOW | The hook fails closed by design; a patch hides the setting on the affected version |
| Wrong profile overwritten | HIGH | Re-post the source's values from the pre-read pairs if still in memory; otherwise the user must restore by hand |
| Wrong plurals shipped | MEDIUM | Correct the catalog and release; add the CLDR test so it cannot recur |
| Broken snapshot heights | LOW | Re-measure with `snapshot_heights.py` and commit |
| Account data in a public fixture | HIGH | Rewriting history needs an explicit maintainer decision; nothing client-side can be rotated |
| Image-search host moved | LOW | Change the constant; the test names the expected host |

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| 1 Retrying writes | P-FOUNDATION | A test per write request that one `URLError` makes one request |
| 2 Unverified success | P-FOUNDATION, each write feature | Refusal-page fixtures make the reducer report failure |
| 3 Move wipes note | P-FAVORITES | Note kept (on-device check), date check recorded, no use of `FavorGalleryRequest` in Move |
| 4 Stale favorites state | P-FAVORITES | Reducer tests for source, destination, All, empty set, History row |
| 5 GP and Credits consent | P-ACCOUNT | Dialog precedes spend; cost re-read; Credits wording; typed units tests |
| 6 509s detection | P-ACCOUNT | Real bytes tests on both reader and downloader paths |
| 7 Profile clone | P-ACCOUNT | Form pair diff after clone; cookie selects new profile first; one-profile guard test |
| 8 `Setting` schema | P-FOUNDATION rule, P-READER, P-FILTER | v2 blob decodes with every old field kept |
| 9 Filter empties pages | P-FILTER | Fully hidden page test in every list reducer; cap on consecutive hidden pages; five display-mode fixtures |
| 10 Reader gesture conflicts | P-READER | UI tests for each mode, zoomed, with panel; accessibility audit; existing reader UI tests green |
| 11 Current-page change | P-READER | Page-agreement UI tests unchanged and green; short last page case |
| 12 Read flag semantics | P-READER | One test per reader entry point on the history entry |
| 13 Private volume hook | P-READER | Fail-closed test through the client; device checklist recorded |
| 14 Image search upload | P-IMAGE-SEARCH | Multipart byte test; bypass on and off; EXIF absent; paging from final URL |
| 15 Checker and plurals | P-FOUNDATION | Per-locale CLDR table tests in `test_check_catalogs.py` |
| 16 Locale volume | P-LANGUAGES (last) | String freeze noted; sampled acceptance pass recorded |
| 17 RTL | all UI phases, P-LANGUAGES | RTL pseudolanguage review; hosted pins for the four direction pairs |
| 18 Tests and snapshots | every UI phase | Advisory report linked; heights re-measured; inventory and iPad plan tests green |
| 19 Fixture hygiene | P-ACCOUNT, P-FAVORITES, P-FILTER | Scrub diff in the plan; synthetic fixtures labeled |
| 20 iPad sheet growth | P-DETAIL | Recording without flicker; rotation and Stage Manager checks |
| 21 Multi-select | P-DOWNLOADS-SELECT, P-FAVORITES | Selection survives stream re-emits; batch with mixed statuses; grid and list |
| 22 Copy actions | P-DETAIL | Accessibility actions list; URL tests; locale without translation |
| 23 Landscape width | P-READER | Rotation resume test with the setting on |
| 24 Design coverage | Roadmap creation | Snapshot version id in each UI phase plan |

## Sources

- Repository code, read 2026-12-13 (paths cited inline): `AppPackage/Sources/NetworkingFeature/Request.swift`, `Request+Account.swift`, `DFExtensions.swift`, `DomainResolver.swift`; `ReadingFeature/ReadingView.swift`, `ReadingView+Gestures.swift`, `Support/GestureHandler.swift`, `Support/AdvancedList.swift`, `Support/ControlPanel.swift`, `ReadingViewComponents.swift`; `AppModels/Persistent/Setting.swift`, `GalleryHistory+Operations.swift`; `AppModels/Support/ImagePlaceholderFingerprint.swift`, `Misc.swift`; `AppModels/Gallery/Gallery+Paging.swift`; `HomeFeature` and `FavoritesFeature` reducers; `GalleryListComponents/GalleryList.swift`; `AppComponents/GalleryReadInteraction.swift`; `DownloadsFeature`; `DownloadClient` validators; `ParserFeature/Parser+List.swift`, `Parser+Profile.swift`; `HapticsClient`.
- `Scripts/catalog/check_catalogs.py`, `Scripts/visual/README.md`, `Scripts/live-check/test_request_allowlist.py`, `EhPandaUITests/Support/ReaderPageProbe.swift`, `AGENTS.md` (catalog and lint rules).
- `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md`, `.planning/PROJECT.md`, `.planning/codebase/CONCERNS.md` (the TESTING.md map there is dated 2026-07-09 and out of date: UI tests and the visual suite exist now).
- Public site documentation fetched 2026-12-13: EHWiki "Image Limits" (reset costs GP and Credits cover a shortfall, 24-hour unlock costs 20,000 GP, force reload counts as 50 hits, rate varies with load); EHWiki "API" (25 entries per gdata request, 4 to 5 sequential requests before a wait of about 5 seconds).
- Public asset check, 2026-12-13: `https://ehgt.org/g/509.gif` (28,658 bytes, SHA-1 matches the app's constant) and `https://ehgt.org/g/509s.gif` (1,009 bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`).
- Public GitHub sources of other E-Hentai clients (code search results and an EhViewer fork's `EhEngine.kt`): favorites bulk action fields (`ddact`, `modifygids[]`, `apply`) and image lookup form fields and hosts. MEDIUM confidence: they were not tested against the live site (no sign-in is possible from automation).
- Unverified and needing a device or signed-in check: whether a favorite Move keeps the favorited date; what the site puts in a new profile; whether the site hides Hidden-tag galleries on Popular and Toplists when signed in; which uconfig fields beyond those the app models exist; the image search upload size and format limits and the current upload host; where 509s.gif is served; whether PAL notarization objects to private symbols; SwiftUI `Slider` mirroring under system RTL in the reader panel; the exact CLDR plural categories per language for the Xcode version in use.

---
*Pitfalls research for: feature additions to EhPanda (iOS 27, SwiftUI + TCA)*
*Researched: 2026-12-13*
