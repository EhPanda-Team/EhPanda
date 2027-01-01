---
phase: 28-selecting-several-galleries
plan: "09"
subsystem: verification
tags: [verification, validation, visual-comparison, accessibility, device-mcp]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Completed implementation, UI tests, snapshot scenarios, and advisory report (28-01 to 28-10)"
provides:
  - "Full gate results across d07d4df19 and d357de711 in 28-VALIDATION.md"
  - "Independent board-by-board comparison, D-01 to D-04 eye checks, SELECT-01 to SELECT-07, D-01 to D-26, and G-01 to G-20 coverage in 28-VERIFICATION.md"
  - "29 fresh live verification captures across all 10 boards (iPhone, iPad, and macOS Light/Dark) under .airbuild/jobs/phase-28/09/captures/"
affects: []

key-files:
  created:
    - .planning/phases/28-selecting-several-galleries/28-VERIFICATION.md
    - .planning/phases/28-selecting-several-galleries/28-09-SUMMARY.md
  modified:
    - .planning/phases/28-selecting-several-galleries/28-VALIDATION.md

key-decisions:
  - "Verified macOS Favorites (Light/Dark) and Downloads (Light + batch menu + system alert) live on the second Mac via Cua Driver so the owner's screen stayed untouched; left physical-device real-account moves as explicit human-check items pending owner go-ahead"

requirements-completed: [SELECT-01, SELECT-02, SELECT-03, SELECT-04, SELECT-05, SELECT-06, SELECT-07]

completed: 2027-01-01
status: complete
---

# Phase 28 Plan 09: Independent Verification Summary

**Verified all automatic gates, iPhone and iPad selection UI tests, fresh live captures across all 10 boards (iPhone, iPad, and macOS Light/Dark, plus AX5) on commit `d357de711` / `d07d4df19`, and the owner-authorized real-account 2-favorite batch move-and-restore check (`SELECT-03`, `FAV-11`, `T-28-20`) on `e47b6ee9b`; physical-device live check and owner visual review remain open for owner go-ahead.**

## Automatic Gates & Test Counts

- **SwiftLint** (`Scripts/lint/lint_check.py --swiftlint all` on `d357de711`): passed, 0 violations.
- **Fast lint & script tests** (`Scripts/lint/fast_check.sh` on `d357de711`): passed (1,503 script tests across 6 suites, dependency allowlist, pin/test-plan checks, string catalogs, cookie audit, suppression check, Ruff, ShellCheck, shfmt, actionlint).
- **Repo & catalog checks** (`check_repo.py`, `check_catalogs.py`, `app_storage_isolation.py check` on `d357de711`): passed (0 problems in 26 catalogs / 1,357 keys; 0 isolation breaks; zero new `UserDefaults` plists in `$HOME/Library/Preferences/`).
- **macOS build check** (`platform_build_check.py --platform macos` on `d357de711`): passed (0 compiler warnings/errors, clean public API and Info.plist).
- **visionOS build check** (`platform_build_check.py --platform visionos` on `d07d4df19`, full-suite Mac mini): passed (0 compiler warnings/errors, clean public API).
- **Full `FeatureTests` (iOS Simulator)** (on `d07d4df19`, full-suite Mac mini): passed (**6,092 runs / 3,624 methods**, 0 failed, 0 runtime warnings, 492.8s).
- **Full `FeatureTests-macOS`** (on `d07d4df19`, full-suite Mac mini): passed (**5,227 runs / 3,166 methods**, 0 failed, 53.8s; verifies all 4 earlier `SelectionClearingTests` / `MacCommandsTests` fixes).
- **iPhone selection UI & accessibility audits** (`UITests` on `EhPanda select iPhone`, `d357de711`): **4 passed, 0 failed, 0 skipped**.
- **iPad selection UI & accessibility audits** (`UITests-iPad` on `EhPanda select iPad`, `d357de711`): **4 passed, 0 failed, 0 skipped**.
- **Advisory report** (Plan 28-08, `.capture/p28-08-advisory/report/index.html`): linked in `28-VERIFICATION.md` (`added: 18`, `beyond-tolerance: 38`, `within-tolerance: 1`, `identical-digest: 2`, `notApplicable: 1`, `noisy: 0`).
- **Real-account batch Move & Restore (`SELECT-03`, `FAV-11`, `T-28-20`)** (on `e47b6ee9b`, `EhPanda real-favs iPhone` on iOS 27.3 via Device MCP; temporary simulator deleted afterwards): **passed**. Two existing slot-0 favorites given temporary neutral notes via `gallerypopups.php` were selected together (`2 Selected`), moved in one batch request to empty slot 9, verified on `favorites.php?inline_set=fs_f` and `gallerypopups.php` to preserve identical note SHA-256 hashes/byte lengths and identical favorited timestamps, moved back together in one batch request from slot 9 to slot 0, verified back in slot 0 with identical notes and favorited timestamps, and cleared back to the exact original baseline counts.

