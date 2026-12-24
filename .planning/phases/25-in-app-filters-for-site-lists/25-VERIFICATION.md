---
phase: 25-in-app-filters-for-site-lists
verified: 2026-12-24T20:50:00+08:00
status: human_needed
score: "11/12 requirements automated and visual (4 human checks pending)"
covered_files:
  - .planning/phases/25-in-app-filters-for-site-lists/25-01-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-01-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-02-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-02-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-03-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-03-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-04-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-04-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-05-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-05-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-06-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-06-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-07-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-07-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-08-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-08-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-09-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-09-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-10-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-10-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-11-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-11-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-12-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-12-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-13-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-14-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-14-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-15-PLAN.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-15-SUMMARY.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-RESEARCH.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-STRINGS.json
  - .planning/phases/25-in-app-filters-for-site-lists/25-UI-SPEC.md
  - .planning/phases/25-in-app-filters-for-site-lists/25-VERIFICATION.md
  - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
  - AppPackage/Package.swift
  - AppPackage/Sources/AppComponents/StateViews.swift
  - AppPackage/Sources/AppComponents/SubSection.swift
  - AppPackage/Sources/AppComponents/TagSuggestionView.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
  - AppPackage/Sources/AppModels/Filters/SiteFilterRule.swift
  - AppPackage/Sources/AppModels/Filters/SiteFilterRules.swift
  - AppPackage/Sources/AppModels/Filters/SiteFilterTagKey.swift
  - AppPackage/Sources/AppModels/Filters/SiteListFilter.swift
  - AppPackage/Sources/AppModels/Filters/SiteListSkip.swift
  - AppPackage/Sources/AppModels/Gallery/Gallery.swift
  - AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift
  - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
  - AppPackage/Sources/GalleryListComponents/GalleryAnchoredList.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/GalleryListComponents/GalleryScrollAnchor.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
  - AppPackage/Sources/HomeFeature/GalleryCardCell.swift
  - AppPackage/Sources/HomeFeature/GalleryRankingCell.swift
  - AppPackage/Sources/HomeFeature/HomeClient.swift
  - AppPackage/Sources/HomeFeature/HomeCompactSlideshowContent.swift
  - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
  - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
  - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
  - AppPackage/Sources/HomeFeature/HomeReducer.swift
  - AppPackage/Sources/HomeFeature/HomeSectionsView.swift
  - AppPackage/Sources/HomeFeature/HomeSlideshowSizing.swift
  - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
  - AppPackage/Sources/HomeFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
  - AppPackage/Sources/NetworkingFeature/Request+GalleryTitles.swift
  - AppPackage/Sources/Resources/ResourceStringSymbols.swift
  - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
  - AppPackage/Sources/SearchFeature/SearchReducer.swift
  - AppPackage/Sources/SearchFeature/SearchView.swift
  - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift
  - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift
  - AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorReducer.swift
  - AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorView.swift
  - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesReducer.swift
  - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesView.swift
  - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/SettingFeature/SettingPath.swift
  - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
  - AppPackage/Sources/SettingFeature/SettingView.swift
  - AppPackage/Tests/AppComponentsTests/TagSuggestionRowStyleTests.swift
  - AppPackage/Tests/AppFeatureTests/UITestStubTests.swift
  - AppPackage/Tests/AppModelsTests/SiteFilterRulesTests.swift
  - AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift
  - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
  - AppPackage/Tests/AppToolsTests/SiteFilterExclusionSourceTests.swift
  - AppPackage/Tests/GalleryFeatureTests/GallerySearchFilteringTests.swift
  - AppPackage/Tests/GalleryListComponentsTests/GalleryListRefilterTests.swift
  - AppPackage/Tests/HomeFeatureTests/FrontPageFilteringTests.swift
  - AppPackage/Tests/HomeFeatureTests/GalleryListFavoritesWiringTests.swift
  - AppPackage/Tests/HomeFeatureTests/HomeClientTests.swift
  - AppPackage/Tests/HomeFeatureTests/HomeFilteringTests.swift
  - AppPackage/Tests/HomeFeatureTests/HomeSlideshowSizingTests.swift
  - AppPackage/Tests/HomeFeatureTests/PopularFilteringTests.swift
  - AppPackage/Tests/HomeFeatureTests/SiteFilterTestSupport.swift
  - AppPackage/Tests/HomeFeatureTests/ToplistsFilteringTests.swift
  - AppPackage/Tests/HomeFeatureTests/ToplistsSectionSliceTests.swift
  - AppPackage/Tests/HomeFeatureTests/WatchedFilteringTests.swift
  - AppPackage/Tests/HostedViewTests/FilterRuleEditorFocusTests.swift
  - AppPackage/Tests/HostedViewTests/FilteredEmptyStateTests.swift
  - AppPackage/Tests/HostedViewTests/HomeAccessibilitySizeLayoutTests.swift
  - AppPackage/Tests/HostedViewTests/HomeCarouselCardLayoutTests.swift
  - AppPackage/Tests/HostedViewTests/HomeFilteredEmptyLayoutTests.swift
  - AppPackage/Tests/HostedViewTests/HostedView.swift
  - AppPackage/Tests/HostedViewTests/LaidOutElements.swift
  - AppPackage/Tests/HostedViewTests/TagSuggestionFormTests.swift
  - AppPackage/Tests/NetworkingFeatureTests/GalleryTitlesEnrichmentTests.swift
  - AppPackage/Tests/SearchFeatureTests/SearchFilteringTests.swift
  - AppPackage/Tests/SettingFeatureTests/FilterRuleEditorReducerTests.swift
  - AppPackage/Tests/SettingFeatureTests/FilterRulesReducerTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingSnapshotTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingStepTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/SettingsScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/SettingsSnapshotTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/AccountSettingViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/FilterRulesViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/FrontPageViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/GallerySheetViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/GalleryViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/HomeViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/TagDetailViewSnapshot.swift
  - EhPandaUITests/FilterRulesTitleLayoutUITests.swift
  - EhPandaUITests/Support/UITestConstants.swift
  - Scripts/visual/README.md
  - Scripts/visual/run-snapshot-local.sh
  - Scripts/visual/snapshot_matrix.py
  - Scripts/visual/test_run_snapshot_local.py
  - Scripts/visual/test_snapshot_matrix.py
  - UITests-iPad.xctestplan
