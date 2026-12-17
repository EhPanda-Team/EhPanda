---
phase: 22
slug: gallery-detail-copy-ipad-tag-search
status: complete
researched: 2026-12-17
design_snapshot: "1796711602-1b7f"
design_gate: blocked
---

# Phase 22: Gallery Detail Copy & iPad Tag Search — Research

> **Requirements:** `DETAIL-01` through `DETAIL-06` (`.planning/REQUIREMENTS.md`)
> **Decisions:** `D-01` through `D-18` (`.planning/phases/22-gallery-detail-copy-ipad-tag-search/22-CONTEXT.md`)
> **UI Spec:** `.planning/phases/22-gallery-detail-copy-ipad-tag-search/22-UI-SPEC.md` (`status: blocked` on updated design snapshot)

---

## 1. Domain & Codebase Map

### 1.1 Gallery Detail Tag Menu (`DETAIL-01`, `DETAIL-02`, `DETAIL-03`)

| File | Symbol / Lines | Current Role & Phase 22 Change |
|---|---|---|
| `AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift` | `TagsSection` (L414–446), `TagRow` (L448–614) | Renders namespace chips and `TagCloudView`. Needs `galleryHost: GalleryHost` and `copyTextAction: (String) -> Void` threaded from `GalleryView`. Only other call site is `#Preview("Tags")` (L619). |
| `AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift` | `TagRow.tagContentView` (L511–534) | Computes `let translation = translateAction(content.rawNamespace + content.text).translation`, wraps `TagCloudCell` in a `Button` with `.interactiveHover(.highlight, in: .rect(cornerRadius: 5))`, `.contextMenu`, and `.accessibilityActions`. Currently calls the same `tagContextMenu` builder for both. |
| `AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift` | `TagRow.tagContextMenu` (L537–556) | Emits `Detail` (when `translation?.detail != nil`), then if `didLogin`: `tagVoteButtons(content:)`, and if `myTags?.selectedTagSet != nil`: `Divider()` + `myTagsItem`. Needs a single-source mode flag so `.contextMenu` appends a `Copy` `Menu` submenu (with `Divider()` only when a preceding item exists) and `.accessibilityActions` emits flattened full-name `Button`s with disabled items omitted. |
| `AppPackage/Sources/GalleryFeature/GalleryView.swift` | `TagsSection(...)` (L158–171) | Wires `store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)` and actions. Pass `galleryHost: store.setting.galleryHost` and `copyTextAction: { store.send(.copyText($0)) }`. |
| `AppPackage/Sources/AppModels/Gallery/GalleryState.swift` | `GalleryTag` (L57–127) | Holds `rawNamespace` and `text`, plus `namespace: TagNamespace?`, `voteKeyword(tag:)`, and `serachKeyword(tag:)`. Add a helper for the D-02 original name (see §2.2). |
| `AppPackage/Sources/ParserFeature/Parser+Detail.swift` | `parseGalleryTags` (L193–219) | Reads `<td class="tc">`, strips the trailing `:` via `dropLast()` (so `temp:` becomes `rawNamespace == "temp"`), and strips `" | ..."` synonym suffixes from `text` (L200–202). |
| `AppPackage/Sources/AppModels/Tags/TagNamespace.swift` | `TagNamespace` (L4–26) | Includes `.temp` (no abbreviation). |
| `AppPackage/Sources/AppModels/Utilities/URLUtil.swift` | `URLUtil` (L4–155) | Builds site URLs from `GalleryHost` (`host.url` is `https://e-hentai.org/` or `https://exhentai.org/`, defined in `AppPackage/Sources/AppTools/Defaults.swift` L62–63). Add `tagPage(host:rawNamespace:text:)` (or `tag(host:...)`). |
| `AppPackage/Sources/TagTranslationFeature/TagTranslator+Lookup.swift` | `lookup(word:returnOriginal:)` (L6–21) | Returns `TagTranslationLookup(text: word, translation: nil)` immediately when `returnOriginal == true` (`!store.setting.translateTags`), without loading any database. |
| `AppPackage/Sources/TagTranslationFeature/TagTranslation+Markdown.swift` | `displayValue` (L6–9) | Returns plain-text `valuePlainText ?? value`, falling back to `key` if blank after trimming. |

### 1.2 Gallery Detail Title Copy (`DETAIL-03`, `DETAIL-04`, `DETAIL-05`)

