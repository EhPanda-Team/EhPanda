---
phase: 28-selecting-several-galleries
verified: 2027-01-01T09:37:00+08:00
status: passed
commit: 19a4743a4
code_commit: d07d4df19
score: "7/7 requirements automated + all 10/10 boards live-verified (iPhone, iPad, and macOS) + real-account batch move-and-restore verified (SELECT-03, FAV-11, T-28-20)"
fingerprint_version: 5
covered_files:
  - .planning/phases/28-selecting-several-galleries/28-01-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-01-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-02-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-02-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-03-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-03-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-04-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-04-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-05-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-05-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-06-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-06-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-07-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-07-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-08-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-08-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-09-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-09-SUMMARY.md
  - .planning/phases/28-selecting-several-galleries/28-10-PLAN.md
  - .planning/phases/28-selecting-several-galleries/28-10-SUMMARY.md
  - AppPackage/Package.swift
  - AppPackage/Sources/AppComponents/AppAlertState.swift
  - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
  - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
  - AppPackage/Sources/AppComponents/WindowDevice.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer+Selection.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
  - AppPackage/Sources/AppFeature/View/Library/LibraryReducer.swift
  - AppPackage/Sources/AppFeature/View/Library/LibraryView.swift
  - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
  - AppPackage/Sources/AppFeature/View/Mac/Platform/MacSelectAllMonitor.swift
  - AppPackage/Sources/AppTools/GallerySelection.swift
  - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+PublicAPI.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+WholesaleAbsenceEvidence.swift
  - AppPackage/Sources/DownloadClient/DownloadClient.swift
  - AppPackage/Sources/DownloadsFeature/AppError+ActionFailureToast.swift
  - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsSelectionReducer.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
  - AppPackage/Sources/DownloadsFeature/Platform/MacMarqueeBackdrop+AppKit.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
  - AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift
  - AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
  - AppPackage/Sources/GalleryListComponents/GalleryGridLayout.swift
  - AppPackage/Sources/GalleryListComponents/GalleryGridSelectionMenu.swift
  - AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift
  - AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift
  - AppPackage/Sources/GalleryListComponents/GalleryLiftedCard.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/GalleryListComponents/Platform/GalleryGridIdiom.swift
  - AppPackage/Sources/GalleryListComponents/Selection/GalleryListSelection.swift
  - AppPackage/Sources/GalleryListComponents/Selection/SelectGalleriesMenuSection.swift
  - AppPackage/Sources/GalleryListComponents/Selection/SelectionBadge.swift
  - AppPackage/Sources/GalleryListComponents/Selection/SelectionBarContent.swift
  - AppPackage/Sources/GalleryListComponents/Selection/SelectionListTop.swift
  - AppPackage/Sources/GalleryListComponents/Selection/SelectionSearchable.swift
  - AppPackage/Sources/GalleryListComponents/Selection/SelectionToolbar.swift
  - AppPackage/Sources/GalleryListComponents/View+GridLeadingMargin.swift
  - AppPackage/Sources/HomeFeature/HomeCompactSlideshowInformation.swift
  - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
  - AppPackage/Sources/HomeFeature/HomeSlideshowInformationElement.swift
  - AppPackage/Sources/Resources/ResourceStringSymbols.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
  - AppPackage/Sources/SystemNotification/ToastMessageView.swift
  - AppPackage/Sources/SystemNotification/View+Toast.swift
  - AppPackage/Tests/AppComponentsTests/FavoritesComponentsTests.swift
  - AppPackage/Tests/AppComponentsTests/WindowDeviceReadingTests.swift
  - AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift
  - AppPackage/Tests/AppFeatureTests/MacRoutingReducerTests.swift
  - AppPackage/Tests/AppFeatureTests/SelectionClearingTests.swift
  - AppPackage/Tests/AppFeatureTests/UITestStubTests.swift
  - AppPackage/Tests/AppToolsTests/GallerySelectionTests.swift
  - AppPackage/Tests/AppToolsTests/PointerHoverAuditTests.swift
  - AppPackage/Tests/AppToolsTests/PointerHoverScanner.swift
  - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
  - AppPackage/Tests/AppToolsTests/SelectionPlatformSourceTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadExplicitPauseResumeTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadManifestSSOTInvariantTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsBatchActionTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsMacMenuTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsSelectionModeTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsSelectionTests.swift
  - AppPackage/Tests/FavoritesFeatureTests/FavoritesCacheMutationTests.swift
  - AppPackage/Tests/FavoritesFeatureTests/FavoritesMacSelectionTests.swift
  - AppPackage/Tests/FavoritesFeatureTests/FavoritesSelectionTests.swift
  - AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesBatchTests.swift
  - AppPackage/Tests/GalleryListComponentsTests/GallerySelectionAnnouncementTests.swift
  - AppPackage/Tests/GalleryListComponentsTests/MacFinderSelectionTests.swift
  - AppPackage/Tests/HostedViewTests/ArchiveFileSizeTests.swift
  - AppPackage/Tests/HostedViewTests/DownloadsFavoritesAccessibilityTests.swift
  - AppPackage/Tests/HostedViewTests/DownloadsSelectionViewTests.swift
  - AppPackage/Tests/HostedViewTests/FavoritesSelectionViewTests.swift
  - AppPackage/Tests/HostedViewTests/GalleryGridColumnsTests.swift
  - AppPackage/Tests/HostedViewTests/GalleryGridPositionTests.swift
  - AppPackage/Tests/HostedViewTests/GalleryLayoutPickerTests.swift
  - AppPackage/Tests/HostedViewTests/GalleryListFavoritesAccessibilityTests.swift
  - AppPackage/Tests/HostedViewTests/GallerySelectionCellTests.swift
  - AppPackage/Tests/HostedViewTests/HomeCarouselCardLayoutTests.swift
  - AppPackage/Tests/HostedViewTests/RowConfirmationAnchorTests.swift
  - AppPackage/Tests/HostedViewTests/SelectionTitleTests.swift
  - AppPackage/Tests/HostedViewTests/SelectionToolbarTests.swift
  - AppPackage/Tests/HostedViewTests/SlideshowInformationLayoutTests.swift
  - AppPackage/Tests/HostedViewTests/ToastTextTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibrarySnapshotTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/DownloadsViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/FavoritesViewSnapshot.swift
  - EhPandaMacUITests/MacSelectionUITests.swift
  - EhPandaUITests/AccessibilityAuditUITests.swift
  - EhPandaUITests/GalleryCardUITests.swift
  - EhPandaUITests/GalleryLayoutUITests.swift
  - EhPandaUITests/GallerySheetResizePadUITests.swift
  - EhPandaUITests/LibraryPresentationUITests.swift
  - EhPandaUITests/SelectionModeUITests.swift
  - EhPandaUITests/Support/SelectionDownloadsFixture.swift
  - EhPandaUITests/Support/XCUIApplication+GalleryNavigation.swift
