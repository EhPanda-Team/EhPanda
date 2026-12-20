---
phase: 25
slug: in-app-filters-for-site-lists
status: draft
design_file: "../ehpanda-design/app/ehpanda-app.pen"
design_updated: "2026-12-20"
design_state: "Complete (Phase 22, Phase 23, Phase 24 Favorites Actions, Phase 25 Filter Rules, and live textSize updates)"
design_coverage: mapped-with-gaps
platforms: "iOS, iPadOS"
shadcn_initialized: false
preset: none
created: 2026-12-20
updated: 2026-12-20
---

# Phase 25 - UI Design Contract

> Design index and interaction, pointer, keyboard and accessibility contract for Phase 25 In-App Filters for Site Lists (`FILTER-01` to `FILTER-12`), aligned with `25-RESEARCH.md` (storage option C, `@Shared(.siteFilterRules)`) and `../ehpanda-design/app/ehpanda-app.pen`.
>
> This document is an index into the primary `.pen` design, not a second design. It carries no design token values (no raw colors or point measurements): read tokens, sizing and visual styling directly from `../ehpanda-design/app/ehpanda-app.pen` via `pen-mcp`, `../ehpanda-design/app/README.md`, `../ehpanda-design/app/kit-mapping.md`, and the existing SwiftUI components in `AppPackage/Sources/`. Every user-facing string below is quoted from a board or a behavior line; none is authored here.
>
> The design covers every UI-facing requirement. The specific elements it still leaves open are listed in [Design Gaps and Ambiguities](#design-gaps-and-ambiguities); per the repository's UI rules, the executor stops on each listed point and asks, and goes on with work that does not depend on it.

---

## Design Index (Primary `.pen` Design)

Recorded from the **Primary design (.pen)** table in `../ehpanda-design/app/STATUS.md`:

| Field | Value |
| --- | --- |
| Primary design file | `../ehpanda-design/app/ehpanda-app.pen` |
| Updated | `2026-12-20` |
| Revision note (State) | `Complete (Phase 22, Phase 23, Phase 24 Favorites Actions, Phase 25 Filter Rules, and live textSize updates)` |
| Reference docs | `../ehpanda-design/app/STATUS.md`, `../ehpanda-design/app/README.md`, `../ehpanda-design/app/kit-mapping.md` |
| How the boards were read | `pen-mcp` was not available to the UI researcher; board text and structure were read from the saved `.pen` file read-only. The executor reads the boards through `pen-mcp` and exports them in Light and Dark and at the live `textSize` sizes before building. |

### Platform Scope

- **Built in this phase:** iOS and iPadOS only.
- **Not built in this phase:** the macOS and visionOS proposal boards that mention Filter Rules (`FilterRules-Mac`, `Settings-Account-Mac`, `Settings-Vision`, `SettingsPages-Vision`) belong to the future macOS and visionOS phases and their own design-review checkpoint. Phase 25 adds no macOS or visionOS UI; it only keeps shared code compiling (`Build macOS` and `Build visionOS` checks, `Scripts/lint/platform_build_check.py`) with no UIKit or AppKit in shared modules.

### New Phase 25 Boards and Components

| Section | Board / Component | Scope |
| --- | --- | --- |
| Components | `FilterRuleRow`, `FilterRuleRow-Spec` | Stacked value-over-kind rule row, Light and Dark, including a long title keyword specimen that wraps |
| Components | `FetchMoreFooter-Spec` (extended) | Adds the `FetchMoreFooter (skip-capped)` specimen beside loading and failed, Light and Dark |
| 03. Front Page | `FrontPage-States` | Shared filtered-empty first page: Skip-Capped (Load More) and End of List (Reload), on iPhone and on iPad |
| 19. Settings Pages | `FilterRules-iPhone` | Filter Rules page with four rules (one of each kind) and the section footer |
| 19. Settings Pages | `FilterRules-Empty-iPhone` | Empty Filter Rules page |
| 19. Settings Pages | `FilterRules-ContextMenu-iPhone` | Rule row lifted with the Edit / Delete context menu |
| 19. Settings Pages | `FilterRules-Add-iPhone` | New Rule sheet, Tag kind, with local tag suggestions |
| 19. Settings Pages | `FilterRules-Edit-iPhone` | Edit Rule sheet, Title Keyword kind, with Delete Rule |
| 19. Settings Pages | `FilterRules-Editor-States` | Namespace picker kind, Malformed Tag error, Duplicate Rule error (each with its accessibility-size stacked layout on the live `textSize` axis) |

### Updated Existing Boards

| Section | Board | Change |
| --- | --- | --- |
| 18. Settings | `Account-iPhone` | Filter Rules row directly below Blocked Users in the same section, count `4` |
| 18. Settings | `Account-SignedOut-iPhone` | Filter Rules row directly below Blocked Users, count `0`, visible signed out |

### Affected Sections and Behavior Files

| Section | Behavior File | Boards Built From | Code Area |
| --- | --- | --- | --- |
| 02. Home | `../ehpanda-design/app/behavior/02-home.md` | `Home-iPhone`, `Home-iPad`, `Home-Sections-States` (section omission, Home filtered-empty, live re-filtering) | `AppPackage/Sources/HomeFeature/` (`HomeSectionsView.swift`, `HomeView+Sections.swift`, `HomeReducer`) |
| 03. Front Page | `../ehpanda-design/app/behavior/03-front-page.md` (canonical "Every gallery list" rules) | `FrontPage-States`, `FetchMoreFooter-Spec`, existing Front Page boards | `AppPackage/Sources/GalleryListComponents/GalleryList.swift`, `AppPackage/Sources/AppComponents/StateViews.swift`, `AppPackage/Sources/HomeFeature/FrontPage/` |
| 04. Popular | `../ehpanda-design/app/behavior/04-popular.md` | `Popular-iPhone`, `Popular-Grid-iPhone`, `Popular-iPad`, `Popular-Grid-iPad` | `AppPackage/Sources/HomeFeature/Popular/` |
| 05. Watched | `../ehpanda-design/app/behavior/05-watched.md` | Existing Watched boards (delegates to 03) | `AppPackage/Sources/HomeFeature/Watched/` |
| 06. Toplists | `../ehpanda-design/app/behavior/06-toplists.md` | Existing Toplists boards (delegates to 03, per period) | `AppPackage/Sources/HomeFeature/Toplists/` |
| 11. Search | `../ehpanda-design/app/behavior/11-search.md` | Existing Search Results boards (delegates to 03) | `AppPackage/Sources/SearchFeature/` |
| 12. Quick Search | `../ehpanda-design/app/behavior/12-quick-search.md` | Existing Filters boards (no UI change) | `AppPackage/Sources/FiltersFeature/` (unchanged UI) |
| 14. Gallery Pages | `../ehpanda-design/app/behavior/14-gallery-pages.md` | Existing Detail Search boards (delegates to 03) | `AppPackage/Sources/GalleryFeature/GallerySearch/` |
| 18. Settings | `../ehpanda-design/app/behavior/18-settings.md` | `Account-iPhone`, `Account-SignedOut-iPhone`, `Settings-iPad` | `AppPackage/Sources/SettingFeature/AccountSetting/` |
| 19. Settings Pages | `../ehpanda-design/app/behavior/19-settings-pages.md` | All `FilterRules-*` boards, `FilterRuleRow-Spec` | `AppPackage/Sources/SettingFeature/FilterRules/` (new) |
| 22. States | `../ehpanda-design/app/behavior/22-empty-loading-error-states.md` | `NotFound-iPhone`, `NotFound-iPad` (unchanged; filtered-empty replaces them only when filters caused the emptiness) | `AppPackage/Sources/AppComponents/StateViews.swift` |

Unchanged on purpose (`FILTER-09`): sections 07 History, 09 Favorites, 10 Downloads and the Search root's Recently Viewed have no Phase 25 board or behavior change.

---

## Design System

| Property | Value |
| --- | --- |
| Tool | none (native SwiftUI; no web design system) |
| Preset | not applicable |
| Component library | SwiftUI system components named in each behavior file's "System elements" line, mapped in `../ehpanda-design/app/kit-mapping.md` |
| Icon library | SF Symbols through `SFSafeSymbols` (`systemSymbol:`) |
| Font | System font with Dynamic Type text styles (`../ehpanda-design/app/README.md`) |

Component Inventory: omitted, because `Tool: none` (no installed design-system package to enumerate). The design components this phase uses are listed in the `../ehpanda-design/app/STATUS.md` Components table:

| Design component | Code | Used for |
| --- | --- | --- |
| `FilterRuleRow` (new) | `AppPackage/Sources/SettingFeature/FilterRules/` | Rule rows |
| `FetchMoreFooter` (new `.skipCapped` state) | `AppPackage/Sources/AppComponents/StateViews.swift` | Mid-list skip-cap footer |
| `ContentUnavailableView` | `AppPackage/Sources/AppComponents/StateViews.swift` | Filter Rules empty, filtered-empty first page, Home filtered-empty |
| `ErrorView`, `LoadingView` | `AppPackage/Sources/AppComponents/StateViews.swift` | Unchanged site-error, not-found and loading states |
| `TagSuggestionView` | `AppPackage/Sources/AppComponents/TagSuggestionView.swift` | Local suggestions in the Tag kind editor |
| System: `List`, `ListSection`, `Row`, `Form`, `Picker` (`.menu`), `LabeledContent`, `TextField`, `Sheet`, `ContextMenu`, `SwipeActions`, `ToolbarItem`, `NavigationBar`, `ScrollEdgeEffect`, `Button` | SwiftUI | Per `kit-mapping.md` |

## Spacing, Typography and Color

Not restated here (repository rule: a UI-SPEC carries no token values). Read spacing from `Foundations-Spacing`, type from `Foundations-Typography` and color from `Foundations-Color` in the `.pen` file, mapped to SwiftUI semantic styles and Dynamic Type text styles in `../ehpanda-design/app/README.md`. The text styles, semantic colors and modifiers the Phase 25 behavior lines name are part of the contract and are quoted in [Surface and Component Contract](#surface-and-component-contract). Color roles in this phase, as the design assigns them:

- **Tint (accent):** the skip-cap footer's "Load More" label, and the existing tint uses on reused components. Nothing else in Phase 25 takes the tint.
- **Destructive red:** the trailing swipe Delete (`trash`), the context menu "Delete", the Edit sheet's "Delete Rule" row, and the editor's validation error text (always paired with `exclamationmark.circle.fill`).
- **Secondary:** the rule row's kind label, the editor's helper footer, and the skip-cap footnote.
- **Glass capsule buttons:** the filtered-empty and Filter Rules empty actions use the capsule glass button named in `03-front-page.md`.

---

## Requirement Coverage Map

| Req | UI-facing? | Boards | Behavior lines | States covered |
| --- | --- | --- | --- | --- |
| `FILTER-01` | Yes | `Account-iPhone`, `Account-SignedOut-iPhone`, `FilterRules-iPhone`, `FilterRules-Empty-iPhone`, `FilterRules-ContextMenu-iPhone`, `FilterRules-Add-iPhone`, `FilterRules-Edit-iPhone`, `FilterRules-Editor-States`, `FilterRuleRow-Spec` | `18-settings.md` (Account row), `19-settings-pages.md` (FilterRules section) | Populated, empty, context menu, add, edit, delete (swipe, menu, Delete Rule), validation errors, long values wrapping, accessibility-size stacking |
| `FILTER-02` | Yes | `FilterRules-Edit-iPhone` (Title Keyword), `FilterRuleRow-Spec` (long keyword) | `19-settings-pages.md` | Keyword field, helper footer, duplicate error |
| `FILTER-03` | Yes | `FilterRules-iPhone` (Uploader row) | `19-settings-pages.md` | Row only; no board draws the Uploader editor, and its helper footer copy is missing (Gap G1) |
| `FILTER-04` | Yes | `FilterRules-Add-iPhone` (Tag + suggestions), `FilterRules-Editor-States` (Malformed Tag Error) | `19-settings-pages.md` | Tag field, local suggestions, helper footer, malformed error; unknown-namespace error has copy but no board (Gap G2) |
| `FILTER-05` | Yes | `FilterRules-Editor-States` (Namespace Picker), `FilterRules-iPhone` (Namespace row) | `19-settings-pages.md` | Namespace menu picker over the 13 `TagNamespace` cases, helper footer |
| `FILTER-06` | Yes (list states) | `FrontPage-States`, existing list boards of 03, 04, 05, 06, 11, 14; Home boards | `02-home.md`, `03-front-page.md`, `04-popular.md`, `05-watched.md`, `06-toplists.md`, `11-search.md`, `14-gallery-pages.md` | Hidden galleries removed; Home section omission; Home filtered-empty has behavior and copy but no board (Gap G3) |
| `FILTER-07` | Copy only | `FilterRules-iPhone` (footer) | `19-settings-pages.md` (footer copy) | Order stated in the footer; no separate UI |
| `FILTER-08` | No UI change | Existing Popular and Filters boards | `04-popular.md`, `12-quick-search.md` | Filters sheet unchanged; Popular filtered-empty uses End of List |
| `FILTER-09` | No UI change | None (07, 09, 10 unchanged) | `03-front-page.md` ("never applies to Favorites, History, or Downloads"), footer copy | Not filtered, no filtered-empty state |
| `FILTER-10` | Yes | `FrontPage-States`, `FetchMoreFooter-Spec` | `03-front-page.md` (skip-cap footer, filtered-empty first page), delegations in 04, 05, 06, 11, 14 | Skip-capped first page (Load More), end of list (Reload), mid-list skip-cap footer; never "Not Found" |
| `FILTER-11` | Yes | `Account-SignedOut-iPhone` | `18-settings.md`, `19-settings-pages.md` (footer "even when logged out") | Row visible and page reachable signed out |
| `FILTER-12` | Yes (motion and focus) | None (behavior only) | `03-front-page.md`, `02-home.md` (live re-filtering) | In-place re-filter, anchor kept, Reduce Motion, VoiceOver focus recovery |

---

## Surface and Component Contract

### 1. Account Row "Filter Rules" (`FILTER-01`, `FILTER-11`)

From `18-settings.md` (Account-iPhone, Account-SignedOut-iPhone) and the two Account boards:

- Sits directly below "Blocked Users" in the same inset-grouped section, with no header or footer, visible signed in and signed out.
- Matches `BlockedUsersRow` identically: leading `.body` title, trailing monospaced count including `0`, disclosure chevron, full-row `Button` with `.cellRowHover()` (code precedent: `AccountSettingView.swift`, `.withArrow()`, `.accessibilityLabel` plus `.accessibilityValue`).
- Pushes the Filter Rules page on the Settings stack; on regular-width iPad it pushes inside the Settings modal form sheet (`Settings-iPad`).

### 2. Filter Rules Page (`FILTER-01` to `FILTER-05`, `FILTER-07`, `FILTER-09`, `FILTER-11`)

From `19-settings-pages.md` (FilterRules section) and `FilterRules-iPhone`, `FilterRules-ContextMenu-iPhone`, `FilterRuleRow-Spec`:

- Title "Filter Rules": `.inlineLarge` on iPhone and compact iPad; `.large` inside the Settings modal form sheet on regular-width iPad. Back button, soft top scroll edge and the soft bottom edge with extra room under the floating tab bar (section 19 header rules). Add the page to `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` with `.platformScrollEdgeEffect(.soft, for: .top)`.
- Toolbar: one trailing Add Rule button (`plus`). No Edit mode, no Clear All.
- One unified inset-grouped `List` section, sorted alphabetically by displayed value (`localizedStandardCompare`), ties broken by kind order Title Keyword, Uploader, Tag, Namespace. The four rows on `FilterRules-iPhone` are drawn in this order.
- Section footer: the explanatory footer in the [Copywriting Contract](#copywriting-contract).
- `FilterRuleRow`: a full-width button (`.cellRowHover()`) stacking the value (`.body`, `.primary`, `lineLimit(nil)`) over the kind label (`.subheadline`, `.secondary`, `lineLimit(nil)`), with the larger value-to-kind spacing at AX1 to AX5 that the behavior line gives. Namespace rules show the localized `TagNamespace.value` as the value (`Reclass`). Long values wrap with no truncation (`FilterRuleRow-Spec` long keyword specimen).
- Row actions:
  - Tap opens Edit Rule.
  - Trailing swipe Delete (`trash`, red), full swipe allowed, removes immediately with no confirmation.
  - Context menu (`FilterRules-ContextMenu-iPhone`): "Edit" (`square.and.pencil`), destructive "Delete" (`trash`, red, immediate, no confirmation).
  - No confirmation dialog anywhere on this page, so the dialog-placement rule in `AGENTS.md` has nothing to anchor.
- Empty (`FilterRules-Empty-iPhone`): `ContentUnavailableView` overlaid on the empty list (grouped background and title stay), `eye.slash`, title wrapped in `TitleWidowGuard`, description, and the capsule glass "Add Rule" button; wrapped in a scroll fallback at AX1 to AX5. Same overlay pattern as `BlockedUsers-Empty-iPhone`, so deleting the last rule keeps the screen in place.

### 3. New Rule and Edit Rule Sheets (`FILTER-01` to `FILTER-05`)

From `19-settings-pages.md` and `FilterRules-Add-iPhone`, `FilterRules-Edit-iPhone`, `FilterRules-Editor-States`:

- Container: native large `.sheet` on iPhone; centered form sheet on iPad. `NavigationStack`, `.inline` title "New Rule" or "Edit Rule", soft top scroll edge (add to the scroll-edge inventory as a presentation root).
- Leading Close (`xmark`, `.cancellationAction`, Esc); trailing Confirm (`checkmark`, `.confirmationAction`, Return), disabled while the value is blank, malformed or a duplicate. Code precedent for the role buttons and their system labels: `MyTagEditorView` (`Button(role: .close)`, `Button(role: .confirm)`).
- Section 1:
  - Native menu `Picker` "Type" with the four kinds, editable in both New and Edit.
  - Then the kind's control:
    - Title Keyword: "Keyword" vertical-expanding `TextField`, prompt "Word or phrase".
    - Uploader: "Uploader" vertical-expanding `TextField`, prompt "Uploader name".
    - Tag: "Tag" `TextField` with the non-translated `namespace:tag` prompt (a `shouldTranslate: false` key with every locale filled), plus inline local `TagSuggestionView` rows from local `tagTranslator.translations` with zero network requests, hidden silently when Enhanced Tags is off or nothing matches (`FilterRules-Add-iPhone` shows two suggestions and the existing "Found 2 matches." count line).
    - Namespace: native menu `Picker` "Namespace" over all 13 `TagNamespace` cases.
  - Above Large, each form row stacks its label above its field or picker (the `AX Stack` layers on the boards).
- Section 1 footer: the kind's helper text in `.secondary`, or, while invalid, `exclamationmark.circle.fill` plus red error text in its place, with Confirm kept disabled.
- Section 2 (Edit only): a single destructive "Delete Rule" row (red) that deletes immediately with no confirmation and dismisses the sheet.

### 4. Filtered-Empty First Page on Site Lists (`FILTER-06`, `FILTER-08`, `FILTER-10`)

From `03-front-page.md` (Every gallery list) and `FrontPage-States`; applies to sections 03, 04, 05, 06, 11 and 14 by delegation, never to Favorites, History or Downloads:

- Replaces `ErrorView(.notFound)` whenever active filters hide every gallery on the first page. It never says "Not Found" and never shows a hidden-galleries count or a reveal toggle. `ErrorView(.notFound)` stays for a site result that is genuinely empty.
- `ContentUnavailableView` centered under the filter or search bar and above the tab bar, in a scroll fallback at AX1 to AX5 so the button never clips; `eye.slash`; title wrapped in `TitleWidowGuard`; one capsule glass button (`.platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))`, `.interactiveHover(.highlight, in: .capsule)`).
- Two states:
  - **Skip-capped with more pages remaining:** Load More description and "Load More" button, which continues fetching past the cap.
  - **End of list, or a single-page list such as Popular:** End of List description and "Reload" button, which reloads the list.
- Popular (`04-popular.md`) always uses End of List. Toplists (`06-toplists.md`) applies the state per period.

### 5. Mid-List Skip-Cap Footer (`FILTER-10`)

From `03-front-page.md` and `FetchMoreFooter-Spec` (`FetchMoreFooter (skip-capped)`):

- When pagination hits the consecutive-empty-page skip cap while more site pages exist, `FetchMoreFooter` shows `.skipCapped` after the last row or under the grid: a full-width centered stack of the secondary footnote above a full-width "Load More" button (`Label` with `arrow.down.circle`, `.subheadline.weight(.medium)`, tint, the rounded-rect `.interactiveHover(.highlight, ...)` and the minimum target height the behavior line gives).
- Tapping resets the skip counter and resumes loading (the footer's `ProgressView`).
- Distinct from the existing loading spinner and the red retry symbol after a failure, which are unchanged.

### 6. Home (`FILTER-06`, `FILTER-08`, `FILTER-12`)

From `02-home.md`:

- A gallery section emptied by filter rules is left out: the carousel needs at least one gallery, the Front Page wall at least two, each Toplists column hides when empty.
- Home never stalls on `LoadingView` when Popular filters empty while other sections or More cards remain: `LoadingView` clears as soon as the initial fetch completes.
- Filtered-empty Home: the End of List filtered-empty state (`eye.slash`, title, End of List description, capsule glass "Reload") only when Popular, Front Page and Toplists all filter empty after load. On iOS and iPadOS the More cards stay below it so History and other unaffected destinations stay reachable. No board draws this state (Gap G3).
- Live re-filtering re-filters Home sections in place without refetching.

### 7. Live Re-Filtering (`FILTER-12`)

From `03-front-page.md` and `02-home.md`:

- A rule change re-filters active site lists and Home in place immediately, with no refetch and no jump to the top: the top visible gallery stays anchored while visible, else the nearest remaining gallery holds the position.
- Standard motion animates row and cell removal; Reduce Motion applies the change instantly with no animation.
- If a rule hides the VoiceOver-focused gallery, focus moves to the next visible gallery, the previous one if it was last, or the filtered-empty heading.

### 8. Popular On-Device Rating and Page Range (`FILTER-08`)

From `04-popular.md` and `12-quick-search.md`: the Global `FiltersView` minimum rating and page range apply on-device to Popular alongside the filter rules, with no change to the `FiltersView` UI.

---

## Copywriting Contract

All English copy is quoted verbatim from the cited board or behavior line. It is added to the 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) with no em dashes; the design provides English only (Gap G10). Symbols use `SFSafeSymbols`.

| Element | English Copy | Symbol | Source |
| --- | --- | --- | --- |
| Account row title, page title, Voice Control name | `Filter Rules` | chevron (`.withArrow()`) | `Account-iPhone`, `Account-SignedOut-iPhone`, `FilterRules-iPhone`, `18-settings.md` |
| Account row VoiceOver | `Filter Rules, 4` / `Filter Rules, 0` (label plus count value) | N/A | `18-settings.md` |
| Primary CTA: toolbar add button (accessibility label) and empty-state button | `Add Rule` | `plus` (toolbar) | `19-settings-pages.md`, `FilterRules-Empty-iPhone` |
| Rules section footer | `Matching galleries are hidden from site lists on this device, even when logged out, without affecting Favorites, History, or Downloads. When logged in, enabled Hidden tags in My Tags apply first, followed by these rules.` | N/A | `FilterRules-iPhone`, `19-settings-pages.md` |
| Empty state heading | `No Rules Yet` | `eye.slash` | `FilterRules-Empty-iPhone` |
| Empty state body | `Add a rule to hide galleries from site lists by title keyword, uploader, tag, or namespace.` | N/A | `FilterRules-Empty-iPhone` |
| Rule kinds (picker options, row kind labels, VoiceOver kind, Voice Control) | `Title Keyword`, `Uploader`, `Tag`, `Namespace` | N/A | `FilterRuleRow-Spec`, `19-settings-pages.md` |
| Namespace values | Existing localized `TagNamespace.value` (for example `Reclass`) | N/A | `19-settings-pages.md` |
| Rule row VoiceOver | `<Kind>, <Value>`, hint `Edits this rule.` | N/A | `19-settings-pages.md` |
| Row context menu and Actions rotor | `Edit` / `Delete` | `square.and.pencil` / `trash` | `FilterRules-ContextMenu-iPhone`, `19-settings-pages.md` |
| Swipe action | Delete (`trash`, red) | `trash` | `19-settings-pages.md` |
| Sheet titles | `New Rule` / `Edit Rule` | N/A | `FilterRules-Add-iPhone`, `FilterRules-Edit-iPhone` |
| Sheet Close / Confirm | System role buttons (`xmark`, `checkmark`) | `xmark` / `checkmark` | `19-settings-pages.md` |
| Kind picker label | `Type` | `chevron.up.chevron.down` (menu picker) | `FilterRules-Add-iPhone` |
| Field labels | `Keyword`, `Uploader`, `Tag`, `Namespace` | N/A | Boards, `19-settings-pages.md` |
| Field prompts | `Word or phrase` (Keyword), `Uploader name` (Uploader), `namespace:tag` (Tag, non-translated) | N/A | `19-settings-pages.md`, `FilterRules-*` boards |
| Helper footer: Title Keyword | `Hides galleries whose title contains this text, ignoring capitalization.` | N/A | `FilterRules-Edit-iPhone` |
| Helper footer: Tag | `Enter a tag in namespace:tag format to hide galleries with it.` | N/A | `FilterRules-Add-iPhone` |
| Helper footer: Namespace | `Hides galleries with any tag in this namespace.` | N/A | `FilterRules-Editor-States` |
| Helper footer: Uploader | Not in the design (Gap G1) | N/A | None |
| Error state: malformed tag | `Enter a tag in namespace:tag format.` | `exclamationmark.circle.fill` | `FilterRules-Editor-States`, `19-settings-pages.md` |
| Error state: unknown namespace | `Enter a recognized tag namespace before the colon.` | `exclamationmark.circle.fill` | `19-settings-pages.md` (no board, Gap G2) |
| Error state: duplicate rule | `This rule already exists.` | `exclamationmark.circle.fill` | `FilterRules-Editor-States`, `19-settings-pages.md` |
| Tag suggestion count | Existing `TagSuggestionView` copy (`Found 2 matches.` on the board) | N/A | `FilterRules-Add-iPhone` |
| Destructive: Edit sheet delete row | `Delete Rule`: no confirmation; deletes immediately and dismisses the sheet | N/A | `FilterRules-Edit-iPhone`, `19-settings-pages.md` |
| Destructive: row Delete (swipe and context menu) | No confirmation; immediate removal | `trash` | `19-settings-pages.md` |
| Filtered-empty heading (site lists and Home) | `No Visible Galleries` | `eye.slash` | `FrontPage-States`, `02-home.md`, `03-front-page.md` |
| Filtered-empty body, skip-capped | `Your active filters hid all galleries on the pages checked so far. Load more to check additional pages.` | N/A | `FrontPage-States` |
| Filtered-empty body, end of list (also Home) | `Your active filters hid all galleries across every available page in this list.` | N/A | `FrontPage-States`, `02-home.md` |
| Filtered-empty buttons | `Load More` (skip-capped) / `Reload` (end of list, Popular, Home) | N/A | `FrontPage-States`, `02-home.md`, `04-popular.md` |
| Skip-cap footer footnote | `Recent pages had no visible galleries after filtering.` | N/A | `FetchMoreFooter-Spec` |
| Skip-cap footer button | `Load More` | `arrow.down.circle` | `FetchMoreFooter-Spec`, `03-front-page.md` |
| Site not-found (unchanged) | `Not Found`, `There seems to be nothing here.` | existing | `22-empty-loading-error-states.md` |

---

## Pointer, Keyboard and Accessibility Contract

Lines marked **Not stated** are open: the behavior files say nothing about them, so the executor asks before building them (repository UI rule) instead of choosing. They are collected in [Design Gaps and Ambiguities](#design-gaps-and-ambiguities).

### Live Hover Input Rule

Hover availability is judged from the input present right now, never from device type, idiom, screen size or user agent. An iPhone or iPad with a trackpad or mouse hovers. Every hover effect below follows live input and reacts when it changes.

### Pointer (iOS and iPadOS, Live Pointer Input)

| Surface | Hover effect | Pointer style | Secondary click | Drag |
| --- | --- | --- | --- | --- |
| Account "Filter Rules" row | `.cellRowHover()` (`18-settings.md`) | Not stated | Not stated | Not stated |
| Filter Rules rule rows | `.cellRowHover()` (`19-settings-pages.md`) | Not stated | Opens the Edit / Delete context menu | No drag |
| Add Rule toolbar button | Not stated | Not stated | Not stated | Not stated |
| Empty-state "Add Rule" capsule button | Not stated | Not stated | Not stated | Not stated |
| Editor controls (Type and Namespace pickers, text fields, suggestion rows, Delete Rule, Close, Confirm) | Not stated | Not stated | Not stated | Not stated |
| Filtered-empty "Load More" / "Reload" | `.interactiveHover(.highlight, in: .capsule)` (`03-front-page.md`) | Not stated | Not stated | Not stated |
| Skip-cap footer "Load More" | Rounded-rect `.interactiveHover(.highlight, ...)` (`03-front-page.md`) | Not stated | Not stated | Not stated |
| Gallery rows and cells on filtered lists | Unchanged (`03-front-page.md` Every gallery list pointer line) | Default | Unified context menu | No drag |

### Keyboard (iPadOS and iOS with a Hardware Keyboard, Full Keyboard Access)

- **Editor sheet default and cancel:** Return runs Confirm (`.confirmationAction`, only while enabled); Esc runs Close (`.cancellationAction`) (`19-settings-pages.md`).
- **Filtered-empty first page:** hardware keyboard focus lands on the action button (`03-front-page.md`).
- **Gallery lists:** unchanged Tab and arrow navigation, Space or Return opens Detail (`03-front-page.md`).
- **Not stated:** keyboard shortcuts and their menu commands on iPadOS (Add Rule; deleting a focused rule, which only `FilterRules-Mac` defines as Delete or Backspace); Tab and focus order on the Filter Rules page, its empty state and the editor (including which field has focus when the sheet opens and where the suggestion rows and Delete Rule sit in the order); Space or Return on a rule row; keyboard reach of the skip-cap footer; keyboard focus on the Home filtered-empty state.

### VoiceOver

- **Account row:** one combined button, "Filter Rules, 4" or "Filter Rules, 0" (`18-settings.md`).
- **Rule row:** one combined element "<Kind>, <Value>", hint "Edits this rule.", Actions rotor "Edit" and "Delete". After a delete, focus moves to the next rule, the previous rule if it was last, or the empty-state title (`19-settings-pages.md`).
- **Add Rule toolbar button:** accessibility label "Add Rule".
- **Filtered-empty state:** heading first (header trait), then the description, then the action button (`03-front-page.md`).
- **Skip-cap footer:** read as a single "Load More" button (`03-front-page.md`).
- **Live re-filtering:** focus recovery to the next visible gallery, the previous one, or the filtered-empty heading (`03-front-page.md`).
- **Not stated:** announcement when a validation error appears or clears; how disabled Confirm reads; focus after the sheet closes (Close, Confirm, or Delete Rule from the Edit sheet); reading of the local `TagSuggestionView` rows and the match count in this sheet; VoiceOver order of the Home filtered-empty state relative to the More cards.

### Voice Control

- Unique names: "Filter Rules", "Add Rule", "Title Keyword", "Uploader", "Tag", "Namespace", "Edit", "Delete", "Delete Rule" (`19-settings-pages.md`, `18-settings.md`). "Filter Rules" stays distinct from the existing "Filters" toolbar item and "Blocked Users".
- **Not stated:** names for the filtered-empty "Load More" / "Reload" and the skip-cap "Load More" (the visible titles are the presumed names, but no line says so).

### Dynamic Type (AX1 to AX5)

- Rule rows wrap value and kind with no truncation, with the larger spacing at accessibility sizes (`19-settings-pages.md`, `FilterRuleRow-Spec`).
- Editor rows stack label above field or picker above Large (`19-settings-pages.md`, the boards' `AX Stack` layers).
- Filter Rules empty state and filtered-empty state sit in a scroll fallback at AX1 to AX5, titles in `TitleWidowGuard` (`19-settings-pages.md`, `03-front-page.md`).
- Skip-cap footer: both lines wrap cleanly at AX1 to AX5 (`03-front-page.md`).
- The `.inlineLarge` Filter Rules title is verified at standard, AX1, AX3 and AX5 on iPhone and iPad, including cold entry and live size changes (`AGENTS.md` accessibility navigation policy).

### Reduce Motion

- Filter Rules: row insertion and deletion, empty-state swap and validation footer swap are instant (`19-settings-pages.md`).
- Site lists and Home: live re-filtering applies instantly with no animation (`03-front-page.md`, `02-home.md`).

### Contrast and Non-Color Cues

- Validation errors pair red text with `exclamationmark.circle.fill`; destructive actions pair red with `trash` and their label; rule kinds are text labels, never color.
- **Not stated:** an explicit contrast line (Light, Dark, Increase Contrast) for the Filter Rules page, editor footer, filtered-empty state and skip-cap footer. Section 03's contrast line covers menus, checkmarks and sheets only.

---

## Design Gaps and Ambiguities

No requirement is entirely uncovered. These specific elements are missing from, or unclear in, the design at Updated `2026-12-20`. Each is a stop-and-ask point for the executor (`AGENTS.local.md` UI Work, `../ehpanda-design/docs/developer.md`); a design change goes through a designer session that updates the `.pen` file, the behavior file and `app/STATUS.md`, and the plan then moves to the new Updated date.

| ID | Req | Gap or ambiguity | What exists |
| --- | --- | --- | --- |
| G1 | `FILTER-03` | **Uploader helper footer copy is missing.** The behavior line says section 1's footer shows "the per-kind helper text", but only Title Keyword, Tag and Namespace helpers exist. No board draws the Uploader kind in the editor. | Uploader label "Uploader" and prompt "Uploader name" (behavior line); Uploader row on `FilterRules-iPhone` |
| G2 | `FILTER-04` | **Unknown-namespace error has no board.** `FilterRules-Editor-States` draws Malformed Tag and Duplicate Rule only. | Copy "Enter a recognized tag namespace before the colon." and the shared error-footer pattern |
| G3 | `FILTER-06` | **Home filtered-empty state has no board** (iPhone or iPad). Not drawn: where the state sits relative to the More cards, whether the Reload toolbar button stays, VoiceOver and keyboard order. | `02-home.md` behavior line with copy; `FrontPage-States` for the shared view |
| G4 | `FILTER-01` | **No iPad boards for Filter Rules**: the page inside the Settings modal form sheet (`.large` title), and the editor as a centered form sheet over that sheet. Blocked Users has iPhone-only boards too. | `18-settings.md`, `19-settings-pages.md` iPad lines; `Settings-iPad` |
| G5 | `FILTER-01`, `FILTER-10` | **Pointer lines missing** (iPadOS and pointer-attached iPhone): pointer style on every Phase 25 surface; hover on the Add Rule toolbar button, the empty-state capsule button and the editor controls; secondary click and drag on the Account row, filtered-empty button and skip-cap footer. `app/STATUS.md` Open work ("Behavior files lack pointer and keyboard lines") records that every interactive iPad board without these lines counts as not covered. | Hover lines for rows, filtered-empty button and skip-cap footer; secondary click and no drag for rule rows |
| G6 | `FILTER-01`, `FILTER-06`, `FILTER-10` | **Keyboard lines missing**: iPadOS shortcuts and menu commands (Add Rule; deleting a focused rule), Tab and focus order on the page, empty state and editor, initial focus when the sheet opens, Space or Return on a rule row, skip-cap footer reach, Home filtered-empty focus. | Esc / Return in the editor; focus on the filtered-empty action |
| G7 | `FILTER-01`, `FILTER-10` | **VoiceOver and Voice Control details missing**: announcing a validation error, reading of disabled Confirm, focus after the sheet closes (Close, Confirm, Delete Rule), reading of local tag suggestions and their count in this sheet, Voice Control names of the filtered-empty and skip-cap buttons. | Row, Account row, filtered-empty and footer VoiceOver lines |
| G8 | `FILTER-02` to `FILTER-04` | **Text input traits not stated** for the Keyword, Uploader and Tag fields: autocapitalization, autocorrection, the Return key's role inside a vertical-expanding field (Confirm is bound to Return), and whether input is trimmed or case-normalized before the duplicate check. | My Tags editor precedent (no autocapitalization or autocorrection on its tag field), not carried over by any Filter Rules line |
| G9 | All UI | **No explicit contrast line** for the Phase 25 surfaces in Light, Dark and Increase Contrast. | Non-color cues (icon plus text) are stated |
| G10 | All UI | **English copy only.** Unlike `21-my-tags.md`, the Phase 25 behavior lines carry no 6-locale copy table. Nothing in this spec supplies the `de`, `ja`, `ko`, `zh-Hans` and `zh-Hant` strings; the plan must say where they come from. | English copy above |
| G11 | `FILTER-08` | **Scope of the on-device rating and page-range filter on Home.** `04-popular.md` and `12-quick-search.md` apply it to the Popular list; `02-home.md` speaks only of "in-app filter rules" for Home's Popular carousel. `25-RESEARCH.md` assumed Home Popular too. Product or technical decision, not a board. | Popular list lines |
| G12 | None (documentation) | **Design-repo drift.** The `app/STATUS.md` Open work entry on consolidated state boards still lists `FrontPage-States` among the retired per-section boards, while the Sections and Boards tables list `FrontPage-States` as the current filtered-empty board. This spec builds from the Sections and Boards tables (board present and `Current`); the designer should reconcile the Open work entry. | `FrontPage-States` board |

---

## Out of Scope (Do Not Build)

From `.planning/REQUIREMENTS.md` (Out of Scope and Future Requirements) and the behavior lines:

- Hidden-galleries count or reveal toggle on site lists; explicit-search exemption for a blocked tag or uploader.
- Hiding commenters (Blocked Users stays comment-only), regex rules, cross-device sync of rules.
- Any filtering, filtered-empty state or skip-cap footer on Favorites, History (including Search's Recently Viewed) or Downloads (`FILTER-09`).
- A Block or Hide item in the Gallery Detail tag menu.
- Any change to the `FiltersView` sheet (`FILTER-08` is applied on the device only).
- macOS and visionOS UI (`FilterRules-Mac`, `Settings-Account-Mac`, `Settings-Vision`, `SettingsPages-Vision` are proposals for later phases).

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
| --- | --- | --- |
| None (native SwiftUI app, no component registry) | None | not applicable |

---

## Checker Sign-Off

- [ ] Dimension 1 Copywriting: PASS
- [ ] Dimension 2 Visuals: PASS
- [ ] Dimension 3 Color: PASS
- [ ] Dimension 4 Typography: PASS
- [ ] Dimension 5 Spacing: PASS
- [ ] Dimension 6 Registry Safety: PASS
- [ ] Dimension 7 Inventory Provenance: PASS

**Approval:** pending