| File | Symbol / Lines | Current Role & Phase 22 Change |
|---|---|---|
| `AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift` | `HeaderSection` (L14–500), `textColumn` (L429–449) | Title is a `Button(action: showFullTitleAction)` with `.interactiveHover(.highlight, in: HoverTextButtonShape())`. Add `copyTextAction: (String) -> Void` (plus `originalTitle` / `japaneseTitle` or resolve safely from `galleryDetail` and `gallery`), attach `.contextMenu` with two plain `Button`s (`Copy Original Title`, `Copy Japanese Title`) and `.accessibilityActions` omitting the disabled Japanese item. |
| `AppPackage/Sources/GalleryFeature/GalleryView.swift` | `HeaderSection(...)` (L91–122) | Passes `gallery: store.gallery`, `galleryDetail: store.galleryDetail ?? .empty`. Pass `copyTextAction: { store.send(.copyText($0)) }`. |
| `AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift` | `toolbar()` (L12–47) | Overflow menu holds Archives, Torrents, and Share only. Untouched by Phase 22. |
| `AppPackage/Sources/AppModels/Gallery/Gallery.swift` | `displayTitle(prefersJapanese:)` (L69–73) | Trims `jpnTitle` with `.whitespacesAndNewlines` and treats empty as absent. Reuse the exact same check for enabling `Copy Japanese Title`. |
| `AppPackage/Sources/AppModels/Gallery/GalleryDetail.swift` | `GalleryDetail` (L40–109) | Stores `title: String`, `jpnTitle: String?`, and `trimmedTitle: String` (never copy `trimmedTitle` per D-08). |

**Other `HeaderSection(...)` call sites to update:**
- `AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift:583` (`previewHeaderSection` helper)
- `AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift:29`
- `AppPackage/Tests/HostedViewTests/HeaderSectionDownloadLabelTests.swift:24`

### 1.3 Reducer, Clipboard & Toast (`DETAIL-03`, `D-05`, `D-09`)

| File | Symbol / Lines | Current Role & Phase 22 Change |
|---|---|---|
| `AppPackage/Sources/GalleryFeature/GalleryReducer.swift` | `State`, `Action`, dependencies (L72–275) | Already has `@Presents public var toast: AppAlertState<Never>?`, `.ifLet(\.$toast, action: \.toast)`, and `@Dependency(\.hapticsClient) var hapticsClient`. Add `@Dependency(\.clipboardClient) var clipboardClient` and `case copyText(String)` on `Action`. `ClipboardClient` is already a target dependency of `GalleryFeature` (imported by `GalleryInfoReducer` and `TorrentsReducer`). |
| `AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift` | `uiReducer` (L156–198) | Add `case .copyText(let text):` matching `GalleryInfoReducer` and `TorrentsReducer`. |
| `AppPackage/Sources/GalleryFeature/GalleryView.swift` | `body` (L64) | Already attaches `.toast($store.scope(\.$toast, action: \.toast))`. |
| `AppPackage/Sources/ClipboardClient/ClipboardClient.swift` | `ClipboardClient.saveText` (L19) | Neutral cross-platform pasteboard client (`testValue` is `unimplemented`, `previewValue` is `noop`). |
| `AppPackage/Sources/AppComponents/AppAlertState.swift` | `copiedToClipboardSucceeded` (L234–236) | `.success(caption: .copiedToClipboard)` — auto-hiding bottom Liquid Glass capsule toast rendered by `AppPackage/Sources/SystemNotification/View+Toast.swift`. |

### 1.4 iPad Gallery Sheet Sizing (`DETAIL-06`, `D-10`–`D-17`)

