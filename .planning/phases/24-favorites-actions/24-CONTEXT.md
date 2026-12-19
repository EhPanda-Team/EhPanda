# Phase 24: Favorites Actions - Context

**Gathered:** 2026-12-19
**Status:** Ready for Plan 24-01 (networking/client); UI plans (24-02 through 24-04) await approved Pen boards and 6-locale copy

<domain>
## Phase Boundary

Deliver complete favorites actions across Gallery Detail, all 8 standard `GalleryList` screens, and `Downloads` (`FAV-01` through `FAV-11`):
- **Gallery Detail filled-heart category menu (`FAV-01`..`FAV-03`, `FAV-07`, `FAV-08`, `FAV-10`):** Long-pressing (or pointer secondary-clicking) the filled heart opens an anchored pull-down menu listing all 10 favorite categories (user's custom names, falling back to `"Favorites N"`) with a system checkmark on the current category. Tapping another category moves the gallery via `POST favorites.php` (`ddact=favN`, `modifygids[]`) while preserving its favorite note and favorited timestamp; tapping the currently checked category removes it from favorites; plain tap on the filled heart continues to remove immediately with no confirmation; plain tap on the unfilled heart continues to open the 10-category add menu.
- **Row and grid context menus (`FAV-04`..`FAV-06`, `FAV-08`..`FAV-10`):** Add consistent favorites actions (`Add to Favorites` when not favorited; `Change Category` with heart symbol + destructive `Remove from Favorites` when favorited) on both list rows and grid cells across all 8 `GalleryList` screens (`Favorites`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Search Results`, `Tag / Uploader / Similar Search`) and `Downloads`. Removing from a row works even when the gallery detail page cannot load.
- **Write-safe networking, session sync, and verification (`FAV-06`..`FAV-11`):** Introduce `ModifyFavoritesRequest`, harden `FavorGalleryRequest` (`attempts: 1`, 2xx HTML verification), add `FavoritesClient` and session-scoped `@Shared(.favoriteMarks)`, reflect live changes immediately across Gallery Detail, Favorites lists, and History/Downloads rows, show the standard persistent error toast on failure without changing visible state, hide favorites actions when signed out, and verify note + timestamp preservation on a signed-in simulator (`FAV-11`).

Not in this phase:
- Home Root non-list cards/sections (`CardSlideSection`, `HomeFrontPageCell`, `GalleryRankingCell`) and Search Root's horizontal Recently Viewed strip (`GalleryHistoryCell`).
- Multi-select batch editing UI (Phase 28; Phase 24 builds the batch-ready `ModifyFavoritesRequest` / `FavoritesClient` and `isSelectionActive` seam).
- Persisting favorite marks inside `GalleryHistoryEntry` or `DownloadManifest`.

</domain>

<decisions>
## Implementation Decisions

### Locked Terminology and Menu Labels

- **D-01 (Favorites category move label):** Use `"Change Category"` paired with a heart SF Symbol (exact heart variant finalized in the design spec) across all 8 `GalleryList` screens and `Downloads`. Matches E-Hentai's `favorites.php` wording and EhPanda Settings' favorite category wording.
- **D-02 (Downloads local folder move label):** Shorten Downloads' existing `"Move to Folder"` (`move_to_folder`) submenu label to `"Move to"` with the `folder` SF Symbol so local download folders and favorite categories stay concise and unambiguous across visuals, VoiceOver, and Voice Control.
- **D-03 (Shared favorites action labels):** Promote shared strings to `Resources` (`add_to_favorites` = `"Add to Favorites"`, `change_category` = `"Change Category"`, `remove_from_favorites` = `"Remove from Favorites"`), plus VoiceOver category-picker title/accessibility labels and failed-action error toast wording across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) with zero em dashes (U+2014).

### Locked UX and Interaction Decisions

- **D-04 (Downloads menu disambiguation):** Local download folder submenu uses `"Move to"` (`folder` symbol). Favorites actions live in their own separated section at one flat level (no extra `"Favorites"` wrapper submenu) on both Downloads list rows and grid cells: `"Add to Favorites"` when not favorited, or `"Change Category"` (heart symbol) + destructive `"Remove from Favorites"` when favorited.
- **D-05 (Row/grid category picker for touch/pointer vs VoiceOver):** Touch and pointer `.contextMenu` uses an inline cascading `Menu` submenu listing all 10 favorite categories (user's custom names, falling back to `"Favorites N"`). VoiceOver `.accessibilityActions` exposes one clean rotor action per operation (`Add to Favorites` / `Change Category` / `Remove from Favorites`) and presents a native category-picker sheet/confirmation dialog listing the 10 favorite categories when `Add to Favorites` or `Change Category` is invoked.
- **D-06 (Current category inside row/grid `"Change Category"` vs Gallery Detail):**
  - Inside row/grid `"Change Category"`, list all 10 categories in slot order (`0...9`) with a system checkmark on the current category; the checked current category is disabled / no-op (never removes from favorites, since `"Remove from Favorites"` is directly below). If the current category index is unknown, show all 10 with no checkmark and allow moving to any slot.
  - Inside Gallery Detail's filled-heart `Menu(..., primaryAction:)`, plain tap removes immediately, long-press / pointer secondary click opens the 10-category menu (plain text + leading system checkmark on current category, no extra icons or color dots), tapping another category moves the gallery, and tapping the checked current category removes it (`FAV-03`).
- **D-07 (Standard `GalleryList` context menu baseline & signed-out rules):** Unify list rows (`GalleryDetailCell`) and grid cells (`GalleryThumbnailCell`) across all 8 `GalleryList` screens on `Read` + the separated Favorites section (no redundant `Details` item; grid cells use a lifted preview matching `Downloads`). When signed out (`FAV-10`), hide all favorites items completely (never disabled), leaving `Read` only on `GalleryList` (or omitting `.contextMenu` when no actions remain) and keeping Gallery Detail's header heart disabled with no favorites menu.
- **D-08 (Surface scope boundary):** Scope row/grid favorites menus to the 8 `GalleryList` screens and `Downloads` (list rows and grid cells). Leave Home Root's non-list cards (`CardSlideSection`, `HomeFrontPageCell`, `GalleryRankingCell`) and Search Root's Recently Viewed strip (`GalleryHistoryCell`) untouched.
- **D-09 (Session-scoped `@Shared(.favoriteMarks)` on History & Downloads):** Render `GalleryFavoriteHeart` on History and Downloads rows (and grid cells where applicable) whenever in-memory `@Shared(.favoriteMarks)` knows the gallery is favorited, updating immediately from the site's answer after any favorites action. Clear `@Shared(.favoriteMarks)` on app launch and sign-out; do not add persisted favorite columns to `GalleryHistoryEntry` or `DownloadManifest`.
- **D-10 (Pending state, failure toast & Favorites list cache rules):** Never switch heart/row state optimistically; hold prior state while in flight, gate repeated taps for the same gallery, attempt each write once (`attempts: 1`), and on failure leave state unchanged, trigger `.error` haptic, and show the standard persistent `ToastMessageView` (tappable to open `ErrorInfoView`, VoiceOver-announced, shown over the sheet on iPad). On the `Favorites` page, Remove removes the gallery from all cached categories (triggering `fetchMoreGalleries` if the visible category empties with `nextCursor`), and Change Category removes it from the current specific category while keeping it in `All` (`-1`) and invalidating the target category cache (`FAV-09`).
- **D-11 (Protocol, note & timestamp preservation):** Always move categories via `POST favorites.php` (`ddact=fav0`..`fav9`, `modifygids[]`) and remove via `POST favorites.php` (`ddact=delete`, `modifygids[]`), never `gallerypopups.php?act=addfav` (`FAV-07`). Verify on a signed-in simulator that Change Category preserves both the favorite note and the favorited timestamp (`FAV-11`); escalate before shipping if the site resets the timestamp.

### Technical Boundaries

- **Execution gating:** `Plan 24-01` (write-safe networking, HTML response validation, `FavoritesClient`, `@Shared(.favoriteMarks)`, logout clearing, and unit tests) has no UI or localization dependency and executes first. UI plans (`24-02` through `24-04`) await approved updates to `../ehpanda-design/app/ehpanda-app.pen` + behavior docs and reviewed 6-locale copy.
- **SwiftLint & package conventions:** Any new module (`FavoritesClient`) must include `.swiftlint.yml` matching sibling client targets, pass strict Swift 6 concurrency without `@unchecked Sendable` or `try?`, use `SFSafeSymbols` (`systemSymbol:`), and pass iOS, macOS, and visionOS builds.
- **Verification discipline:** Wrap heavy `xcodebuild` / `swift test` runs in `/tmp/br-73/fairlock.sh`; keep signed-in live verification fixtures scrubbed of credentials/cookies/personal data; use GPG-signed commits with no co-author trailers without pushing until approved.

</decisions>

<canonical_refs>
## Canonical References

- `.planning/ROADMAP.md` (Phase 24): goal, requirements, and success criteria.
- `.planning/REQUIREMENTS.md`: `FAV-01` through `FAV-11`.
- `.planning/phases/24-favorites-actions/24-RESEARCH.md`: network protocol details, parser validation rules, `FavoritesClient` architecture, `@Shared(.favoriteMarks)` reconciliation, and 5-plan breakdown.
- `.planning/phases/24-favorites-actions/24-UI-SPEC.md`: UI coverage audit and design-gate checklist (`OQ-1`..`OQ-9`, all resolved above).
- `../ehpanda-design/app/ehpanda-app.pen` and `../ehpanda-design/app/behavior/` (`03-front-page.md`, `04-popular.md`..`07-history.md`, `09-favorites.md`, `10-downloads.md`, `11-search.md`, `13-gallery-detail.md`, `14-gallery-pages.md`, `20-app-wide.md`).
- `AGENTS.md`: repository rules, localization, SwiftLint, and cross-platform build/test gates.

</canonical_refs>

<deferred>
## Deferred Ideas

- Multi-select batch favorites actions UI (Phase 28, consuming `FavoritesClient` batch APIs and `isSelectionActive` seam).
- Favorites context menus on Home Root cards (`CardSlideSection`, `HomeFrontPageCell`, `GalleryRankingCell`) and Search Root Recently Viewed strip (`GalleryHistoryCell`).
- Persisted favorite state in local History or Download manifests.

</deferred>
