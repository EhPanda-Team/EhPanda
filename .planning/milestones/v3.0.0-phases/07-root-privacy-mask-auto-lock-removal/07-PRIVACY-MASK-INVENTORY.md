# Phase 7 Privacy-Mask Root Inventory

This inventory is the durable D-16 coverage contract. A runtime root means the app root or the root
view of a production presentation: a `.sheet` or `.fullScreenCover` modifier, or a `HomePaneSheet`,
the app's one UIKit-backed sheet presenter. Each root below maps to one, and only one, executable
`.privacyMask()` application.

The inventory enumerates 52 runtime roots: one app root and 51 production modal roots (49 SwiftUI
presentation modifiers and 2 `HomePaneSheet` presenters). The number is derived from the `ROOT-*`
rows below; it is not an independently maintained coverage target.

A root's mask sits either on the content inside the presentation closure or, for a sheet view that
masks itself, in that view's `body`. Two roots present the same self-masking view
(`SiteSessionPageSheet`), so they share one mask site: 52 roots, 51 unique mask sites.

## Runtime roots and sole mask sites

| Root | Runtime root | Presentation | Sole `.privacyMask()` application |
|------|--------------|--------------|-----------------------------------|
| ROOT-01 | App `TabView` root | none | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:35 |
| ROOT-02 | App-level New Dawn sheet | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:36 | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:38 |
| ROOT-03 | App-level error-info sheet | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:40 | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:42 |
| ROOT-04 | App-level Settings sheet | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:44 | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:48 |
| ROOT-05 | App-level gallery sheet | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:50 | AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift:55 |
| ROOT-06 | Comments post/edit-comment sheet | AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift:79 | AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift:91 |
| ROOT-07 | Comments report-form sheet | AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift:94 | AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift:96 |
| ROOT-08 | Torrents system activity/share sheet | AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift:54 | AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift:57 |
| ROOT-09 | Gallery-search quick-search sheet | AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift:34 | AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift:41 |
| ROOT-10 | Gallery-search new-saved-search sheet | AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift:43 | AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift:47 |
| ROOT-11 | Gallery-search filters sheet | AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift:49 | AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift:53 |
| ROOT-12 | Preview-grid reader full-screen cover | AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift:61 | AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift:65 |
| ROOT-13 | Gallery post-comment sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:245 | AppPackage/Sources/GalleryFeature/GalleryView.swift:256 |
| ROOT-14 | Gallery report-form sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:259 | AppPackage/Sources/GalleryFeature/GalleryView.swift:261 |
| ROOT-15 | Gallery Add Tag (My Tags editor) sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:264 | AppPackage/Sources/GalleryFeature/GalleryView.swift:266 |
| ROOT-16 | Gallery New Dawn sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:268 | AppPackage/Sources/GalleryFeature/GalleryView.swift:270 |
| ROOT-17 | Gallery tag-details sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:272 | AppPackage/Sources/GalleryFeature/GalleryView.swift:274 |
| ROOT-18 | Gallery reader full-screen cover | AppPackage/Sources/GalleryFeature/GalleryView.swift:280 | AppPackage/Sources/GalleryFeature/GalleryView.swift:291 |
| ROOT-19 | Gallery archives sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:293 | AppPackage/Sources/GalleryFeature/GalleryView.swift:303 |
| ROOT-20 | Gallery torrents sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:306 | AppPackage/Sources/GalleryFeature/GalleryView.swift:314 |
| ROOT-21 | Gallery folder-manager sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:316 | AppPackage/Sources/GalleryFeature/GalleryView.swift:320 |
| ROOT-22 | Gallery system activity/share sheet | AppPackage/Sources/GalleryFeature/GalleryView.swift:322 | AppPackage/Sources/GalleryFeature/GalleryView.swift:325 |
| ROOT-23 | List reader full-screen cover (`galleryReading`) | AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift:19 | AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift:21 |
| ROOT-24 | Report-form site page sheet (`ReportPageSheet`) | AppPackage/Sources/GalleryFeature/Moderation/ReportFormView.swift:62 | AppPackage/Sources/GalleryFeature/Moderation/ReportPageSheet.swift:31 |
| ROOT-25 | My Tags editor sheet | AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift:37 | AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift:39 |
| ROOT-26 | My Tags site page sheet (`SiteSessionPageSheet`) | AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift:41 | AppPackage/Sources/SettingFeature/Components/SiteSessionPageSheet.swift:22 |
| ROOT-27 | Host-settings site page sheet (`SiteSessionPageSheet`) | AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift:56 | AppPackage/Sources/SettingFeature/Components/SiteSessionPageSheet.swift:22 |
| ROOT-28 | Login web-view sheet | AppPackage/Sources/SettingFeature/Login/LoginView.swift:59 | AppPackage/Sources/SettingFeature/Login/LoginView.swift:65 |
| ROOT-29 | Login Cloudflare challenge sheet (`ChallengeWebView`) | AppPackage/Sources/SettingFeature/Login/LoginView.swift:71 | AppPackage/Sources/SettingFeature/Login/LoginView.swift:91 |
| ROOT-30 | Login error-info sheet | AppPackage/Sources/SettingFeature/Login/LoginView.swift:93 | AppPackage/Sources/SettingFeature/Login/LoginView.swift:95 |
| ROOT-31 | App-activity-log run-picker sheet | AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift:55 | AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift:57 |
| ROOT-32 | Reader settings sheet | AppPackage/Sources/ReadingFeature/ReadingView.swift:101 | AppPackage/Sources/ReadingFeature/ReadingView.swift:120 |
| ROOT-33 | Reader system activity/share sheet | AppPackage/Sources/ReadingFeature/ReadingView.swift:122 | AppPackage/Sources/ReadingFeature/ReadingView.swift:125 |
| ROOT-34 | Favorites quick-search sheet | AppPackage/Sources/FavoritesFeature/FavoritesView.swift:46 | AppPackage/Sources/FavoritesFeature/FavoritesView.swift:53 |
| ROOT-35 | Favorites date-seek sheet | AppPackage/Sources/FavoritesFeature/FavoritesView.swift:55 | AppPackage/Sources/FavoritesFeature/FavoritesView.swift:64 |
| ROOT-36 | Popular filters sheet | AppPackage/Sources/HomeFeature/Popular/PopularView.swift:34 | AppPackage/Sources/HomeFeature/Popular/PopularView.swift:38 |
| ROOT-37 | Watched quick-search sheet | AppPackage/Sources/HomeFeature/Watched/WatchedView.swift:26 | AppPackage/Sources/HomeFeature/Watched/WatchedView.swift:33 |
| ROOT-38 | Watched filters sheet | AppPackage/Sources/HomeFeature/Watched/WatchedView.swift:35 | AppPackage/Sources/HomeFeature/Watched/WatchedView.swift:39 |
| ROOT-39 | Watched date-seek sheet | AppPackage/Sources/HomeFeature/Watched/WatchedView.swift:41 | AppPackage/Sources/HomeFeature/Watched/WatchedView.swift:50 |
| ROOT-40 | Front Page filters sheet | AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift:38 | AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift:42 |
| ROOT-41 | Front Page date-seek sheet | AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift:44 | AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift:53 |
| ROOT-42 | Home pane sheet (`HomePaneSheet` with `HomeSheetView`) | AppPackage/Sources/HomeFeature/HomeNavigationView.swift:52 | AppPackage/Sources/HomeFeature/HomeSheetView.swift:29 |
| ROOT-43 | Home pane gallery sheet (`HomePaneSheet` inside `HomeSheetView`) | AppPackage/Sources/HomeFeature/HomeSheetView.swift:32 | AppPackage/Sources/HomeFeature/HomeSheetView.swift:38 |
| ROOT-44 | Search-results quick-search sheet | AppPackage/Sources/SearchFeature/SearchView.swift:37 | AppPackage/Sources/SearchFeature/SearchView.swift:44 |
| ROOT-45 | Search-results new-saved-search sheet | AppPackage/Sources/SearchFeature/SearchView.swift:46 | AppPackage/Sources/SearchFeature/SearchView.swift:50 |
| ROOT-46 | Search-results filters sheet | AppPackage/Sources/SearchFeature/SearchView.swift:52 | AppPackage/Sources/SearchFeature/SearchView.swift:56 |
| ROOT-47 | Search-results date-seek sheet | AppPackage/Sources/SearchFeature/SearchView.swift:58 | AppPackage/Sources/SearchFeature/SearchView.swift:67 |
| ROOT-48 | Search-root filters sheet | AppPackage/Sources/SearchFeature/SearchRootView.swift:46 | AppPackage/Sources/SearchFeature/SearchRootView.swift:50 |
| ROOT-49 | Search-root quick-search sheet | AppPackage/Sources/SearchFeature/SearchRootView.swift:52 | AppPackage/Sources/SearchFeature/SearchRootView.swift:62 |
| ROOT-50 | Download Inspector navigation-stack sheet | AppPackage/Sources/DownloadsFeature/DownloadsView.swift:50 | AppPackage/Sources/DownloadsFeature/DownloadsView.swift:57 |
| ROOT-51 | Downloads folder-manager sheet | AppPackage/Sources/DownloadsFeature/DownloadsView.swift:59 | AppPackage/Sources/DownloadsFeature/DownloadsView.swift:63 |
| ROOT-52 | Downloads reader full-screen cover | AppPackage/Sources/DownloadsFeature/DownloadsView.swift:65 | AppPackage/Sources/DownloadsFeature/DownloadsView.swift:69 |