| File | Symbol / Lines | Current Role & Phase 22 Change |
|---|---|---|
| `AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift` | `.sheet(item:)` (L56–62) | **App-level gallery sheet host** (both regular-window tab taps and deep-link/clipboard sheets). Renders `GallerySheetView(store: galleryStore).privacyMask()`. Pass `resizesForSearch: true` (and horizontal size class if needed; see §3.3). |
| `AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift` | `presentGalleryDetail` (L109–133), `handleGalleryLink` (L180–194) | Both initialize `GallerySheetReducer.State` with an empty `path`. |
| `AppPackage/Sources/GalleryFeature/GallerySheetView.swift` | `GallerySheetView` (L6–27) | Hosts `NavigationStack(path: $store.scope(\.path, action: \.path))` around `GalleryView` and `galleryDestination`. Add `resizesForSearch: Bool = false` and attach the new sizing bridge when enabled. |
| `AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift` | `GallerySheetReducer` (L6–86) | Owns `path = StackState<GalleryPath.State>()`. No reducer state change is required; `path.contains(where: { $0.is(\.gallerySearch) })` is the single source of truth for whether any search is in the stack (D-11). |
| `AppPackage/Sources/GalleryFeature/GalleryPath.swift` | `GalleryPath` (L10–16) | `.gallerySearch(GallerySearchReducer)` is the only search case. Other cases (`.gallery`, `.previews`, `.comments`, `.galleryInfo`) must not expand the sheet. |
| `AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift` | **New file** | Zero-size `#if os(iOS)` UIKit bridge calling `sheet.animateChanges { sheet.prefersPageSizing = ... }`, plus `#else` `EmptyView` twin. Path matches `.swiftlint.yml` `uikit_boundary` exclusion (`.*/Sources/[^/]+/(?:[^/]+/)*Platform/.*`). |
| `AppPackage/Sources/HomeFeature/HomeSheetView.swift` | L16, L39 | Uses `GallerySheetView(store:, showsCloseButton: true)` inside `HomePaneSheet`. **Must remain untouched** (D-15); default `resizesForSearch: false` guarantees no interaction with `HomePaneSheet`'s `preferredContentSize` layout. |
| `AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift` | Reference pattern | Existing `#if os(iOS)` `UIViewControllerRepresentable` + `#else` `EmptyView` bridge for sheet hosting. |

### 1.5 Tag Symbol Color Audit (`.planning/notes/2026-12-17-no-colors-in-tag-symbols.md`)

- **Current code applies custom per-tag colors.** In `AppPackage/Sources/AppComponents/TagCloudView.swift` (L89–93):
  ```swift
  private static func symbol(of myTag: MyTagHighlight) -> Text {
      let symbol = Text(Image(systemSymbol: myTag.kind.symbol))
      guard let color = myTag.color else { return symbol }
      return symbol.foregroundStyle(color.color)
  }
  ```
  `MyTagKind.symbol` maps `.flagged -> .tag`, `.watched -> .eye`, `.hidden -> .eyeSlash` (L128–134).
- All three chip render sites (`GalleryView+Subviews.swift:517`, `GalleryListComponents/Cells/GalleryDetailCell.swift:245`, `GalleryListComponents/Cells/GalleryThumbnailCell.swift:73`) share `TagCloudCell`. Removing the `.foregroundStyle(color.color)` branch makes every watched/hidden/tagged chip render its symbol in monochrome label ink (`textColor`, i.e. `.primary` in Gallery Detail).
- `SettingFeature/MyTags/MyTagRow.swift` uses a colored `Circle()` swatch dot, not an `eye`/`eye.slash`/`tag` symbol; leave it unchanged unless specified otherwise.
- `MyTagHighlight.color` in `AppModels/Tags/MyTags.swift` is covered by `AppPackage/Tests/AppModelsTests/MyTagsTests.swift` (model layer) — keep the model property intact and only drop the tint in `TagCloudCell.symbol(of:)` (updating its doc comment at L72–76).
- **Scope note:** This note (`promoted: false`) is outside `DETAIL-01`–`DETAIL-06` and `D-01`–`D-18`. Include it only if explicitly promoted into Phase 22; otherwise run it as a separate quick task so Phase 22 stays strictly scoped.

---

## 2. Existing Patterns & Helpers

### 2.1 Copy Action & Toast Pattern
`GalleryInfoReducer.swift:44–49` and `TorrentsReducer.swift:72–77` use the exact same snippet:
```swift
case .copyText(let text):
    state.toast = .copiedToClipboardSucceeded
    return .merge(
        .run(operation: { _ in clipboardClient.saveText(text) }),
        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
    )
```
`AppAlertState.copiedToClipboardSucceeded` reuses `copied_to_clipboard` in `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings` (L182–220), already translated in all six locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).