---

# Phase 25: In-App Filters for Site Lists Verification Report

**Phase Goal:** Let users define local rules (title keyword, uploader, tag, namespace) and combine them with signed-in My Tags Hidden sets and Popular rating/page filters across all site lists and Home without filtering Favorites, History, or Downloads, while preserving scroll position and live re-filtering without reloads.
**Verified:** 2026-12-24T20:50:00+08:00
**Status:** human_needed
**Branch / Code HEAD:** `25-14-heights` at `51d5ae09b`

## Summary Verdict

- **Automated and visual scope:** 11 of 12 requirements (`FILTER-01` to `FILTER-06`, `FILTER-08` to `FILTER-12`) plus `UI-SPEC` section 8 (`Home at accessibility sizes`) pass all Phase 25 unit, reducer, hosted, snapshot, inventory, catalog, storage-isolation, lint, cross-platform build, snapshot-advisory, and 42-screenshot Device MCP checks on `51d5ae09b`.
- **Isolated rerun verdict on gate reds:** The full `FeatureTests` run (`3275` tests) had 1 parallel-load timeout (`LiveTextTranslatorTests/theQueueFollowsTheReaderToItsNewPage()`, 1-minute suite time limit), which passed `17/17` (`18` runs, 0 warnings) when run in isolation. In `UITests`, `ReportFormUITests/testLoadingShowsTheSpinnerAndADimmedSend()` also passed when run in isolation, while 6 unrelated UI tests (`4` `DeepLinkSchemeUITests`, `ShareSheetUITests/testShareSheetHandoffLandsOnGallery()`, `LibraryPresentationUITests/testDownloadManagementInBothLayouts()`) and 1 iPad UI test (`DeepLinkPadUITests/testPadTabModalReplacedByDeepLink()`) fail identically in isolation; none of those files or deep-link/share-sheet/download-management modules were touched by Phase 25 (last modified in Phase 19).
- **Status reason (`human_needed`):** Four checks cannot be completed without the owner on a real account or physical device with hardware accessibility input: signed-in `FILTER-07` (`My Tags` Hidden + live site list order, Cloudflare-gated sign-in), VoiceOver live announcements and focus recovery, iPad hardware keyboard with Full Keyboard Access (`Tab` order and focused-row `Command-Delete`), and real iPad trackpad/mouse hover and secondary click.
- **Heading trait note from `25-03-SUMMARY.md`:** In the `Filter Rules` empty state, `"No Rules Yet"` (`StaticText "No Rules Yet"`) does not carry the `.isHeader` trait (whereas `"No Visible Galleries"` on filtered-empty lists and Home does); `25-UI-SPEC.md` does not mandate a header trait on `"No Rules Yet"`, and it remains flagged for human review during the VoiceOver check.
- **AX5 scroll-fallback verification:** On `frontpage-empty-ax5.png` (iPhone Air portrait AX5), the centered `"No Visible Galleries"` overlay with the expanded `"Filter"` search bar places the `"Load More"` pill below the initial fold under the floating TabBar; scrolling down collapses the search bar and brings `"Load More"` cleanly above the TabBar (`y=728` vs TabBar `y=833`), matching `25-UI-SPEC.md` line 260 (`"in a scroll fallback at AX1 to AX5 so the button never clips"`).

## Requirements

