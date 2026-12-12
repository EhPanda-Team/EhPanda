# Stack Research

**Domain:** Additions to an existing iOS/iPadOS 27 SwiftUI + TCA client for E-Hentai/ExHentai (15 features; macOS and visionOS excluded)
**Researched:** 2026-12-13
**Confidence:** HIGH for SDK facts (read from the Xcode 27.2 / iPhoneOS 27.2 SDK interfaces and headers on this machine) and for what the code does today; MEDIUM for site behaviour taken from public clients; LOW where marked UNVERIFIED.

## Summary

No feature needs a new Swift package. Every capability is covered by iOS 27 system frameworks (SwiftUI, UIKit, PhotosUI, ImageIO, AVFoundation/MediaPlayer for the private volume hook), by modules the package already has (`ClipboardClient`, `HapticsClient`, `NetworkingFeature` requests, `GalleryClient` gdata, `MyTagsClient`, `Kanna`, `swift-sharing`, `SchemaMigrator`), and by small hand-written code (a multipart body, a bubble view, a selection state). The only new local module worth creating is a volume-button client, because it holds private API and must be removable as a unit.

Toolchain facts the work builds on: Xcode 27.2 (build 27B52), SDK `iPhoneOS27.2`, `swift-tools-version: 6.4`, Swift language mode 6, `platforms: [.iOS(.v27)]` (`AppPackage/Package.swift`). The pinned packages are current as of this research (TCA 1.26.2, swift-sharing 2.10.1, Kanna 6.1.0, SDWebImageSwiftUI 3.1.4, swift-markdown 0.9.0 are the latest releases; Kingfisher 8.13 vs 8.17.1, Sentry 9.35.0 vs 9.37.0 and ColorfulX 6.2.1 vs 6.3.0 are behind but none of this milestone needs them, so no bump is recommended here).

## Recommended Stack

