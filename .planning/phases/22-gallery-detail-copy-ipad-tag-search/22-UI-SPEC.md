---
phase: 22
slug: gallery-detail-copy-ipad-tag-search
status: approved
design_snapshot: "1796711602-1b7f"
design_coverage: full
shadcn_initialized: false
preset: none
created: 2026-12-15
updated: 2026-12-17
---

# Phase 22 - UI Design Contract

> Interaction and copy contract for DETAIL-01 to DETAIL-06: the tag Copy menu, the two title copy items, the
> reused "Copied to Clipboard" toast, the VoiceOver actions, and the iPad gallery sheet that grows while a tag
> search is in its path. Decisions D-01 to D-18 of `22-CONTEXT.md` are locked and aligned with the design surface
> `app/` in `../ehpanda-design`.

---

## Design coverage (snapshot `1796711602-1b7f`, surface `app/`)

Read in `../ehpanda-design`:
- **Section 13 (Gallery Detail):** `app/behavior/13-gallery-detail.md`, boards `GalleryDetail-iPhone`,
  `GalleryDetail-iPad`, `GalleryDetail-TagMenu-iPhone`, `GalleryDetail-TagMenu-Copy-iPhone`,
  `GalleryDetail-TitleMenu-iPhone`, `GalleryDetail-CopyMenu-States`, `HeaderSection`, `ContextMenu`, `Menu`.
- **Section 14 (Gallery Pages):** `app/behavior/14-gallery-pages.md`, board `DetailSearch-Grid-iPad`.
- **Section 20 (App-wide):** `app/behavior/20-app-wide.md`, board `Toast-States`.
- **Reference docs:** `app/README.md`, `app/kit-mapping.md`, `app/STATUS.md`.

Coverage summary:
1. **Tag menu with Copy (`GalleryDetail-TagMenu-iPhone`, `GalleryDetail-TagMenu-Copy-iPhone`,
   `GalleryDetail-CopyMenu-States`).**
   - When preceding items exist (`Detail` and/or signed-in vote/My Tags items), a divider separates a trailing
     `Copy` (`document.on.document`) submenu with three rows in fixed order: `Original Name` (`textformat`),
     `Translation` (`character.bubble`), and `Search Link` (`link`).
   - `Translation` is dimmed (system disabled row, never hidden) unless the chip currently shows a translation.
   - **Flat top-level fallback when Copy is the only entry:** when signed out and the tag has no translation
     detail, there is no submenu and no leading divider; the three copy rows sit directly at the top level with
     their full names (`Copy Original Name`, `Copy Translation` dimmed by the same rule, `Copy Search Link`) and
     the same three symbols (`textformat`, `character.bubble`, `link`).
2. **Title menu (`GalleryDetail-TitleMenu-iPhone`, `GalleryDetail-CopyMenu-States`).**
   - A long press (or secondary click) on the gallery title, collapsed or expanded, opens a context menu with two
     plain rows, no submenu, both using `document.on.document`: `Copy Original Title` and `Copy Japanese Title`.
   - `Copy Japanese Title` is dimmed (system disabled row, never hidden) when the gallery has no Japanese title
     or it is blank after trimming.
   - The lifted preview is the title as currently shown, in `HoverTextButtonShape` (`#if !os(macOS)`
     `.contentShape(.contextMenuPreview, HoverTextButtonShape())`). Tap still expands and collapses the title.
3. **iPad sheet at page size (`DetailSearch-Grid-iPad`, `behavior/13-gallery-detail.md`,
   `behavior/14-gallery-pages.md`).**
   - While any Detail Search is in the app-level gallery sheet's stack (pushed from a tag, uploader, or Find
     Similar), the sheet uses the system large page size (936 pt wide in 1210 × 834 landscape, from 32 pt below
     the top to the bottom; 4 grid columns at Large with 180 pt minimum cell width).
   - Dynamic Type on `DetailSearch-Grid-iPad` at accessibility sizes (AX1–AX5): inline category badge below
     stats, vertically stacked stats, 10 pt vertical gap between text column groups, 2-line title box, and pinned
     navigation bar above the scrolling grid.
   - Grows with the push, stays large across nested pushes (`search -> gallery -> search`), shrinks only after
     the Back transition removing the last search finishes (never on a timer), opens large without visible grow
     if presented with a search already in the stack, and keeps scroll position, rotation, and swipe-down close.