| Requirement | Plans | Automated & Snapshot Evidence | Device MCP & Visual Evidence | Human Checks | Status |
| --- | --- | --- | --- | --- | --- |
| `FILTER-01`: Manage filter rules beside Blocked Users (add, edit, delete, empty state) | 25-03, 25-05, 25-14 | `FilterRulesReducerTests` (`5/5`), `FilterRuleEditorReducerTests` (`18/18`), `FilterRuleEditorFocusTests`, `FilterRulesTitleLayoutUITests` (`7/7` iPhone + iPad), `FilterRulesViewSnapshot` | `rules-{light,dark,contrast,ax1,ax3,ax5}.png`, `editor-{light,dark,contrast,ax1,ax3,ax5}.png`, `ipad-rules-{portrait,landscape,ax5}.png`, `ipad-editor-{portrait,landscape,ax5}.png`, long-press `Edit`/`Delete` menu, `Cmd+N`, `Return`, `Esc` | VoiceOver live announcements/focus; FKA Tab/`Cmd+Delete`; iPad pointer hover/secondary click | `human_needed` (automated + visual passed; input/VO human checks open) |
| `FILTER-02`: Title keyword rules (case-insensitive substring) | 25-01, 25-05 | `SiteFilterRulesTests`, `SiteListFilterTests`, `FilterRuleEditorReducerTests`, `FilterRulesViewSnapshot` (`filter-rule-editor-edit-keyword`, `-duplicate`) | `rules-*.png` (`sample keyword / Title Keyword`), `refilter-home-added.png` (`Title Keyword` live removal on Home), `frontpage-empty-*.png`, `ipad-frontpage-empty-*.png` | Covered by Filter Rules UI checks above | `passed` (automated + visual) |
| `FILTER-03`: Uploader rules | 25-01, 25-02, 25-05 | `SiteListFilterTests`, `GalleryTitlesEnrichmentTests` (`5/5`), `FilterRulesViewSnapshot` (`filter-rule-editor-uploader`) | `rules-*.png` (`test_uploader / Uploader`), `refilter-{before,added,removed,reduce-motion}.png`, `ipad-refilter-added.png` (`hobohobo`) | Covered by Filter Rules UI checks above | `passed` (automated + visual) |
| `FILTER-04`: Single-tag (`namespace:tag`) rules + local suggestions | 25-01, 25-02, 25-05 | `SiteFilterTagKeyTests`, `SiteFilterRulesTests`, `TagSuggestionFormTests`, `TagSuggestionRowStyleTests`, `FilterRulesViewSnapshot` (`-new-tag`, `-invalid-tag`, `-unknown-namespace`) | `rules-*.png` (`female:catgirl / Tag`), `editor-*.png` (`female:cat`), `ipad-rules-*.png`, `ipad-editor-*.png` | VoiceOver editor error debounce announcement | `passed` (automated + visual; VO error check open) |
| `FILTER-05`: Namespace rules | 25-01, 25-02, 25-05 | `SiteFilterRulesTests`, `SiteListFilterTests`, `FilterRuleEditorReducerTests`, `FilterRulesViewSnapshot` (`-namespace`) | `rules-*.png` (`Artist / Namespace`), `home-empty-*.png`, `ipad-rules-*.png`, `ipad-home-empty-*.png` | Covered by Filter Rules UI checks above | `passed` (automated + visual) |
| `FILTER-06`: Hide matching galleries across Front Page, Popular, Watched, Toplists, Search, Detail Search, and Home sections | 25-02, 25-04, 25-06, 25-07, 25-08, 25-09, 25-10, 25-14 | `FrontPageFilteringTests` (`8/8`), `WatchedFilteringTests` (`4/4`), `SearchFilteringTests` (`5/5`), `GallerySearchFilteringTests` (`4/4`), `PopularFilteringTests` (`6/6`), `ToplistsFilteringTests` (`5/5`), `HomeFilteringTests` (`10/10`), `ToplistsSectionSliceTests` (`3/3`), `HomeClientTests` (`5/5`) | `frontpage-empty-*.png`, `home-empty-*.png`, `ipad-frontpage-empty-*.png`, `ipad-home-empty-*.png`, `refilter-*.png`, `25-06`..`25-10` shots | Signed-in check shared with `FILTER-07` | `passed` (automated + visual) |
| `FILTER-07`: Signed-in My Tags Hidden sets applied first, then app rules | 25-01, 25-03, 25-06, 25-09 | `SiteListFilterTests` (`hiddenTagsOfEnabledSetsHideGalleriesOnlyWhileMyTagsAreCached`), footer copy on `FilterRulesViewSnapshot` | Footer copy verified on `rules-light.png` and `ipad-rules-portrait.png` | **Check 1 (Open):** live signed-in account with a My Tags Hidden set on Front Page, Popular, Toplists, and Home | `human_needed` |
| `FILTER-08`: Popular list and Home Popular carousel honor on-device Global min rating and page range | 25-01, 25-08, 25-09, 25-10 | `SiteListFilterTests`, `PopularFilteringTests`, `HomeFilteringTests` (`FiltersView` UI unchanged) | Verified via `home-empty-*.png` / `25-08` shots (`popular-filtered-empty.png` uses `Reload`) | N/A | `passed` (automated + visual) |
| `FILTER-09`: No filtering on Favorites, History (including Recently Viewed), or Downloads | 25-03, 25-07 | `SiteFilterExclusionSourceTests` (`3/3`), `advisory` confirms `favorites`, `history`, `downloads` unchanged (`0` unexpected diffs) | Footer copy in `rules-light.png`; `25-07` `recently-viewed.png` | N/A | `passed` |
| `FILTER-10`: Auto-skip hidden pages, skip cap, filtered-empty view (`Load More` / `Reload`), mid-list skip-cap footer, never `Not Found` | 25-01, 25-04, 25-06, 25-07, 25-08, 25-14 | `SiteListSkipTests` (`9/9`), `FilteredEmptyStateTests` (`7/7`), `FrontPageViewSnapshot` (`front-page-filtered-empty-more`, `-end`, `front-page-skip-capped`) | `frontpage-empty-{light,dark,contrast,ax1,ax3,ax5}.png`, `ipad-frontpage-empty-{portrait,landscape,ax5}.png` | VoiceOver heading/description/button order; FKA/pointer on `Load More` & skip-cap footer | `passed` (automated + visual; accessibility device checks open) |
| `FILTER-11`: Rules apply signed out (My Tags requires sign-in) | 25-01, 25-03, 25-06 | `SiteListFilterTests`, `FrontPageFilteringTests`, `AccountSettingViewSnapshot` (`settings-account-signed-out`) | All 42 Device MCP stubbed shots run signed out; `rules-light.png` / `ipad-rules-portrait.png` show Account row + page reachable signed out | N/A | `passed` |
| `FILTER-12`: Live re-filtering in place without reload or jump; Reduce Motion instant; VO focus recovery | 25-04, 25-06, 25-07, 25-08, 25-09, 25-10 | `GalleryListRefilterTests` (`7/7`), `GalleryScrollAnchorTests` (`7/7`), `ReduceMotionGatingSourceTests` (`5/5`), `HomeFilteredEmptyLayoutTests` (`2/2`) | `refilter-{before,added,removed,reduce-motion}.png`, `refilter-home-added.png`, `ipad-refilter-added.png` | **Check 2 (Open):** VoiceOver live focus recovery when edited rule hides focused gallery | `human_needed` (automated + visual passed; VO live focus check open) |

## UI-SPEC Section 8: Home at Accessibility Sizes (`Code to Follow`)

Checked against `HomeFeature` code, `HostedViewTests` (`HomeAccessibilitySizeLayoutTests`, `HomeCarouselCardLayoutTests`, `HomeSlideshowSizingTests`), snapshot matrix (`HomeViewSnapshot`), Device MCP captures in `25-10`..`25-12` and `25-15`, and `../ehpanda-design/app/STATUS.md` (Updated `2026-12-22`):