### Core Technologies (system, no dependency)

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| SwiftUI scroll APIs: `onScrollGeometryChange` (`ScrollGeometry.contentOffset/contentSize/contentInsets/containerSize/visibleRect`), `onScrollTargetVisibilityChange(idType:threshold:)`, `ScrollPosition(edge:)` | iOS 18+, present in SDK 27.2 | O-2 current page at the top and bottom edges | The vertical reader (`ReadingFeature/Support/AdvancedList.swift`) names the current page with `.scrollPosition($position, anchor: .center)`, so a short page at the top or bottom never reaches the screen centre and its animation never starts (`ReadingViewComponents.swift` drives `AnimatedImage(isAnimating: isActive)` from the current page). The horizontal pager already uses `onScrollTargetVisibilityChange(threshold: 0.5)` and the list already uses `onScrollGeometryChange`, so both calls are in house style. Add an edge rule (offset at the top or bottom inset reports the first or last visible page) or drive `isAnimating` from the visible set instead of the single current page. |
| `UISheetPresentationController` via a small `UIViewRepresentable` bridge | UIKit iOS 15+; `preferredPlacement` is new in iOS 27 | #434 grow the iPad sheet to the large detent while tag search is pushed, shrink on Back | The note's simulator test already showed a UIKit bridge works. The API needed is `detents`, `selectedDetentIdentifier` and `animateChanges { }` (header: "Call within an animateChanges block"). SwiftUI has `presentationDetents(_:selection:)` and `presentationSizing(_:)` but no sheet placement API in the 27.2 SwiftUI interface, so the bridge stays. Follow `AppComponents/WindowDeviceObservation.swift` (a non-interactive `UIView` that finds its context in `didMoveToWindow`). Walk the responder chain to `sheetPresentationController`; drive the selected detent from reducer state (gallery path depth with a search pushed). Related sheet knobs: `prefersPageSizing` (iOS 17) and, new in iOS 27, `preferredPlacement` (`.leading/.center/.trailing`); the note's limit that a landscape large sheet is about two thirds of the screen width is the system's sizing, which these may influence (UNVERIFIED). |
| `GlassEffectContainer` + `glassEffect(_:in:)` + `glassEffectID` / `glassEffectUnion` / `glassEffectTransition` | iOS 26+, SDK 27.2 | #479 the liquid bubble | The app already uses Liquid Glass everywhere (`View+Toast.swift`, `ControlPanel.swift`, `HomeSlideshowTags.swift` use `GlassEffectContainer`). Two circles inside one container (an anchor at the edge or at the finger's start point, and the growing bubble) blend as the container's `spacing` is crossed, which is the "liquid" stretch with no custom drawing; `glassEffectTransition(.materialize)` covers appear and pop. UNVERIFIED on a device: look under a reader image and frame cost during a drag. The design snapshot decides the look. |
| `Canvas` + `GraphicsContext.Filter.alphaThreshold` / `.blur` (metaball) | iOS 15+ | #479 fallback bubble | Use if the design wants a non-glass blob or a pixel-exact, snapshot-testable shape. In house (`SettingFeature/WaveForm.swift`, `AppComponents/NewDawnView.swift`). `glassEffect` is marked `@available(visionOS, unavailable)` in the SDK interface, so a Canvas bubble is also the only variant that is not iOS/macOS-bound. |
| `DragGesture` (+ `defersSystemGestures(on:)` on iPad) | iOS 13 / 16 | #479 swipe-to-close recognition | The reader's gestures are SwiftUI (`ReadingView+Gestures.swift`: `SimultaneousGesture(magnificationGesture, tapGesture)`), `scrollDisabled(gestureHandler.scale != 1)` already freezes scrolling while zoomed. Add a `DragGesture` in the reader surface space: downward drag for the horizontal pager (a horizontal-only `ScrollView` does not claim vertical drags), a drag starting in an edge band for vertical mode. Keep `UIGestureRecognizerRepresentable` (iOS 18, in the SDK) with `UIScreenEdgePanGestureRecognizer` as the escalation only if an iPad system edge gesture steals the touch. Bubble geometry uses physical left/right (screen space), not leading/trailing, so it is correct under right-to-left. |
| `UIImpactFeedbackGenerator` / `UISelectionFeedbackGenerator`, `impactOccurred(intensity:)` | iOS 13 | #479 haptics on appear, reshape, threshold, pop, disappear | `HapticsClient` (`HapticsClient/HapticsClient.swift`) exposes only `generateFeedback(style)` and `generateNotificationFeedback`, and `live` allocates a new generator per call. Extend it with a selection tick and an intensity-taking impact, and keep one prepared generator for the tick path (rapid ticks from a new generator per call lag). `sensoryFeedback(.impact(weight:intensity:))` is the in-view alternative with a quantized trigger, but the client keeps reducers testable (`Reducer+Haptics.swift`). CoreHaptics (`CHHapticEngine`) is not needed: the ticks are transient events, and iPad has no haptic engine either way. |
| `PhotosPicker` (`PhotosUI`, cross-import overlay `_PhotosUI_SwiftUI`) | SDK 27.2 | #254 pick the query image | Out-of-process picker: no photo-library permission and no new Info.plist key (the app only has `NSPhotoLibraryAddUsageDescription` for saving). Use `preferredItemEncoding: .compatible` so a HEIC arrives transcoded; then `loadTransferable(type: Data.self)`. `fileImporter` is the secondary source for images stored in Files. |
| ImageIO (`CGImageSourceCreateThumbnailAtIndex`, `CGImageDestination`, `UTType.jpeg`) | iOS 4+ | #254 downscale and JPEG-encode the upload | Bounds memory and upload size with `kCGImageSourceThumbnailMaxPixelSize` and `kCGImageSourceCreateThumbnailWithTransform`. EhViewer sends JPEG only (`filename="a.jpg"`, `image/jpeg`); the site accepted a 91 KB JPEG in the check below. The maximum accepted size is UNVERIFIED. |
| `URLSession` with `URLRequest.httpBody` (hand-built `multipart/form-data`) | Foundation | #254 upload | See "Image search wire facts". Build the body as `Data` and put it in `httpBody`: the domain-fronting path reads `httpBody` (`NetworkingFeature/DFExtensions.swift` `HTTPBody()` also drains `httpBodyStream`, but `upload(for:from:)` is not needed). It reuses `Request.fetch(_:in:attempts:)`; pass `attempts: 1` (an upload the site may have acted on must not replay, same rule as the login POST). |
| `ProgressView(value:total:)` / `Gauge`, `confirmationDialog` | iOS 14+ | R-2 quota bar, cost confirmation | `AppComponents/ViewModifiers.swift` already has a linear progress style. Clamp the fraction (usage can exceed the limit, per the note). Format GP and Credits with `Int.formatted(.number)` so digits follow the locale. |
| `Kanna` 6.1.0 (existing) | 6.1.0 | R-2 home.php / exchange.php parsing, #254 result list, #305 move response | Same parser as every other page (`ParserFeature`). No second HTML library. |
| String Catalogs (`.xcstrings`) + `knownRegions` | Xcode 27.2 | MORE-LANGUAGES | See "Localization". No localization library. |
| `Locale.Language.characterDirection`, `\.layoutDirection` | iOS 16 / 13 | RTL checks | Already used by `CatalogTextSupport/CatalogTextPicks.swift`, which already selects a widest right-to-left locale for a pin when one is shipped (`rtl` pick, "none is today"). Adding ar, he, ur switches that infrastructure on. |