### 2.2 Tag Original Name (D-02)
Do **not** reuse `GalleryTag.Content.myTagsName` (`AppModels/Tags/MyTags.swift:330`), because it returns `"\(rawNamespace):\(text)"` unconditionally — for a temporary tag on Gallery Detail (`rawNamespace == "temp"`), that would yield `"temp:name"`.
- Add `GalleryTag.originalName(rawNamespace:text:)` (or `Content.originalName`):
  ```swift
  let tagNamespace = TagNamespace(rawValue: rawNamespace)
  return (tagNamespace == .temp || rawNamespace.isEmpty) ? text : "\(rawNamespace):\(text)"
  ```
- Keeps `myTagsName` untouched for My Tags API requests and highlight matching.

### 2.3 Tag Search Link & Live Site Verification (D-04)
Verified against live `e-hentai.org` gallery pages (no challenge encountered) and the repository parser fixture (`AppPackage/Sources/TestingSupport/Resources/Parser/Gallery/GalleryDetail.html:36`) on 2026-12-17:

| Case | Source | Observed `<a href>` on live gallery page |
|---|---|---|
| Namespace + space | Live gallery | `https://e-hentai.org/tag/female:sole+female` |
| Hyphen + space | Fixture & live | `https://e-hentai.org/tag/other:non-h+imageset`, `https://e-hentai.org/tag/parody:yu-gi-oh` |
| Dot in name | Live gallery | `https://e-hentai.org/tag/character:d.va` |
| Synonym suffix (`\|`) | Live gallery (`kimetsu no yaiba \| demon slayer`) | `https://e-hentai.org/tag/parody:kimetsu+no+yaiba` (matches `Parser+Detail.swift:200–202` stripping) |
| **Temporary tag** | Live gallery (`<td class="tc">temp:</td>`) | `https://e-hentai.org/tag/temp:dandypixelmoto` (**includes `temp:`**) |

**Character set & encoding findings:**
- Across 25,647 keys in the tag translation database, the only non-`[a-z0-9 ]` characters appearing in real E-Hentai tags are `-` and `.`.
- Live `/tag/` endpoint reflection (`f_search` input) confirmed server-side decoding for `/tag/temp:test+tag` (`temp:"test tag$"`), `/tag/female:big+breasts` (`female:"big breasts$"`), `/tag/artist:a%24b` (`artist:a$b$`), and `/tag/artist:a%27b` (`artist:a'b$`). No live gallery with `$` or non-ASCII characters in a tag name was present because the site restricts tags to ASCII `[a-z0-9 .-]+`.
- **Important discrepancy between D-02 and D-04 for temporary tags:** D-02 copies `dandypixelmoto` (no namespace), whereas the live gallery page's `href` (D-04) uses `temp:dandypixelmoto`. When building the URL, preserve `rawNamespace` (so `temp` stays `temp:`) and only omit the prefix when `rawNamespace.isEmpty`.
- **Encoding rule (PHP `urlencode` per segment, literal `:`):**
  1. Allowed unencoded characters: ASCII `A-Za-z0-9-_.` plus space (converted to `+` after encoding so any literal `+` becomes `%2B` first).
  2. Percent-encode `rawNamespace` and `text` separately with `A-Za-z0-9-_.` (replacing `%20` with `+`), then join with a literal `:` (never `%3A`), matching `https://<host>/tag/<encodedNamespace>:<encodedText>` (or `https://<host>/tag/<encodedText>` if `rawNamespace.isEmpty`).
  3. Build the URL via string `"\(host.url.absoluteString)tag/\(encoded)"` (since `Defaults.URL.ehentai` and `.exhentai` both include a trailing `/`) rather than `URL.appending(path:)`, which percent-encodes `:` and `+` inconsistently.
  4. `GalleryURLParser` (`AppPackage/Sources/AppTools/GalleryURLParser.swift`) stays unchanged; copied `/tag/` links do not reopen in EhPanda (D-04).

### 2.4 Shared Menu + Accessibility Actions Pattern
`CommentModerationButtons` (`AppPackage/Sources/GalleryFeature/Moderation/CommentModerationMenu.swift:141–171`) shows the repository convention:
- One view/builder serves `.contextMenu` and `.accessibilityActions`.
- Disabled items are shown dimmed in `.contextMenu`, and **omitted** in `.accessibilityActions`.
- `isReversed: Bool` declares accessibility actions in reverse order because SwiftUI hands `.accessibilityActions` to assistive technologies in reverse declaration order (verified in `HostedViewTests/CommentAccessibilityActionsTests.swift`).

