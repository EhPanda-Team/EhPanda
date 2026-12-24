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
  - Complete Phase 25 verification report (`25-VERIFICATION.md`, status `passed`)
  - Automated gate run and isolated rerun distinguishing parallel-load timeouts from pre-existing failures
  - FKA `Command-Delete` fix (`d483bc74d`) and targeted re-verification (`SettingFeatureTests`, `HostedViewTests`, `fast_check.sh`, `lint_check.py`, `macos`, `visionos`)
  - Attributed snapshot advisory report across 116 scenarios (`e81dade6a037` -> `51d5ae09bd1e`)
  - 42-screenshot Device MCP matrix plus live `FILTER-07`, simulator VoiceOver Caption Panel, and Xcode `DeviceHub.app` FKA + hover/context-menu evidence
  - Design comparison against `../ehpanda-design/app/STATUS.md` (Updated `2026-12-22`)
affects: [phase-25-closure]
actuals:
  tasks: 3
  commits: 3
  plan_head_before: 51d5ae09b
  plan_head_after: d483bc74d
key-files:
  created:
    - .planning/phases/25-in-app-filters-for-site-lists/25-VERIFICATION.md
    - .planning/phases/25-in-app-filters-for-site-lists/25-15-SUMMARY.md
  modified:
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesReducer.swift
    - AppPackage/Sources/SettingFeature/FilterRules/FilterRulesView.swift
    - AppPackage/Sources/SettingFeature/Platform/FocusedRuleObserver.swift
    - AppPackage/Tests/SettingFeatureTests/FilterRulesKeyboardDeleteTests.swift
    - AppPackage/Tests/SettingFeatureTests/FilterRulesReducerTests.swift
requirements-completed: [FILTER-01, FILTER-02, FILTER-03, FILTER-04, FILTER-05, FILTER-06, FILTER-07, FILTER-08, FILTER-09, FILTER-10, FILTER-11, FILTER-12]
completed: 2026-12-25
status: passed
---

# Phase 25 Plan 15: End-to-End Verification Summary

**Verified Phase 25 end-to-end across automated gates, cross-platform builds, snapshot advisory, UI-SPEC section 8 and design comparison, the 42-screenshot Device MCP matrix, live signed-in `FILTER-07`, simulator VoiceOver Caption Panel, and Xcode `DeviceHub.app` iPad FKA + pointer checks (including the `d483bc74d` `Command-Delete` fix); status is `passed` (`12/12` requirements verified).**

## Outcome and Status

- **Final verification status:** `passed` (`score: 12/12 requirements verified`).
- **Automated gates on `51d5ae09b`:**
  - Green: `app` (`0`), `ScenarioInventoryTests` (`6/6`), `snapshot_heights.py check-sources` (`148 states`), `check_catalogs.py` (`0 problems in 25 catalogs, 1208 keys`), `app_storage_isolation.py check` (`0`), `fast_check.sh` (`0`), `lint_check.py` (`0` warnings, `0` SwiftLint violations), `macos` build (`0`), `visionos` build (`0`), `snapshot_advisory.py` (`0`).
  - Red in parallel gate run (`FeatureTests` `3106/3275` passed, `1` failed, `159` skipped, `9` expectedFailures; `UITests` `132/162` passed, `7` failed, `23` skipped; `UITests-iPad` `27/28` passed, `1` failed):
    - **Isolated rerun (`-parallel-testing-enabled NO`):** `LiveTextTranslatorTests/theQueueFollowsTheReaderToItsNewPage()` (`FeatureTests`, `17/17` passed, `18` runs, `0` warnings) and `ReportFormUITests/testLoadingShowsTheSpinnerAndADimmedSend()` (`UITests`) **passed**, confirming parallel-load contention timeouts.
    - The remaining `6` `UITests` failures (`4` `DeepLinkSchemeUITests` warm/URL handoff cases, `ShareSheetUITests/testShareSheetHandoffLandsOnGallery()`, `LibraryPresentationUITests/testDownloadManagementInBothLayouts()`) and `1` `UITests-iPad` failure (`DeepLinkPadUITests/testPadTabModalReplacedByDeepLink()`) reproduced in isolation; all are pre-existing outside Phase 25 (last touched in Phase 19). All Phase 25 UI tests (`FilterRulesTitleLayoutUITests` `7/7` iPhone & iPad, `NativeVisualPolicyUITests`, `AccessibilityAuditUITests`) passed.