covered_digest: "v5:sha256:c498c77b71273e581175150bb9ebe22ddf7e915412aed1a84bbabc8dc784e9d5"
---

# Phase 28: Selecting Several Galleries Verification

**Verified commit:** `19a4743a4` (`HEAD`, zero app/test code delta since `d07d4df19`: `git diff d07d4df19..HEAD -- AppPackage/ EhPanda/` is empty; `19a4743a4` adds `28-01-SUMMARY.md` accurately reflecting already-merged Plan `28-01` commits `a24ee28ce` and `078967651`, following documentation commits `d357de711`, `461e007e7`, `e47b6ee9b`, and `3333c69c6`).
**Verifier role:** Independent verification (D-25). No app code was modified during Plan `28-09` or this fingerprint refresh.
**Advisory visual report (Plan 28-08):** [report/index.html](../../../.capture/p28-08-advisory/report/index.html) ([advisory.json](../../../.capture/p28-08-advisory/advisory.json): `added: 18`, `beyond-tolerance: 38`, `within-tolerance: 1`, `identical-digest: 2`, `notApplicable: 1`, `noisy: 0`).
**Fresh verification captures:** `.airbuild/jobs/phase-28/09/captures/` (24 iOS/iPadOS PNGs across `EhPanda select iPhone` and `EhPanda select iPad` on iOS/iPadOS 27.3 driven with Device MCP, plus 5 live macOS PNGs captured on the second Mac with Cua Driver).

---

## 1. Board-by-Board Comparison

Reference boards: `../ehpanda-design/app/ehpanda-app.pen` (Updated `2026-12-31`), `../ehpanda-design/app/behavior/09-favorites.md` (167-190), `../ehpanda-design/app/behavior/10-downloads.md` (205-223), `../ehpanda-design/app/behavior/08-library.md` (99-110), and `28-DESIGN-ANSWERS.md`.