### Private API (one item)

| Technique | Purpose | Notes |
|-----------|---------|-------|
| Private hardware-button hook plus private volume-HUD hide, resolved at run time (`NSClassFromString` / `NSSelectorFromString` / `method_getImplementation`, or `dlopen`/`dlsym` as `VisualSnapshotSupport/AccessibilityRuntime.swift` already does for a system library) | #467 volume buttons turn pages | The spike's exact symbols are not in the repository, so they are not restated here. Put them in one new local module (suggested `VolumeButtonClient`, a TCA dependency exposing an `AsyncStream` of up/down events plus `start`/`stop`, `unimplemented` test value, own `.swiftlint.yml` with `parent_config`). Rules: resolve every class and selector at run time and check `responds(to:)`; no private header, no link-time reference; if anything is missing the stream never yields (fail silently, as decided); start only while the reader is on screen with the setting on, stop on disappear and when the scene leaves the foreground; restore the volume as the spike did (about 0.5 s later). Public routes were tried and are ruled out by Apple's own header: `AVCaptureEventInteraction` states "The system sends capture events only to apps that actively use the camera", and the volume KVO route alone failed in the spike. |

### Supporting Libraries

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| None new | n/a | n/a | The milestone adds no package. PROJECT.md records the v3.0.0 goal of a minimal, justified dependency set; every row above is a system API or existing module. |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| `Scripts/catalog/check_catalogs.py` | Gate for every catalog | Reads the shipped locales from `knownRegions` in `EhPanda.xcodeproj/project.pbxproj`, so adding a language to the project is enough for it to start checking it. Its plural rules need extending (see "Localization"). |
| `CatalogTextSupport` (test-only) | Per-locale width/height pins | Already picks `widest`, `tallest` and `rtl` locales per key and size from the catalogs; no change except that ar, he, ur now exist. Indic scripts will win the `tallest` pick. |
| Launch arguments / scheme options | RTL and pseudo checks | `-AppleLanguages (ar)` with `-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES`, the scheme's "Right to Left Pseudolanguage" and "Double Length Pseudolanguage". |
| Swift Testing / TCA `TestStore` (existing) | Reducer logic for bubble state, selection, block rules, multipart builder | Keep the multipart builder deterministic (inject the boundary) so its bytes can be asserted. |

## Integration Points per Feature

