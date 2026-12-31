---
phase: 28-selecting-several-galleries
plan: "08"
subsystem: ui-tests-and-snapshots
tags: [selection, ui-tests, accessibility-audit, snapshots, iphone-duo, scroll-edge]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Selection bar stability and iOS/iPadOS UI (28-05), macOS Favorites/Downloads batch menus and keyboard handling (28-06, 28-07)"
provides:
  - "iPhone and iPad simulator selection UI tests and Large/AX5 accessibility audits"
  - "macOS selection UI tests (click, Command-click, Select All, Escape, confirmation alert, D-01 absence of Select/Confirm)"
  - "Six selection snapshot scenarios with measured page heights and updated inventory totals"
  - "Updated scroll-edge inventory covering the soft bottom edge while selecting"
  - "G-16 design sign-off on iPhone landscape and iPhone Duo selection captures"
affects: [28-09]

key-files:
  created:
    - EhPandaUITests/SelectionModeUITests.swift
    - EhPandaUITests/Support/SelectionDownloadsFixture.swift
    - EhPandaMacUITests/MacSelectionUITests.swift
  modified:
    - EhPandaUITests/AccessibilityAuditUITests.swift
    - EhPandaUITests/Support/XCUIApplication+GalleryNavigation.swift
    - UITests-iPad.xctestplan
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Tests/AppFeatureTests/SelectionClearingTests.swift
    - AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/LibrarySnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/FavoritesViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/DownloadsViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
    - Scripts/visual/snapshot_matrix.py
    - Scripts/visual/README.md
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md

key-decisions:
  - "Overflow menu Select rows in XCUITest are matched by identifier or localized label so ToolbarOverflowMenu actions resolve reliably on iPhone and iPad"
  - "FavoritesReducer guards selection pruning on loaded galleries (`if let galleries = state.galleries`), avoiding premature clearing before Favorites loads on macOS"
  - "Selection confirmation snapshot scenarios (`favorites-selection-remove-confirmation`, `downloads-selection-delete-confirmation`) follow the established `.viewport` alert exemption while list and grid states commit full measured heights"

requirements-completed: [SELECT-01, SELECT-02, SELECT-05, SELECT-07]

completed: 2027-01-01
status: complete
---

# Phase 28 Plan 08: UI Tests, Snapshot Scenarios, Advisory & G-16 Sign-Off Summary

**Added iPhone/iPad/macOS selection UI tests and accessibility audits, six selection snapshot scenarios with measured page heights, scroll-edge inventory updates, macOS AppFeatureTests fixes, and verified iPhone landscape and iPhone Duo captures (approved by design for G-16).**

## Task Commits

1. **Task 1: Selection UI tests and accessibility audits** - `d317dd31e` (test)
2. **Follow-up fix: macOS AppFeatureTests failures from Plan 28-06/28-07 verification** - `c22d0af6e` (fix)
3. **Task 2: Selection snapshot scenarios, measured heights, and inventory updates** - `d07d4df19` (test)

## What Changed

- **UI tests and audits (`d317dd31e`)**:
  - `EhPandaUITests/SelectionModeUITests.swift` covers Favorites selection (enter Select mode, choose two, verify long press opens no menu and swipe shows no row actions, switch layout, rotate landscape and back keeping `2 Selected`, `Select All` flipping to `Deselect All`, confirm) and Downloads selection (delete two of three prepared downloads leaving the third, force pause/resume refusal toast via `EHPANDA_UITEST_FORCE_PAUSE_REFUSAL=unknown`).
  - `EhPandaUITests/AccessibilityAuditUITests.swift` adds `testFavoritesSelectionAudit()` and `testDownloadsSelectionAudit()` at Large and AX5, sharing `SelectionDownloadsFixture` and `XCUIApplication.enterGallerySelectionMode(in:)`.
  - `UITests-iPad.xctestplan` selects all four new UI/audit methods.
  - `EhPandaMacUITests/MacSelectionUITests.swift` adds Finder-style click, Command-click, right-click batch alert, `Command-A`, `Escape`, and D-01 checks asserting no `Select`/`Confirm` controls exist.
