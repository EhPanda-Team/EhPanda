---
phase: 25-in-app-filters-for-site-lists
plan: "11"
type: execute
subsystem: home-feature
tags: [home, swiftui, accessibility, dynamic-type, layout]
requires:
  - phase: 25-10
    provides: filter-aware Home sections and the filtered-empty view
provides:
  - Home section headers laid out by fit (Show All on the title's line while both fit, under the title otherwise)
  - Toplists rows with two-line titles at every size and the accessibility-size arrangements on iPhone and iPad
  - The iPad Toplists grid with top-aligned rows that drops to one column under a 280 pt text column
  - More cards that grow with their text, share the tallest height, and keep a one-line title under the symbol
affects: [25-12, 25-13, 25-14]
actuals:
  tasks: 3
  commits: 3
  plan_head_before: 775bf3367
  plan_head_after: c1e43dd3f
key-files:
  created:
    - AppPackage/Tests/HostedViewTests/HomeAccessibilitySizeLayoutTests.swift
  modified:
    - AppPackage/Sources/AppComponents/SubSection.swift
    - AppPackage/Sources/HomeFeature/GalleryRankingCell.swift
    - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
    - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
    - AppPackage/Tests/HostedViewTests/LaidOutElements.swift
key-decisions:
  - "Section headers decide by fit (ViewThatFits), not by Dynamic Type size, so the same rule serves every width"
  - "More card titles step down from title2 to title3 to headline before truncating, since minimumScaleFactor is banned by the project's lint rules"
  - "At accessibility sizes More cards sit three across only in containers at least 1100 pt wide; narrower regular widths give each card 45% so two fit and the third peeks"
requirements-completed: [FILTER-06]
duration: 150min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 11: Home at Accessibility Sizes (Headers, Toplists, More) Summary

**Home's section headers now lay out by fit, Toplists rows keep two-line titles with the accessibility-size arrangements on iPhone and iPad, and More cards grow with their text while their titles stay on one line.**

## Task Commits

The two plans shared `HomeGalleryInformation.swift`; each commit holds only its own plan's hunks. The device fix landed after the 25-12 commits.

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `4cd97ac6e` | `feat(25-11): lay out Home section headers by fit` |
| Tasks 2 and 3 (views and hosted suite) | `37d7dcb9d` | `feat(25-11): hold Toplists and More cards at accessibility sizes` |
| Fix found by Device MCP | `c1e43dd3f` | `fix(25-11): give More cards room for their titles at accessibility sizes` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `w6-a` (HostedViewTests, HomeFeatureTests, AppToolsTests): 342 passed, 2 failed. One failure is the pre-existing `ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit`. The other was `frontPageTitlesStillReserveTwoLines`, which measured from the window's top safe area; it was rewritten to measure between anchors.
- Test job `w6-b` (HomeAccessibilitySizeLayoutTests): 13 passed, 2 failed. The two Toplists grid tests found no cell because the cover's spinner sometimes adds "In progress, " to the front of the merged label. `LaidOutElements` now matches by contained text (`frame(labelContaining:)`).
- Test job `w6-c` (HomeAccessibilitySizeLayoutTests, HomeCarouselCardLayoutTests, HomeFeatureTests, FilterRuleEditorReducerTests): 172 of 172 passed.
- Test job `w6-d` (HomeAccessibilitySizeLayoutTests with the More width fix): 17 of 17 (the first run failed `moreCardsKeepThreeAcrossOnlyWhereTheyFit` on integer division in its expected values; fixed in the test).
- Gates: run with the wave 4 to 6 gate (below).

## Device MCP Check

Builds were installed with `install_app`. Screens are under `.capture/phase-25/25-11/shots/`; each was opened and inspected.

- iPhone (`iphone-{large,ax1,ax3,ax4,ax5}-{frontpage,toplists,more}.png`, `iphone-ax5-cold-*`, `iphone-ax5-filtered-empty.png`):
  - Front Page keeps Show All on its line at Large and AX1 and stacks it from AX3.
  - Toplists keeps one line up to AX3 and stacks from AX4.
  - Ranking titles hold two lines with a tail ellipsis and go under the cover and rank at accessibility sizes. The star grows with its number.
  - More cards put the symbol above a one-line title at AX1 and up.
  - The cold launch at AX5 matches the live size change. The filtered-empty view at AX5 wraps its title and description, centred, with More below.
- iPad portrait and landscape (`ipad-{portrait,landscape}-{large,ax3,ax5}-{toplists,more}.png`):
  - Headers stay on one line with Show All trailing at every size.
  - Ranking rows stack rank and title, category, pages, language, then the rating. At AX5 the language takes its own line and the star grows.
  - Landscape keeps two top-aligned columns.
  - At Large portrait, More was brought on screen by hand (`bring` reported False), and the cards are correct.
- iPad More at AX5 in portrait (`ipad-portrait-ax5-more.png`, `ipad-portrait-ax5-filtered-empty.png`): the first build cut "Watched" to "Watc…". Stepping the font down to headline only shortened it to "Watch…": three cards across a 834 pt container leave about 200 pt of text width. Fixed in `c1e43dd3f` (cards at 45% of the width at accessibility sizes below 1100 pt); reshot on that build: "Watched" whole at AX3 and AX5 with the third card peeking, and the same in the filtered-empty view.
- Accessibility sizes were reset to Large afterwards.

## Deviations from Plan

1. **No `minimumScaleFactor`:** the project's lint rules ban it. More card titles instead step down from title2 to title3 to headline through `ViewThatFits`, and fall back to a one-line headline with a tail ellipsis.
2. **The star needed no `ScaledMetric`:** the `Label` icon already grows with its font; the hosted test `theRatingStarGrowsWithItsNumber` passes without extra code.
3. **The iPhone header decides by fit:** on the 402 pt iPhone Air, Front Page stacks at AX3, because title, gap and Show All need 260 + 8 + 133 pt against 370. The plan's table expected one line until AX4. The hosted test is parameterised by title and size and checks the fit rule itself.
4. **Hosted tests measure between anchors:** `LaidOutElements` reports window coordinates under a top safe area of about 68 pt. The More card and Front Page tests measure from a "Top" or "Above" text in the same view instead of the window's origin.
5. **More card width at accessibility sizes (fix found on device):** three cards across a portrait iPad leave too little width for "Watched" at AX5. Below 1100 pt the cards take 45% of the width at accessibility sizes. Covered by `moreCardTitlesFitWholeOnAPortraitPad` and `moreCardsKeepThreeAcrossOnlyWhereTheyFit`.
6. **Commit layout:** the hosted suite ships with the second commit, not the first; the device fix landed after the 25-12 commits.
7. **Advisory deferred** to the single 25-15 advisory for disk space.

**Total deviations:** 7. **Impact:** no scope change.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