| # | Feature | Stack and where it lands |
|---|---------|--------------------------|
| 1 | O-1 READ-FLAG-THUMB | No new API. Same history upsert the Read button uses (`@Shared(.galleryHistory)`, `AppSharedKeys.swift`). |
| 2 | O-2 READER-CURRENT-PAGE | Scroll APIs above, in `AdvancedList.swift`. Keep the reducer's single-source position rule (`ReaderPosition`); add the edge rule at the point `reportPosition` is called, or add a visible-set signal for `isAnimating` only. |
| 3 | #466 TAG-COPY | `ClipboardClient.saveText` plus a nested `Menu` inside the existing tag `contextMenu` (`GalleryView+Subviews.swift`, `tagContextMenu`). The search URL comes from the existing `serachKeyword(tag:)` / `Defaults.URL` builders. The same builder already feeds `.accessibilityActions`; items added to the menu appear there too (SwiftUI does not expose context-menu items to VoiceOver). |
| 4 | #341 TITLE-COPY | `.contextMenu` on the title `Button` in `GalleryView+HeaderSection.swift` (tap still toggles), `.disabled(jpnTitle == nil)` for the Japanese item, mirrored in `.accessibilityActions`. |
| 5 | #434 TAG-SEARCH-IPAD | UIKit sheet bridge above, in `AppComponents` next to `WindowDeviceObservation`; consumers are `GallerySheetView` (`TabBarView.swift`, `HomeSheetView.swift`). The reported "empty strip on Back" is timing: shrink after the pop animation, inside `animateChanges`. |
| 6 | #479 READER-SWIPE-CLOSE | Drag gesture, glass (or Canvas) bubble, extended `HapticsClient`. Dismiss goes through the existing `store.send(.onPerformDismiss)`. Reduce Motion: replace the stretch with a fade. |
| 7 | #305 FAVORITES-ACTIONS | `.contextMenu` on the filled-heart `Button` (`favoriteButton`, `GalleryView+HeaderSection.swift`) so a tap is unchanged; `.contextMenu` additions in `GalleryList.swift` (row, currently only "Read") and the grid cell; `UnfavorGalleryRequest` pattern for the move request. Wire: `POST favorites.php` form `ddact=fav0..fav9` (move) or `delete`, `modifygids[]=<gid>` (repeatable), `apply=Apply` (public client EhViewer `EhEngine.modifyFavorites`; the app already sends `ddact=delete`, `modifygids[]`, `apply` in `UnfavorGalleryRequest`). Use `[URLQueryItem].formURLEncodedString()` (`Request.swift`), which keeps repeated names; a `[String: String]` and `dictString()` cannot. Never reuse `FavorGalleryRequest` for a move: it posts `favnote: ""`, which wipes a note. The move and remove answer is the favorites page, so the row can update from the response. |
| 8 | #338 LANDSCAPE-WIDTH | `containerRelativeFrame(.horizontal) { length, _ in length * fraction }` on the vertical strip pages (used by the horizontal pager already; project rule avoids `GeometryReader`). New `Setting` field added with `decodeIfPresent` in `Setting.init(from:)` (`AppModels/Persistent/Setting.swift`), so no schema bump. Offered only when the direction is vertical. |
| 9 | #350 PROFILE-CLONE | No new tech. `EhSettingRequest` (read), `EhProfileRequest` (create), `SubmitEhSettingChangesRequest` (apply to the new profile). The saved settings fixture (`TestingSupport/Resources/Parser/Other/EhSetting.html`) has every named input except the profile form and anchors covered by the typed submit (`uh co xr rx ry tl ar dm pp fs ru ft wt tf xu rc lt tr tp vp cs sc tb pn ts oi qb ms mt ct_* favorite_* xl_* xn_0`). Add a test that diffs the fixture's input names against the submit's keys so a field the model does not carry cannot be dropped silently. |
| 10 | #467 VOLUME-PAGING | `VolumeButtonClient` module (private API) plus a Reading setting (additive `Setting` field, default off). Calls the existing `turnPage(by:)`. Must be tested for silent switch, headphones and battery, as decided. |
| 11 | #321 LOCAL-BLOCK-RULES | `GalleryClient.fetchGalleriesMetadata` (gdata, 25 pairs per call, chunked, `GalleriesMetadataRequest`) to fill tags a list row lacks; `MyTagsClient` hidden flags first; own rules in a new `@Shared` key at schema v1 next to `blockedCommentUsers` (`AppSharedKeys.swift`). Matching with `String.range(of:options:[.caseInsensitive, .diacriticInsensitive, .widthInsensitive])`; no user regular expressions in the first version (runtime `Regex` from user text has no execution limit). |
| 12 | #254 IMAGE-SEARCH | `PhotosPicker`, ImageIO, hand-built multipart in `NetworkingFeature` (`Request+ImageSearch.swift`), result through the existing list parser and list reducers. See wire facts. |
| 13 | MORE-LANGUAGES | See "Localization". |
| 14 | R-2 IMAGE-LIMIT | Kanna parsers for `home.php` and `exchange.php`, `Request` structs, `ProgressView`, `confirmationDialog`. `ImagePlaceholderFingerprint` (`AppModels/Support`) gets a third case for `509s.gif`: length 1009, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04` (GIF89a 300x100, fetched from `ehgt.org/g/509s.gif` during this research). The same fetch confirmed the existing `509.gif` fingerprint (28658 bytes, `f54b887b...`). The reset and unlock POST parameters are UNVERIFIED (not signed in); read them from the signed-in home page form when building. |
| 15 | R-4 MULTI-SELECT | See "Stack Patterns". Bulk move/remove on Favorites reuses the `favorites.php` `ddact` + repeated `modifygids[]` form. |

## Image search wire facts (checked as a guest on 2026-12-13)

| Fact | Evidence |
|------|----------|
| E-Hentai upload endpoint: `POST https://upld.e-hentai.org/image_lookup.php`; `https://upload.e-hentai.org/image_lookup.php` answers identically. The result page's own script names `ulhost = "https://upld.e-hentai.org/"`, so use `upld` and keep `upload` as the older alias. | Both returned `302`. |
| Fields (`multipart/form-data`): `sfile` (file part, `filename="a.jpg"`, `image/jpeg`), `f_sfile=File Search`, optional `fs_similar=on`, `fs_covers=on`, `fs_exp=on`. | EhViewer `EhEngine.imageSearch`; PicImageSearch `engines/ehentai.py`; a request with these fields was accepted. |
| Success is a `302` with `Location: https://e-hentai.org/?f_shash=<40 hex>&fs_from=a.jpg` and an empty body. The list is an ordinary front-page list keyed by `f_shash`. | Observed. Do not let the first request auto-follow blindly: read `Location` and hand that URL to the list fetch so paging (`page=`) keeps `f_shash`. Result with nothing found shows "No hits found"; with `fs_similar` omitted it shows "Similarity Scan was disabled for this search". |
| Throttle: `HTTP 200`, `text/plain`, body `Please wait a bit longer between each file search.` instead of a redirect (seen on `upld.exhentai.org/upld/image_lookup.php` after four searches in under a minute). The client must treat a 200 with no `Location` as a rate limit, not as success. | Observed. The exact wait is UNVERIFIED. |
| ExHentai endpoint is UNVERIFIED signed in. Two public clients disagree: `https://exhentai.org/upload/image_lookup.php` (EhViewer; answered `302` to `exhentai.org/?f_shash=...` for a guest) and `https://upld.exhentai.org/upld/image_lookup.php` (PicImageSearch; answered the throttle text for a guest). Settle with a signed-in check during the phase. | Observed as guest only. |
| `upload.*`/`upld.*` are not in `ResolvableDomain` (`NetworkingFeature/DomainResolver.swift`), so the domain-fronting path does not rewrite them; the upload goes direct. Session cookies for the signed-in host must reach the upload host (the note flags the second host). | Code read. |

