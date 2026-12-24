---
phase: 25-in-app-filters-for-site-lists
plan: "14"
type: execute
subsystem: visual-snapshots
tags: [visual-snapshots, page-heights, accessibility, filter-rules, home]
requires:
  - phase: 25-07
    provides: Search and Detail Search filtering
  - phase: 25-08
    provides: Popular and Toplists filtering
  - phase: 25-12
    provides: Home carousel at accessibility sizes
  - phase: 25-13
    provides: Visual snapshot scenarios for the new pages and states
provides:
  - Committed measured page heights across all 18 configurations for the 29 new and changed scenarios
  - Updated matrix totals in Scripts/visual/README.md (148 scenarios, 21,312 coordinates, 360 not applicable, 20,952 expected pictures)
  - Verified candidate pictures at en-large and de-accessibility5 with zero page-height failures
affects: [25-15]
actuals:
  tasks: 3
  commits: 1
  plan_head_before: 52d0038c6
  plan_head_after: 9939d199c
key-files:
  modified:
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/AccountSettingViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/FilterRulesViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/FrontPageViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/GallerySheetViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/GalleryViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/HomeViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/TagDetailViewSnapshot.swift
    - Scripts/visual/README.md
key-decisions:
  - "Measured all 29 new and changed scenarios across the 18 configurations in one combined pass after 25-13 verified green, then applied heights to the 26 non-viewport scenarios"
requirements-completed: [FILTER-01, FILTER-06, FILTER-10]
completed: 2026-12-24
status: complete
---

# Phase 25 Plan 14: Measured Snapshot Heights and Matrix Totals Summary

**Measured and committed page heights across all 18 configurations for the phase's new Filter Rules, filtered-empty, skip-cap, Home, Account, gallery detail, and tag detail scenarios, updated the visual matrix totals to 148 scenarios, and verified candidate renders on iPhone and iPad.**

## Task Commits

| Scope | Commit | Description |
| --- | --- | --- |
| Measured heights and matrix totals (Tasks 1-3) | `9939d199c` | `test(25-14): commit measured heights and matrix totals` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Measuring Runs and Gates