| Section 8 Rule | Code / Test / Capture Evidence | Status |
| --- | --- | --- |
| `SubSection` header by fit, not device (`Show All` trails when fitting; stacks at AX4 Front Page / AX5 Toplists on iPhone, stays 1 line to AX5 on iPad; gap maintained) | `SubSection.swift`, `HomeAccessibilitySizeLayoutTests`, `HomeViewSnapshot` (`home-populated`), `25-11` shots (`iphone-*-frontpage/toplists.png`, `ipad-*-toplists.png`) | Matched |
| iPad carousel card inside the app at all AX sizes (neighbors peek, text wraps/cuts inside frame) | `HomeSlideshowSizing.swift`, `HomeSlideshowSizingTests` (`5/5`), `HomeCarouselCardLayoutTests` (`6/6`), `25-12` shots (`ipad-*-carousel.png`) | Matched |
| Carousel card (`GalleryCardCell`) 2-line title with runtime ellipsis; stats move below cover on iPhone when narrow; iPad card grows past min height with Pages/Category on own lines from AX4 | `GalleryCardCell.swift`, `HomeGalleryInformation.swift`, `HomeCarouselCardLayoutTests` (`6/6`), `25-12` shots (`iphone-*-carousel.png`, `ipad-*-carousel.png`) | Matched |
| Toplists rows (`GalleryRankingCell`): 2-line title + ellipsis; iPhone title drops under cover/rank at AX; iPad stacked 4-line text column (language on own line at AX5, omitted when nil); iPad grid drops 2 -> 1 column when text column < 280 pt, top-aligned row height | `GalleryRankingCell.swift`, `HomeSectionsView.swift`, `HomeAccessibilitySizeLayoutTests` (`17/17`), `25-11` shots (`iphone-*-toplists.png`, `ipad-*-toplists.png`) | Matched |
| Rating star scales with its number on iPad Toplists rows and iPad carousel card | `GalleryRankingCell.swift`, `GalleryCardCell.swift`, `25-11` & `25-12` iPad AX5 captures | Matched |
| `HomeFrontPageCell` keeps 2-line title (`lineLimit(2, reservesSpace: true)`) | `HomeView+Sections.swift`, `HomeAccessibilitySizeLayoutTests` (`frontPageTitlesStillReserveTwoLines`) | Matched |
| `MiscGridSection` / `HomeDestinationCard` ("More"): symbol above 1-line title at AX1-AX5, shared tallest-card row height, 0.8 min scale fallback without mid-word breaks; iPad portrait AX1-AX5 45% card width so "Watched" fits whole | `HomeView+Sections.swift`, `HomeAccessibilitySizeLayoutTests` (`moreCardsKeepThreeAcrossOnlyWhereTheyFit`), `home-empty-ax5.png`, `ipad-home-empty-ax5.png`, `25-11` `ipad-portrait-ax5-more.png` | Matched |
| Two-line titles cut at runtime (`lineLimit(2)` and `"..."`) | Verified across `HomeGalleryInformation.swift`, `GalleryCardCell.swift`, `GalleryRankingCell.swift`, `HomeViewSnapshot` (`home-populated`), and Device MCP shots (`home-empty-ax5.png` / `_debug` / `25-11`) | Matched |

## Design comparison (`../ehpanda-design/app/STATUS.md` Updated `2026-12-22`)

Note on design baseline date: `25-15-PLAN.md` references `../ehpanda-design/app/STATUS.md` Updated `2026-12-20`. As of verification (`2026-12-24`), `../ehpanda-design/app/STATUS.md` shows Updated `2026-12-22` solely from Phase 25.1 (`Send Feedback` additions in `19-settings-pages.md`); all Phase 25 boards and behavior specs (`02-home.md`, `03-front-page.md`, `04-popular.md`, `05-watched.md`, `06-toplists.md`, `11-search.md`, `12-quick-search.md`, `14-gallery-pages.md`, `18-settings.md`, and the Filter Rules sections of `19-settings-pages.md`) match the `2026-12-20` Phase 25 specification.

