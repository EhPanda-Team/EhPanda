---
phase: 25-in-app-filters-for-site-lists
plan: "15"
type: verify
subsystem: verification
tags: [verification, gates, snapshot-advisory, device-mcp, accessibility, design-comparison]
requires:
  - phase: 25-14
    provides: Committed measured snapshot heights and matrix totals across all 18 configurations
provides:
  - Complete Phase 25 verification report (`25-VERIFICATION.md`, status `human_needed`)
  - Automated gate run and isolated rerun distinguishing parallel-load timeouts from pre-existing failures
  - Attributed snapshot advisory report across 116 scenarios (`e81dade6a037` -> `51d5ae09bd1e`)
  - 42-screenshot Device MCP matrix across Light, Dark, Increase Contrast, AX1, AX3, AX5, Reduce Motion, and live re-filtering
  - Design comparison against `../ehpanda-design/app/STATUS.md` (Updated `2026-12-22`)
  - Simulator-side trials and open owner checklist for the 4 human verification checks
affects: [phase-25-closure]
actuals:
  tasks: 3
  commits: 1
  plan_head_before: 51d5ae09b
  plan_head_after: 1a6c2d58e
key-files:
  created:
    - .planning/phases/25-in-app-filters-for-site-lists/25-VERIFICATION.md
    - .planning/phases/25-in-app-filters-for-site-lists/25-15-SUMMARY.md
requirements-completed: [FILTER-01, FILTER-02, FILTER-03, FILTER-04, FILTER-05, FILTER-06, FILTER-08, FILTER-09, FILTER-10, FILTER-11, FILTER-12]
completed: 2026-12-24
status: human_needed
---

# Phase 25 Plan 15: End-to-End Verification Summary

**Verified Phase 25 on commit `51d5ae09b` across all automated suites, cross-platform builds, snapshot advisory, UI-SPEC section 8 and design comparison, and the 42-screenshot Device MCP matrix; status is `human_needed` (`11/12` requirements automated and visual, `4` physical/signed-in human checks open).**

## Outcome and Status

- **Final verification status:** `human_needed` (`score: 11/12 requirements automated and visual (4 human checks pending)`).
- **Automated gates (`51d5ae09b`):**
  - Green: `app` (`0`), `ScenarioInventoryTests` (`6/6`), `snapshot_heights.py check-sources` (`148 states`), `check_catalogs.py` (`0 problems in 25 catalogs, 1208 keys`), `app_storage_isolation.py check` (`0`), `fast_check.sh` (`0`), `lint_check.py` (`0` warnings, `0` SwiftLint violations), `macos` build (`0`), `visionos` build (`0`), `snapshot_advisory.py` (`0`).
  - Red in parallel gate run (`FeatureTests` `3106/3275` passed, `1` failed, `159` skipped, `9` expectedFailures; `UITests` `132/162` passed, `7` failed, `23` skipped; `UITests-iPad` `27/28` passed, `1` failed):
    - **Isolated rerun (`-parallel-testing-enabled NO`):** `LiveTextTranslatorTests/theQueueFollowsTheReaderToItsNewPage()` (`FeatureTests`, `17/17` passed, `18` runs, `0` warnings) and `ReportFormUITests/testLoadingShowsTheSpinnerAndADimmedSend()` (`UITests`) **passed**, confirming parallel-load contention timeouts.
    - The remaining `6` `UITests` failures (`4` `DeepLinkSchemeUITests` warm/URL handoff cases, `ShareSheetUITests/testShareSheetHandoffLandsOnGallery()`, `LibraryPresentationUITests/testDownloadManagementInBothLayouts()`) and `1` `UITests-iPad` failure (`DeepLinkPadUITests/testPadTabModalReplacedByDeepLink()`) reproduced in isolation; all are pre-existing outside Phase 25 (last touched in Phase 19). All Phase 25 UI tests (`FilterRulesTitleLayoutUITests` `7/7` iPhone & iPad, `NativeVisualPolicyUITests`, `AccessibilityAuditUITests`) passed.
- **Snapshot advisory (`e81dade6a037` -> `51d5ae09bd1e`):** `added: 39`, `removed: 0`, `identical-digest: 255`, `noise-floor: 1`, `beyond-tolerance: 25`, `size-differs: 21`, `unrecorded: 6` (pre-existing `settings-pages-reading` iPhone height errors), `notApplicable: 6`. Every added and changed coordinate is attributed to Phase 25 plans (`25-03`..`25-14`) or `e81dade6a`..`a79226043` pre-phase changes.
- **Device MCP matrix (42 screenshots, `.capture/phase-25/25-15/shots/`):** All 42 PNGs captured and visually verified across Light, Dark, Increase Contrast, AX1, AX3, AX5, Reduce Motion, portrait/landscape iPad, and live re-filtering (`Front Page`, `Home`, iPad `FilterRules` over `Front Page`). Confirming `frontpage-empty-ax5.png` scrolls `"Load More"` cleanly above the TabBar (`y=728` vs `y=833`) per `25-UI-SPEC.md` line 260, and `"No Rules Yet"` lacks `.isHeader` (per `25-03-SUMMARY.md`, listed for owner VoiceOver review).
- **Design comparison (`../ehpanda-design/app/STATUS.md` Updated `2026-12-22`):** All UI-SPEC Coverage Map rows and Section 8 (`Home at accessibility sizes`) items match the design and behavior specs (`STATUS.md` bumped to `2026-12-22` only for Phase 25.1 Send Feedback).

## Remaining Owner / Physical Human Checks

1. **`FILTER-07` signed in:** Live account sign-in (Cloudflare-gated) with an existing `My Tags` Hidden tag set to confirm server + app filtering order on Front Page, Popular, Toplists, and Home without altering permanent tag sets.
2. **VoiceOver (physical iPhone & iPad, Device MCP only):** Spoken rule row order (`<Kind>, <Value>`), 0.5s debounced editor error speech, `"No Rules Yet"` heading trait review, filtered-empty order, and focus movement after a live rule hides the focused gallery.
3. **Full Keyboard Access + hardware keyboard (iPad):** `Tab` order through `Filter Rules` and editor, focused-row `Command-Delete`, and FKA reachability of `"Load More"` and the skip-cap footer (`Command+N`, `Return`, and `Escape` already verified via simulator `key`).
4. **Trackpad / mouse (iPad):** Live pointer hover highlights on Account row, rule rows, empty-state `"Add Rule"`, filtered-empty `Load More`/`Reload`, and skip-cap footer, secondary click context menu, and hover teardown on disconnect (`long_press` menu already verified on simulator).

## Verification Report

See `.planning/phases/25-in-app-filters-for-site-lists/25-VERIFICATION.md` for full evidence tables, advisory attribution, 42-screenshot inventory, UI-SPEC section 8 walkthrough, and `covered_files`.