### 2.5 Platform Bridge Pattern (Phase 21)
- `AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift` (`#if os(iOS)` `UIViewControllerRepresentable`, `#else` `EmptyView`).
- `AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift` (`UIViewRepresentable` with `isUserInteractionEnabled = false`, `registerForTraitChanges`, and `dismantleUIView`).
- Public declarations in shared modules must never name UIKit/AppKit types (`Scripts/lint/public_api_check.py`). Keep the bridge `internal` inside `GalleryFeature/Platform/`.

---

## 3. Risks & Edge Cases

### 3.1 Accessibility Action Ordering on `TagRow` and `HeaderSection`
- `TagRow.tagContentView` (`GalleryView+Subviews.swift:532–534`) currently calls `tagContextMenu` without reversing. Verify the resulting `accessibilityCustomActions` array order in `HostedViewTests` (`AccessibilityElements.read`) so existing actions keep their order and `Copy Original Name`, `Copy Translation`, `Copy Search Link` follow in order (UI-SPEC / D-06).
- A nested `Menu` inside `.accessibilityActions` is ignored by VoiceOver (Pitfall 22). The `Copy` submenu must only be emitted when rendering for `.contextMenu`; `.accessibilityActions` must emit flattened `Button`s using the three `accessibility.copy_*` keys.
- When `didLogin == false` and `translation?.detail == nil`, `Copy` is the only entry in the tag menu — guard the `Divider()` with `if hasLeadingItems` so no leading separator renders, and note that every tag now has a context menu (even signed-out tags without Detail).

### 3.2 Title & Translation Edge Cases
- **`galleryDetail == nil` / `.empty`:** `GalleryView.swift:92` passes `galleryDetail: store.galleryDetail ?? .empty` (`.revealed(store.galleryDetail != nil)` hides it while loading). Resolve `originalTitle = galleryDetail?.title ?? gallery.title` and `japaneseTitle = galleryDetail?.jpnTitle ?? gallery.jpnTitle` (checking `isEmpty` after `.trimmingCharacters(in: .whitespacesAndNewlines)`) so an empty string is never copied during a loading/transition frame.
- **Translation disabled state:** `TagRow` passes `translation = translateAction(content.rawNamespace + content.text).translation`. When translation is off in Settings, absent in the database, or unavailable for the locale, `translation` is `nil`. Check `translation?.displayValue` (and verify non-empty after trimming); when `nil`, render `Translation` with `.disabled(true)` in `.contextMenu` and omit it from `.accessibilityActions`.
- **Signed-out / tag-image / emoji display:** `TagCloudCell` computes `let title = showsImages ? text : text.emojisRipped` (L78). Confirm with the UI spec/D-03 whether `Copy Translation` copies `translation.displayValue` directly or `showsImages ? translation.displayValue : translation.displayValue.emojisRipped` ("the same text the chip shows, without markdown or images").
- **Long-press vs tap on title:** Placing `.contextMenu` directly on the existing `Button` preserves tap-to-expand and `.interactiveHover(.highlight, in: HoverTextButtonShape())` without adding a conflicting gesture recognizer.