4. **Pointer, keyboard, VoiceOver, Voice Control, macOS and visionOS.**
   - Pointer: hover on tag chips and title is unchanged and follows live input. Secondary click opens the same
     context menu at the pointer. No drag. Sheet resizing adds no hover effect, pointer style, secondary-click
     menu, or drag.
   - Keyboard: no new keyboard shortcut and no menu-bar command. With Full Keyboard Access, focus reaches the
     title and each chip and opens the context menu through the system command. Focus order and default/cancel
     actions in the sheet remain the system's.
   - VoiceOver: one builder drives both `.contextMenu` and `.accessibilityActions`. Flattened full-name actions
     appear after existing actions; disabled rows are omitted from `.accessibilityActions`.
   - Voice Control: rows are spoken by their visible names (`Original Name`, `Translation`, `Search Link` are
     distinct inside the open submenu, requiring no extra input labels).
   - macOS and visionOS: both copy menus work as ordinary context menus; the iPad sheet sizing rule does not
     apply (tag search pushes in the content column / window).

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none (native SwiftUI) |
| Preset | not applicable |
| Component library | SwiftUI system `.contextMenu`, `Menu` submenu inside it, `Button`, `.accessibilityActions`; existing `.toast` |
| Icon library | SF Symbols through SFSafeSymbols 7.0.0 (`Label(_:systemSymbol:)`) |
| Font, spacing, colour | System menus, existing toast (`Toast-States`), existing `HeaderSection`, `TagRow`, and `GalleryThumbnailCell` |

## Component Inventory

| Component | Where | Use in this phase |
|-----------|-------|-------------------|
| `tagContextMenu` builder | `GalleryFeature/GalleryView+Subviews.swift` | Gains Copy submenu (or flat full-name rows when Copy is the only entry) and flattened VoiceOver actions from one builder |
| Title `Button` with `HoverTextButtonShape` | `GalleryFeature/GalleryView+HeaderSection.swift` | Gains two-item context menu, `.contentShape(.contextMenuPreview, HoverTextButtonShape())`, and VoiceOver actions; tap and hover unchanged |
| `.toast` and `AppAlertState.copiedToClipboardSucceeded` | `AppComponents`, `GalleryFeature/GalleryView.swift` | Reused unchanged (`AppComponents::copied_to_clipboard`) |
| `GallerySheetView` | `GalleryFeature/GallerySheetView.swift` | Gains `resizesForSearch: Bool = false`; attaches sizing bridge only when enabled |
| `GallerySheetSizingBridge` | `GalleryFeature/Platform/GallerySheetSizingBridge.swift` | Invisible `#if os(iOS)` UIKit bridge with `#else` `EmptyView` twin (D-14) |

No new visible component.

---

## Copywriting Contract

Nine new keys in `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings` (`extractionState: "manual"`,
all six shipped locales `de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant` with `state: "translated"`). Existing
`AppComponents::copied_to_clipboard` is reused unchanged. Zero em dashes, en dashes, or middle dots.

### Approved Strings (All 6 Locales)

| Key | `en` | `de` | `ja` | `ko` | `zh-Hans` | `zh-Hant` |
|-----|------|------|------|------|-----------|-----------|
| `copy.menu` | Copy | Kopieren | コピー | 복사 | 复制 | 複製 |
| `copy.original_name` | Original Name | Original-Tag | 元のタグ | 원본 태그 | 原始标签 | 原始標籤 |
| `copy.translation` | Translation | Übersetzung | 翻訳テキスト | 번역 텍스트 | 译文 | 譯文 |
| `copy.search_link` | Search Link | Suchlink | 検索リンク | 검색 링크 | 搜索链接 | 搜尋連結 |
| `copy.original_title` | Copy Original Title | Titel kopieren | タイトルをコピー | 제목 복사 | 复制标题 | 複製標題 |
| `copy.japanese_title` | Copy Japanese Title | Japanischen Titel kopieren | 日本語タイトルをコピー | 일본어 제목 복사 | 复制日文标题 | 複製日文標題 |
| `accessibility.copy_original_name` | Copy Original Name | Original-Tag kopieren | 元のタグをコピー | 원본 태그 복사 | 复制原始标签 | 複製原始標籤 |
| `accessibility.copy_translation` | Copy Translation | Übersetzung kopieren | 翻訳テキストをコピー | 번역 텍스트 복사 | 复制译文 | 複製譯文 |
| `accessibility.copy_search_link` | Copy Search Link | Suchlink kopieren | 検索リンクをコピー | 검색 링크 복사 | 复制搜索链接 | 複製搜尋連結 |

### Symbols (SFSafeSymbols 7.0.0)

| Element | Key | Symbol |
|---------|-----|--------|
| Tag submenu title | `copy.menu` | `.documentOnDocument` (`document.on.document`) |
| Tag item 1 (submenu / flat) | `copy.original_name` / `accessibility.copy_original_name` | `.textformat` (`textformat`) |
| Tag item 2 (submenu / flat) | `copy.translation` / `accessibility.copy_translation` | `.characterBubble` (`character.bubble`) |
| Tag item 3 (submenu / flat) | `copy.search_link` / `accessibility.copy_search_link` | `.link` (`link`) |
| Title item 1 | `copy.original_title` | `.documentOnDocument` (`document.on.document`) |
| Title item 2 | `copy.japanese_title` | `.documentOnDocument` (`document.on.document`) |

All symbols use system menu defaults with no color, size, or weight override. Never use deprecated `.docOnDoc` or
Apple-restricted `.translate`.

---

## Interaction Contract

### Tag menu (DETAIL-01, DETAIL-02, DETAIL-03)

- A long press (or secondary click) on a tag chip opens the menu. A tap still runs the tag search.
- Existing items keep their text, symbol, order, and conditions: Detail (`richtext.page`), Vote Up / Vote Down or
  Withdraw Vote (signed in), then a divider and My Tags items (signed in, tag set selected).