| UI-SPEC Coverage Map Row | Design Spec / Boards | Code & Capture Comparison | Status |
| --- | --- | --- | --- |
| `FILTER-01` (Account row, Filter Rules page, context menu, add/edit/delete, iPad sheet + stacked editor) | `18-settings.md`, `19-settings-pages.md`, `Account-{iPhone,SignedOut-iPhone}`, `FilterRules-{iPhone,Empty-iPhone,ContextMenu-iPhone,Add-iPhone,Edit-iPhone,Editor-States,iPad,Editor-iPad}`, `FilterRuleRow-Spec` | Verified in `rules-*.png`, `editor-*.png`, `ipad-rules-*.png`, `ipad-editor-*.png`, long-press Edit/Delete menu, `FilterRulesViewSnapshot`; Note: `"No Rules Yet"` lacks `.isHeader` trait (noted in `25-03-SUMMARY.md`, listed for VO human check); `FilterRuleRow` reads `<Kind>, <Value>` per `19-settings-pages.md` (`PREP.md` prose inverted order) | Matched (VO/FKA/pointer device checks pending) |
| `FILTER-02` (Title Keyword) | `FilterRules-Edit-iPhone`, `FilterRules-Editor-States`, `FilterRuleRow-Spec` | Keyword field, `"Word or phrase"`, helper text, duplicate check, live filtering (`sample keyword` in `rules-*.png`, `titleKeyword` rules in `frontpage-empty-*.png`) | Matched |
| `FILTER-03` (Uploader) | `FilterRules-iPhone`, `FilterRules-Editor-States` (Uploader Helper) | Uploader field, `"Uploader name"`, helper text, live filtering (`test_uploader` in `rules-*.png`, `hobohobo` in `refilter-*.png`, `ipad-refilter-added.png`) | Matched |
| `FILTER-04` (Tag + local suggestions) | `FilterRules-Add-iPhone`, `FilterRules-Editor-iPad`, `FilterRules-Editor-States` (Malformed & Unknown Namespace) | `Tag` field (`namespace:tag`), helper text, validation snapshots (`filter-rule-editor-invalid-tag`, `-unknown-namespace`, `-duplicate`), `TagSuggestionFormTests`; `TagSuggestionView` hides silently when `tagTranslator.translations` is empty (`editor-*.png`) | Matched |
| `FILTER-05` (Namespace) | `FilterRules-Editor-States` (Namespace Picker), `FilterRules-iPhone` | Menu picker over all 13 `TagNamespace` cases, helper text, localized value in row (`Artist / Namespace` in `rules-*.png`, `ipad-rules-*.png`) | Matched |
| `FILTER-06` (Site lists + Home section omission & filtered-empty) | `FrontPage-States`, `02-home.md`..`14-gallery-pages.md`, `Home-FilteredEmpty-{iPhone,iPad}` | Verified by feature tests and `home-empty-*.png` / `ipad-home-empty-*.png` (top-aligned empty view, no button, toolbar Reload, More cards preserved) | Matched |
| `FILTER-07` (Footer order copy) | `FilterRules-iPhone`, `19-settings-pages.md` | Exact approved footer copy rendered on `FilterRulesView` (`rules-light.png`, `ipad-rules-portrait.png`); live My Tags Hidden check open | Matched (copy); signed-in check `human_needed` |
| `FILTER-08` (Popular min rating & page range on device) | `04-popular.md`, `12-quick-search.md`, `FiltersView` unchanged | Filtered on device in `SiteListFilter` (`PopularFilteringTests`, `HomeFilteringTests`); `FiltersView` untouched | Matched |
| `FILTER-09` (No filtering on Favorites, History, Downloads) | `03-front-page.md`, unchanged `07`/`09`/`10` | `SiteFilterExclusionSourceTests`, advisory 0 unexpected diffs on `favorites`/`history`/`downloads` | Matched |
| `FILTER-10` (Filtered-empty first page + skip-cap footer) | `FrontPage-States`, `FetchMoreFooter-Spec`, `03-front-page.md` | `frontpage-empty-*.png` (`No Visible Galleries`, `"Load More"`), `ipad-frontpage-empty-*.png`, `FrontPageViewSnapshot` (`-skip-capped`, `-end`), AX5 scroll fallback verified | Matched |
| `FILTER-11` (Signed-out availability) | `Account-SignedOut-iPhone`, `18-settings.md`, `19-settings-pages.md` | Signed-out row & rules active across all Device MCP runs & `settings-account-signed-out` snapshot | Matched |
| `FILTER-12` (Live re-filtering + Reduce Motion + focus recovery) | `03-front-page.md`, `02-home.md`, `Home-FilteredEmpty-{iPhone,iPad}` | `refilter-{before,added,removed,reduce-motion}.png`, `refilter-home-added.png`, `ipad-refilter-added.png`, `GalleryListRefilterTests`, `GalleryScrollAnchorTests` | Matched (VO live focus check `human_needed`) |
| Home AX ("code to follow") | `Home-{iPhone,iPad}`, `Home-Sections-States`, `Home-FilteredEmpty-{iPhone,iPad}` | All Section 8 items matched (see Section 8 table above) | Matched |

## Automated gates

### Full Gate Run (`gate.py` at `51d5ae09b`, 51 GiB free)

Results recorded from `.airbuild/jobs/phase-25/25-15/results/gates.md`:

| Gate | Stage | Result | Exit | Counts | Log |
| --- | --- | --- | --- | --- | --- |
| `FeatureTests` | `feature` | red | `65` | `totalTestCount 3275, passedTests 3106, failedTests 1, skippedTests 159, expectedFailures 9` | `.airbuild/jobs/phase-25/25-15/logs/feature-0.log` |
| `app` (`EhPanda.app` for Device MCP) | `app` | green | `0` | Built into `.capture/phase-25/dd-ios` | `.airbuild/jobs/phase-25/25-15/logs/app-0.log` |
| `UITests` | `ui-iphone` | red | `65` | `totalTestCount 162, passedTests 132, failedTests 7, skippedTests 23, expectedFailures 0` | `.airbuild/jobs/phase-25/25-15/logs/ui-iphone-0.log` |
| `ScenarioInventoryTests` | `inventory` | green | `0` | `totalTestCount 6, passedTests 6, failedTests 0, skippedTests 0, expectedFailures 0` | `.airbuild/jobs/phase-25/25-15/logs/inventory-0.log` |
| `snapshot_heights.py check-sources` | `inventory` | green | `0` | `148 states, heights read back` | `.airbuild/jobs/phase-25/25-15/logs/inventory-1.log` |
| `check_catalogs.py` | `light` | green | `0` | `0 problems in 25 catalogs (1208 keys)` | `.airbuild/jobs/phase-25/25-15/logs/light-0.log` |
| `app_storage_isolation.py check` | `light` | green | `0` | Clean | `.airbuild/jobs/phase-25/25-15/logs/light-1.log` |
| `fast_check.sh` | `light` | green | `0` | Clean | `.airbuild/jobs/phase-25/25-15/logs/light-2.log` |
| `lint_check.py` | `lint` | green | `0` | 0 compiler warnings/errors, 0 SwiftLint violations | `.airbuild/jobs/phase-25/25-15/logs/lint-0.log` |
| `platform_build_check.py --platform macos` | `macos` | green | `0` | Clean (`AppFeature`, `EhPanda`) | `.airbuild/jobs/phase-25/25-15/logs/macos-0.log` |
| `platform_build_check.py --platform visionos` | `visionos` | green | `0` | Clean (`AppFeature`, `EhPanda`) | `.airbuild/jobs/phase-25/25-15/logs/visionos-0.log` |
| `UITests-iPad` | `ui-ipad` | red | `65` | `totalTestCount 28, passedTests 27, failedTests 1, skippedTests 0, expectedFailures 0` | `.airbuild/jobs/phase-25/25-15/logs/ui-ipad-0.log` |
| `snapshot_advisory.py` | `advisory` | green | `0` | `added 39, changed 47, identical-digest 255, unrecorded 6 (pre-existing)` | `.airbuild/jobs/phase-25/25-15/logs/advisory-0.log` |