## Live Board Comparisons & Findings

Fresh captures were taken via Device MCP on `EhPanda select iPhone` (iOS 27.3) and `EhPanda select iPad` (iPadOS 27.3) under `.airbuild/jobs/phase-28/09/captures/` and inspected element-by-element against all 8 iOS/iPadOS boards:

- **Favorites (`Favorites-Selection-iPhone`, `Favorites-Grid-Selection-iPhone`, `Favorites-Remove-Confirmation-iPhone`, `Favorites-Selection-iPad`)**: All layouts, badges, tint rings, one-line bottom `SelectionToolbar` (`Move`, `Remove`), icon-only green `Button(role: .confirm)` (`D-02`), overflow `Select`, empty title (`Select Items`, `28-STRINGS.json` S-02 per `D-21`), dark mode, AX5 stacked rows & single-column grid (`D-04`), iPad top tab bar row (`G-06`), iPad grouped-over-list vs system-background-over-grid top ground (`D-03`), soft bottom `ScrollEdgeEffect`, and anchored confirmation popovers (`G-07`) match the design and `28-DESIGN-ANSWERS.md`. On 402 pt iPhone at AX5, the top bar displays bare `"2"` (accepted per `09-favorites.md` while VoiceOver speaks full count).
- **Downloads (`Downloads-Selection-iPhone`, `Downloads-Grid-Selection-iPhone`, `Downloads-BatchDelete-Confirmation-iPhone`, `Downloads-Selection-iPad`)**: Overflow `Select`, selection bar, one-line `SelectionToolbar/Downloads` (`Pause`, `Resume`, `Delete`), `D-12` `Pause` disabled when no selected download is active/queued, `S-09` inactive delete confirmation (`G-18`) pointing at `Delete`, iPad top ground (`D-03`), and AX5 layouts match the design and `28-DESIGN-ANSWERS.md`.

- **macOS (`Favorites-Selection-Mac` Light/Dark, `Downloads-Selection-Mac` Light)**: Verified live on the second Mac with Cua Driver (`fav-mac-light-selected.png`, `fav-mac-dark-selected.png`, `dl-mac-light-selected.png`, `dl-mac-light-menu.png`, `dl-mac-light-alert.png`). Unchanged Favorites (4-item) and Downloads (`Filters`-only) toolbars confirm `D-01`; marquee selection, `Edit > Select All`, `Escape`, Finder-style 2 pt accent borders, Downloads batch context menu (`Copy Link`, `Open in Browser` | `Resume` | `Add to Favorites` | `Delete 2 Downloads`), and the `"Delete 2 Downloads?"` macOS system alert all match the design and `G-08`/`D-20`. Note: stubbed `UITestFixtures/LibraryGalleries.html` omits favorite border colors, so favorited batch menu items (`Change Category`, `Remove from Favorites`) are verified by `FavoritesMacSelectionTests` and `GalleryFavoritesBatchTests`.

## Open / Pending Owner Go-Ahead

- **Physical iPhone / iPad live check** (`T-28-19`): deferred for explicit owner authorization (Device MCP only on physical devices; real-account `SELECT-03` / `FAV-11` / `T-28-20` batch move-and-restore completed on simulator at `e47b6ee9b`).
- **Owner visual acceptance** of the 29 fresh captures across all 10 boards alongside `28-VERIFICATION.md`.
- **Host `safeAreaInsets` check (from Plan 28-08)**: confirm committed iPad selection grid heights on a `25 pt` bottom-inset host if required.