- When any preceding item exists (`translation?.detail != nil || didLogin`), a `Divider()` precedes the `Copy`
  `Menu` submenu containing `Original Name`, `Translation`, and `Search Link` in fixed order.
- When no preceding item exists (signed out and `translation?.detail == nil`), there is no submenu and no leading
  divider: `Copy Original Name`, `Copy Translation`, and `Copy Search Link` appear directly at the top level with
  the same symbols.
- Payloads:
  - Original name: `namespace:name` (bare `name` for `temp` or empty namespace; D-02).
  - Translation: plain text shown on the chip (markdown/images stripped, emoji stripped when `showsImages == false`;
    D-03). Disabled (dimmed, never hidden) when no translation is shown on the chip; never loads translations when
    turned off.
  - Search link: active host tag page `https://<host>/tag/<encoded>` with literal `:` and PHP `+`-for-space
    encoding, preserving `temp:` per the site's gallery page `href` (D-04).
- Every copy saves via `ClipboardClient.saveText`, shows the "Copied to Clipboard" success toast, and plays the
  success haptic (D-05).
- VoiceOver actions (from the same builder): existing actions in menu order, followed by flattened full-name copy
  actions (`Copy Original Name`, `Copy Translation`, `Copy Search Link`), omitting `Copy Translation` when
  disabled.

### Title menu (DETAIL-03, DETAIL-04, DETAIL-05)

- A long press (or secondary click) on the title opens a menu with two plain items (no submenu):
  `Copy Original Title` and `Copy Japanese Title`.
- Tap still expands and collapses the title; `.interactiveHover(.highlight, in: HoverTextButtonShape())` stays
  unchanged; lifted preview uses `HoverTextButtonShape` on non-macOS platforms.
- `Copy Original Title` copies the full site title (`galleryDetail.title`, falling back to `gallery.title` before
  load completes; never `trimmedTitle`, independent of `displayJapaneseTitle`).
- `Copy Japanese Title` copies `jpnTitle` and is dimmed/disabled (never hidden) when missing or blank after
  trimming whitespace and newlines (D-08).
- Same clipboard, toast, and haptic path (D-09). VoiceOver exposes `Copy Original Title` then
  `Copy Japanese Title`, omitting `Copy Japanese Title` when disabled.

### iPad sheet (DETAIL-06) - observable acceptance

Applies only to the app-level gallery sheet (`TabBarView` -> `GallerySheetView`) when the presenting window has a
regular horizontal size class.

1. **Grow:** Pushing a Detail Search (`GalleryPath.gallerySearch`) grows the sheet to the system large page size
   during the push, with no jump, flicker, or reload.
2. **Large size:** System page sheet size (`prefersPageSizing = true`; ~936 pt wide in 1210 × 834 landscape, 4
   grid columns at Large; D-13).
3. **Stay:** Stays large while any `.gallerySearch` remains in `path` (`search -> gallery -> search` does not
   shrink or flicker). Gallery Info, Previews, and Comments pushed without a search keep the form size.
4. **Shrink:** Returns to form size only after the Back transition removing the last `.gallerySearch` finishes,
   never on a fixed delay or `asyncAfter`. Cancelled interactive edge-swipe back does not shrink. Zero empty
   strip on either edge in LTR or RTL.
5. **Initial search state:** A sheet presented with a search already in `path` opens at page size with no visible
   grow animation.
6. **State and close unchanged:** Scroll position, rotation, navigation state, swipe-down dismissal, Back button,
   and edge swipe all stay intact; no Close button is added from a tab.
7. **Size class:** Gated on the presenting/host horizontal size class being `.regular` (not device idiom) and
   reacts live when Split View, Slide Over, or Stage Manager crosses the compact/regular boundary.
8. **Two-pane Home:** `HomePaneSheet` (`HomeSheetView`) keeps `resizesForSearch: false` and is untouched (D-15).
9. **Dynamic Type (AX1–AX5):** Inside `DetailSearch-Grid-iPad`, `GalleryThumbnailCell` keeps inline category badge
   below stats, vertically stacked stats, 10 pt text-column gap, and 2-line title box, while the navigation bar
   stays pinned above the scrolling grid.
10. **Escalation (D-16):** If smooth resizing cannot be achieved without flicker, empty strip, lost scroll
    position, or broken transitions, stop and escalate Option B (full-screen search over the card with Back and
    Close) for an owner decision rather than implementing it unasked.

---

## Checker Sign-Off

- [x] Design boards and behavior files cover gaps 1 to 5 (`behavior/13-gallery-detail.md`,
      `behavior/14-gallery-pages.md`, `behavior/20-app-wide.md`, `GalleryDetail-TagMenu-iPhone`,
      `GalleryDetail-TagMenu-Copy-iPhone`, `GalleryDetail-TitleMenu-iPhone`, `GalleryDetail-CopyMenu-States`,
      `DetailSearch-Grid-iPad`)
- [x] Copywriting approved across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`)
- [x] Interaction contract matches the approved design

**Approval:** approved