- **FKA `Command-Delete` fix and targeted gates (`d483bc74d`):**
  - Initial `DeviceHub.app` testing uncovered that `.onKeyPress(.delete)` inside `FilterRuleRow` did not receive `Command-Backspace` when FKA focused SwiftUI `Button` rows inside `List` (`SwiftUI.AccessibilityNode` items).
  - Commit `d483bc74d` added `FocusedRuleObserver` (observing `UIFocusSystem.didUpdateNotification` via UUID accessibility identifiers on iOS while keeping `@FocusState` on non-iOS), a hidden `Command-Delete` `.keyboardShortcut` gated off when `editor != nil` or the list is empty, and `FilterRulesKeyboardDeleteTests`.
  - Targeted gates passed (`.airbuild/jobs/ep25-cmd-delete/`): `SettingFeatureTests` + `HostedViewTests` (`620` passed, `0` failed, `1` expectedFailure), `Scripts/lint/fast_check.sh`, `Scripts/lint/lint_check.py` (`0` warnings, `0` SwiftLint violations), `platform_build_check.py --platform macos`, and `platform_build_check.py --platform visionos`. Note that `any UIAccessibilityIdentification` was added in `FocusedRuleObserver.swift` right before commit `d483bc74d` to clear `#ExistentialAny` and re-verified by `lint_check.py`, `macos`, and `visionos`, with `fast_check.sh` re-run on the final documentation update.
- **Snapshot advisory (`e81dade6a037` -> `51d5ae09bd1e`):** `added: 39`, `removed: 0`, `identical-digest: 255`, `noise-floor: 1`, `beyond-tolerance: 25`, `size-differs: 21`, `unrecorded: 6` (pre-existing `settings-pages-reading` iPhone height errors), `notApplicable: 6`. Every added and changed coordinate is attributed to Phase 25 plans (`25-03`..`25-14`) or `e81dade6a`..`a79226043` pre-phase changes.
- **Device MCP matrix (42 screenshots, `.capture/phase-25/25-15/shots/`):** All 42 PNGs captured and visually verified across Light, Dark, Increase Contrast, AX1, AX3, AX5, Reduce Motion, portrait/landscape iPad, and live re-filtering (`Front Page`, `Home`, iPad `FilterRules` over `Front Page`). Confirmed `frontpage-empty-ax5.png` scrolls `"Load More"` cleanly above the TabBar (`y=728` vs `y=833`) per `25-UI-SPEC.md` line 260, and `"No Rules Yet"` lacks `.isHeader` (per `25-03-SUMMARY.md`).
- **Design comparison (`../ehpanda-design/app/STATUS.md` Updated `2026-12-22`):** All UI-SPEC Coverage Map rows and Section 8 (`Home at accessibility sizes`) items match the design and behavior specs (`STATUS.md` bumped to `2026-12-22` only for Phase 25.1 Send Feedback).

## Completed Live, VoiceOver, and DeviceHub Checks

1. **`FILTER-07` signed in (`.capture/phase-25/25-15/device-checks/filter07-verify.log`):** Passed on `EhPanda iPhone Air` with owner-approved temporary `Hidden` tag `other:ai generated` (`Tagset #1`: `37` -> `38`, `1` Hidden) and temporary `Uploader` rule `TMDlixin250`. Verified hidden galleries across `Home`, `Front Page`, `Toplists`, and `Popular` (`31/50` unique visible on `Popular`, confirming on-device removal from cached `My Tags`), intact `Favorites` (`FILTER-09`), and complete revert (`37` tags, `0` Hidden, `0` in-app rules, signed out).
2. **VoiceOver (`vo-*.png`):** Live simulator VoiceOver + Caption Panel verified rule row reading (`vo-filter-rule-row.png`), 0.5s debounced editor error (`vo-editor-error.png`), filtered-empty Home/Front Page (`vo-home-empty.png`, `vo-frontpage-desc.png`), and rule deletion/refilter (`vo-after-delete.png`, `vo-frontpage-refilter.png`). The owner explicitly authorized skipping the remaining physical-device VoiceOver checks.
3. **iPad Full Keyboard Access + hardware keyboard (`devicehub-fka-*.png`, `d483bc74d`):** Verified in Xcode `DeviceHub.app` on `EhPanda iPad Pro 11-inch (M5)` (iPadOS 27.3): FKA `Tab`/arrow navigation across `Filter Rules` (`devicehub-fka-rules-tab.png`), `Command-N`/`Tab`/`Escape` in `New Rule` (`devicehub-fka-editor-tab.png`), `Tab` reaching filtered-empty `"Load More"` (`devicehub-fka-loadmore.png`), and `Command-Delete` deleting FKA-focused `female:catgirl` while keeping the other 3 rules and advancing FKA focus to `sample keyword` (`devicehub-fka-cmd-delete-{before,after}.png`).
4. **iPad trackpad/mouse hover & context menu (`devicehub-hover-*.png`, `devicehub-contextmenu-longpress.png`, `devicehub-secondary-click.png`):** Verified live pointer hover platters on Account rows, rule rows, empty-state `"Add Rule"`, and `"Load More"` plus clean pointer-exit teardown (`devicehub-hover-cleared.png`). `FilterRuleRow` `.contextMenu` (`Edit`, `Delete`) rendered via long-press (`devicehub-contextmenu-longpress.png`); `DeviceHub.app` `right_click` hovered the row without opening `.contextMenu` (`devicehub-secondary-click.png`).

## Verification Report

See `.planning/phases/25-in-app-filters-for-site-lists/25-VERIFICATION.md` for full evidence tables, advisory attribution, 42-screenshot inventory, UI-SPEC section 8 walkthrough, and `covered_files`.