Note on compiler output in `feature-0.log`: SwiftPM macro/plugin host environment produced `-Wincompatible-sysroot` (`using sysroot for 'macOS 27.3' but targeting 'arm64-apple-ios27.0.0-simulator'`) lines during `FeatureTests`; `lint_check.py` (which clears host sysroot/SDK overrides) built all test plans with 0 warnings and 0 SwiftLint violations.

### Isolated Re-Run of Parallel-Load Failures (`-parallel-testing-enabled NO`)

To separate parallel-load contention timeouts from pre-existing failures outside Phase 25, every failed case from `FeatureTests`, `UITests`, and `UITests-iPad` was re-run in isolation via serialized queue tickets (`phase25-15re-*`, `.airbuild/jobs/phase-25/25-15/rerun/summary.txt`):

| Original Failure | Isolated Rerun Result | Classification & Cause | Log |
| --- | --- | --- | --- |
| `LiveTextTranslatorTests/theQueueFollowsTheReaderToItsNewPage()` (`FeatureTests`) | **Passed** (`17/17`, `18` runs, 0 warnings, exit `0`) | Parallel-load timeout flake (1-minute `@Suite(.timeLimit)` exceeded under heavy machine load) | `.airbuild/jobs/phase-25/25-15/rerun/feature.log` |
| `ReportFormUITests/testLoadingShowsTheSpinnerAndADimmedSend()` (`UITests`) | **Passed** (`report_loading` element matched cleanly) | Parallel-load timeout flake (`1/7` in isolated `UITests` rerun) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `DeepLinkSchemeUITests/testCommentLinkWarmForegroundScrollsToComment()` (`UITests`) | Failed in isolation (`EhPanda did not present comments_view`) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `DeepLinkSchemeUITests/testGalleryLinkWarmForegroundLandsOnGallery()` (`UITests`) | Failed in isolation (`EhPanda did not present gallery_view within 15.5 s`) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `DeepLinkSchemeUITests/testMalformedLinkWarmForegroundShowsErrorToast()` (`UITests`) | Failed in isolation (`EhPanda did not present toast_message`) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `DeepLinkSchemeUITests/testPageLinkWarmForegroundOpensReaderAtPage()` (`UITests`) | Failed in isolation (`gallery_view exists: false`, `tabs exist: true`) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `ShareSheetUITests/testShareSheetHandoffLandsOnGallery()` (`UITests`) | Failed in isolation (`No Safari text field took keyboard focus after tapping the address editor's field` on iOS 27.3 Safari UI) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `LibraryPresentationUITests/testDownloadManagementInBothLayouts()` (`UITests`) | Failed in isolation (`Move downloaded gallery never became hittable`) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-iphone.log` |
| `DeepLinkPadUITests/testPadTabModalReplacedByDeepLink()` (`UITests-iPad`) | Failed in isolation (`The deep link did not replace the open tab-modal with the linked gallery`, `"EhPanda UITest Fixture Alt" Button` absent after warm deep link) | Pre-existing / outside Phase 25 (last modified in Phase 19) | `.airbuild/jobs/phase-25/25-15/rerun/ui-ipad.log` |

All Phase 25 UI tests (`FilterRulesTitleLayoutUITests` `7/7` on iPhone and `7/7` on iPad, plus `NativeVisualPolicyUITests` and `AccessibilityAuditUITests`) passed in the full `UITests` and `UITests-iPad` runs.

## Snapshot Advisory

- **Report:** `.capture/advisory/phase-25/25-15/report/index.html` and `.capture/advisory/phase-25/25-15/advisory.json`
- **Base vs Head:** `e81dade6a037` -> `51d5ae09bd1e` (`116` scenarios across `home,front-page,popular,toplists,watched,search,quick-search,detail-pages,gallery-detail,settings,settings-pages,shell,favorites,history,downloads`; note `e81dade6a` is the `25-15-PLAN.md` base prior to Phase 25 planning `a79226043` and merged `develop` updates).
- **Summary counts:** `added: 39`, `removed: 0`, `identical-digest: 255`, `identical-pixels: 0`, `within-tolerance: 0`, `noise-floor: 1`, `beyond-tolerance: 25`, `size-differs: 21`, `noisy: 0`, `unreadable: 0`, `unrecorded: 6`, `notApplicable: 6`.

### Attribution of Every Advisory Entry

| Bucket | Count | Scenarios | Plan Attribution & Visual Inspection |
| --- | --- | --- | --- |
| `added` | `39` (`13` scenarios x `3` slice coords) | `filter-rule-editor-{duplicate,edit-keyword,invalid-tag,namespace,new-tag,unknown-namespace,uploader}`, `filter-rules-{empty,filled}`, `front-page-filtered-empty-{end,more}`, `front-page-skip-capped`, `home-filtered-empty` | Intended new scenarios added in `25-03`, `25-04`, `25-05`, `25-10`, and `25-14`. |
| `changed` (`home`) | `9` (`size-differs`) | `home-error` (3), `home-loading` (3), `home-populated` (3) | Intended Home height/layout changes from `25-10`, `25-11`, `25-12`, and `25-14` (`SubSection` fit-based stacking, AX carousel/ranking/More card layout). |
| `changed` (`settings` Account) | `9` (`6 size-differs`, `3 beyond-tolerance`) | `settings-account-{invalid-cookies,signed-in,signed-out}` | Intended addition of the `"Filter Rules"` row below `"Blocked Users"` in `25-03` (`size-differs` on iPhone Account list height, `beyond-tolerance` inside fixed-height iPad Settings modal sheet). |
| `changed` (`settings` Log Out) | `2` (`beyond-tolerance`) | `settings-account-logout-confirmation` | Dimmed iPhone/iPad Account backdrop behind confirmation dialog shows the new `"Filter Rules"` row (`25-03`). |
| `changed` (`gallery-detail`) | `16` (`6 size-differs`, `10 beyond-tolerance`) | `gallery-detail-{loaded,loading,error,downloading,rating,delete-download-confirmation,retry-confirmation,sheet}` | Intended Gallery Detail / SubSection layout updates from `25-11` (`SubSection` header layout) and merged `develop` updates between `e81dade6a` and `51d5ae09b`; confirmed via diff inspection. |
| `changed` (`detail-pages`) | `10` (`1 size-differs`, `9 beyond-tolerance`) | `detail-pages-{tag-detail,archives,archives-insufficient-funds,folder-delete-confirmation,folder-manager,torrents,torrents-empty,new-dawn}` | iPhone/iPad `tag-detail` (`25-05` Tag suggestions/TagDetail snapshot update) plus 7 iPad sheets whose dimmed `GalleryDetail` background shifted upward due to `25-11` `SubSection` layout changes (verified directly via `read_file` on diff PNGs). |
| `noise-floor` | `1` | `downloads-active-failed__en__large__portrait__ipad__light` | Single-pixel spinner/antialiasing noise below tolerance on iPad Downloads; no filtering or UI change on Downloads (`FILTER-09`). |
| `unrecorded` | `6` (`2` scenarios x `3` passes `base`/`head1`/`head2`) | `settings-pages-reading__en__large__portrait__iphone__light` (needs `1102 pt`, committed `920 pt`), `settings-pages-reading__de__accessibility5__portrait__iphone__dark` (needs `3788 pt`, committed `3237 pt`) | Pre-existing height failure already failing identically in `base` (`e81dade6a037`); unrelated to Phase 25. |
| `notApplicable` | `6` | `favorites-category-menu` (iPad), `gallery-detail-sheet` (iPhone x2), `shell-library-sidebar` (iPhone x2), `shell-library-title-menu` (iPad) | Expected platform-exclusive coordinates (`notApplicable`). |

## Device MCP Matrix (42 Screenshots)

All 42 screenshots were captured under `.capture/phase-25/25-15/shots/` on `EhPanda iPhone Air (25-14)` and `EhPanda iPad Pro 11-inch (M5) (25-14)` using stubbed launches (`EHPANDA_UITEST_STUB_NETWORK=1`, `EHPANDA_UITEST_FIXTURE_DIR=EhPandaUITests/Fixtures`, `EHPANDA_UITEST_FILTER_RULES`), except `#40` (`refilter-home-added.png`) which ran against live Home data, and every PNG was visually inspected directly with `read_file`. Device appearance, contrast, dynamic type size, orientation, and Reduce Motion were reset to defaults afterwards.