| Board / Appearance | Fresh Picture(s) | What Was Compared | Differences Found | Result |
|---|---|---|---|---|
| `Favorites-Selection-iPhone` (Light, Dark, AX5) | `fav-iphone-overflow-menu.png`, `fav-iphone-empty-selection.png`, `fav-iphone-list-light.png`, `fav-iphone-list-dark.png`, `fav-iphone-list-ax5.png` | Leading `Select All`, centered count (`Select Items` at 0, `2 Selected` at 2), trailing `square.grid.2x2` switch + icon-only `$tint` `Button(role: .confirm)` checkmark; hidden search field and tab bar; `GalleryDetailCell` `24 pt` `SelectionBadge` (`checkmark.circle.fill` in `$tint` with white/black 2 pt outer ring when selected, clear glass circle when unselected) + `2 pt` `$tint` cover ring; `SelectionToolbar` (`Move`, `Remove`) on one line over soft scroll edge; AX5 stacked cover and metadata with category badge below stats; Dark mode colors. | 1) Empty title is `Select Items` (`28-STRINGS.json` S-02) rather than `Select Galleries` drawn on older board text (D-21 JSON wins). 2) AX5 top bar on 402 pt iPhone falls back to bare `"2"` instead of `"2 Selected"` because `"2 Selected"` beside `Select All` and two trailing buttons exceeds bar slot width; accepted per `09-favorites.md` ("No room for the count") while VoiceOver speaks full count. 3) Fixture galleries have no `GalleryFavoriteHeart` or expunged dates unlike board artwork. | **Matches** (D-21 & documented AX5 bar behavior) |
| `Favorites-Grid-Selection-iPhone` (Light, Dark, AX5) | `fav-iphone-grid-light.png`, `fav-iphone-grid-dark.png`, `fav-iphone-grid-ax5.png` | 2-column grid at Large (light & dark), 1-column full-width grid at AX5; trailing `list.bullet` switch + icon-only confirm checkmark; `SelectionBadge` bottom-trailing clear of top-trailing `Image Set` badge; `2 pt` `$tint` cover ring; bottom `SelectionToolbar` on one line. | 1) AX5 single-column cover keeps full aspect ratio rather than board's shortened 388x360 preview, matching `09-favorites.md` ("single-column covers keep their full height and are never cropped"). 2) AX5 top bar displays bare `"2"` on 402 pt width. 3) Fixture metadata omits favorite hearts. | **Matches** |
| `Favorites-Remove-Confirmation-iPhone` (Light) | `fav-iphone-remove-confirm-light.png` | Anchored system confirmation popover pointing directly at `Remove` in `SelectionToolbar`; layout switch disabled and confirm button dimmed while presented; title `Remove 2 Favorites?`, message, destructive `Remove 2 Favorites` action. | Message reads `"These 2 galleries will be removed from Favorites."` (`28-STRINGS.json` S-05) vs board's `"from your Favorites"` (D-21 JSON wins). | **Matches** |
| `Favorites-Selection-iPad` (Light, Dark; Grid & List + Confirmation) | `fav-ipad-grid-light.png`, `fav-ipad-grid-dark.png`, `fav-ipad-list-light.png`, `fav-ipad-list-dark.png`, `fav-ipad-remove-confirm-light.png` | 320 pt Library sidebar; floating top tab bar (`Home`, `Library`, `Search`, `Settings`) in its own row above selection bar (G-06); persistent search field; 4-column grid (light & dark) and list (light & dark); D-03 top toolbar ground (grouped over list, system white/black over grid); floating centered `SelectionToolbar` over soft `ScrollEdgeEffect`; confirmation popover pointing at `Remove` (G-07). | Older board export omitted the floating top tab bar row and showed grouped ground over grid; superseded by the 2026-12-31 board update, `G-06`, and `D-03`. Live app matches the updated spec in both light and dark. | **Matches** |
| `Downloads-Selection-iPhone` (Light, AX5) | `dl-iphone-overflow-menu.png`, `dl-iphone-list-light.png`, `dl-iphone-list-ax5.png` | Overflow menu with single `Select` row; selection bar (`Select All`, `2 Selected` / `2` at AX5, layout switch, icon-only confirm); `SelectionBadge` + `2 pt` `$tint` ring; download progress pills (`1/2` paused, `2/2` completed); one-line `SelectionToolbar/Downloads` (`Pause`, `Resume`, `Delete`) capped at `.xLarge` over soft scroll edge; AX5 stacked layout. | Stubbed fixture holds paused (`1/2`) and completed (`2/2`) downloads with no active download, so `Pause` is disabled (`D-12`) whereas the board shows an active `12/80` item enabling `Pause`. AX5 bar displays bare `"2"` on 402 pt width. | **Matches** |
| `Downloads-Grid-Selection-iPhone` (Light, AX5) | `dl-iphone-grid-light.png`, `dl-iphone-grid-ax5.png` | 2-column grid at Large, 1-column full-width at AX5; `SelectionBadge` + `2 pt` `$tint` cover ring; download progress pill below title; `SelectionToolbar/Downloads` one line at bottom. | AX5 single-column cover keeps full aspect ratio (`09-favorites.md`); `Pause` disabled because fixture has no active/queued download (`D-12`). | **Matches** |
| `Downloads-BatchDelete-Confirmation-iPhone` (Light) | `dl-iphone-delete-confirm-light.png` | Anchored popover pointing at `Delete`; title `Delete 2 Downloads?`, message, destructive `Delete 2 Downloads`. | Message reads `"This will remove 2 downloaded galleries from this device."` (`28-STRINGS.json` S-09 / `G-18` for inactive selection) because fixture had no active download, whereas the board draws `S-08` for active downloads. | **Matches** |
| `Downloads-Selection-iPad` (Light; List & Grid + Confirmation) | `dl-ipad-list-light.png`, `dl-ipad-grid-light.png`, `dl-ipad-delete-confirm-light.png` | Library sidebar with folders (`Inbox`, `Reading`, `Manage Folders`); floating top tab bar row (`G-06`); persistent search field; D-03 top toolbar ground (grouped over list, system white over 4-column grid); floating `SelectionToolbar/Downloads` over soft `ScrollEdgeEffect`; delete confirmation popover pointing at `Delete` (`G-07`). | Older board export omitted top tab bar row (2026-12-31 / `G-06`) and showed an active download enabling `Pause`. Live app matches updated spec. | **Matches** |
| `Favorites-Selection-Mac` (Light, Dark) | `fav-mac-light-selected.png`, `fav-mac-dark-selected.png` | Unchanged 4-button Favorites toolbar (`Favorites`, `Sort Order`, `Seek to Date`, `Quick Search`, `Search`) with zero `Select` or confirm controls (D-01); Finder-style 2 pt `$tint` rounded selection border around selected cards in both light and dark modes with zero layout shift; marquee selection, `Edit > Select All`, `Escape`, and batch right-click context menu (`Copy Link`, `Open in Browser` \| favorites section). | Synthetic `UITestFixtures/LibraryGalleries.html` omits E-Hentai `border-color` favorite markers, so stubbed rows show `Add to Favorites` in the live batch menu rather than `Change Category` / `Remove from Favorites`; `Change Category`, `Remove from Favorites`, and the `"Remove 2 Favorites?"` alert are verified by `FavoritesMacSelectionTests` and `GalleryFavoritesBatchTests`. | **Matches** (D-01 & borders live; favorited batch items via tests) |
| `Downloads-Selection-Mac` (Light) | `dl-mac-light-selected.png`, `dl-mac-light-menu.png`, `dl-mac-light-alert.png` | Unchanged Downloads toolbar (`Filters`, `Search` only) with zero `Select` or confirm controls (D-01); Finder-style 2 pt `$tint` rounded selection border around selected cards (`Library Download 3`, `Library Download 1`); batch right-click menu in exact G-08/D-20 order (`Copy Link`, `Open in Browser` \| `Resume` \| `Add to Favorites` \| `Delete 2 Downloads`); system alert `"Delete 2 Downloads?"` with S-09/G-18 message, destructive `Delete 2 Downloads`, and `Cancel`. | Fixture holds paused (`1/2`) and completed (`2/2`) downloads with no active download and one folder (`Inbox`), so `Pause` and `Move to` are omitted per `D-12` and `G-08`. | **Matches** |

---

## 2. Dedicated Eye Checks (D-01 to D-04)