- **macOS AppFeatureTests fixes (`c22d0af6e`)**:
  - Guarded `FavoritesReducer`'s trailing prune step on `if let galleries = state.galleries` so unloaded Favorites state does not clear macOS selections on unrelated actions, and seeded `rawGalleries[-1]` / `fetchFavoritesGalleries` in `SelectionClearingTests.swift`.
  - Hosted `SelectAllMenuWindow.table` in an `NSScrollView` with an `NSTableColumn` in `MacCommandsTests.swift` so macOS 27.3 AppKit retains `window.firstResponder === table`.
- **Snapshot matrix, heights, and inventory (`d07d4df19`)**:
  - Registered `'28-08'` in `Scripts/visual/snapshot_matrix.py` and added six scenarios (`favorites-selection-list`, `favorites-selection-grid`, `favorites-selection-remove-confirmation`, `downloads-selection-list`, `downloads-selection-grid`, `downloads-selection-delete-confirmation`) to `scenarios.json`, `LibraryScenarios.swift`, `FavoritesViewSnapshot.swift`, `DownloadsViewSnapshot.swift`, and `LibrarySnapshotTests.swift`.
  - Measured all 576 coordinates across the 4 list/grid scenarios (`0` findings) and applied committed heights (`164` scenarios, `23,616` coordinates, `360` not applicable, `23,256` expected pictures).
  - Updated `Scripts/visual/README.md` inventory totals and `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` for Favorites, Library, and Downloads.

## Verification & G-16 Sign-Off

- **iPhone UI tests** (`EhPanda select iPhone`, `-testPlan UITests`): 4 passed, 0 failed, 0 skipped.
- **iPad UI tests** (`EhPanda select iPad`, `-testPlan UITests-iPad`): 4 passed, 0 failed, 0 skipped.
- **macOS UI tests** (`EhPanda-macOS`, `-testPlan UITests-macOS` `build-for-testing` with `CODE_SIGNING_ALLOWED=NO`): TEST BUILD SUCCEEDED (not launched locally under the headless rule).
- **macOS `FeatureTests-macOS`** (`AppFeatureTests` + `FavoritesFeatureTests` on `c22d0af6e`): 523 test runs (319 cases) passed, 0 failed, 0 skipped, 0 runtime warnings.
- **Snapshot inventory & height checks**: `ScenarioInventoryTests` 6 passed (0 failed); `snapshot_heights.py check-sources` 164 states read back; `test_snapshot_matrix.py` 16 passed; `test_report.py` 37 passed; `Scripts/lint/lint_check.py --swiftlint all` passed with no violations; `Scripts/lint/fast_check.sh` passed (1,503 script/catalog checks, Ruff, ShellCheck, shfmt, actionlint, dependency allowlist, cookie audit).
- **Advisory snapshot run** (`Scripts/visual/snapshot_advisory.py --groups favorites,downloads --base 7b7bff5a0cc5`): exit `0` (`added: 18`, `beyond-tolerance: 38` on existing `favorites`/`downloads` pages after Select moved into the overflow menu and layout updates landed, `within-tolerance: 1`, `identical-digest: 2`, `notApplicable: 1`, `unrecorded: 0`, `unreadable: 0`, `noisy: 0`).
- **G-16 captures**: iPhone landscape list & 3-column grid and iPhone Duo closed, open, and half-folded captures under `.airbuild/jobs/phase-28/08/captures/` were inspected and approved by design.

## Not Verified / Notes

- Running `EhPandaMacUITests` live on macOS (build-only verified here under the headless rule; scheduled for full verification).
- Local iOS 27.3 (`24C64`) `iPad-Pro-11-inch-M5-12GB` simulator observed `safeAreaInsets = [32, 0, 20, 0]` instead of `regression-environment.json`'s `[32, 0, 25, 0]`; `regression-environment.json` was left untouched and local iPad measurement/advisory runs used `TEST_RUNNER_EHPANDA_SNAPSHOT_ENVIRONMENT`. Full machine verification on a `[32, 0, 25, 0]` host should confirm whether the `5 pt` inset difference affects committed iPad selection grid heights.