### 3.3 iPad Sheet Sizing Bridge (`DETAIL-06`)
- **Size class inside a form sheet (critical):** On iPadOS, a `.formSheet` (580 × 660) can report `horizontalSizeClass == .compact` *inside* the presented sheet even when the host window is `.regular` (noted in `22-UI-SPEC.md` L32). Reading `@Environment(\.horizontalSizeClass)` inside `GallerySheetView` could therefore block growth on full-screen iPad! Check `sheet.presentingViewController.traitCollection.horizontalSizeClass == .regular` (or pass `TabBarView`'s `@Environment(\.horizontalSizeClass)` / `WindowSizeClasses`), and observe `UITraitHorizontalSizeClass` changes so Stage Manager / Split View / Slide Over resizes across the boundary update live (D-12).
- **Observing Back transition completion without `asyncAfter` (D-11):**
  - Do **not** replace `UINavigationController.delegate` (SwiftUI's `NavigationStack` owns it).
  - On grow (`false -> true`): call `sheet.animateChanges { sheet.prefersPageSizing = true }` immediately (runs alongside the push).
  - On shrink (`true -> false`): locate the sheet's `UINavigationController` (by traversing `sheetController`'s child hierarchy) and attach to `navigationController.transitionCoordinator?.animate(alongsideTransition: nil) { context in ... }`. Guard `!context.isCancelled && !self.wantsLarge` so cancelled interactive swipe-back gestures and rapid re-pushes never shrink the sheet.
  - **Timing risk:** In SwiftUI `NavigationStack`, `updateUIViewController` may fire on the same runloop tick *before* UIKit begins the pop transition (making `transitionCoordinator` temporarily `nil`). Verify on the iOS 27.2 simulator whether `transitionCoordinator` is non-nil during `updateUIViewController` for both Back button taps and interactive edge swipes; if it is `nil` synchronously, schedule on the current UIKit layout/commit phase (`CATransaction.setCompletionBlock` or `DispatchQueue.main.async` to inspect `transitionCoordinator`, still with zero fixed delay — never `asyncAfter`).
- **Platform & availability guards:** Use `#if os(iOS)` (not `#if canImport(UIKit)`), because visionOS imports UIKit and `UISheetPresentationController.prefersPageSizing` is iOS-only. Keep the `#else` `EmptyView` twin so `Build macOS` and `Build visionOS` stay green.
- **Duo / `HomePaneSheet` isolation (D-15):** Because `HomeSheetView` creates `GallerySheetView` with default `resizesForSearch: false`, the bridge is never inserted in `HomePaneSheet`.
- **Nested sheets & modals:** Presenting Archives, Torrents, Report Form, My Tag Editor, Tag Detail, or Reading cover from inside an expanded gallery sheet must not disturb `prefersPageSizing` (`path` still contains `.gallerySearch`).
- **Reduce Motion & privacy mask & RTL (D-17):** Verify on iPad simulator + device that `.privacyMask()` wraps the expanded sheet and tracks the resize, RTL shows no empty strip on either edge during Back, and Reduce Motion adds no custom app motion.
- **Escape hatch (D-16):** If flicker, an empty strip, lost scroll position, or a broken transition cannot be eliminated, **stop** and escalate Option B (full-screen search over the sheet with Back and Close) for a decision rather than switching automatically.

---

## 4. Localization Impact

- **Reused key:** `copied_to_clipboard` in `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings` (all 6 locales present; no edits).
- **New keys (9 total)** in `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings` (key names from `22-UI-SPEC.md`):
  - `copy.menu` — `"Copy"` (submenu title)
  - `copy.original_name` — `"Original Name"`
  - `copy.translation` — `"Translation"`
  - `copy.search_link` — `"Search Link"`
  - `copy.original_title` — `"Copy Original Title"` (reused for VoiceOver)
  - `copy.japanese_title` — `"Copy Japanese Title"` (reused for VoiceOver)
  - `accessibility.copy_original_name` — `"Copy Original Name"`
  - `accessibility.copy_translation` — `"Copy Translation"`
  - `accessibility.copy_search_link` — `"Copy Search Link"`
- **Shipped locales** (`knownRegions` minus `Base` in `EhPanda.xcodeproj/project.pbxproj:434–442`): `de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`.
- **Authoring & validation rules (D-18 & `Scripts/catalog/check_catalogs.py`):**
  - Every key must contain all 6 locales with `"state": "translated"` and non-empty values.
  - No em dashes (`—`) or middle dots (`·`).
  - No format specifiers or plurals are needed for these 9 keys.
  - Each non-English locale must be written natively for its screen (not translated from English) and reviewed independently without seeing the English (D-18).
  - Run `python3 Scripts/catalog/check_catalogs.py` after editing.
- **SF Symbols (SFSafeSymbols 7.0.0):** `.documentOnDocument` (not deprecated `.docOnDoc`), `.textformat`, `.characterBubble` (not restricted `.translate`), `.link`.

---

## 5. Test & Snapshot Strategy

### 5.1 Unit & Reducer Tests (Swift Testing, parallel by default)
- **`AppPackage/Tests/AppModelsTests/`** (sibling to `FilterSearchURLTests.swift` / `GalleryTitleTests.swift`):
  - `GalleryTag.originalName`: standard namespace, space in name, `.temp` namespace (returns bare name), empty `rawNamespace`.
  - `URLUtil.tagPage` across both `GalleryHost.allCases`: namespace + space (`+`), literal `:` separator, hyphen/dot preserved, `.temp` keeps `temp:` prefix, empty `rawNamespace` omits prefix, literal `+` encoded as `%2B` (not space), `$` -> `%24`, `'` -> `%27`, `%` -> `%25`, non-ASCII UTF-8 percent-encoded uppercase.
- **`AppPackage/Tests/GalleryFeatureTests/`** (pattern from `GalleryMyTagsTests.swift`, `@Suite(.isolatedAppStorage)`):
  - `GalleryReducer` `.copyText`: records saved string via mocked `clipboardClient.saveText`, sets `state.toast == .copiedToClipboardSucceeded`, and fires `hapticsClient.generateNotificationFeedback(.success)`.
  - `GallerySheetReducer` / `GalleryPath` search-presence predicate (if extracted as a computed property, e.g. `GallerySheetReducer.State.containsSearch`): empty -> `false`; `.comments`/`.previews`/`.galleryInfo` -> `false`; `.gallerySearch` -> `true`; `.gallerySearch` -> `.gallery` -> `.gallerySearch` -> `true`; popping inner search -> `true`; popping last search -> `false`.

### 5.2 Hosted View & Accessibility Tests
- **`AppPackage/Tests/HostedViewTests/`** (pattern from `CommentAccessibilityActionsTests.swift`, `@Suite(.accessibilityRuntime)`):
  - `TagRow` accessibility actions: with translation (signed in and signed out) includes `Copy Original Name`, `Copy Translation`, `Copy Search Link` in order after existing actions; without translation omits `Copy Translation`; signed out without Detail still exposes the Copy actions.
  - `HeaderSection` accessibility actions: with Japanese title exposes both `Copy Original Title` and `Copy Japanese Title`; with `nil` or whitespace-only Japanese title omits `Copy Japanese Title`.
  - Update existing `HeaderSection(...)` constructor calls in `HeaderSectionActionSpacingTests.swift:29` and `HeaderSectionDownloadLabelTests.swift:24`.

### 5.3 UI Tests & Manual Device Checks
- **`EhPandaUITests/`** (pattern from `CommentModerationUITests.swift` for long-press menu):
  - Add iPad UI test registered in `UITests-iPad.xctestplan`: open gallery sheet on iPad, assert initial form-sheet frame, tap a tag to push `GallerySearchView`, assert sheet expands to larger page frame, push a nested gallery and assert it stays large, pop back to root gallery and assert it returns to the form-sheet frame; also test deep-link sheet if covered by fixture.
- **Manual checks on iPad simulator + physical iPad device (D-17, ROADMAP):**
  - Regular landscape & portrait, rotation mid-search, Stage Manager / Split View / Slide Over window resize across the regular/compact boundary.
  - RTL locale (verify no empty strip on either edge on Back).
  - Interactive swipe-back (completed and cancelled).
  - Reduce Motion enabled.
  - VoiceOver focus stays on search screen after grow and lands on gallery after Back; no spurious announcement.
  - Privacy mask covers the sheet before, during, and after resize.
  - Deep-link gallery sheet behaves identically; Duo `HomePaneSheet` keeps its own sizing.

### 5.4 Visual Snapshots & Lint Gates
- **Snapshot suite:** `AppPackage/Tests/VisualSnapshotTests/Snapshots/GalleryViewSnapshot.swift` (`gallery-detail-loaded`, etc.) and `GallerySheetViewSnapshot.swift` (`gallery-detail-sheet`), indexed in `AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json`.
  - Default resting views should be pixel-identical (no new visible chrome unless tag-symbol monochrome tint is also changed).
  - Per `AGENTS.md`, run one advisory report (`Scripts/visual/snapshot_advisory.py`) over the `gallery-detail` screen group during phase verification and link it in the verification record.
  - If new menu/expanded-sheet snapshot scenarios are added after the design update, keep them aligned with the updated design snapshot version id.
- **Lint & multi-platform checks:**
  - `python3 Scripts/catalog/check_catalogs.py`
  - `python3 Scripts/lint/lint_check.py` (includes SwiftLint `uikit_boundary`)
  - `python3 Scripts/lint/public_api_check.py`
  - `Build macOS` and `Build visionOS` (via `Scripts/lint/platform_build_check.py` or workspace build commands).

---

## 6. Plan Breakdown Recommendation

Three small, focused plans (with a clean wave split once the design gate clears):

| Plan | Wave | Scope | Key Files |
|---|---|---|---|
| **22-01: Copy Model, URL Builder & Reducer** | 1 | `GalleryTag.originalName`, `URLUtil.tagPage` (D-02, D-04), `GalleryReducer.copyText` + `clipboardClient` dependency (D-05, D-09), unit & reducer tests. *(Zero UI; fully unblocked by design snapshot.)* | `GalleryState.swift`, `URLUtil.swift`, `GalleryReducer.swift`, `GalleryReducer+Actions.swift`, `AppModelsTests`, `GalleryFeatureTests` |
| **22-02: Tag Copy Submenu, Title Copy Menu & Strings** | 2 *(after design gate)* | `TagRow` shared builder (submenu + flattened VoiceOver actions, leading-divider guard), `HeaderSection` title context menu + VoiceOver actions, `GalleryView` wiring, 9 native localized keys across 6 locales + independent review (D-18), `HostedViewTests`. | `GalleryView.swift`, `GalleryView+Subviews.swift`, `GalleryView+HeaderSection.swift`, `GalleryFeature/Resources/Localizable.xcstrings`, `HostedViewTests` |
| **22-03: iPad Gallery Sheet Sizing Bridge & Verification** | 2 *(after design gate, parallel with 22-02)* | `GallerySheetSizingBridge` (`Platform/` `#if os(iOS)` + `#else` twin), `GallerySheetView` `resizesForSearch` flag, `TabBarView` opt-in (`HomeSheetView` untouched), `GalleryPath` search-presence tests, `UITests-iPad` test, simulator + device D-17 checklist, advisory snapshot report & cross-platform build checks. | `GalleryFeature/Platform/GallerySheetSizingBridge.swift`, `GallerySheetView.swift`, `TabBarView.swift`, `GalleryFeatureTests`, `EhPandaUITests`, `UITests-iPad.xctestplan` |

*(Optional: if `.planning/notes/2026-12-17-no-colors-in-tag-symbols.md` is promoted, handle `TagCloudView.swift:89–93` as a separate tiny quick task or standalone task so its visual impact on `TagCloudCell` callers is isolated from `DETAIL-01`–`DETAIL-06`.)*

---

## 7. Design Gate Items

From `22-UI-SPEC.md` (`status: blocked`, snapshot `1796711602-1b7f`):

**Fully determined by `22-CONTEXT.md` (D-01–D-18):**
- Copy submenu item count (3) and order (original name, translation, search link); no Search/Block/Hide/header (D-01).
- Exact copied payloads: `namespace:name` (bare name for `temp`), chip translation (disabled when absent, no lazy load), host-aware `/tag/` URL with `temp:` preserved and PHP-style `+` encoding (D-02–D-04).
- `ClipboardClient.saveText` + `.copiedToClipboardSucceeded` toast + success haptic via `GalleryReducer.copyText` (D-05, D-09).
- Title menu: 2 plain items (no submenu), full `title` (never `trimmedTitle`), `jpnTitle` disabled when nil/blank after trimming, tap still expands/collapses (D-07–D-08).
- Flattened full-name VoiceOver actions, disabled items omitted, one builder (D-06, D-09).
- iPad sheet Option A via `prefersPageSizing` bridge in `Platform/`, driven by `path` containing `.gallerySearch`, grow on push, shrink after Back ends (no `asyncAfter`), regular size class gate, `HomePaneSheet` excluded, Option B escalation rule (D-10–D-17).
- 6-locale native authoring + independent review, no em dash (D-18).

**Still gated on updated design snapshot before UI plans execute:**
1. **Tag menu with Copy** — closed/open Copy submenu board, disabled Translation state, and signed-out tag without Detail (now always has a menu; confirm submenu placement last behind a divider and short vs full item labels).
2. **Title menu** — board/behavior line for long-press on title with two plain items and disabled Japanese title state.
3. **iPad sheet at page size** — board showing the gallery sheet expanded to page size with Detail Search pushed inside it, plus grow/shrink behavior (including whether a sheet presented with a search already in its path opens large without a jump).
4. **Pointer, keyboard & Voice Control** — confirm secondary click, unchanged hover, no new keyboard shortcuts/menu-bar commands, and whether short submenu labels (e.g. `"Translation"`) are acceptable for Voice Control.
5. **macOS note & symbols** — confirm `document.on.document`, `textformat`, `character.bubble`, `link` (or no symbols on the 3 child items), and that both copy menus apply as ordinary context menus on macOS while sheet resizing does not.