| # | File(s) | Device | Visual & AX Inspection Findings |
| --- | --- | --- | --- |
| 1-6 | `rules-{light,dark,contrast,ax1,ax3,ax5}.png` | iPhone Air | All 4 rule kinds (`Artist / Namespace`, `female:catgirl / Tag`, `sample keyword / Title Keyword`, `test_uploader / Uploader`) render sorted cleanly with the explanatory footer across Light, Dark, Increase Contrast, AX1, AX3, and AX5 with no truncation or overlap. AX `elements` verified Account row `setting_filter_rules` (`label: "Filter Rules"`, `value: "4"`) and `FilterRuleRow` (`label: "<Kind>"`, `value: "<Value>"`). |
| 7-12 | `editor-{light,dark,contrast,ax1,ax3,ax5}.png` | iPhone Air | `New Rule` (`Tag` kind, `female:cat`) renders cleanly across all 6 variants; labels stack above fields at AX1-AX5; `TagSuggestionView` hides silently when `tagTranslator.translations` is unseeded. |
| 13-18 | `frontpage-empty-{light,dark,contrast,ax1,ax3,ax5}.png` | iPhone Air | All 100 fixture rows hidden by 5 `Title Keyword` rules (`"i"`, `"]"`, `"-"`, `"ん"`, `"怪"`). Light/Dark/Contrast/AX1/AX3 cleanly center `eye.slash`, `"No Visible Galleries"` (header trait), description, and `"Load More"` pill button. At AX5 portrait (`frontpage-empty-ax5.png`), with the `"Filter"` search bar expanded at the top, `"Load more to check additional pages."` clips behind the floating TabBar and `"Load More"` starts below the initial fold; scrolling down collapses the search bar and brings `"Load More"` above the TabBar (`y=728` vs `y=833`), compliant with `25-UI-SPEC.md` line 260. (Pre-existing iOS 26 search pill blanks `"Filter"` placeholder visually at AX3/AX5 while keeping `SearchField "Filter"` in AX.) |
| 19-24 | `home-empty-{light,dark,contrast,ax1,ax3,ax5}.png` | iPhone Air | All 125 `GalleryMetadata.json` entries hidden by 7 rules (5 namespaces + 2 uploaders). `eye.slash`, `"No Visible Galleries"`, Home description, and `More` cards (`Popular`, `Watched`, `History`) render cleanly from Light through AX5 with symbols above 1-line card titles at AX1-AX5 and no button in the empty view. |
| 25-27 | `ipad-rules-{portrait,landscape,ax5}.png` | iPad Pro 11 | `Filter Rules` pushed inside centered Settings form sheet over Home (`Home` pill selected in top bar), `.large` title, all 4 rules and footer legible in portrait, landscape, and AX5 (scrollable inside sheet at AX5). |
| 28-30 | `ipad-editor-{portrait,landscape,ax5}.png` | iPad Pro 11 | `New Rule` (`Tag`, `female:cat`) stacked as form sheet over receding Settings sheet in portrait, landscape, and AX5 (Type/Tag rows stack cleanly at AX5). |
| 31-33 | `ipad-frontpage-empty-{portrait,landscape,ax5}.png` | iPad Pro 11 | Centered `eye.slash`, `"No Visible Galleries"`, description, and `"Load More"` pill remain fully visible above fold without clipping in portrait, landscape, and AX5 (Filter placeholder stays visible at AX5 on iPad). |
| 34-36 | `ipad-home-empty-{portrait,landscape,ax5}.png` | iPad Pro 11 | Top-aligned `No Visible Galleries`, Home description, and `More` cards (`Popular`, `Watched`, `History`) render cleanly with no empty-view button and toolbar Reload only. |
| 37-39 | `refilter-{before,added,removed}.png` | iPhone Air | Front Page with `0` rules shows gallery `2668617` (`hobohobo`) at top (`refilter-before.png`); adding Uploader `hobohobo` removes `2668617` in place without loading spinner (`2668616` `sera1938` promotes to top, `refilter-added.png`); deleting the rule restores `2668617` in place (`refilter-removed.png`). |
| 40 | `refilter-home-added.png` | iPhone Air | Live Home with `0` rules followed by adding a `Title Keyword` rule matching the first `Popular` carousel card: the matched card is removed in place and the second Popular card promotes into the center focus slot without refetching. |
| 41 | `refilter-reduce-motion.png` | iPhone Air | With `reduce_motion=true`, adding Uploader `hobohobo` removes `2668617` in place on Front Page without loading view or animation. |
| 42 | `ipad-refilter-added.png` | iPad Pro 11 | On iPad `Front Page`, adding Uploader `hobohobo` inside the `Filter Rules` modal sheet removes `2668617` in place behind/around the sheet, promoting `2668616` (`sera1938`) to the top row beside the modal. |