## Localization (47 languages)

- Where a language is registered: `knownRegions` in `EhPanda.xcodeproj/project.pbxproj` (today `en, Base, ja, zh-Hans, ko, de, zh-Hant`), every `.xcstrings` under `AppPackage/Sources/*/Resources/` (25 catalogs) and `App/InfoPlist.xcstrings`. `check_catalogs.py` reads `knownRegions`. `LOCALIZATION_PREFERS_STRING_CATALOGS` and `STRING_CATALOG_GENERATE_SYMBOLS` are already on.
- The main app's `knownRegions` and `InfoPlist.xcstrings` must list all 47: iOS Settings shows a per-app language only if the main bundle declares it, even when the strings sit in package bundles (standard behaviour, UNVERIFIED on a device for this project).
- Locale identifiers to use: `pt-BR` (Brazilian only, as listed), `nb`, `he`, `or`, `zh-Hans`, `zh-Hant`; plus `bg`, `kk`, `lt` from the note.
- Plural categories (CLDR 49, `cldr-core/supplemental/plurals.json`): `ar` zero, one, two, few, many, other; `cs`, `sk`, `pl`, `ru`, `uk`, `lt` one, few, many, other; `sl` one, two, few, other; `hr`, `ro` one, few, other; `he` one, two, other; `ca`, `es`, `fr`, `it`, `pt` one, many, other; `bn gu hi kn ml mr or pa ta te ur nb nl sv da fi el hu tr bg kk vi` one, other; `id ms th ja ko zh` other only. Apple's runtime and Xcode's catalog editor are the authority for which categories iOS actually reads (the `many` category for the Romance languages and `vi` `one` are recent CLDR changes): fill what Xcode 27.2 shows for each locale.
- AGENTS.md rules to carry over: `check_catalogs.py` hard-codes "`en` set equals `de` set" and "`ja ko zh-Hans zh-Hant` are other-only"; that last list must grow to every other-only language (`id ms th`), and the checker's `plural-categories` rule needs a per-locale category table instead of two fixed sets. Non-translated keys still carry every locale (47 copies of each proper noun).
- Right to left (ar, he, ur): SwiftUI mirrors stacks, toolbars, `Label` and directional SF Symbols for free. Hand-checks needed where the code already pins a direction: the reader pager sets `.environment(\.layoutDirection, .leftToRight)` on each page and sets the paging axis from the reading direction (`ReadingView.swift`), so a reading direction setting must stay independent of the UI language; `ControlPanel.swift` re-applies and pins directions around the slider; `Canvas`/`offset(x:)` drawing, `DragGesture` translations and the bubble's left/right edge are physical, not mirrored. Mixed-direction text (a Japanese or English gallery title or tag inside Arabic UI) needs first-strong alignment, not a forced alignment.
- Translation workflow: Xcode's XLIFF export/import for catalogs is the standard exchange route (`xcodebuild -exportLocalizations`, `-importLocalizations`); whether it includes the package catalogs on Xcode 27.2 is UNVERIFIED. The terms must read natively per the note, so machine output is a draft only.