| Point | Requirement | Eye Check & Evidence | Result |
|---|---|---|---|
| **D-01** | macOS shows no new selection UI (`Select`, confirm, cover checkboxes) and keeps unchanged toolbars; only updated menu & Finder-style selection. | Inspected live `fav-mac-light-selected.png`, `fav-mac-dark-selected.png`, `dl-mac-light-selected.png`, `dl-mac-light-menu.png`, `dl-mac-light-alert.png` on the second Mac: Favorites toolbar keeps only the 4 existing items + Search, Downloads toolbar keeps only Filters + Search, zero `Select`/confirm buttons or cover checkboxes, Finder-style green card borders + updated batch context menu & system alert. Also verified by `SelectionPlatformSourceTests` and `FeatureTests-macOS` (5,227 runs passed). | **Pass** |
| **D-02** | Confirm button is icon-only (`Button(role: .confirm)`), no `"Done"` text label. | Inspected in all iPhone & iPad selection captures (`fav-iphone-empty-selection.png`, `fav-iphone-list-light.png`, `fav-ipad-grid-light.png`, `dl-iphone-list-light.png`, `dl-ipad-list-light.png`): trailing green circular checkmark icon with zero text label. Verified by `SelectionToolbarTests.theConfirmButtonShowsAnImageAndNoText()`. | **Pass** |
| **D-03** | On iPad, top toolbar ground matches page below it (grouped over list, system background over grid) and bottom uses real system scroll edge effect while content scrolls beneath. | Inspected `fav-ipad-list-light.png` / `fav-ipad-list-dark.png` / `dl-ipad-list-light.png` (grouped top ground matching list) vs `fav-ipad-grid-light.png` / `fav-ipad-grid-dark.png` / `dl-ipad-grid-light.png` (pure white/black system ground matching grid). Bottom shows genuine system soft `ScrollEdgeEffect` blurring scrolled cards under `SelectionToolbar` with no drawn gradient or solid footer. | **Pass** |
| **D-04** | Action row stays one line at every type size (capped at `.xLarge`), and AX5 layouts match boards. | Inspected `fav-iphone-list-ax5.png`, `fav-iphone-grid-ax5.png`, `dl-iphone-list-ax5.png`, `dl-iphone-grid-ax5.png`: `Move` / `Remove` and `Pause` / `Resume` / `Delete` remain single-line capsules with `.xLarge` text cap; AX5 rows stack cover over metadata with category badge below stats, and AX5 grid renders one full-width column. Verified by `SelectionToolbarTests` height parity (AX5 == Extra Large) and `AccessibilityAuditUITests`. | **Pass** |

---

## 3. Behavior Walkthrough (`09-favorites.md`, `10-downloads.md`, `08-library.md`)

| Behavior Area | How Verified | Result |
|---|---|---|
| Enter via overflow `Select` & context menu `Select` | `fav-iphone-overflow-menu.png` & `dl-iphone-overflow-menu.png` show `Select` in its own first section; `SelectionModeUITests` enters via overflow; `GalleryList` / `DownloadGalleryItem` wire context-menu `Select` after `Read` (`G-20`); `FavoritesSelectionTests` / `DownloadsSelectionModeTests` verify entering with target selected. | **Pass** |
| Keep selection on layout switch & rotation | Live Device MCP switches between List and Grid on iPhone & iPad kept `2 Selected`; `SelectionModeUITests` verified layout switch + landscape/portrait rotation preserve `2 Selected` on both Favorites and Downloads (iPhone & iPad). | **Pass** |
| Gestures disabled while selecting | `SelectionModeUITests` verified long press opens no context menu and left swipe reveals no row actions on both Favorites and Downloads; `GalleryDetailCell`, `GalleryThumbnailCell`, `DownloadGalleryItem` suppress `readAction`, swipe actions, context menus, and custom accessibility actions while `isSelecting`. | **Pass** |
| Clearing table (`28-UI-SPEC.md` sec. 4) | `FavoritesSelectionTests`, `DownloadsSelectionModeTests`, `SelectionClearingTests`, `FavoritesMacSelectionTests`: layout switch/rotation/resize keeps selection; category/folder/sort/search/tab/Library source/sidebar change clears & ends selection; disappeared galleries pruned; batch failure keeps selection; Pause/Resume keeps selection; Move/Remove/Delete ends mode on full success or keeps only failed IDs on partial failure. | **Pass** |
| Failure handling & partial failures | `GalleryFavoritesBatchTests`, `DownloadsBatchActionTests`: single request per batch (Favorites) or queued-first sequential batch (Downloads); failed batch attempted once, keeps selection, triggers error haptic and persistent diagnostic toast (`favorites.change_category_failed`, `favorites.remove_batch_failed`, `favorites.add_batch_failed`, `downloads.delete_partial_failed`, `downloads.pause_failed_count`, `downloads.resume_failed_count`). `SelectionModeUITests` verified live refusal toast via `EHPANDA_UITEST_FORCE_PAUSE_REFUSAL=unknown`. | **Pass** |
| VoiceOver & accessibility | `GallerySelectionAnnouncementTests`, `SelectionToolbarTests`, `DownloadsFavoritesAccessibilityTests`, `GalleryListFavoritesAccessibilityTests`, `AccessibilityAuditUITests` (Large & AX5 on iPhone and iPad). Live VoiceOver rotor walkthrough on physical device not run here (`set_accessibility voice_over` not exercised live on simulator). | **Pass (automated + audit); live VoiceOver on physical device pending** |
| iPad pointer & keyboard | `Escape` verified live via Device MCP (`capture_ipad.py`: `key escape` exited selection mode on iPad); `FavoritesSelectionViewTests` & `DownloadsSelectionViewTests` cover keyboard/selection interactions; hover uses `.interactiveHover(.highlight/.lift)` (`PointerHoverAuditTests`). Live hardware trackpad hover/arrow/Space/Return walkthrough not directly exercisable via Device MCP touch/escape script. | **Pass (`Escape` live + hosted/audit tests); physical trackpad hover/arrow walkthrough pending** |
| macOS Finder clicks, shortcuts, menus & alerts | Live Cua Driver walkthrough on the second Mac verified single click, marquee multi-select, `Edit > Select All`, `Escape` clear, Favorites batch menu (`Copy Link`, `Open in Browser` \| favorites), Downloads batch menu (`Copy Link`, `Open in Browser` \| `Resume` \| `Add to Favorites` \| `Delete 2 Downloads`), and `"Delete 2 Downloads?"` system alert; `MacFinderSelectionTests`, `FavoritesMacSelectionTests`, `DownloadsMacMenuTests`, `MacCommandsTests`, `SelectionClearingTests` all pass in `FeatureTests-macOS` (5,227 runs); `MacSelectionUITests` compiles in `UITests-macOS` (unsigned runner requires GUI Accessibility authorization). | **Pass** |
| Reduce Motion | `SelectionMotion` in `GalleryListSelection.swift` & `DownloadsView` list animation gate on `reduceMotion ? nil : .default` (`ReduceMotionGatingSourceTests`); live Reduce Motion check recorded in Plan 28-03. | **Pass** |