System activity/share sheets remain in the runtime inventory because their production presentation
roots are explicitly masked. They are not exclusions merely because their rendered content is
system-owned.

## Presentation exclusions

The scan below finds 53 presentations. Fifty-one are the production modal roots above. The remaining
two are preview-only presentation harnesses and do not create runtime app roots:

| Exclusion | Presentation | Reason |
|-----------|--------------|--------|
| EXCLUSION-01 | AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift:137 | `TagDetailView` "Loaded" preview harness |
| EXCLUSION-02 | AppPackage/Sources/ReadingFeature/ReadingView.swift:694 | `ReadingView` "Loaded" preview harness |

Thus the reconciliation is `51 production modal roots + 2 preview exclusions = 53 source
presentations`. Adding the app root yields the 52 inventoried runtime roots.

The scan does not count a TCA action case such as `.sheet(.presented(...))` (in `AppReducer` and
`HomeReducer+Body`): a presentation modifier never takes a leading-dot positional argument, so the
scan drops `.sheet(.` and `.fullScreenCover(.` matches instead of listing reducer code as exclusions.

## Expected executable mask counts by file

| File | Expected count |
|------|---------------:|
| AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift | 5 |
| AppPackage/Sources/DownloadsFeature/DownloadsView.swift | 3 |
| AppPackage/Sources/FavoritesFeature/FavoritesView.swift | 2 |
| AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift | 2 |
| AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift | 1 |
| AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift | 3 |
| AppPackage/Sources/GalleryFeature/GalleryView.swift | 10 |
| AppPackage/Sources/GalleryFeature/Moderation/ReportPageSheet.swift | 1 |
| AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift | 1 |
| AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift | 1 |
| AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift | 2 |
| AppPackage/Sources/HomeFeature/HomeSheetView.swift | 2 |
| AppPackage/Sources/HomeFeature/Popular/PopularView.swift | 1 |
| AppPackage/Sources/HomeFeature/Watched/WatchedView.swift | 3 |
| AppPackage/Sources/ReadingFeature/ReadingView.swift | 2 |
| AppPackage/Sources/SearchFeature/SearchRootView.swift | 2 |
| AppPackage/Sources/SearchFeature/SearchView.swift | 4 |
| AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift | 1 |
| AppPackage/Sources/SettingFeature/Components/SiteSessionPageSheet.swift | 1 |
| AppPackage/Sources/SettingFeature/Login/LoginView.swift | 3 |
| AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift | 1 |