All 29 scenarios (9 Filter Rules, 3 Front Page, 4 Home, 4 Account, 8 Gallery Detail, 1 Tag Detail) were measured across all 18 configurations (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant` at `xSmall`, `large`, `accessibility5`; light and dark) on commit `52d0038c6`:

- **iPhone measuring (`phone-measure`):** `2,016` expected coordinates (`1,978` measured, `38` `cannot-cover:_UIInterfaceActionGroupHeaderScrollView` all on the three `.viewport` confirmation-dialog scenarios at `accessibility5`, `0` missing, `0` non-viewport findings; `44` `notApplicable` lines for `gallery-detail-sheet`).
- **iPad portrait measuring (`pad-measure-portrait`):** `1,044` expected coordinates (`1,038` measured, `6` `cannot-cover:_UIInterfaceActionGroupHeaderScrollView` on `gallery-detail-delete-download-confirmation` at `accessibility5`, `0` missing, `0` non-viewport findings).
- **iPad landscape measuring (`pad-measure-landscape`):** `1,044` expected coordinates (`1,032` measured, `12` `cannot-cover:_UIInterfaceActionGroupHeaderScrollView` on `gallery-detail-delete-download-confirmation` and `gallery-detail-retry-confirmation` at `accessibility5`, `0` missing, `0` non-viewport findings).
- **`snapshot_heights.py propose` / `apply` / `check-sources`:** `26` non-viewport scenarios updated across 7 `*ViewSnapshot.swift` files; the 3 `.viewport` confirmation scenarios (`settings-account-logout-confirmation`, `gallery-detail-delete-download-confirmation`, `gallery-detail-retry-confirmation`) were left untouched. `check-sources` exited `0` (`148 states, heights read back`).
- **Matrix totals (`Scripts/visual/snapshot_matrix.py --totals`):** `148` scenarios, `21,312` coordinates, `360` not applicable (five by-design rules, 72 each), `20,952` expected pictures; `Scripts/visual/README.md` line 55 updated to match.
- **Candidate captures (`en-large`, `de-accessibility5`):**
  - iPhone (`.capture/phase-25/25-14/phone-candidate/a1`): `224` `recorded`, `8` `notApplicable` (`gallery-detail-sheet`), `0` flaky, `0` `page-height` or error failures.
  - iPad portrait (`.capture/phase-25/25-14/pad-candidate/a1`): `116` `recorded`, `0` flaky, `0` `page-height` or error failures.
- **`ScenarioInventoryTests`:** `6/6` passed, `0` failed, `0` skipped.
- **`Scripts/lint/lint_check.py`:** exited `0` with `0` compiler warnings or errors and `0` SwiftLint violations across all targets.

## Height Changes (Old -> New)

| Scenario | Device | Orientation | Old (xSmall / Large / AX5) | New |
| --- | --- | --- | --- | --- |
| `filter-rules-filled` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1728 |
| `filter-rules-filled` | iphone | landscape | 420 / 420 / 420 | 443 / 476 / 1174 |
| `filter-rules-filled` | ipad | portrait | 1210 / 1210 / 1210 | 1210 / 1210 / 1225 |
| `filter-rules-filled` | ipad | landscape | 834 / 834 / 834 | 834 / 834 / 1075 |
| `filter-rules-empty` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1194 |
| `filter-rules-empty` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 765 |
| `filter-rule-editor-new-tag` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1575 |
| `filter-rule-editor-new-tag` | iphone | landscape | 420 / 420 / 420 | 557 / 595 / 1289 |
| `filter-rule-editor-new-tag` | ipad | portrait | 1210 / 1210 / 1210 | 1210 / 1210 / 1370 |
| `filter-rule-editor-new-tag` | ipad | landscape | 834 / 834 / 834 | 834 / 834 / 1370 |
| `filter-rule-editor-edit-keyword` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1031 |
| `filter-rule-editor-edit-keyword` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 741 |
| `filter-rule-editor-edit-keyword` | ipad | landscape | 834 / 834 / 834 | 834 / 834 / 884 |
| `filter-rule-editor-namespace` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 529 |
| `filter-rule-editor-uploader` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 630 |
| `filter-rule-editor-invalid-tag` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 581 |
| `filter-rule-editor-unknown-namespace` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 581 |
| `filter-rule-editor-duplicate` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 530 |
| `front-page-filtered-empty-more` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1452 |
| `front-page-filtered-empty-more` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 965 |
| `front-page-filtered-empty-more` | ipad | landscape | 834 / 834 / 834 | 834 / 834 / 869 |
| `front-page-filtered-empty-end` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1220 |
| `front-page-filtered-empty-end` | iphone | landscape | 420 / 420 / 420 | 420 / 420 / 907 |
| `front-page-skip-capped` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 2723 |
| `front-page-skip-capped` | iphone | landscape | 420 / 420 / 420 | 713 / 714 / 1309 |
| `front-page-skip-capped` | ipad | portrait | 1210 / 1210 / 1210 | 1210 / 1210 / 1398 |
| `front-page-skip-capped` | ipad | landscape | 834 / 834 / 834 | 834 / 834 / 1346 |
| `home-filtered-empty` | iphone | portrait | 912 / 912 / 912 | 912 / 912 / 1721 |
| `home-filtered-empty` | iphone | landscape | 420 / 420 / 420 | 515 / 564 / 1361 |
| `home-filtered-empty` | ipad | portrait | 1210 / 1210 / 1210 | 1210 / 1210 / 1264 |
| `home-filtered-empty` | ipad | landscape | 834 / 834 / 834 | 834 / 834 / 1206 |
| `home-populated` | iphone | portrait | 1712 / 1757 / 4271 | 1704 / 1743 / 3925 |
| `home-populated` | iphone | landscape | 1656 / 1725 / 4352 | 1648 / 1712 / 3299 |
| `home-populated` | ipad | portrait | 1809 / 1858 / 4605 | 1800 / 1846 / 3494 |
| `home-populated` | ipad | landscape | 1800 / 1856 / 4139 | 1792 / 1844 / 3494 |
| `home-loading` | iphone | portrait | 912 / 943 / 2590 | 912 / 934 / 2272 |
| `home-loading` | iphone | landscape | 856 / 903 / 2874 | 1259 / 1302 / 2721 |
| `home-loading` | ipad | portrait | 1210 / 1210 / 2837 | 1273 / 1298 / 2624 |
| `home-loading` | ipad | landscape | 862 / 896 / 2371 | 856 / 888 / 1818 |
| `home-error` | iphone | portrait | 912 / 943 / 2590 | 912 / 934 / 2272 |
| `home-error` | iphone | landscape | 856 / 903 / 2874 | 1259 / 1302 / 2721 |
| `home-error` | ipad | portrait | 1210 / 1210 / 2837 | 1273 / 1298 / 2624 |
| `home-error` | ipad | landscape | 862 / 896 / 2371 | 856 / 888 / 1818 |
| `settings-account-signed-in` | iphone | portrait | 1005 / 1048 / 2856 | 1055 / 1100 / 2950 |
| `settings-account-signed-in` | iphone | landscape | 930 / 973 / 2086 | 980 / 1025 / 2180 |
| `settings-account-signed-in` | ipad | portrait | 1210 / 1210 / 2077 | 1210 / 1210 / 2171 |
| `settings-account-signed-in` | ipad | landscape | 962 / 1005 / 1954 | 1012 / 1058 / 2048 |
| `settings-account-invalid-cookies` | iphone | portrait | 1005 / 1048 / 2610 | 1055 / 1100 / 2703 |
| `settings-account-invalid-cookies` | iphone | landscape | 930 / 973 / 1964 | 980 / 1025 / 2057 |
| `settings-account-invalid-cookies` | ipad | portrait | 1210 / 1210 / 1954 | 1210 / 1210 / 2048 |
| `settings-account-invalid-cookies` | ipad | landscape | 962 / 1005 / 1954 | 1012 / 1058 / 2048 |
| `settings-account-signed-out` | iphone | portrait | 912 / 912 / 2144 | 920 / 943 / 2245 |
| `settings-account-signed-out` | iphone | landscape | 796 / 816 / 1622 | 845 / 868 / 1715 |
| `settings-account-signed-out` | ipad | portrait | 1210 / 1210 / 1674 | 1210 / 1210 / 1767 |
| `settings-account-signed-out` | ipad | landscape | 834 / 848 / 1674 | 876 / 900 / 1767 |
| `gallery-detail-loaded` | iphone | portrait | 912 / 912 / 2208 | 912 / 912 / 2183 |
| `gallery-detail-loaded` | iphone | landscape | 629 / 656 / 1668 | 626 / 652 / 1642 |
| `gallery-detail-loaded` | ipad | portrait | 1210 / 1210 / 1684 | 1210 / 1210 / 1658 |
| `gallery-detail-loaded` | ipad | landscape | 834 / 834 / 1611 | 834 / 834 / 1585 |
| `gallery-detail-loading` | iphone | portrait | 912 / 912 / 1567 | 912 / 912 / 1541 |
| `gallery-detail-loading` | iphone | landscape | 542 / 562 / 1164 | 539 / 558 / 1138 |
| `gallery-detail-loading` | ipad | landscape | 834 / 834 / 1180 | 834 / 834 / 1154 |
| `gallery-detail-error` | iphone | portrait | 912 / 912 / 1567 | 912 / 912 / 1541 |
| `gallery-detail-error` | iphone | landscape | 542 / 562 / 1164 | 539 / 558 / 1138 |
| `gallery-detail-error` | ipad | landscape | 834 / 834 / 1180 | 834 / 834 / 1154 |
| `gallery-detail-rating` | iphone | portrait | 912 / 912 / 2319 | 912 / 912 / 2293 |
| `gallery-detail-rating` | iphone | landscape | 672 / 705 / 1779 | 669 / 701 / 1753 |
| `gallery-detail-rating` | ipad | portrait | 1210 / 1210 / 1794 | 1210 / 1210 / 1768 |
| `gallery-detail-rating` | ipad | landscape | 834 / 834 / 1722 | 834 / 834 / 1696 |
| `gallery-detail-downloading` | iphone | portrait | 912 / 912 / 2208 | 912 / 912 / 2183 |
| `gallery-detail-downloading` | iphone | landscape | 629 / 656 / 1668 | 626 / 652 / 1642 |
| `gallery-detail-downloading` | ipad | portrait | 1210 / 1210 / 1684 | 1210 / 1210 / 1658 |
| `gallery-detail-downloading` | ipad | landscape | 834 / 834 / 1611 | 834 / 834 / 1585 |
| `gallery-detail-sheet` | ipad | portrait | 1210 / 1210 / 1947 | 1210 / 1210 / 1921 |
| `gallery-detail-sheet` | ipad | landscape | 834 / 834 / 1947 | 834 / 834 / 1921 |
| `detail-pages-tag-detail` | iphone | portrait | 912 / 912 / 1476 | 912 / 912 / 1424 |
| `detail-pages-tag-detail` | iphone | landscape | 600 / 623 / 1140 | 595 / 614 / 1089 |
| `detail-pages-tag-detail` | ipad | landscape | 834 / 834 / 1183 | 834 / 834 / 1131 |

Coordinates whose measured height matched the prior committed or `.screen` height were left unchanged by `apply`.

## Candidate Pictures Inspected

Representative captures from `.capture/phase-25/25-14/phone-candidate/a1` and `pad-candidate/a1` (`en-large` and `de-accessibility5`, light and dark, portrait and landscape) were opened and verified:

- **`filter-rules-filled` / `filter-rules-empty`:** Rule rows stack cleanly at AX5 (`female:catgirl` / `Tag`, `Kudo Eru` / `Uploader`, `Reclass` / `Namespace`, `sample` / `Title Keyword`) with the full multi-line explanatory footer unclipped; empty state shows the eye-slash symbol, "No Rules Yet", description, and "Add Rule" capsule.
- **`filter-rule-editor-*`:** Focused fields (`new-tag`, `uploader`, `invalid-tag`, `unknown-namespace`, `duplicate`) show a solid caret with no keyboard overlay; `new-tag` (`other:visual`) renders "Found 4 matches." and the 4 inline tag suggestion rows on both iPhone and iPad; validation errors (`catgirl`, `femal:catgirl`, duplicate `sample` / `Reclass`) wrap cleanly in red with a disabled checkmark; `edit-keyword` includes the destructive "Delete Rule" button.
- **`front-page-filtered-empty-*` / `front-page-skip-capped`:** Full-page filtered-empty states show the eye-slash icon, "No Visible Galleries" ("Keine sichtbaren Galerien"), explanation, and "Reload" / "Load More" ("Mehr laden") capsule; `front-page-skip-capped` shows the 3 gallery rows plus the full skip-cap footer at AX5 without clipping.
- **`home-*`:** `home-filtered-empty` displays the filtered-empty section above the "More" ("Sonstiges") cards on iPhone and iPad; `home-populated`, `home-loading`, and `home-error` fit the full page across carousel, Front Page, Toplists, and More cards.
- **`settings-account-*`, `gallery-detail-*`, `detail-pages-tag-detail`:** Account displays the new `Filter Rules` row (`0 >`) directly below `Blocked Users`; Gallery Detail and Tag Detail headers and sections fit at AX5 on iPhone and iPad.

## Deviations from Plan

1. **Combined measuring pass:** Rather than three separate measuring/commit passes per task, all 29 scenarios were measured together on commit `52d0038c6` after `25-13` passed, then applied and verified in one clean pass. All scenarios, configurations, candidate checks, `ScenarioInventoryTests`, and `lint_check.py` ran as specified.

**Total deviations:** 1. **Impact:** none (identical scope and outputs).

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-24*