---

## 4. Requirements, Success Criteria & Decisions Coverage

### Requirements (`SELECT-01` to `SELECT-07`)

| Requirement | Built In | Automated Tests | Live Check | Status |
|---|---|---|---|---|
| **SELECT-01** | `GallerySelection.swift`, `SelectionBarContent.swift`, `SelectionBadge.swift`, `FavoritesView.swift`, `FavoritesReducer.swift`, `DownloadsView.swift`, `DownloadsSelectionReducer.swift`, `GalleryList.swift` | `GallerySelectionTests`, `FavoritesSelectionTests`, `DownloadsSelectionModeTests`, `SelectionToolbarTests`, `SelectionModeUITests` (iPhone & iPad) | Plan 28-09 fresh captures on iPhone, iPad, and macOS (list & grid, Light & Dark) | **Verified** |
| **SELECT-02** | `SelectionBarContent.swift`, `SelectionToolbar.swift`, `GalleryListSelection.swift`, `AppReducer+Selection.swift`, `FavoritesReducer.swift`, `DownloadsSelectionReducer.swift` | `SelectionToolbarTests`, `GallerySelectionAnnouncementTests`, `SelectionClearingTests`, `SelectionModeUITests`, `AccessibilityAuditUITests` | Plan 28-09 captures (`Select Items`, `2 Selected`, disabled actions at 0, `Select All` -> `Deselect All`) | **Verified** |
| **SELECT-03** | `GalleryFavoritesReducer.swift`, `FavoritesReducer.swift`, `FavoritesView.swift`, `GalleryGridSelectionMenu.swift` | `GalleryFavoritesBatchTests`, `FavoritesSelectionViewTests`, `FavoritesMacSelectionTests` | Move picker opened in `fav-iphone-move-picker-light.png`; Plan 28-03 live Move test; real-account 2-favorite batch move-and-restore verified on `e47b6ee9b` (`EhPanda real-favs iPhone` via Device MCP: slot 0 -> slot 9 -> slot 0 in single `ModifyFavoritesRequest` batches with identical note SHA-256 hashes/lengths, favorited timestamps, and baseline counts) | **Verified** |
| **SELECT-04** | `GalleryFavoritesReducer.swift`, `View+GalleryFavorites.swift`, `FavoritesView.swift`, `GalleryGridSelectionMenu.swift` | `GalleryFavoritesBatchTests`, `FavoritesCacheMutationTests`, `FavoritesSelectionViewTests` | `fav-iphone-remove-confirm-light.png`, `fav-ipad-remove-confirm-light.png`; Plan 28-03 live Remove & failure toast; macOS batch menu live (`FavoritesMacSelectionTests` covers favorited batch alert) | **Verified** |
| **SELECT-05** | `DownloadsReducer.swift`, `DownloadsSelectionReducer.swift`, `DownloadsView.swift`, `DownloadGalleryItem.swift` | `DownloadsBatchActionTests`, `DownloadsSelectionTests`, `DownloadsSelectionViewTests`, `SelectionModeUITests` (deletes 2 of 3) | `dl-iphone-delete-confirm-light.png`, `dl-ipad-delete-confirm-light.png`, `dl-mac-light-menu.png`, `dl-mac-light-alert.png`; `SelectionModeUITests` live delete on iPhone & iPad | **Verified** |
| **SELECT-06** | `DownloadClient.swift`, `DownloadClient+PublicAPI.swift`, `DownloadsReducer.swift`, `DownloadsSelectionReducer.swift`, `DownloadGalleryItem.swift` | `DownloadExplicitPauseResumeTests`, `DownloadsBatchActionTests`, `DownloadsMacMenuTests`, `SelectionModeUITests` (refused resume toast) | `dl-iphone-list-light.png`, `dl-ipad-list-light.png`, `dl-mac-light-menu.png` (`Pause` disabled/omitted on paused/completed, `Resume` enabled per D-12) | **Verified (logic + D-12 gating)** |
| **SELECT-07** | `GalleryDetailCell.swift`, `GalleryThumbnailCell.swift`, `DownloadGalleryItem.swift`, `MacSelectAllMonitor.swift`, `AppReducer+MacCommands.swift`, `GalleryList.swift` | `SelectionPlatformSourceTests`, `GallerySelectionCellTests`, `MacFinderSelectionTests`, `MacCommandsTests`, `SelectionModeUITests` (long press & swipe disabled) | Verified live in `SelectionModeUITests` on iPhone & iPad and via live Cua Driver walkthrough on macOS (single click, marquee, `Edit > Select All`, `Escape`, batch menus & alerts) | **Verified** |

### Roadmap Success Criteria (Phase 28)