## Re-runnable bijective audit

Run from the repository root:

```sh
set -eu

inventory=.planning/phases/07-root-privacy-mask-auto-lock-removal/07-PRIVACY-MASK-INVENTORY.md
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Recorded side, derived from the ROOT-* and EXCLUSION-* rows.
roots=$(grep -Ec '^\| ROOT-[0-9]+ \|' "$inventory")
exclusions=$(grep -Ec '^\| EXCLUSION-[0-9]+ \|' "$inventory")
sed -nE 's/^\| ROOT-[^|]*\|[^|]*\|[^|]*\| ([^ ]+) \|$/\1/p' "$inventory" > "$work/root-masks"
sed -nE 's/^\| ROOT-[^|]*\|[^|]*\| ([^ ]+) \|[^|]*\|$/\1/p' "$inventory" | grep -v '^none$' \
    > "$work/root-presentations"
sed -nE 's/^\| EXCLUSION-[^|]*\| ([^ ]+) \|.*$/\1/p' "$inventory" > "$work/excluded-presentations"
sort -u "$work/root-masks" > "$work/recorded-masks"
sort "$work/root-presentations" "$work/excluded-presentations" > "$work/recorded-presentations"

# Source side. Executable applications, excluding the API declaration and documentation token.
grep -rn 'privacyMask()' AppPackage/Sources \
    | grep -v 'func privacyMask' \
    | grep -v 'AppSharedKeys' \
    | cut -d: -f1,2 \
    | sort > "$work/source-masks"
# Presentations: SwiftUI modifiers and the HomePaneSheet presenter. A leading-dot argument is a TCA
# action case such as .sheet(.presented(...)), not a modifier.
grep -rEn '\.(sheet|fullScreenCover)[[:space:]]*\(|HomePaneSheet[[:space:]]*\(' AppPackage/Sources \
    | grep -Ev '\.(sheet|fullScreenCover)[[:space:]]*\(\.' \
    | cut -d: -f1,2 \
    | sort > "$work/source-presentations"

# Every root names exactly one site (the table shape enforces it), and the recorded site set equals
# the executable application set: an unrecorded, duplicate or moved mask fails here.
test "$(wc -l < "$work/root-masks")" -eq "$roots"
diff "$work/recorded-masks" "$work/source-masks"

# Every presentation appears exactly once, as a modal root or a documented exclusion.
test -z "$(uniq -d "$work/recorded-presentations")"
diff "$work/recorded-presentations" "$work/source-presentations"
test "$(wc -l < "$work/source-presentations")" -eq "$((roots - 1 + exclusions))"

printf 'runtime roots=%s, unique mask sites=%s, executable masks=%s, presentations=%s, exclusions=%s\n' \
    "$roots" "$(wc -l < "$work/recorded-masks" | tr -d ' ')" \
    "$(wc -l < "$work/source-masks" | tr -d ' ')" \
    "$(wc -l < "$work/source-presentations" | tr -d ' ')" "$exclusions"
```

