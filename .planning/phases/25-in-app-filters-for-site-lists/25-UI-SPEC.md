---
phase: 25
slug: in-app-filters-for-site-lists
status: approved
design_file: "../ehpanda-design/app/ehpanda-app.pen"
design_updated: "2026-12-20"
design_state: "Complete (Phase 22, Phase 23, Phase 24 Favorites Actions, Phase 25 Filter Rules, and live textSize updates)"
design_revision_marker: "app/STATUS.md Sections row 02 lists Home-FilteredEmpty-iPhone and Home-FilteredEmpty-iPad; Open work has 'Home at accessibility sizes: code to follow' and 'Nested iPad sheet geometry'"
design_coverage: covered
platforms: "iOS, iPadOS"
shadcn_initialized: false
preset: none
created: 2026-12-20
updated: 2026-12-20
revision: 3
---

# Phase 25 - UI Design Contract

> Design index and interaction, pointer, keyboard and accessibility contract for Phase 25 In-App Filters for Site Lists (`FILTER-01` to `FILTER-12`), plus the Home accessibility-size fixes that the design records as "code to follow" on the same Home views.
>
> This document is an index into the primary `.pen` design, not a second design. It carries no design token values (no raw colors or point measurements): read tokens, sizing and visual styling from `../ehpanda-design/app/ehpanda-app.pen` via `pen-mcp`, `../ehpanda-design/app/README.md`, `../ehpanda-design/app/kit-mapping.md`, the cited behavior lines, and the existing SwiftUI components in `AppPackage/Sources/`. Every user-facing string below is quoted from a board, a behavior line or the approved 6-locale string pack; none is authored here.
>
> **Coverage.** The primary design at the revision below covers every UI-facing requirement and every state this phase builds, on iPhone and iPad. The two gaps that blocked revision 1 (Uploader helper copy, Home filtered-empty) are now drawn and written. The few lines the behavior files still leave unstated are listed in [Residual Unstated Lines](#residual-unstated-lines) with the precedent each follows; none is a missing board, state or copy string. Per `AGENTS.local.md` UI Work, a gap found later, while building, stops that point only and goes to the owner; work that does not depend on it goes on.

---

## Design Index (Primary `.pen` Design)

Recorded from the **Primary design (.pen)** table in `../ehpanda-design/app/STATUS.md`:

| Field | Value |
| --- | --- |
| Primary design file | `../ehpanda-design/app/ehpanda-app.pen` |
| Updated | `2026-12-20` |
| Revision note (State) | `Complete (Phase 22, Phase 23, Phase 24 Favorites Actions, Phase 25 Filter Rules, and live textSize updates)` |
| Revision marker | The Updated date and State did not change between the first Phase 25 design pass and the gap-filling pass, both on 2026-12-20. Build from the revision whose `app/STATUS.md` lists `Home-FilteredEmpty-iPhone` and `Home-FilteredEmpty-iPad` in Sections row 02, `FilterRules-iPad` and `FilterRules-Editor-iPad` in row 19, and the Open work entries "Home at accessibility sizes: code to follow" and "Nested iPad sheet geometry". A design without these is the superseded pass. |
| Reference docs | `../ehpanda-design/app/STATUS.md`, `../ehpanda-design/app/README.md` (component table), `../ehpanda-design/app/kit-mapping.md` |
| How the boards were read | Board names, layer structure and text were read from the saved `.pen` file read-only (no `pen-mcp` session, no exports). The executor reads the boards through `pen-mcp` and exports them in Light and Dark and at Large, AX3 and AX5 on the live `textSize` axis before building, and inspects every export. |

### Upstream Sources and Their Status

| Source | Status for this spec |
| --- | --- |
| `.planning/REQUIREMENTS.md` | Authoritative. `FILTER-08` and `FILTER-10` were reworded on 2026-12-20 (see [Requirement Wording](#requirement-wording-filter-08-and-filter-10)). |
| `25-CONTEXT.md` | Does not exist. The locked product decisions live in `25-RESEARCH.md` §6 and in the requirements. |
| `25-RESEARCH.md` | **Predates this design.** Its frontmatter still says `design_updated: 2026-12-19` and `design_gate: blocked-ui-spec`, and its open decision 1 still asks for macOS and visionOS boards. Its technical findings (storage option C, `@Shared(.siteFilterRules)`, the §5.2 pagination decision table, the §5.4 Home edge cases, the §3.2 tag canonicalization) stand. Where it and the design differ on anything visible, the design wins; the macOS and visionOS part of open decision 1 is out of scope for this phase (see Platform Scope). |
| Design brief with addenda (rulings on two rounds of gap lists, the gap-pass answers, and the Home accessibility-size rules added after the owner's review) | Approved. Already folded into the behavior files and boards at the revision above; cited here only where a behavior file is silent. |
| 6-locale string pack `phase-25-filters-strings.json` (36 keys, 216 strings, `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`, plus reused existing keys) | Approved and final. It is the source for every new catalog entry; the boards carry English only by design. Keys and English are quoted in the [Copywriting Contract](#copywriting-contract). |

### Platform Scope

- **Built in this phase:** iOS and iPadOS only.
- **Not built in this phase:** the macOS and visionOS proposal boards and lines that mention Filter Rules or the Home filtered-empty view (`FilterRules-Mac`, `Settings-Account-Mac`, `Settings-Vision`, `SettingsPages-Vision`, the macOS and visionOS lines of `02-home.md` and `19-settings-pages.md`) belong to the future macOS and visionOS phases and their own design-review checkpoint. Phase 25 adds no macOS or visionOS UI; it only keeps shared code compiling (`Build macOS` and `Build visionOS` checks, `Scripts/lint/platform_build_check.py`) with no UIKit or AppKit in shared modules.

### New Phase 25 Boards and Components

| Section | Board / Component | Scope |
| --- | --- | --- |
| Components | `FilterRuleRow`, `FilterRuleRow-Spec` | Stacked value-over-kind rule row, Light and Dark, including a long title keyword specimen that wraps |
| Components | `FetchMoreFooter-Spec` (extended) | Adds the `FetchMoreFooter (skip-capped)` specimen beside loading and failed, Light and Dark |
| Components | `MiscGridSection` (new component row) | Home's More section at accessibility sizes: cards grow with their text, share the tallest card's height, and each card's symbol moves above its title |
| 02. Home | `Home-FilteredEmpty-iPhone` | Home filtered-empty view at the top of the scroll content, no button, More cards below, toolbar Reload |
| 02. Home | `Home-FilteredEmpty-iPad` | The same on iPad |
| 03. Front Page | `FrontPage-States` | Shared filtered-empty first page: Skip-Capped (Load More) and End of List (Reload), on iPhone and on iPad |
| 19. Settings Pages | `FilterRules-iPhone` | Filter Rules page with four rules (one of each kind) and the section footer |
| 19. Settings Pages | `FilterRules-Empty-iPhone` | Empty Filter Rules page |
| 19. Settings Pages | `FilterRules-ContextMenu-iPhone` | Rule row lifted with the Edit / Delete context menu |
| 19. Settings Pages | `FilterRules-Add-iPhone` | New Rule sheet, Tag kind, with local tag suggestions |
| 19. Settings Pages | `FilterRules-Edit-iPhone` | Edit Rule sheet, Title Keyword kind, with Delete Rule |
| 19. Settings Pages | `FilterRules-Editor-States` | Five cells, left to right: Namespace Picker, Uploader Helper, Malformed Tag Error, Unknown Namespace Error, Duplicate Rule Error (each with its accessibility-size layout on the live `textSize` axis) |
| 19. Settings Pages | `FilterRules-iPad` | The rules page pushed inside the Settings modal form sheet, `.large` title |
| 19. Settings Pages | `FilterRules-Editor-iPad` | New Rule as a stacked form sheet over the receding Settings sheet, Tag kind with suggestions |

### Updated Existing Boards

| Section | Board | Change |
| --- | --- | --- |
| 18. Settings | `Account-iPhone` | Filter Rules row directly below Blocked Users in the same section, count `4` |
| 18. Settings | `Account-SignedOut-iPhone` | Filter Rules row directly below Blocked Users, count `0`, visible signed out |
| 02. Home | `Home-iPhone`, `Home-iPad` | Hold at AX3 and AX5: `SubSection` header by fit, two-line carousel titles, iPhone card stats under the cover when they do not fit beside it, iPad carousel card inside the app |
| 02. Home | `Home-Sections-States` | Toplists (iPhone, iPad) and More (iPhone, iPad) at accessibility sizes: two-line ranking titles, the iPad rich cell's stacked text column, top-aligned grid rows, More cards with the symbol above the title |
| Components | `SubSection`, `GalleryRankingCell`, `GalleryCardCell`, `HomeFrontPageCell`, `RatingView` usage | Accessibility-size rules in the `app/README.md` component table (see [Section 8](#8-home-at-accessibility-sizes-code-to-follow)) |

### Affected Sections and Behavior Files

| Section | Behavior File | Boards Built From | Code Area |
| --- | --- | --- | --- |
| 02. Home | `../ehpanda-design/app/behavior/02-home.md` (top list, "Home-iPhone, Home-iPad", "Home-FilteredEmpty-iPhone, Home-FilteredEmpty-iPad", "Home-Sections-States") | `Home-iPhone`, `Home-iPad` (section omission, live re-filtering, header and carousel at accessibility sizes), `Home-FilteredEmpty-iPhone`, `Home-FilteredEmpty-iPad` (Home filtered-empty), `Home-Sections-States` (Toplists and More only, including their accessibility-size layouts) | `AppPackage/Sources/HomeFeature/` (`HomeSectionsView.swift`, `HomeView+Sections.swift`, `HomeGalleryInformation.swift`, `GalleryCardCell.swift`, `GalleryRankingCell.swift`, `HomeReducer`), `AppPackage/Sources/AppComponents/SubSection.swift` |
| 03. Front Page | `../ehpanda-design/app/behavior/03-front-page.md` (canonical "Every gallery list" rules) | `FrontPage-States`, `FetchMoreFooter-Spec`, existing Front Page boards | `AppPackage/Sources/GalleryListComponents/GalleryList.swift`, `GalleryAnchoredList.swift`, `AppPackage/Sources/AppComponents/StateViews.swift`, `AppPackage/Sources/HomeFeature/FrontPage/` |
| 04. Popular | `../ehpanda-design/app/behavior/04-popular.md` | `Popular-iPhone`, `Popular-Grid-iPhone`, `Popular-iPad`, `Popular-Grid-iPad` | `AppPackage/Sources/HomeFeature/Popular/` |
| 05. Watched | `../ehpanda-design/app/behavior/05-watched.md` | Existing Watched boards (delegates to 03) | `AppPackage/Sources/HomeFeature/Watched/` |
| 06. Toplists | `../ehpanda-design/app/behavior/06-toplists.md` | Existing Toplists boards (delegates to 03, per period) | `AppPackage/Sources/HomeFeature/Toplists/` |
| 11. Search | `../ehpanda-design/app/behavior/11-search.md` | Existing Search Results boards (delegates to 03) | `AppPackage/Sources/SearchFeature/` |
| 12. Quick Search | `../ehpanda-design/app/behavior/12-quick-search.md` | Existing Filters boards (no UI change) | `AppPackage/Sources/FiltersFeature/` (unchanged UI) |
| 14. Gallery Pages | `../ehpanda-design/app/behavior/14-gallery-pages.md` | Existing Detail Search boards (delegates to 03) | `AppPackage/Sources/GalleryFeature/GallerySearch/` |
| 18. Settings | `../ehpanda-design/app/behavior/18-settings.md` | `Account-iPhone`, `Account-SignedOut-iPhone`, `Settings-iPad` | `AppPackage/Sources/SettingFeature/AccountSetting/` |
| 19. Settings Pages | `../ehpanda-design/app/behavior/19-settings-pages.md` ("FilterRules-iPhone, ...", "FilterRules-iPad, FilterRules-Editor-iPad") | All `FilterRules-*` iOS and iPadOS boards, `FilterRuleRow-Spec` | `AppPackage/Sources/SettingFeature/FilterRules/` (new) |
| 22. States | `../ehpanda-design/app/behavior/22-empty-loading-error-states.md` | `NotFound-iPhone`, `NotFound-iPad` (unchanged; the filtered-empty view replaces them only when filters caused the emptiness) | `AppPackage/Sources/AppComponents/StateViews.swift` |

Unchanged on purpose (`FILTER-09`): sections 07 History, 09 Favorites, 10 Downloads and the Search root's Recently Viewed have no Phase 25 board or behavior change.

---

## Design System

| Property | Value |
| --- | --- |
| Tool | none (native SwiftUI; no web design system, no component registry) |
| Preset | not applicable |
| Component library | SwiftUI system components named in each behavior file's "System elements" line, mapped in `../ehpanda-design/app/kit-mapping.md`; product components listed in the `app/STATUS.md` Sections table (Components page) and `app/README.md` |
| Icon library | SF Symbols through `SFSafeSymbols` (`systemSymbol:`) |
| Font | System font with Dynamic Type text styles (`../ehpanda-design/app/README.md`) |

### Component Inventory

Enumerated by `grep -c '^|  | Components |' ../ehpanda-design/app/STATUS.md`; 122 component rows; `app/ehpanda-app.pen` Updated 2026-12-20 (revision marker above); 2026-12-20.

The table below is a **non-exhaustive** list of the components this phase builds or touches, not an allowlist. Any other component already in the design or the code may be used where the boards show it; checking a component outside this list is the expected path.

| Design component | Code | Used for |
| --- | --- | --- |
| `FilterRuleRow` (new) | `AppPackage/Sources/SettingFeature/FilterRules/` | Rule rows |
| `FetchMoreFooter` (new `.skipCapped` state) | `AppPackage/Sources/AppComponents/StateViews.swift` | Mid-list skip-cap footer |
| `ContentUnavailableView` | `AppPackage/Sources/AppComponents/StateViews.swift` | Filter Rules empty, filtered-empty first page, Home filtered-empty |
| `TitleWidowGuard` | `AppPackage/Sources/AppComponents/TitleWidowGuard.swift` | Titles of the three empty or filtered-empty views |
| `ErrorView`, `LoadingView` | `AppPackage/Sources/AppComponents/StateViews.swift` | Unchanged site-error, not-found and loading states |
| `TagSuggestionView` | `AppPackage/Sources/AppComponents/TagSuggestionView.swift` | Local suggestions in the Tag kind editor |
| `GalleryList`, `GalleryAnchoredList` | `AppPackage/Sources/GalleryListComponents/` | Filtered site lists, anchored live re-filtering, footer and filtered-empty hosting |
| `SubSection` | `AppPackage/Sources/AppComponents/SubSection.swift` | Home section headers (accessibility-size fit rule) |
| `GalleryCardCell` (`CardSlideSection`) | `AppPackage/Sources/HomeFeature/GalleryCardCell.swift`, `HomeView+Sections.swift` | Home carousel (filtered, accessibility-size rules) |
| `HomeFrontPageCell` (`CoverWallSection`) | `AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift`, `HomeView+Sections.swift` | Home Front Page wall (filtered) |
| `GalleryRankingCell` (`ToplistsSection`, `VerticalToplistsStack`) | `AppPackage/Sources/HomeFeature/GalleryRankingCell.swift`, `HomeView+Sections.swift` | Home Toplists (filtered, accessibility-size rules) |
| `MiscGridSection`, `HomeDestinationCard` | `AppPackage/Sources/HomeFeature/HomeView+Sections.swift`, `HomeGalleryInformation.swift` | Home More cards (kept below the Home filtered-empty view; accessibility-size rule) |
| `RatingView` | `AppPackage/Sources/AppComponents/RatingView.swift` | Ratings in the iPad Toplists rows and iPad carousel card (star grows with its text) |
| System: `NavigationStack`, `List`, `ListSection`, `Row`, `Form`, `Picker` (`.menu`, `PopUpButton` on the boards), `LabeledContent`, `TextField`, `Sheet`, `ContextMenu`, `SwipeActions`, `ToolbarItem`, `NavigationBar`, `ScrollEdgeEffect`, `Button`, `ProgressView`, `ScrollView` | SwiftUI | Per `kit-mapping.md` |

---

## Spacing, Typography and Color

Not restated here (repository rule: a UI-SPEC carries no token values). Read spacing from `Foundations-Spacing`, type from `Foundations-Typography` and color from `Foundations-Color` in the `.pen` file, mapped to SwiftUI semantic styles and Dynamic Type text styles in `../ehpanda-design/app/README.md`. The text styles, semantic colors and modifiers the behavior lines name are part of the contract and are quoted in the [Surface and Component Contract](#surface-and-component-contract). The few behavior-line spacings that sit off the 4-pt grid (for example the skip-cap footer's stack and padding) belong to the design and match shipped code; build them as written.

A 60/30/10 split does not apply under the no-token rule; color roles, as the design assigns them in this phase:

- **Tint (accent), new in Phase 25:** only the skip-cap footer's "Load More" label and symbol (`--tint`, `03-front-page.md`).
- **Tint from system controls, unchanged:** system controls keep their system tint. On the Phase 25 boards this is the menu `Picker` labels and chevrons of "Type" and "Namespace" (drawn with the `PopUpButton` component, which fills with `$tint`), the text caret in the editor fields, and the selected tab in the tab bar. Existing tint uses on reused components (for example the More card symbols) are unchanged.
- **Destructive red:** the trailing swipe Delete (`trash`), the context menu "Delete", the Edit sheet's "Delete Rule" row, and the editor's validation error text (always paired with `exclamationmark.circle.fill`).
- **Secondary:** the rule row's kind label, the editor's helper footer, the skip-cap footnote, and the filtered-empty symbol and description.
- **Glass capsule buttons:** the site-list filtered-empty action and the Filter Rules empty-state "Add Rule" use the capsule glass button named in `03-front-page.md` and `19-settings-pages.md`. The Home filtered-empty view has no button.

### Focal Points

| Screen | Primary focal point | Next action |
| --- | --- | --- |
| Filter Rules page (populated) | The first rule row (value line) | Add Rule (`plus`) |
| Filter Rules empty | The "Add Rule" capsule button under "No Rules Yet" | Same |
| New Rule / Edit Rule sheet | The value field (focused on open for the text kinds in New Rule); the footer when it shows an error | Confirm |
| Site-list filtered-empty first page | The action button ("Load More" or "Reload"); hardware keyboard focus lands on it | Same |
| Home filtered-empty | The "No Visible Galleries" title | Toolbar Reload, then the More cards |
| Mid-list skip-cap footer | The "Load More" button at the end of the list | Same |

---

## Requirement Wording (`FILTER-08` and `FILTER-10`)

Recorded from `.planning/REQUIREMENTS.md` as settled on 2026-12-20:

- **`FILTER-08`:** "User sees the Popular list and the Popular section on Home honor the filter's minimum rating and page range, applied on the device." The Global `FiltersView` minimum rating and page range therefore also decide which galleries Home's Popular carousel shows and when that section is omitted. No UI changes for this beyond the section-omission and filtered-empty rules of [Section 7](#7-home-filter-06-filter-08-filter-12).
- **`FILTER-10`:** "User scrolling a list where a whole page is hidden still gets more galleries, the end of the list, or (once the skip cap is reached) a filtered-empty view that explains the filters hid everything checked so far and offers Load More to check further pages; never a blank list." The skip-capped filtered-empty first page with "Load More" is therefore the intended behavior, not a contradiction of the requirement.
- **No Filter Rules link:** `FILTER-10` adds that the filtered-empty view does not link to Filter Rules, because its cause can also be My Tags Hidden or the Popular minimum rating and page range. This holds for the site-list filtered-empty view and Home's.
- **Roadmap aligned:** `.planning/ROADMAP.md` Phase 25 success criterion 4 now carries the `FILTER-10` wording; the requirement stays authoritative.

---

## Requirement Coverage Map

| Req | UI-facing? | Boards | Behavior lines | States covered |
| --- | --- | --- | --- | --- |
| `FILTER-01` | Yes | `Account-iPhone`, `Account-SignedOut-iPhone`, `FilterRules-iPhone`, `FilterRules-Empty-iPhone`, `FilterRules-ContextMenu-iPhone`, `FilterRules-Add-iPhone`, `FilterRules-Edit-iPhone`, `FilterRules-Editor-States`, `FilterRules-iPad`, `FilterRules-Editor-iPad`, `FilterRuleRow-Spec` | `18-settings.md` (Account row), `19-settings-pages.md` (both FilterRules sections) | Populated, empty, context menu, add, edit, delete (swipe, menu, Delete Rule, ⌘⌫), validation errors, long values wrapping, accessibility-size stacking, iPad form sheet and stacked editor sheet |
| `FILTER-02` | Yes | `FilterRules-Edit-iPhone` (Title Keyword), `FilterRules-Editor-States` (Duplicate Rule Error), `FilterRuleRow-Spec` (long keyword) | `19-settings-pages.md` | Keyword field, helper footer, duplicate error |
| `FILTER-03` | Yes | `FilterRules-iPhone` (Uploader row), `FilterRules-Editor-States` (Uploader Helper) | `19-settings-pages.md` | Uploader field, helper footer, duplicate error |
| `FILTER-04` | Yes | `FilterRules-Add-iPhone`, `FilterRules-Editor-iPad` (Tag + suggestions), `FilterRules-Editor-States` (Malformed Tag Error, Unknown Namespace Error) | `19-settings-pages.md` | Tag field, local suggestions, helper footer, malformed, unknown-namespace and duplicate errors |
| `FILTER-05` | Yes | `FilterRules-Editor-States` (Namespace Picker), `FilterRules-iPhone` (Namespace row) | `19-settings-pages.md` | Namespace menu picker over the 13 `TagNamespace` cases, helper footer |
| `FILTER-06` | Yes (list states) | `FrontPage-States`, existing list boards of 03, 04, 05, 06, 11, 14; `Home-iPhone`, `Home-iPad`, `Home-FilteredEmpty-iPhone`, `Home-FilteredEmpty-iPad` | `02-home.md`, `03-front-page.md`, `04-popular.md`, `05-watched.md`, `06-toplists.md`, `11-search.md`, `14-gallery-pages.md` | Hidden galleries removed; Home section omission; Home filtered-empty |
| `FILTER-07` | Copy only | `FilterRules-iPhone` (footer) | `19-settings-pages.md` (footer copy) | Order stated in the footer; no separate UI |
| `FILTER-08` | No new UI | Existing Popular, Home and Filters boards | `04-popular.md`, `12-quick-search.md`; Home Popular per `REQUIREMENTS.md` | Filters sheet unchanged; Popular filtered-empty uses End of List; Home Popular section omitted when emptied |
| `FILTER-09` | No UI change | None (07, 09, 10 unchanged) | `03-front-page.md` ("never applies to Favorites, History, or Downloads"), footer copy | Not filtered, no filtered-empty state |
| `FILTER-10` | Yes | `FrontPage-States`, `FetchMoreFooter-Spec` | `03-front-page.md` (skip-cap footer, filtered-empty first page), delegations in 04, 05, 06, 11, 14 | Skip-capped first page (Load More), end of list (Reload), mid-list skip-cap footer; never "Not Found" for filtered emptiness; mapping in [Section 6](#6-state-mapping-live-edits-date-seek-and-jump-to-page-filter-10-filter-12) |
| `FILTER-11` | Yes | `Account-SignedOut-iPhone` | `18-settings.md`, `19-settings-pages.md` (footer "even when logged out") | Row visible and page reachable signed out |
| `FILTER-12` | Yes (motion and focus) | `Home-FilteredEmpty-iPhone`, `Home-FilteredEmpty-iPad` (sections return in place) | `03-front-page.md`, `02-home.md` (live re-filtering) | In-place re-filter, anchor kept, Reduce Motion, VoiceOver focus recovery |
| Home AX (design "code to follow") | Yes | `Home-iPhone`, `Home-iPad`, `Home-Sections-States`, `Home-FilteredEmpty-iPhone`, `Home-FilteredEmpty-iPad` | `02-home.md` Text size lines, `app/README.md` component rows, `app/STATUS.md` Open work | See [Section 8](#8-home-at-accessibility-sizes-code-to-follow) |

---

## Surface and Component Contract

### 1. Account Row "Filter Rules" (`FILTER-01`, `FILTER-11`)

From `18-settings.md` (Account-iPhone, Account-SignedOut-iPhone) and the two Account boards:

- Sits directly below "Blocked Users" in the same inset-grouped section, with no header or footer, visible signed in and signed out.
- Matches `BlockedUsersRow` identically: leading `.body` title, trailing monospaced count including `0`, disclosure chevron, full-row `Button` with `.cellRowHover()` (code precedent: `AccountSettingView.swift`, `.withArrow()`, `.accessibilityLabel` plus `.accessibilityValue`).
- Pushes the Filter Rules page on the Settings stack; on regular-width iPad it pushes inside the Settings modal form sheet (`FilterRules-iPad`).

### 2. Filter Rules Page (`FILTER-01` to `FILTER-05`, `FILTER-07`, `FILTER-09`, `FILTER-11`)

From `19-settings-pages.md` (both FilterRules sections) and `FilterRules-iPhone`, `FilterRules-ContextMenu-iPhone`, `FilterRules-iPad`, `FilterRuleRow-Spec`:

- Title "Filter Rules": `.inlineLarge` on iPhone and compact iPad; `.large` inside the Settings modal form sheet on regular-width iPad (`FilterRules-iPad`, back button to Account). Soft top scroll edge and the soft bottom edge with room under the floating tab bar (section 19 header rules). Add the page to `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` with `.platformScrollEdgeEffect(.soft, for: .top)`.
- Toolbar: one trailing Add Rule button (`plus`), with `.keyboardShortcut("n")` (⌘N). No Edit mode, no Clear All.
- One unified inset-grouped `List` section, sorted alphabetically by displayed value (`localizedStandardCompare`), ties broken by kind order Title Keyword, Uploader, Tag, Namespace.
- Section footer: the explanatory footer in the [Copywriting Contract](#copywriting-contract).
- `FilterRuleRow`: a full-width button (`.cellRowHover()`) stacking the value (`.body`, `.primary`, `lineLimit(nil)`) over the kind label (`.subheadline`, `.secondary`, `lineLimit(nil)`), with the larger value-to-kind spacing at AX1 to AX5 that the behavior line gives. Values shown:
  - Title Keyword and Uploader: as typed (after trimming and space collapsing).
  - Tag: always the lowercased site key `namespace:tag` (`female:catgirl`), never a translated name, as in My Tags rows. The canonical key follows `25-RESEARCH.md` §3.2 (full-width colon converted, namespace abbreviations resolved to the full namespace, both before validation; R5, decided by engineering), so the row shows the canonical form.
  - Namespace: the localized `TagNamespace.value` (`Reclass`).
- Row actions:
  - Tap opens Edit Rule.
  - Trailing swipe Delete (`trash`, red), full swipe allowed, removes immediately with no confirmation.
  - Context menu (`FilterRules-ContextMenu-iPhone`), also on secondary click: "Edit" (`square.and.pencil`), destructive "Delete" (`trash`, red, immediate, no confirmation).
  - ⌘⌫ on a focused row deletes it immediately (iPad hardware keyboard and Full Keyboard Access).
  - No confirmation dialog anywhere on this page, so the dialog-placement rule in `AGENTS.md` has nothing to anchor.
- Empty (`FilterRules-Empty-iPhone`): `ContentUnavailableView` overlaid on the empty list (grouped background and title stay), `eye.slash`, title wrapped in `TitleWidowGuard`, description, and the capsule glass "Add Rule" button; wrapped in a scroll fallback at AX1 to AX5. Same overlay pattern as `BlockedUsers-Empty-iPhone`, so deleting the last rule keeps the screen in place.

### 3. New Rule and Edit Rule Sheets (`FILTER-01` to `FILTER-05`)

From `19-settings-pages.md` and `FilterRules-Add-iPhone`, `FilterRules-Edit-iPhone`, `FilterRules-Editor-States`, `FilterRules-Editor-iPad`:

- Container: native large `.sheet` on iPhone; on iPad a form sheet stacked over the Settings sheet with the system's nested-sheet presentation (the Settings sheet recedes, dimmed). `NavigationStack`, `.inline` title "New Rule" or "Edit Rule", soft top scroll edge (add to the scroll-edge inventory as a presentation root). The page and the sheet scroll inside the iPad sheet height.
- Leading Close (`xmark`, `.cancellationAction`, Esc); trailing Confirm (`checkmark`, `.confirmationAction`, Return), disabled while the value is blank, malformed or a duplicate. Confirm's accessibility label is "Add" in New Rule and "Save" in Edit Rule. Code precedent for the role buttons: `MyTagEditorView` (`Button(role: .close)`, `Button(role: .confirm)`).
- Section 1:
  - Native menu `Picker` "Type" with the four kinds, editable in both New and Edit.
  - Then the kind's control:
    - Title Keyword: "Keyword" vertical-expanding `TextField`, prompt "Word or phrase".
    - Uploader: "Uploader" vertical-expanding `TextField`, prompt "Uploader name" (`FilterRules-Editor-States` Uploader Helper cell).
    - Tag: "Tag" `TextField` with the non-translated `namespace:tag` prompt, plus inline local `TagSuggestionView` rows (see Tag suggestions below).
    - Namespace: native menu `Picker` "Namespace" over all 13 `TagNamespace` cases.
  - At AX1 to AX5 each form row stacks its label above its field or picker (the `AX Stack` layers on the boards).
- Section 1 footer: the kind's helper text in `.secondary`, or, while invalid, `exclamationmark.circle.fill` plus red error text in its place (the wrapping error footer at AX1 to AX5), with Confirm kept disabled.
- Section 2 (Edit only): a single destructive "Delete Rule" row (red) that deletes immediately with no confirmation and dismisses the sheet.
- Kind switching and initial state:
  - New Rule opens on Title Keyword, field empty and focused (keyboard up). Edit Rule opens with nothing focused, so the keyboard does not cover Delete Rule.
  - Switching between the three text kinds keeps the typed text, validates it again for the new kind, and moves focus to the new kind's field.
  - Switching to Namespace hides the field and clears focus but keeps the text for switching back; only the visible kind's value is saved.
  - The Namespace picker starts on the namespace typed in the Tag field when it is a recognized one (`female:cat` gives Female), otherwise on Reclass.
- Validation timing and precedence:
  - No error while typing without a colon or with nothing after it; Confirm just stays disabled and the helper stays.
  - The format error shows when the person presses Return or leaves the field with such text (`female:` gets it then).
  - Once there is a namespace and a tag, the value is checked live after a 0.5 s pause.
  - Order: format, then unknown namespace, then duplicate. Duplicate is only checked on a well-formed rule, so one error shows at a time. Title Keyword and Uploader only ever show the duplicate error (live, after the pause).
- Text input traits (Title Keyword, Uploader, Tag): autocapitalization `.never`, autocorrection off, smart quotes and smart dashes off, `.submitLabel(.done)`. Leading and trailing whitespace is trimmed on save and inner runs of spaces collapse to one. Matching ignores case for every kind (Title Keyword substring, Uploader whole name, Tag `namespace:tag`), and duplicate detection uses the same rule, so `Foo` and `foo` are the same rule. Title Keyword and Uploader are stored and shown as typed; Tag is stored and shown lowercased.
- Tag suggestions: always on, ignoring Show Tag Suggestions (as in the My Tags editor); local only from `tagTranslator.translations` with zero network requests; hidden silently when Enhanced Tags is off or nothing matches. Translate Tags adds translated matches and shows translated names in the rows, as in My Tags. Picking one fills in the `namespace:tag` site key, collapses the list until the text is edited again, keeps focus in the field and enables Confirm. `FilterRules-Add-iPhone` shows two suggestions and the existing "Found 2 matches." count line.

### 4. Filtered-Empty First Page on Site Lists (`FILTER-06`, `FILTER-08`, `FILTER-10`)

From `03-front-page.md` (Every gallery list) and `FrontPage-States`; applies to sections 03, 04, 05, 06, 11 and 14 by delegation, never to Favorites, History or Downloads:

- Replaces `ErrorView(.notFound)` whenever active filters hide every gallery on the first page. It never says "Not Found", never shows a hidden-galleries count or a reveal toggle, and never links to Filter Rules. `ErrorView(.notFound)` stays for a site result that is genuinely empty.
- `ContentUnavailableView` centered under the filter or search bar and above the tab bar, in a scroll fallback at AX1 to AX5 so the button never clips; `eye.slash`; title wrapped in `TitleWidowGuard`; one capsule glass button (`.platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))`, `.interactiveHover(.highlight, in: .capsule)`).
- Two states:
  - **Skip-capped with more pages remaining:** the more-available description and "Load More", which continues fetching past the cap.
  - **End of list, or a single-page list such as Popular:** the end-of-list description and "Reload", which reloads the list.
- Popular (`04-popular.md`) always uses End of List. Toplists (`06-toplists.md`) applies the state per period.

### 5. Mid-List Skip-Cap Footer (`FILTER-10`)

From `03-front-page.md` and `FetchMoreFooter-Spec` (`FetchMoreFooter (skip-capped)`):

- When pagination hits the consecutive-empty-page skip cap while more site pages exist, `FetchMoreFooter` shows `.skipCapped` after the last row or under the grid: a full-width centered stack of the secondary footnote above a full-width "Load More" button (`Label` with `arrow.down.circle`, `.subheadline.weight(.medium)`, tint, the rounded-rect `.interactiveHover(.highlight, ...)` and the minimum target height the behavior line gives).
- Tapping resets the skip counter and resumes loading (the footer's `ProgressView`).
- Distinct from the existing loading spinner and the red retry symbol after a failure, which are unchanged.

### 6. State Mapping: Live Edits, Date Seek and Jump to Page (`FILTER-10`, `FILTER-12`)

The view is defined by the design (Sections 4 and 5); which state shows when follows the `25-RESEARCH.md` §5.2 decision table (technical, consistent with `03-front-page.md`):

| Situation | What the person sees |
| --- | --- |
| First page (fresh load, pull to refresh, Reload) returns galleries that are all hidden, and more pages exist | Automatic skip to the next pages while `LoadingView` stays up (no flash of Not Found), up to the skip cap; then the skip-capped filtered-empty view with "Load More" |
| Same, and no more pages exist | End-of-list filtered-empty view with "Reload" |
| The site itself returns no galleries | Unchanged `ErrorView(.notFound)` ("Not Found") |
| Date Seek result (Front Page, Watched, Search) or Jump to Page result (Toplists) | Counts as a first page: the same three rows above apply |
| Later pages all hidden, galleries already visible above, cap reached with more pages | The mid-list skip-cap footer ("Load More") after the last row or under the grid |
| Later pages all hidden, no more pages | The list simply ends (existing end-of-list behavior) |
| A live rule edit hides every gallery in an already-loaded list (whatever page it reached) and the list has a next page | The skip-capped filtered-empty view with "Load More"; no background fetch is started by the edit |
| Same, and the list has no next page | End-of-list filtered-empty view with "Reload" |
| A live rule edit or relaxation brings galleries back | The list returns in place with no reload |
| Popular (single page) | Always end of list ("Reload") |

### 7. Home (`FILTER-06`, `FILTER-08`, `FILTER-12`)

From `02-home.md` (top list and "Home-FilteredEmpty-iPhone, Home-FilteredEmpty-iPad") and `Home-FilteredEmpty-iPhone`, `Home-FilteredEmpty-iPad`:

- A gallery section emptied by filters (filter rules, My Tags Hidden, and for Popular the Global minimum rating and page range) is left out: the carousel needs at least one gallery, the Front Page wall at least two, each Toplists column hides when empty.
- Home never stalls on `LoadingView` when Popular filters empty while other sections or More cards remain: `LoadingView` clears as soon as the initial fetch completes.
- **Home filtered-empty view**, shown only when Popular, Front Page and Toplists all filter empty after load:
  - A `ContentUnavailableView` with `eye.slash`, "No Visible Galleries" (header trait, `TitleWidowGuard`) and the Home description; **no button**. The toolbar Reload (which refetches all three sections) and pull to refresh are the reload actions, so two "Reload" controls never show together and Voice Control has one "Reload".
  - Placement: it takes the place of the three gallery sections at the top of the scroll content, top-aligned below the navigation bar (not vertically centred), with Home's section bottom padding (offsets on the boards and in the behavior line).
  - The More section follows unchanged (header, Popular, Watched, History), so unaffected destinations stay reachable; Favorites and Downloads stay reachable from Library.
  - The bars, toolbar Reload (or its spinner while loading) and the tab bar stay as on `Home-iPhone` and `Home-iPad`; on iPad the title stays removed as on `Home-iPad`.
  - When a rule change or a reload brings any gallery back, the sections return in place of the view (instant under Reduce Motion).
- Live re-filtering re-filters Home sections in place without refetching.

### 8. Home at Accessibility Sizes (Code to Follow)

In scope for Phase 25 because the Home filtered-empty work touches the same views. From `app/STATUS.md` Open work "Home at accessibility sizes: code to follow", `02-home.md` (Text size lines of "Home-iPhone, Home-iPad" and "Home-Sections-States"), and the `app/README.md` component rows. The design was drawn on `Home-iPhone`, `Home-iPad`, `Home-Sections-States`, `Home-FilteredEmpty-iPhone` and `Home-FilteredEmpty-iPad`, which hold at AX3 and AX5 with nothing overlapping. Where the code differs from the drawn rule, the code follows:

- **`SubSection` header by fit, not device.** Show All stays on the title's line, at the trailing edge, while both fit in the width; when they do not, it goes under the title at the leading edge, at the stacked gap `SubSection` gives. Title and Show All never overlap. On iPad, Front Page and Toplists stay on one line up to AX5; on iPhone, Front Page stacks from AX4 and Toplists at AX5. The content follows the heading at the header-to-content gap at every size (the More heading must not touch the card tops). The code today stacks at every accessibility size with a different gap; it follows the drawn rule.
- **iPad carousel card inside the app.** At every accessibility size the focused card's width is the app width less both side margins and both neighbours' peeks, and its text wraps and cuts inside it. The code's card runs off the app at AX1 today.
- **Carousel card (`GalleryCardCell`) title and stats.** The title keeps two lines with a tail ellipsis cut at runtime (`lineLimit(2)`), at every size, on iPhone and iPad; the stats grow the card instead of being cut. On iPhone the stats stay in the text column beside the cover while they fit there and go under the cover at the card's full width, one per line, when they do not (a value that does not fit beside its label goes under it); this part matches the code already. On iPad the card grows past its minimum height, and from AX4 Pages and Category take a line each. The code today gives the title the cover's height on iPhone and no limit on iPad.
- **Toplists rows (`GalleryRankingCell`).** The title keeps two lines with a tail ellipsis at every size; the row grows to fit, nothing is clipped at the top or bottom, nothing overlaps.
  - iPhone (plain cell): at accessibility sizes the title goes under the cover and rank, at most two lines.
  - iPad (rich cell): the cover stays at the leading edge beside one text column stacking rank and title (two lines), category, pages and language (the language on a line of its own at AX5), then the rating directly under the last line. A gallery without a language has no blank line. The code today puts the cover and rank on a line of their own. This four-line text stack is iPad only; iPhone follows its own board (the plain cell above), as the designer confirmed.
  - iPad grid: the two cells of a row are top-aligned and the row is as tall as its taller cell, with the divider under the row. Confirmed by the designer: the grid starts at the board's two ranking columns and drops to one column while any row's text column is under the 280-pt minimum `02-home.md` gives. (The approved brief words this as dropping ranking columns "3 to 2 to 1"; Home's iPad Toplists grid has two ranking columns in the design and the code, so the drop is 2 to 1.)
- **Rating star scales with its number.** On the iPad Toplists rows and the iPad carousel card the rating star grows with its text at accessibility sizes (the boards draw a scaled star frame because `pen.dev` cannot scale a `Symbol`; see `app/STATUS.md` Pen mirror limits).
- **Front Page cells (`HomeFrontPageCell`).** The title keeps two lines of its size (`lineLimit(2, reservesSpace: true)`), as the code does.
- **More cards (`MiscGridSection`, `HomeDestinationCard`).** At AX1 to AX5 the cards grow with their text and the cards in a row share the tallest card's height; each card's symbol moves above its title, on its own line at the leading edge, so the title keeps the full card width on one line and never breaks inside a word. Confirmed by the designer: a 0.8 minimum scale factor applies only as a last resort, and the title still never breaks inside a word. Regular sizes keep title and symbol side by side. This applies wherever the More cards show, including under the Home filtered-empty view.
- **Two-line titles are cut at runtime.** The boards draw each fixture title already cut at the end of line 2 only to illustrate; the app cuts with `lineLimit(2)` and "…".

### 9. Live Re-Filtering (`FILTER-12`)

From `03-front-page.md` and `02-home.md`:

- A rule change re-filters active site lists and Home in place immediately, with no refetch and no jump to the top: the top visible gallery stays anchored while visible, else the nearest remaining gallery holds the position.
- Standard motion animates row and cell removal; Reduce Motion applies the change instantly with no animation.
- If a rule hides the VoiceOver-focused gallery, focus moves to the next visible gallery, the previous one if it was last, or the filtered-empty heading.

### 10. Popular On-Device Rating and Page Range (`FILTER-08`)

From `04-popular.md`, `12-quick-search.md` and `REQUIREMENTS.md`: the Global `FiltersView` minimum rating and page range apply on the device to the Popular list and to Home's Popular carousel, alongside the filter rules, with no change to the `FiltersView` UI.

---

## Copywriting Contract

All English copy is quoted verbatim from the cited board, behavior line or string pack. The 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) come from the approved string pack `phase-25-filters-strings.json` (36 new keys); the implementation writes them into the catalogs from that file, as `21-my-tags.md` and Phase 24 did ("the design gives the English facts only"). No em dashes. Symbols use `SFSafeSymbols`.

| Element | English copy | Key | Symbol | Source |
| --- | --- | --- | --- | --- |
| Account row title, page title, Voice Control name | `Filter Rules` | `filter_rules` | chevron (`.withArrow()`) | `Account-iPhone`, `Account-SignedOut-iPhone`, `FilterRules-iPhone`, `18-settings.md` |
| Account row VoiceOver | `Filter Rules, 4` / `Filter Rules, 0` (label plus count value) | `filter_rules` + count | N/A | `18-settings.md` |
| Primary CTA: toolbar add button (accessibility label) and empty-state button | `Add Rule` | `filter_rules.add` | `plus` (toolbar) | `19-settings-pages.md`, `FilterRules-Empty-iPhone` |
| Rules section footer | `Matching galleries are hidden from site lists on this device, even when logged out, without affecting Favorites, History, or Downloads. When logged in, enabled Hidden tags in My Tags apply first, followed by these rules.` | `filter_rules.footer` | N/A | `FilterRules-iPhone`, `19-settings-pages.md` |
| Empty state heading | `No Rules Yet` | `filter_rules.empty.title` | `eye.slash` | `FilterRules-Empty-iPhone` |
| Empty state body | `Add a rule to hide galleries from site lists by title keyword, uploader, tag, or namespace.` | `filter_rules.empty.description` | N/A | `FilterRules-Empty-iPhone` |
| Rule kinds (picker options, row kind labels, VoiceOver kind, Voice Control) | `Title Keyword`, `Uploader`, `Tag`, `Namespace` | `filter_rules.kind.title_keyword`, `.uploader`, `.tag`, `.namespace` | N/A | `FilterRuleRow-Spec`, `19-settings-pages.md` |
| Namespace values | Existing localized `TagNamespace.value` (for example `Reclass`) | reused `tag_namespace.*` | N/A | `19-settings-pages.md` |
| Rule row VoiceOver | `<Kind>, <Value>`; a Tag rule reads tag then namespace (`Tag, catgirl, Female`); a Namespace rule `Namespace, Female`; hint `Edits this rule.` | `filter_rules.accessibility.row_value` (`%1$@, %2$@`), `filter_rules.accessibility.row_hint` | N/A | `19-settings-pages.md` |
| Row context menu and Actions rotor | `Edit` / `Delete` | reused `edit`, `delete` | `square.and.pencil` / `trash` | `FilterRules-ContextMenu-iPhone`, `19-settings-pages.md` |
| Swipe action | `Delete` (red) | reused `delete` | `trash` | `19-settings-pages.md` |
| Sheet titles | `New Rule` / `Edit Rule` | `filter_rules.add_rule` / `filter_rules.edit_rule` | N/A | `FilterRules-Add-iPhone`, `FilterRules-Edit-iPhone` |
| Sheet Close | System close role button | system | `xmark` | `19-settings-pages.md` |
| Sheet Confirm (visible symbol; accessibility label) | `Add` (New Rule) / `Save` (Edit Rule) | `filter_rules.action.add` / reused `save` | `checkmark` | `19-settings-pages.md` |
| Kind picker label | `Type` | `filter_rules.field.kind` | `chevron.up.chevron.down` (menu picker) | `FilterRules-Add-iPhone` |
| Field labels | `Keyword`, `Uploader`, `Tag`, `Namespace` | `filter_rules.field.keyword`, `.uploader`, `.tag`, `.namespace` | N/A | Boards, `19-settings-pages.md` |
| Field prompts | `Word or phrase`, `Uploader name`, `namespace:tag` (non-translated syntax, every locale filled) | `filter_rules.prompt.keyword`, `.uploader`, `.tag` | N/A | `19-settings-pages.md`, `FilterRules-*` boards |
| Helper footer: Title Keyword | `Hides galleries whose title contains this text, ignoring capitalization.` | `filter_rules.helper.keyword` | N/A | `FilterRules-Edit-iPhone` |
| Helper footer: Uploader | `Hides galleries uploaded by this exact uploader name.` | `filter_rules.helper.uploader` | N/A | `FilterRules-Editor-States` (Uploader Helper), `19-settings-pages.md` |
| Helper footer: Tag | `Enter a tag in namespace:tag format to hide galleries with it.` | `filter_rules.helper.tag` | N/A | `FilterRules-Add-iPhone` |
| Helper footer: Namespace | `Hides galleries with any tag in this namespace.` | `filter_rules.helper.namespace` | N/A | `FilterRules-Editor-States` |
| Error: malformed tag | `Enter a tag in namespace:tag format.` | `filter_rules.validation.invalid_tag` | `exclamationmark.circle.fill` | `FilterRules-Editor-States`, `19-settings-pages.md` |
| Error: unknown namespace | `Enter a recognized tag namespace before the colon.` | `filter_rules.validation.unknown_namespace` | `exclamationmark.circle.fill` | `FilterRules-Editor-States` (Unknown Namespace Error) |
| Error: duplicate rule | `This rule already exists.` | `filter_rules.validation.duplicate` | `exclamationmark.circle.fill` | `FilterRules-Editor-States`, `19-settings-pages.md` |
| Tag suggestion count | Existing `TagSuggestionView` copy (`Found 2 matches.` on the board) | existing | N/A | `FilterRules-Add-iPhone` |
| Destructive: Edit sheet delete row | `Delete Rule`: no confirmation; deletes immediately and dismisses the sheet | `filter_rules.delete_rule` | N/A | `FilterRules-Edit-iPhone`, `19-settings-pages.md` |
| Destructive: row Delete (swipe, context menu, ⌘⌫) | No confirmation; immediate removal | reused `delete` | `trash` | `19-settings-pages.md` |
| Filtered-empty heading (site lists and Home) | `No Visible Galleries` | `gallery_list.filtered_empty.title` | `eye.slash` | `FrontPage-States`, `Home-FilteredEmpty-*`, `02-home.md`, `03-front-page.md` |
| Filtered-empty body, skip-capped (site lists) | `Your active filters hid all galleries on the pages checked so far. Load more to check additional pages.` | `gallery_list.filtered_empty.more_available` | N/A | `FrontPage-States` |
| Filtered-empty body, end of list (site lists, Popular) | `Your active filters hid all galleries across every available page in this list.` | `gallery_list.filtered_empty.end_of_list` | N/A | `FrontPage-States`, `04-popular.md` |
| Filtered-empty body, Home | `Your active filters hid every gallery in Popular, Front Page, and Toplists.` | `home.filtered_empty.description` | N/A | `Home-FilteredEmpty-iPhone`, `Home-FilteredEmpty-iPad`, `02-home.md` |
| Filtered-empty buttons (site lists only) | `Load More` (skip-capped) / `Reload` (end of list, Popular) | `gallery_list.load_more` / reused `reload` | N/A | `FrontPage-States`, `04-popular.md` |
| Home filtered-empty button | None (toolbar Reload is the reload action) | N/A | N/A | `02-home.md` |
| Skip-cap footer footnote | `Recent pages had no visible galleries after filtering.` | `gallery_list.skip_cap.footer_note` | N/A | `FetchMoreFooter-Spec` |
| Skip-cap footer button | `Load More` | `gallery_list.load_more` | `arrow.down.circle` | `FetchMoreFooter-Spec`, `03-front-page.md` |
| Site not-found (unchanged) | `Not Found`, `There seems to be nothing here.` | existing | existing | `22-empty-loading-error-states.md` |

---

## Pointer, Keyboard and Accessibility Contract

### Live Hover Input Rule

Hover availability is judged from the input present right now, never from device type, idiom, screen size or user agent. An iPhone or iPad with a trackpad or mouse hovers. Every hover effect below follows live input and reacts when it changes.

### Pointer (iOS and iPadOS, Live Pointer Input)

| Surface | Hover effect | Pointer style | Secondary click | Drag | Source |
| --- | --- | --- | --- | --- | --- |
| Account "Filter Rules" row | `.cellRowHover()` | System default | None (no menu) | None | `18-settings.md` |
| Filter Rules rule rows | `.cellRowHover()` across the full row width | System default | Opens the Edit / Delete context menu | None | `19-settings-pages.md` |
| Toolbar buttons (back, Add Rule `plus`, sheet Close and Confirm) | System toolbar glass hover | System default | None | None | `19-settings-pages.md` (FilterRules-iPad) |
| Empty-state "Add Rule" capsule | `.interactiveHover(.highlight, in: .capsule)` | System default | None | None | Approved brief §5 (pointer) |
| Editor form controls (Type and Namespace pickers, text fields, suggestion rows, Delete Rule row) | System control hover only; the suggestion rows keep the My Tags `TagSuggestionView` hover | System default | None | None | R1, confirmed by the designer |
| Site-list filtered-empty "Load More" / "Reload" | `.interactiveHover(.highlight, in: .capsule)` | System default | None | None | `03-front-page.md` |
| Skip-cap footer "Load More" | Rounded-rect `.interactiveHover(.highlight, ...)` across the full row width | System default | None | None | `03-front-page.md` |
| Home filtered-empty view | None (no interactive element); toolbar Reload and More cards keep their hover | Unchanged | Unchanged | Unchanged | `02-home.md` |
| Gallery rows and cells on filtered lists | Unchanged (`.cellRowHover()`, grid `.interactiveHover(.lift, ...)`) | Default | Unified context menu | None | `03-front-page.md` |

"System default" pointer style means no custom `.pointerStyle`, following the "default pointer style" precedent in `03-front-page.md`.

### Keyboard (iPadOS and iOS with a Hardware Keyboard, Full Keyboard Access)

- **Filter Rules page:** ⌘N runs Add Rule (`.keyboardShortcut("n")` on the `plus` button, so it shows in the iPad shortcut overlay); ⌘⌫ deletes the focused rule row immediately. Tab order: `plus`, then the rule rows in order (or the empty-state "Add Rule" button). No other shortcuts or menu commands on iOS and iPadOS (`19-settings-pages.md`).
- **Editor sheet:** Return runs Confirm (`.confirmationAction`, only while enabled); Esc runs Close (`.cancellationAction`). Tab order: Close, Type picker, value control, the Tag suggestions when shown, Delete Rule (Edit only), Confirm. Initial focus: the value field in New Rule for the three text kinds, nothing for Namespace and in Edit Rule (`19-settings-pages.md`).
- **Site-list filtered-empty first page:** hardware keyboard focus lands on the action button (`03-front-page.md`).
- **Home filtered-empty:** the view has no interactive element; Tab moves from toolbar Reload to the More cards (`02-home.md`).
- **Gallery lists:** unchanged Tab and arrow navigation, Space or Return opens Detail (`03-front-page.md`).
- **Skip-cap footer:** a normal button in the list's Tab order after the last gallery, activated with Space or Return (R2, confirmed by the designer).

### VoiceOver

- **Account row:** one combined button, "Filter Rules, 4" or "Filter Rules, 0" (`18-settings.md`).
- **Rule row:** one combined element "<Kind>, <Value>", hint "Edits this rule.", Actions rotor "Edit" and "Delete". A Tag rule reads the tag and then its localized namespace, not the colon ("Tag, catgirl, Female"); a Namespace rule reads "Namespace, Female". After a delete, focus moves to the next rule, the previous rule if it was last, or the empty-state title (`19-settings-pages.md`).
- **Add Rule toolbar button:** accessibility label "Add Rule".
- **Editor sheet:** when the footer switches into an error, or the error text changes, post one announcement of the error text after typing pauses (0.5 s debounce), never on every keystroke; the footer stays readable in place after the field. Confirm reads "Add" or "Save" with the standard dimmed trait when disabled and no custom hint. Focus after the sheet closes: after Confirm, on the added or edited row; after Delete Rule, on the next rule, the previous one if it was last, or the empty-state title; after Close, back on the control that opened the sheet (`plus`, the row, or the empty-state "Add Rule") (`19-settings-pages.md`).
- **Tag suggestion rows:** read as in the existing `TagSuggestionView` (the My Tags editor precedent), including the match count line.
- **Site-list filtered-empty state:** heading first (header trait), then the description, then the action button (`03-front-page.md`).
- **Home filtered-empty state:** the title (header trait), then the description, then on to the More section (`02-home.md`).
- **Skip-cap footer:** read as a single "Load More" button (`03-front-page.md`).
- **Live re-filtering:** focus recovery to the next visible gallery, the previous one, or the filtered-empty heading (`03-front-page.md`).

### Voice Control

- Unique names: "Filter Rules", "Add Rule", "Title Keyword", "Uploader", "Tag", "Namespace", "Edit", "Delete", "Delete Rule" (`19-settings-pages.md`, `18-settings.md`), plus "Load More" and "Reload" on the site-list filtered-empty view and skip-cap footer (the visible titles, approved brief §5). "Filter Rules" stays distinct from the existing "Filters" toolbar item and "Blocked Users". Home shows only one "Reload" (the toolbar button) because its filtered-empty view has no button.

### Dynamic Type (AX1 to AX5)

- Rule rows wrap value and kind with no truncation, with the larger spacing at accessibility sizes (`19-settings-pages.md`, `FilterRuleRow-Spec`).
- Editor rows stack label above field or picker at AX1 to AX5; the error footer wraps (`19-settings-pages.md`, the boards' `AX Stack` layers). Small symbols in the editor form take the row's text style so they scale with Dynamic Type, even where a board draws them at a fixed size (approved brief, gap-pass answers).
- Filter Rules empty state and site-list filtered-empty state sit in a scroll fallback at AX1 to AX5, titles in `TitleWidowGuard` (`19-settings-pages.md`, `03-front-page.md`).
- Home filtered-empty: title and description grow and wrap; the More cards follow the accessibility-size rule of Section 8 (`02-home.md`).
- Skip-cap footer: both lines wrap cleanly at AX1 to AX5 (`03-front-page.md`).
- Home sections: Section 8 in full.
- The `.inlineLarge` Filter Rules title is verified at standard, AX1, AX3 and AX5 on iPhone and iPad, including cold entry and live size changes (`AGENTS.md` accessibility navigation policy).

### Reduce Motion

- Filter Rules: row insertion and deletion, empty-state swap and validation footer swap are instant (`19-settings-pages.md`).
- Site lists and Home: live re-filtering applies instantly with no animation; Home's sections replacing the filtered-empty view (or the reverse) are instant (`03-front-page.md`, `02-home.md`).

### Contrast and Non-Color Cues

- Rule kinds are text labels, never color; validation errors pair red text with `exclamationmark.circle.fill`; destructive actions pair red with `trash` and their label; disabled Confirm uses the system disabled styling (approved brief §5, `19-settings-pages.md`).
- Every Phase 25 surface uses system semantic colors only. The visual check covers Light, Dark and Increase Contrast for the Filter Rules page and sheets, both filtered-empty views and the skip-cap footer, following the WCAG 2.2 AA line `03-front-page.md` gives for lists, menus and sheets.

---

## Residual Unstated Lines

None of these is a missing board, state or string, so none blocks planning. R1 and R2 are confirmed by the designer and R5 is decided by engineering; R3 and R4 are designer housekeeping (the behavior files gain the R1 and R2 lines and the designer's Section 8 confirmations in a later design session). Any other gap found while building stops that point only (`AGENTS.local.md` UI Work).

| ID | Line | Precedent followed | Owner |
| --- | --- | --- | --- |
| R1 | Hover on the editor's form controls (pickers, text fields, suggestion rows, Delete Rule row) is not written for Phase 25 | System form-control hover only on the editor controls; the suggestion rows keep the shipped My Tags `TagSuggestionView` hover | Confirmed by the designer |
| R2 | Keyboard reach of the mid-list skip-cap footer is not written | A normal `Button` after the last gallery in the list's Tab order, activated with Space or Return | Confirmed by the designer |
| R3 | `app/STATUS.md` Open work "Behavior files lack pointer and keyboard lines" (2026-11-29) still reads as open for the whole design | The Phase 25 boards now have pointer and keyboard lines in `02-home.md`, `03-front-page.md` and `19-settings-pages.md` (plus the Account row hover in `18-settings.md`); this spec treats Phase 25 as covered. The designer may narrow that entry | Designer housekeeping |
| R4 | `02-home.md` does not repeat that the Popular minimum rating and page range also apply to Home's Popular carousel | `REQUIREMENTS.md` `FILTER-08`; no visible change beyond section omission | Designer housekeeping |
| R5 | Whether the Tag field accepts namespace abbreviations (`f:catgirl`) and a full-width colon is not written in the design; the design only says an unrecognized namespace gets the unknown-namespace error | `25-RESEARCH.md` §3.2: abbreviations resolve to the full namespace and the full-width colon converts, both before validation; the stored and shown key is the full lowercased `namespace:tag` | Decided by engineering (technical input normalization, `25-RESEARCH.md` §3.2) |

---

## Checker Revision 1 Resolution

| Item | Resolution in this revision |
| --- | --- |
| D1 Copywriting (BLOCK) | G1 and G3 resolved (below). FLAGs: "Reload", "Edit" and "Delete" stay single words as system conventions and reused keys. "This rule already exists." is final approved copy; the fix path is the field itself, which stays focused or editable with Confirm disabled. The site-list end-of-list view offers only "Reload" by product ruling: no Filter Rules link (`FILTER-10`), because the cause can also be My Tags Hidden or the Popular rating and page range. "Your active filters" is final copy and deliberately covers every filter source; the `25-RESEARCH.md` §1.1 naming guard concerns the page title and code names, which stay "Filter Rules". |
| D2 Visuals (BLOCK) | Home filtered-empty now has `Home-FilteredEmpty-iPhone` and `Home-FilteredEmpty-iPad`; the `Home-Sections-States` citation is corrected (M1). Focal points named per screen. |
| D3 Color (FLAG) | Tint list corrected: new tint only on the skip-cap footer; system controls keep their system tint (menu pickers drawn with `PopUpButton`, text caret, tab bar selection). 60/30/10 stated as not applicable. |
| D4 Typography (PASS) | Unchanged. |
| D5 Spacing (FLAG) | Off-grid behavior-line spacings recorded as the design's, built as written. |
| D6 Registry (PASS) | Unchanged. |
| D7 Inventory (FLAG) | Provenance line added with a re-runnable command; table labeled non-exhaustive; `TitleWidowGuard`, `GalleryList`, `GalleryAnchoredList`, `ProgressView`, `NavigationStack` and the Home components added. |
| G1 Uploader helper | Ruled and drawn: "Hides galleries uploaded by this exact uploader name." (`filter_rules.helper.uploader`), Uploader Helper cell on `FilterRules-Editor-States`. |
| G2 Unknown-namespace board | Drawn: Unknown Namespace Error cell (`femal:catgirl`). |
| G3 Home filtered-empty | Ruled and drawn: Home description key, no button, top-aligned, More below, toolbar Reload only, VoiceOver and keyboard order in `02-home.md`. |
| G4 iPad Filter Rules boards | Drawn: `FilterRules-iPad`, `FilterRules-Editor-iPad` (stacked sheet). |
| G5 Pointer lines | Written in `19-settings-pages.md`, `02-home.md`, `03-front-page.md` and the approved brief; residual R1. |
| G6 Keyboard lines | Written: ⌘N, ⌘⌫, Return, Esc, Tab orders, initial focus; residual R2. |
| G7 VoiceOver and Voice Control | Written: error announcement with debounce, Confirm labels and dimmed trait, focus after close, Voice Control names. |
| G8 Text input traits | Written: traits, trimming, case rules, storage and display. |
| G9 Contrast | System semantic colors, Light, Dark and Increase Contrast in the visual check, non-color cues. |
| G10 English only | Not a design gap: the 6-locale pack (36 keys) is the source; the implementation writes the catalogs from it. |
| G11 Home Popular rating and page range | Product ruled: applies (`FILTER-08` reworded); residual R4 for the behavior file. |
| G12 STATUS drift | Fixed in the design: `FrontPage-States` is current. |
| M1 | Corrected: `Home-Sections-States` holds Toplists and More only; Home filtered-empty cites its own boards. |
| M2 | Folded into G3: no button, so one "Reload". |
| M3 | Kind switching written (Section 3). |
| M4 | Validation timing and precedence written (Section 3). |
| M5 | Tag suggestion rules written (Section 3). |
| M6 | Tag storage, display (site key, lowercased, canonical per RESEARCH §3.2, R5 decided by engineering) and VoiceOver reading written (Sections 2 and VoiceOver). |
| M7 | `FILTER-10` reworded; recorded in [Requirement Wording](#requirement-wording-filter-08-and-filter-10), with the remaining `ROADMAP.md` criterion 4 wording noted. |
| M8 | Live-edit, Date Seek and Jump to Page mapping recorded in Section 6. |
| M9 | RESEARCH noted as predating the design; macOS and visionOS item out of scope. |
| M10 | Status line fixed: `status: draft`, `design_coverage: covered`, stop-and-ask kept only for gaps found while building. |

---

## Out of Scope (Do Not Build)

From `.planning/REQUIREMENTS.md` (Out of Scope and Future Requirements) and the behavior lines:

- Hidden-galleries count or reveal toggle on site lists; explicit-search exemption for a blocked tag or uploader.
- A Filter Rules link or any button inside the Home filtered-empty view; a Filter Rules link on the site-list filtered-empty view.
- Hiding commenters (Blocked Users stays comment-only), regex rules, cross-device sync of rules.
- Any filtering, filtered-empty state or skip-cap footer on Favorites, History (including Search's Recently Viewed) or Downloads (`FILTER-09`).
- A Block or Hide item in the Gallery Detail tag menu.
- Any change to the `FiltersView` sheet (`FILTER-08` is applied on the device only).
- macOS and visionOS UI (`FilterRules-Mac`, `Settings-Account-Mac`, `Settings-Vision`, `SettingsPages-Vision`, and the macOS and visionOS lines of `02-home.md` are proposals for later phases).

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
| --- | --- | --- |
| None (native SwiftUI app, no component registry) | None | not applicable |

---

## Checker Sign-Off

- [x] Dimension 1 Copywriting: PASS
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: PASS

**Approval:** approved (checker round 2, revision 2; revision 3 records the designer's confirmations and the R5 engineering decision)