| Criterion | Coverage | Status |
|---|---|---|
| 1. Enter, leave, keep across layout switch/rotation, gestures off on iOS/iPadOS; macOS Finder-style & context menu | `SELECT-01`, `SELECT-07`, `SelectionModeUITests`, `MacFinderSelectionTests`, `FeatureTests-macOS`, fresh iPhone, iPad, and macOS captures | **Met** |
| 2. Count shown & announced, select all, disabled actions when 0 selected, cleared on folder/order/search/tab change | `SELECT-02`, `SelectionToolbarTests`, `GallerySelectionAnnouncementTests`, `SelectionClearingTests`, `fav-iphone-empty-selection.png` | **Met** |
| 3. Move and remove favorites (one request, count confirmation, single toast & kept selection on failure) | `SELECT-03`, `SELECT-04`, `GalleryFavoritesBatchTests`, `fav-iphone-remove-confirm-light.png`, `fav-ipad-remove-confirm-light.png`, real-account 2-favorite batch move-and-restore check (`FAV-11`, `T-28-20`) | **Met** |
| 4. Delete downloads with count confirmation & partial failure count; Pause/Resume without inverting mixed selection | `SELECT-05`, `SELECT-06`, `DownloadExplicitPauseResumeTests`, `DownloadsBatchActionTests`, `SelectionModeUITests`, `dl-iphone-delete-confirm-light.png`, `dl-mac-light-alert.png` | **Met** |

### Decisions (`D-01` to `D-26`)