The invariant is bijective on sites: every root names one mask site, the set of recorded mask sites
equals the set of executable applications in the tree, and every presentation in the tree is either
a production modal root or a documented preview exclusion, each recorded once. A duplicate mask, an
uncovered root or a moved line breaks a set comparison instead of being hidden by a raw-count target.
`diff` prints the mismatching sites when the audit fails. A mask site may serve more than one root
only when the presented view masks itself (today `SiteSessionPageSheet`).

## Reconciliation history

The document is a live contract against the tree, so every recorded `file:line` is re-derived
whenever the audit is re-run rather than being carried forward:

- **Phase 7 (07-11):** 39 runtime roots, 41 presentation modifiers, 3 preview exclusions.
- **Phase 12 (12-06):** 42 runtime roots, 43 presentation modifiers, 2 preview exclusions. Two roots
  are new this phase: the login Cloudflare challenge sheet (ROOT-41) and the login error-info sheet
  (ROOT-42). Two further corrections were required for the audit to hold: the app-level error-info
  sheet (ROOT-03) shipped in Phase 9 and had never been recorded, and the New Dawn preview harness
  stopped being a `.sheet` presentation when Phase 10 migrated `PreviewProvider` to `#Preview`, so it
  is no longer an exclusion. Every `file:line` in the tables above was re-derived from the current
  tree; the Phase 7 line numbers had drifted throughout.
- **v3.0.0 milestone audit (2026-12-08):** 52 runtime roots, 51 unique mask sites, 51 executable
  masks, 53 presentations, 2 preview exclusions. The audit as committed failed (51 masks against 42
  roots; 54 scan hits against 43) because the tree had moved on:
  - `DetailFeature` became `GalleryFeature` (`DetailView` is `GalleryView`, `DetailSearchView` is
    `GallerySearchView`) and `Frontpage` became `FrontPage`, so every recorded path had drifted.
  - New roots since Phase 12: the report form from Comments and from the gallery, and its site page
    (Phase 18.1); the gallery Add Tag sheet and the My Tags editor and site page (My Tags); the two
    new-saved-search sheets; the list reader cover (`galleryReading`); and the two Home pane sheets
    (`HomePaneSheet`, a UIKit-backed presenter the old scan could not see).
  - Removed or replaced roots: the account web-view sheet went with the My Tags page (`2fde95ba7`),
    and the host-settings web view is now a `SiteSessionPageSheet`.
  - Three scan hits were TCA action cases (`.sheet(.presented(...))`), not presentations; the scan
    now drops leading-dot arguments.
  - The mask-site check is now a set comparison, so a self-masking sheet view may serve two roots.

  A fresh scan of all 53 presentations found every production root masked.
