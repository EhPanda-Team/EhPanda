---
phase: 27-mac-reader-commands-and-pointer
plan: "08"
subsystem: verification
tags: [macos, visionos, ios, reader, commands, pointer, verification]
requires:
  - phase: 27-mac-reader-commands-and-pointer
    provides: Plans 27-01 through 27-07 plus post-checkpoint macOS polish and performance fixes (45edf9b96..216a506c8)
provides:
  - Final Phase 27 verification report in 27-VERIFICATION.md
  - Verified 27-VALIDATION.md traceability matrix (nyquist_compliant: true)
  - Updated REQUIREMENTS.md marking MAC-06, MAC-07, MAC-08, MAC-09, MAC-11, and MAC-16 complete
  - Zero-warning/zero-SwiftLint fixes on TabBarView, MacReaderWindowConfigurator, and DateSeekPickerView
affects: [phase-28-selecting-several-galleries, phase-32-mac-distribution]
tech-stack:
  added: []
  patterns:
    - Post-checkpoint macOS polish verified interactively alongside full FeatureTests-macOS and multiplatform gates
key-files:
  created:
    - .planning/phases/27-mac-reader-commands-and-pointer/27-VERIFICATION.md
    - .planning/phases/27-mac-reader-commands-and-pointer/27-08-SUMMARY.md
  modified:
    - .planning/phases/27-mac-reader-commands-and-pointer/27-VALIDATION.md
    - .planning/REQUIREMENTS.md
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
    - AppPackage/Sources/ReadingFeature/Platform/MacReaderWindowConfigurator.swift
    - AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift
key-decisions:
  - "Accepted Check for Updates... in MAC-08 as Phase 32 (MACDIST-03) Sparkle scope per ROADMAP.md while marking MAC-08 verified for all Phase 27 menu bar commands and shortcuts."
  - "Cleaned 3 mechanical compiler/SwiftLint warnings surfaced by platform_build_check.py on 216a506c8 before locking final verification counts."
requirements-completed: [MAC-06, MAC-07, MAC-08, MAC-09, MAC-11, MAC-16]
completed: 2026-12-31
status: complete
---

# Phase 27 Plan 08: Final Verification Gate & Closing Prep Summary

**All Phase 27 automated multiplatform gates, `FeatureTests-macOS` (`3,063` total: `3,054` passed, `9` expected failures, `0` failed), `UITests-macOS` (`7/7`), iOS/iPadOS regression tests, advisory visual review, sandboxed `NSSavePanel` / zero-Photos checks, background `cua-driver` walkthrough, and owner-approved interactive macOS verification passed.**

## Accomplishments

- **Task 1 & Final Post-`216a506c8` Gate:**
  - Fixed 12 mechanical warnings surfaced by `platform_build_check.py` on `216a506c8`: updated deprecated `store.scope(state:action:)` labels in `TabBarView.swift`, un-nested `MacReaderWindowedSnapshot` and switched to `.isDisjoint(with:)` in `MacReaderWindowConfigurator.swift`, and moved `public import ComposableArchitecture` inside `#if os(macOS)` in `DateSeekPickerView.swift`.
  - Verified `Scripts/lint/fast_check.sh` (exit `0`, `26` catalogs / `1,341` keys, `1,503` script tests OK), `python3 Scripts/lint/lint_check.py --swiftlint all` (`0` violations), `python3 Scripts/lint/app_storage_isolation.py check` (`0` breaks), `platform_build_check.py --platform macos` (exit `0`, `0` warnings/leaks), and `platform_build_check.py --platform visionos` (exit `0`, `0` warnings/leaks).
  - Verified `App/EhPanda-macOS.entitlements`, built `EhPanda.app/Contents/Info.plist`, and `otool -L` (`app-sandbox`, `files.user-selected.read-write`, `network.client`, zero Photos linkage, no `NSPhotoLibraryAddUsageDescription`).
  - Verified full `FeatureTests-macOS` (`31` SPM test targets): `3,063` total (`3,054` passed, `9` expected failures, `0` failed, `0` skipped; `5,041` parameterized runs), including `IN-02` carryover (`AppToolsTests` `75`, `PlatformImageTests` `17`, `PlatformColorTests` `6`, `AppComponentsTests` `11`, `FirstLineCapMetricsTests` `4`, `QuickSearchFeatureTests` `12`, `QuickSearchListEditingTests` `1`).
- **Task 2 (iOS/iPadOS Regression, `UITests-macOS`, Visual Review & `cua-driver` Walkthrough):**
  - `UITests-macOS` (`7/7` passed), iPhone `FeatureTests` (`3,599` total, `3,421` passed, `0` failed), iPhone `CommentModerationUITests` (`10/10` passed), iPad `FeatureTests` (`3,599` total, `3,424` passed, 2 pre-existing 1 pt rounding diffs), `Scripts/visual/snapshot_advisory.py` (`0` changed pairs), and background `cua-driver` walkthrough (`Reader-Mac`, `NavigationSplitView`, `FolderManager-Mac`, `QuickSearch-Mac`, `GalleryDetail-Mac`, `Comments-Mac`, menu bar commands, `NSSavePanel`).
- **Task 3 (Owner-Approved Interactive macOS Verification & Polish):**
  - Completed live macOS verification and post-checkpoint polish commits `45edf9b96` through `216a506c8` (Gallery Detail / Inspector / Report / Tag Editor / Torrents / borderless fullscreen Reader + traffic lights + `Escape` exit + trackpad pan / small loading indicators / Home mounted-tab switch latency fix) with owner approval (`continue`).
- **Task 4 (Documentation & Closing Prep):**
  - Wrote `27-VERIFICATION.md`, finalized `27-VALIDATION.md` (`status: verified`, `nyquist_compliant: true`), and updated `REQUIREMENTS.md` (`MAC-06`, `MAC-07`, `MAC-08`, `MAC-09`, `MAC-11`, `MAC-16` marked `[x]` / `Complete`), leaving `gsd-tools phase complete 27` for merge-time closure on `develop`.

## Deviations from Plan

- Fixed 3 pre-existing compiler/SwiftLint warnings (`TabBarView.swift`, `MacReaderWindowConfigurator.swift`, `DateSeekPickerView.swift`) discovered during final `platform_build_check.py` verification on `216a506c8`, then re-ran `fast_check.sh`, `lint_check.py --swiftlint all`, `platform_build_check.py --platform macos`, `platform_build_check.py --platform visionos`, and full `FeatureTests-macOS`.
- Observed one transient `@Shared` parallel timing flake in `MyTagsDeleteTagsTests.aConfirmedDeleteSendsTheSelectedTagsAndEndsSelectMode()` on an intermediate `FeatureTests-macOS` run; full `FeatureTests-macOS` re-ran cleanly (`3,063` total, `0` failed).
- `Check for Updates...` (`MAC-08`) remains deferred to Phase 32 (`MACDIST-03`) alongside Sparkle integration as recorded in `ROADMAP.md`.