| Decision | Where Built | Automated Test | Live / Eye Check |
|---|---|---|---|
| **D-01** | `Selection/` `#if os(iOS)`, `FavoritesView`, `DownloadsView`, `GalleryGridSelectionMenu`, `DownloadGalleryItem` | `SelectionPlatformSourceTests`, `MacFinderSelectionTests`, `DownloadsMacMenuTests` | Eye-checked live in `fav-mac-light-selected.png`, `fav-mac-dark-selected.png`, `dl-mac-light-selected.png`, `dl-mac-light-menu.png` (unchanged toolbars, zero selection controls) |
| **D-02** | `SelectionBarContent.swift` (`Button(role: .confirm)`) | `SelectionToolbarTests.theConfirmButtonShowsAnImageAndNoText` | Eye-checked in all 28-09 iPhone & iPad selection captures |
| **D-03** | `FavoritesView.swift`, `DownloadsView.swift` (`.platformScrollEdgeEffect(..., for: .bottom)`), `LibraryView.swift` | `LibrarySnapshotTests` (advisory) | Eye-checked in `fav-ipad-list-light.png` vs `fav-ipad-grid-light.png` and `dl-ipad-list-light.png` vs `dl-ipad-grid-light.png` |
| **D-04** | `SelectionToolbar.swift` (`.dynamicTypeSize(...DynamicTypeSize.xLarge)`, `.lineLimit(1)`), `GalleryDetailCell`, `GalleryList` | `SelectionToolbarTests` (AX5 == Extra Large height), `AccessibilityAuditUITests` | Eye-checked in `fav-iphone-list-ax5.png`, `fav-iphone-grid-ax5.png`, `dl-iphone-list-ax5.png`, `dl-iphone-grid-ax5.png` |
| **D-05** | `FavoritesView.swift`, `DownloadsView.swift`, `GalleryDetailCell.swift`, `GalleryThumbnailCell.swift`, `DownloadGalleryItem.swift` | `FavoritesSelectionTests`, `DownloadsSelectionModeTests`, `SelectionModeUITests` | Eye-checked `fav-iphone-overflow-menu.png`, `dl-iphone-overflow-menu.png` |
| **D-06** | `SelectionBarContent.swift` (`SelectionTitle`, `SelectionTitleRoom`, `SelectionLayoutSwitch`) | `SelectionToolbarTests`, `GalleryLayoutPickerTests` | Eye-checked in all iPhone & iPad captures (`Select All`, `2 Selected` / `2`, layout switch) |
| **D-07** | `SelectionBadge.swift`, `GalleryDetailCell.swift`, `GalleryThumbnailCell.swift`, `DownloadGalleryItem.swift` | `GallerySelectionCellTests`, `LibrarySnapshotTests` | Eye-checked in list & grid captures (bottom-trailing cover badge, 2 pt tint ring, category badge clear) |
| **D-08** | `GalleryDetailCell.swift`, `GalleryThumbnailCell.swift`, `DownloadGalleryItem.swift`, `GalleryReadInteraction` | `GallerySelectionCellTests`, `SelectionModeUITests` | Verified by `SelectionModeUITests` (long press & swipe disabled while selecting) |
| **D-09** | `FavoritesReducer.swift`, `DownloadsSelectionReducer.swift`, `AppReducer+Selection.swift` | `SelectionClearingTests`, `FavoritesSelectionTests`, `DownloadsSelectionModeTests` | Verified in Plan 28-05 live check |
| **D-10** | `FavoritesView.swift`, `DownloadsView.swift`, `LibraryView.swift`, `LibraryReducer.swift` | `SelectionToolbarTests`, `LibraryNavigationTests` | Eye-checked on iPhone (tab bar hidden) & 11-inch iPad (tabs in top row) |
| **D-11** | `GalleryFavoritesReducer.swift`, `FavoritesView.swift` | `GalleryFavoritesBatchTests`, `FavoritesSelectionTests` | `fav-iphone-remove-confirm-light.png`, `fav-iphone-move-picker-light.png` |
| **D-12** | `DownloadClient.swift`, `DownloadClient+PublicAPI.swift`, `DownloadsSelectionReducer.swift`, `DownloadsView.swift` | `DownloadExplicitPauseResumeTests`, `DownloadsBatchActionTests` | Eye-checked `dl-iphone-list-light.png`, `dl-ipad-list-light.png` (`Pause` off, `Resume` on) |
| **D-13** | `GalleryFavoritesReducer.swift`, `DownloadsSelectionReducer.swift`, `DownloadsView.swift` | `GalleryFavoritesBatchTests`, `DownloadsBatchActionTests`, `SelectionModeUITests` | Verified refusal toast live in `SelectionModeUITests` |
| **D-14** | `DownloadsReducer.swift`, `DownloadsSelectionReducer.swift`, `AppError+ActionFailureToast.swift` | `DownloadsBatchActionTests` | Code & unit verified (`downloads.delete_partial_failed`) |
| **D-15** | `GalleryListSelection.swift` (`selectionAnnouncements`), `FavoritesView.swift`, `DownloadsView.swift` (`pendingVoiceOverFocus`) | `GallerySelectionAnnouncementTests`, `FavoritesSelectionViewTests`, `DownloadsSelectionViewTests` | Automated focus & announcement assertions |
| **D-16** | `GalleryDetailCell.swift`, `GalleryList.swift`, `GalleryGridLayout.swift`, `SelectionToolbar.swift` | `SelectionPlatformSourceTests` (`accessibilityShowsLargeContentViewer`), `GalleryGridColumnsTests`, `AccessibilityAuditUITests` | Eye-checked AX5 stacked rows & 1-col grid; LCV checked live in Plan 28-10 |
| **D-17** | `FavoritesView.swift`, `DownloadsView.swift`, `SelectionBarContent.swift` (`.keyboardShortcut(.cancelAction)`) | `FavoritesSelectionViewTests`, `DownloadsSelectionViewTests`, `PointerHoverAuditTests` | Verified live `Escape` key exits selection mode on iPad (`capture_ipad.py`) |
| **D-18** | `FavoritesReducer.swift`, `DownloadsSelectionReducer.swift`, `GalleryList.swift`, `GalleryGridTile.swift`, `DownloadGalleryItem.swift`, `MacSelectAllMonitor.swift`, `MacMarqueeBackdrop+AppKit.swift` | `MacFinderSelectionTests`, `FavoritesMacSelectionTests`, `MacCommandsTests`, `SelectionClearingTests`, `MacSelectionUITests` (compiled) | Live Cua Driver walkthrough on the second Mac (`fav-mac-light-selected.png`, `fav-mac-dark-selected.png`, `dl-mac-light-selected.png`) |
| **D-19** | `GalleryGridSelectionMenu.swift`, `View+GalleryFavorites.swift`, `GalleryFavoritesReducer.swift` | `GalleryFavoritesBatchTests`, `MacFinderSelectionTests`, `MacSelectionUITests` (compiled) | Live macOS Favorites batch menu (`Copy Link`, `Open in Browser`, favorites section); favorited `Change Category`/`Remove from Favorites` verified in tests |
| **D-20** | `DownloadGalleryItem.swift` (`DownloadsMacBatchMenuLayout`), `DownloadsSelectionReducer.swift` | `DownloadsMacMenuTests`, `MacSelectionUITests` (compiled) | Eye-checked live in `dl-mac-light-menu.png` and `dl-mac-light-alert.png` (`Copy Link`, `Open in Browser` \| `Resume` \| `Add to Favorites` \| `Delete 2 Downloads` + alert) |
| **D-21** | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings`, `AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings` | `check_catalogs.py` (0 problems, 26 catalogs, 1,357 keys), `SelectionToolbarTests` (6 locales) | Verified strings in captures (`Select Items`, `2 Selected`, `Remove 2 Favorites?`, `Delete 2 Downloads?`) |
| **D-22** | `.planning/phases/28-selecting-several-galleries/28-DESIGN-ANSWERS.md` (`G-01`..`G-20`) | Plan pre-task gates in `28-01`..`28-10` | Every design answer reflected in UI & verified below |
| **D-23** | Device MCP rule in all plans & verification | Device MCP used for all simulator interactions in Plan 28-09 | Verified (`EhPanda select iPhone` & `EhPanda select iPad` driven via `device-mcp-cli`, no UI tests on physical devices) |
| **D-24** | `AppTools/GallerySelection.swift` owned by `FavoritesReducer.State` and `DownloadsReducer.State` | `GallerySelectionTests`, `FavoritesSelectionTests`, `DownloadsSelectionModeTests` | Single reducer-owned state across list and grid verified |
| **D-25** | Independent verification in Plan `28-09` | Plan `28-09` gates & UI runs | This document + 29 fresh captures across all 10 boards under `.airbuild/jobs/phase-28/09/captures/` |
| **D-26** | `FavoritesView.swift` (`GalleryLayoutPicker` with inline sort order) | `GalleryLayoutPickerTests` | Verified in Plan 28-01 / 28-10 |

---

## 5. `28-DESIGN-ANSWERS.md` (`G-01` to `G-20`) Coverage

| Gap | Where Visible / Built | Verification |
|---|---|---|
| **G-01** | `Select` first row in overflow menu (`SelectGalleriesMenuSection` in `FavoritesView`, `DownloadsView`); Downloads `More` stays enabled with `Select` greyed when empty. | `fav-iphone-overflow-menu.png`, `dl-iphone-overflow-menu.png`, `DownloadsSelectionViewTests` |
| **G-02** | Pause/Resume keep selection & mode; Move/Remove/Delete exit on full success, keep mode & only failed IDs on partial failure (`FavoritesReducer`, `DownloadsSelectionReducer`). | `GalleryFavoritesBatchTests`, `DownloadsBatchActionTests`, `SelectionModeUITests` |
| **G-03** | `SelectionToolbarButton(..., isRunning:)` swaps symbol/title for `ProgressView()` keeping spoken label; other controls & list disabled (`runningSelectionRequest != nil` / `runningBatch != nil`). | `FavoritesSelectionViewTests`, `DownloadsSelectionViewTests`, `SelectionToolbar.swift` |
| **G-04** | `GalleryFavoritesCategoryMenuItems` / `FavoriteCategoryPickerSheet` checks & disables slot only when all selected share one category. | `GalleryFavoritesBatchTests`, `FavoritesComponentsTests`, `GalleryGridSelectionMenu.swift` |
| **G-05** | One persistent error toast with failed count (`downloads.delete_partial_failed`, `downloads.pause_failed_count`, `downloads.resume_failed_count`) opening diagnostics. | `DownloadsBatchActionTests`, `SelectionModeUITests` (toast on refused resume) |
| **G-06** | Regular iPad keeps top tab bar row; compact width hides tab bar while selecting (`LibraryReducer.State.hidesTabBarWhileSelecting`). | `fav-ipad-grid-light.png`, `dl-ipad-list-light.png`, `SelectionToolbarTests` |
| **G-07** | Confirmation `.confirmationDialog` anchored on `SelectionToolbarButton` (`Remove` / `Delete`), rendering as iPad popover pointing at trigger. | `fav-ipad-remove-confirm-light.png`, `dl-ipad-delete-confirm-light.png` |
| **G-08** | macOS batch system alert (`alert` / `.confirmationDialog` on macOS) and Downloads menu order (`DownloadsMacBatchMenuLayout`). | `DownloadsMacMenuTests`, `MacSelectionUITests` (compiled) |
| **G-09** | Removing 2+ favorites asks via `.openRemoveConfirmation` on every macOS browse page and Downloads; single removal stays immediate. | `View+GalleryFavorites.swift`, `GalleryFavoritesBatchTests`, `DownloadsMacMenuTests` |
| **G-10** | `Add to Favorites` above `Change Category` for mixed/unfavorited selections; `Update` kept when any selected download has update. | `GalleryGridSelectionMenu.swift`, `DownloadsMacMenuTests` |
| **G-11** | `SelectionMotion` & list animations gate on `accessibilityReduceMotion` (`reduceMotion ? nil : .default`). | `ReduceMotionGatingSourceTests`, Plan 28-03 live check |
| **G-12** | `.selectionSearchable` hides search field on iPhone (keeping query, closing keyboard) and keeps field usable on iPad (editing clears selection). | `FavoritesView.swift`, `DownloadsView.swift`, `SelectionClearingTests` |
| **G-13** | `accessibility.done_selecting`, `accessibility.switch_to_grid`, `accessibility.switch_to_list` on `SelectionBarContent`. | `SelectionToolbarTests`, `check_catalogs.py` |
| **G-14** | Pull to refresh is no-op while selecting on iOS/iPadOS (system spinner stays without reloading); Seek to Date absent in selection bar; macOS keeps both & prunes unloaded IDs. | `FavoritesReducer.swift`, `DownloadsReducer.swift`, `FavoritesSelectionTests` |
| **G-15** | `MacMarqueeBackdropView` marquee and `Command-C` preserved on macOS Favorites & Downloads. | `DownloadsView.swift`, `AppReducer+MacCommands.swift`, `MacCommandsTests` |
| **G-16** | `SelectionToolbarPlacement` shifts whole bar off `reservedRegions(kind: .division)` fold on iPhone Duo; landscape & Duo captures inspected and approved by design in Plan 28-08. | `SelectionToolbarTests`, `.airbuild/jobs/phase-28/08/captures/` |
| **G-17** | No `Select` control on visionOS; `platform_build_check.py --platform visionos` clean. | Full-suite Mac mini visionOS check (`d07d4df19`) |
| **G-18** | `downloads.delete_confirmation.message_inactive` shown when no active/queued download is selected. | `dl-iphone-delete-confirm-light.png`, `dl-ipad-delete-confirm-light.png`, `DownloadsBatchActionTests` |
| **G-19** | `GalleryLayoutPicker` combines layout + sort outside selection mode; selection bar layout switch offers List/Grid only. | `GalleryLayoutPickerTests`, `SelectionBarContent.swift` |
| **G-20** | `Select` in gallery press-and-hold menu after `Read` and VoiceOver actions on iPhone/iPad Favorites & Downloads (not swipe, not macOS). | `SelectionPlatformSourceTests.theMacMenuOfADownloadOffersNoSelect`, `GalleryDetailCell`, `DownloadGalleryItem` |

---

## 6. Completed Follow-Up & Remaining Human-Check Items

1. **Real-account batch Move (`SELECT-03`, `FAV-11`, `T-28-20`) completed on `e47b6ee9b`:** Signed in cleanly through `LoginView` on a temporary `EhPanda real-favs iPhone` simulator (`iPhone Air`, iOS 27.3, driven with Device MCP; deleted immediately afterwards). Two existing slot-0 favorites were given temporary neutral notes via `gallerypopups.php`, moved together via `Move` in `EhPanda.app` to empty slot 9 (`2 Selected` -> single batch `ModifyFavoritesRequest`, auto-exit of selection mode per `G-02`), verified on `favorites.php?inline_set=fs_f` and `gallerypopups.php` to sit in slot 9 with identical note SHA-256 hashes/byte lengths and identical favorited timestamps, moved back together in `EhPanda.app` from slot 9 to slot 0, verified back in slot 0 with identical notes and favorited timestamps, and cleared back to the exact original baseline counts. Physical iPhone/iPad UI tests were never run (Device MCP only rule).
2. **Owner visual review & `EhPandaMacUITests` unsigned runner note:** All 10 boards (iPhone, iPad, and macOS Light/Dark) have fresh live captures under `.airbuild/jobs/phase-28/09/captures/` for owner visual acceptance. Running `UITests-macOS` directly requires a signed/GUI-authorized Accessibility runner; macOS live behavior was verified directly via Cua Driver alongside `FeatureTests-macOS` (5,227 runs passed). Note: `UITestFixtures/LibraryGalleries.html` omits E-Hentai favorite border colors, so stubbed Mac Favorites shows `Add to Favorites` until favorite border markup is added to the test fixture.
3. **Host `safeAreaInsets` difference noted in Plan 28-08:** Local iOS 27.3 (`24C64`) `iPad-Pro-11-inch-M5-12GB` simulator reported bottom inset `20 pt` vs `regression-environment.json`'s `25 pt`; confirm committed iPad selection grid heights on a `25 pt`-inset host if needed.