## Human Checks

| # | Check | What Was Tried on Simulators | Why Human / Remaining Need | Status |
| --- | --- | --- | --- | --- |
| 1 | **`FILTER-07` (signed in with My Tags Hidden):** On Front Page, Popular, Toplists, and Home with a `My Tags` Hidden tag and no in-app rules, then with an added in-app rule | Precedence verified by `SiteListFilterTests` (`hiddenTagsOfEnabledSetsHideGalleriesOnlyWhileMyTagsAreCached`). Signed-out in-app filtering verified via Device MCP (`refilter-*`, `frontpage-empty-*`, `home-empty-*`). | Site sign-in is gated behind Cloudflare, and existing `My Tags` Hidden sets must not be altered without the owner's explicit direction. Needs owner sign-in and confirmation on a live account whether the site itself omits Hidden tags from Popular/Toplists. | `human_needed` |
| 2 | **VoiceOver (iPhone & iPad):** Row reading, debounced editor error announcement, filtered-empty heading/description/button order, `Load More`, focus recovery after live edit hides focused gallery, and `"No Rules Yet"` heading trait review | Device MCP AX `elements` verified labels/values/order (`Account` `"Filter Rules, 4"`, `FilterRuleRow` `label: "<Kind>"` / `value: "<Value>"`, filtered-empty `"No Visible Galleries"` heading -> description -> `"Load More"` button, `"No Rules Yet"` without heading trait). Turning `voice_over=true` via Device MCP triggered the iOS `"VoiceOver Gestures"` system alert and blocked OCR fallback (`CRImageReaderError error 1`). | Real spoken announcements, 0.5s debounced error speech, and VoiceOver focus movement after live row/gallery removal must be heard/observed on a physical iPhone/iPad (Device MCP only on physical devices). | `human_needed` |
| 3 | **Full Keyboard Access & hardware keyboard (iPad):** Tab order in `Filter Rules` and editor, `Command-Delete` on focused row, `Command-N`, `Return`, `Escape`, `Load More` & skip-cap footer reachability | `device-mcp-cli key` confirmed `command+n` opens `New Rule`, `return` adds/saves and dismisses, and `escape` closes `New Rule` / `Edit Rule`; `command+delete` inside `Edit Rule` did not delete (per `25-UI-SPEC.md` line 222, `Command-Delete` acts on a focused row in `Filter Rules`, not inside `Edit Rule`). | Full Keyboard Access focus ring movement and `Tab` / `Command-Delete` on focused list rows/footers cannot be driven through Device MCP on the simulator; needs owner with a physical keyboard + Full Keyboard Access. | `human_needed` |
| 4 | **Trackpad / mouse hover & secondary click (iPad):** Hover on Account row, rule rows, empty-state `"Add Rule"`, filtered-empty `Load More`/`Reload`, skip-cap footer; secondary click on rule row; hover stops when pointer disconnects | `tap --long` confirmed the `Edit` / `Delete` context menu on rule rows on both iPhone and iPad. `AppToolsTests/PointerHoverAuditTests` passes in source audit. | Live pointer hover states, secondary click, and pointer-disconnect reset cannot be simulated via Device MCP; needs owner with a trackpad/mouse on iPad. | `human_needed` |

## Not Verified

- Live signed-in `My Tags` Hidden ordering against real E-Hentai/ExHentai server responses (`FILTER-07`, Cloudflare sign-in).
- Physical-device VoiceOver spoken output, 0.5s debounced error announcements, focus recovery after live removal, and owner review of whether `"No Rules Yet"` should gain `.isHeader`.
- iPad hardware keyboard Full Keyboard Access `Tab` traversal order, `Command-Delete` on a focused rule row, and FKA reachability of `"Load More"` and the skip-cap footer.
- Real iPad trackpad/mouse hover highlights, secondary click, and pointer-disconnect teardown.
- Live Reduce Motion transition smoothness by video recording on Home (`25-10` and `25-15` checked still end states with `reduce_motion=true`).