## Stack Patterns by Variant

**Multi-select (R-4), one selection model for both layouts:**
- Keep a `Set<ID>` and an `isSelecting` flag in the reducer, and draw a checkmark overlay with `.accessibilityAddTraits(.isSelected)`; a bottom-bar toolbar carries Move, Remove (Favorites) and Delete, Pause, Resume (Downloads). Use `.keyboardShortcut("a", modifiers: .command)` for select all (the project's UI rules require iPad keyboard and pointer behaviour).
- Because: both Favorites and Downloads have a row layout in a `List` (`GalleryAnchoredList`) and a grid layout in `LazyVGrid`; the SDK 27.2 interface has no selection API for `LazyVGrid` (a search of the SwiftUI and SwiftUICore interfaces found only `List`/`Table` selection, `contextMenu(forSelectionType:)` and drag-container selection). `List(selection:)` with `EditMode` would cover only the row layout, would interact with the rows' `Button`, swipe actions and read interaction (UNVERIFIED), and would leave the grid to be written anyway.
- Alternative if a spike shows the native list behaviour works with these rows: use `List(selection:)` for the row layout and the same `Set<ID>` binding for the grid overlay.

**Bubble (#479):** glass container first; if the design asks for a non-glass blob, if frame cost under a drag is poor, or if the feature must compile where `glassEffect` is unavailable, use the `Canvas` metaball. A Metal `layerEffect` (a `.metal` file in a package resource, `ShaderLibrary.bundle`) is the last resort and is not needed for a circle.

**Reader edge rule (O-2):** if the edge rule alone leaves two short pages competing at an edge, switch `isAnimating` from "is the current page" to "is in the visible set" (`onScrollTargetVisibilityChange` returns every id above the threshold).

## Version Compatibility

| Item | Compatible With | Notes |
|------|-----------------|-------|
| `GlassEffectContainer`, `glassEffect`, `glassEffectID` | iOS 26+, macOS 26+ | `@available(visionOS, unavailable)` in the SDK interface; the bubble and any glass UI need a fallback on visionOS (researched separately). |
| `PhotosPicker` | iOS 27.0 SDK exposes it through `_PhotosUI_SwiftUI` | `import PhotosUI` with SwiftUI is enough; the overlay is a cross-import. |
| `UIGestureRecognizerRepresentable` | iOS 18+, not macOS/tvOS/watchOS/visionOS | Only needed on the escalation path. |
| `UISheetPresentationController.preferredPlacement` | iOS 27+ only | New; guarded by `@available` if used (the package targets iOS 27, so no guard is needed in-package). |
| `onScrollGeometryChange`, `onScrollTargetVisibilityChange`, `ScrollPosition` | iOS 18+ | Already used in the reader. |
| TCA 1.26.2 with the `ComposableArchitecture2Deprecations` traits, swift-sharing 2.10.1 | Swift 6.4, language mode 6 | Unchanged. New reducers follow the `Reducer` suffix rule. |
| `Setting` and any new `@Shared` model | `MigratableModel`, `SchemaMigrator` | Additive fields use `decodeIfPresent` and need no version bump; a new `@Shared` key starts at schema v1. |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| A multipart library (MultipartKit 4.7.2, Alamofire) | One request needs one file part and three text parts; a library adds a dependency and a second request stack beside `Request`/DF | A 40-line internal builder with an injectable boundary |
| A metaball or bubble package (Pow, Vortex and similar) | One shape, one screen; the app already has Liquid Glass and `Canvas` precedent | `GlassEffectContainer` or `Canvas` |
| A second HTML parser or a JSON/regex scrape of home.php | `Kanna` is the parser of record | `Kanna` in `ParserFeature` |
| A volume-observer package (hidden `MPVolumeView` plus KVO wrappers) | The spike found the public KVO route fails alone; wrappers hide the private pieces and add supply-chain surface | `VolumeButtonClient`, with private pieces resolved at run time |
| `AVCaptureEventInteraction` for paging | Apple's header limits it to apps actively capturing | The private hook |
| `PHPhotoLibrary` authorization or `UIImagePickerController` | `PhotosPicker` runs out of process and needs no permission | `PhotosPicker`, `fileImporter` |
| `upload(for:from:)` or background upload sessions | Body is small; the DF path reads `httpBody` | `httpBody` with `fetch(..., attempts: 1)` |
| `FavorGalleryRequest` for Move | Sends `favnote: ""` and wipes a note | The `favorites.php` `ddact=fav<N>` form |
| `GeometryReader` for the width limit or edge band | Banned by project convention | `containerRelativeFrame`, `onGeometryChange` |
| `List(selection:)` + `EditMode` as the only selection | No grid support | Reducer-owned selection |
| User-entered regular expressions in block rules | No execution limit in `Regex`; catastrophic patterns freeze list loading | Case/width/diacritic-insensitive substring and exact tag matches |
| CoreHaptics for the bubble | Transient ticks do not need an engine | `UIImpactFeedbackGenerator`/`UISelectionFeedbackGenerator` through `HapticsClient` |
| A Persian catalog or any localization tool dependency | Declined (#442); catalogs plus XLIFF are enough | `.xcstrings` |
| Bumping Kingfisher, Sentry, ColorfulX in this milestone | Nothing here needs them | Leave pinned |

## Risks to Carry Into Planning

- **Private API versus the signed marketplace build.** `Config/Marketplace.xcconfig` states "nothing here is a compilation condition", and that build is signed and notarized by Apple. Whether notarization rejects private selectors resolved at run time is UNVERIFIED. If it can, compile the `VolumeButtonClient` live implementation out of that flavor (a compilation condition set from `Marketplace.xcconfig`) and let the setting be hidden there; this reverses the current "same features everywhere" rule, so it needs an explicit decision before the phase.
- **Volume hardware semantics.** With no media playing the buttons change the ringer volume, not the media volume; the hook, the audio session category (an ambient, mix-with-others session so other audio is not interrupted) and the restore delay all affect this. Silent switch, headphones, AirPods and battery are the test matrix already decided.
- **Image search throttle and upload host.** The 200-with-text throttle and the unverified ExHentai host are the two things that can fail late; both are cheap to settle with a signed-in check.
- **Glass in the reader.** Drag-driven glass over full-bleed images has not been measured; a Canvas fallback is cheap.
- **Design first.** Bubble look, menus, multi-select chrome, quota row and the iPad sheet are UI work: the design snapshot must cover them before code (project UI rule).

## Sources

- Xcode 27.2 / iPhoneOS 27.2 SDK on this machine (HIGH): `SwiftUI`, `SwiftUICore`, `_PhotosUI_SwiftUI` swiftinterface files (scroll, glass, sheet, photos, gesture APIs and availability); `UIKit/UISheetPresentationController.h`; `AVKit/AVCaptureEventInteraction.h` (capture-only note).
- Repository code read for integration: `AppPackage/Package.swift`; `ReadingFeature/ReadingView.swift`, `ReadingView+Gestures.swift`, `ReadingViewComponents.swift`, `Support/AdvancedList.swift`; `GalleryFeature/GalleryView+HeaderSection.swift`, `GalleryView+Subviews.swift`; `GalleryListComponents/GalleryList.swift`, `GalleryAnchoredList.swift`; `DownloadsFeature/DownloadsView.swift`; `NetworkingFeature/Request.swift`, `Request+Account.swift`, `Request+GalleriesMetadata.swift`, `DFExtensions.swift`, `DomainResolver.swift`; `AppModels/Support/ImagePlaceholderFingerprint.swift`, `Persistent/Setting.swift`, `Persistence/*`; `HapticsClient`, `ClipboardClient`, `AppComponents/WindowDeviceObservation.swift`; `Scripts/catalog/check_catalogs.py`; `CatalogTextSupport/CatalogTextPicks.swift`; `Config/Marketplace.xcconfig`.
- Public site behaviour (MEDIUM): EhViewer `EhEngine.kt` (`imageSearch`, `modifyFavorites`) and `EhUrl.kt`; PicImageSearch `engines/ehentai.py`; guest requests to `upld.e-hentai.org`, `upload.e-hentai.org`, `exhentai.org/upload`, `upld.exhentai.org/upld` image lookup (a few searches in total), and `ehgt.org/g/509.gif`, `509s.gif` (size, SHA-1, dimensions).
- Unicode CLDR 49 `plurals.json` (`cldr-json`, MEDIUM for what Apple's runtime applies).
- GitHub release metadata for the package versions listed in the Summary (HIGH).

---
*Stack research for: EhPanda feature additions*
*Researched: 2026-12-13*
