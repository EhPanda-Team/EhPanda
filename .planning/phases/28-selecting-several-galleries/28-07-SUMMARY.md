---
phase: 28-selecting-several-galleries
plan: "07"
subsystem: downloads
tags: [selection, macos, menu, alert, voiceover, resume]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Batch pause/resume/delete and confirmation strings (28-02), batch favorites and macOS alert presentation (28-03, 28-06)"
provides:
  - "Downloads macOS batch context menu in single-gallery order (Copy Link, Open in Browser | Move to | Update, Pause, Resume | Favorites | Delete N Downloads)"
  - "Batch Resume covering both paused (.inactive) and failed (.error) downloads"
  - "Single batch-add toast and confirmation alert for 2+ favorite removals from Downloads"
  - "macOS Return-to-open, Command-C link copy, and marquee-paused VoiceOver count announcements on Downloads"
affects: [28-09]

key-files:
  created:
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsMacMenuTests.swift
  modified:
    - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsSelectionReducer.swift
    - AppPackage/Sources/DownloadsFeature/Platform/MacMarqueeBackdrop+AppKit.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsSelectionTests.swift

key-decisions:
  - "DownloadsMacBatchMenuLayout computes the macOS batch context menu sections from plain values so tests verify order, omitted empty sections, and resume applicability without hosting a view"
  - "Remove from Favorites asks via GalleryFavoritesReducer.openRemoveConfirmation when 2+ favorites are targeted and stays immediate for a single favorite (G-09)"
  - "Command-C copies selected download URLs via both MacSelectAllMonitor and MarqueeBackdropNSView"

requirements-completed: [SELECT-05, SELECT-06, SELECT-07]

completed: 2027-01-01
status: complete
---

# Phase 28 Plan 07: Downloads Menu for Several Galleries on macOS Summary

**Updated macOS Downloads batch menu order and count wording, failed-download batch resume, batch favorites confirmation/addBatch routing, Return/Command-C handling, and VoiceOver count announcements.**

## Task Commits

1. **The Downloads menu for several galleries and its alert** - `411ee8593` (feat)

## What Changed

- `DownloadGalleryItem.swift` introduces `DownloadsMacBatchMenuLayout` and updates `batchManagementMenu(for:)` to match G-08/D-20 (`Copy Link`, `Open in Browser` | `Move to` | `Update`, `Pause`, `Resume` | `Add to Favorites`, `Change Category`, `Remove from Favorites` | `Delete N Downloads`), omitting empty sections and covering `.inactive` and `.error` in `Resume`.
- `DownloadsSelectionReducer.swift` routes `.addFavorites` through `.favorites(.addBatch)` so partial/full failures emit one `favorites.add_batch_failed` toast.
- `DownloadGalleryItem.swift` routes multi-favorite removal (2+ targets) through `.favorites(.openRemoveConfirmation)` (presented by `.galleryFavorites` on macOS).
- `DownloadsView.swift`, `MacMarqueeBackdrop+AppKit.swift`, `AppReducer+MacCommands.swift`, and `MacWindowBridge.swift` wire `Return` to open a single focused selection, `Command-C` / `Edit > Copy` to copy selected download links, `hasBlockingMacModal` to guard on `favorites.removeConfirmation`, and `.selectionAnnouncements(store.selection, isPaused: marqueeStart != nil)`.

## Test Results

- `t1-mac` (macOS, `DownloadsFeatureTests` + `AppToolsTests/SelectionPlatformSourceTests`): 779 passed, 6 expectedFailures, 0 failed (632 test methods).
- `t1-iphone` (iPhone simulator, `DownloadsFeatureTests`): 772 passed, 6 expectedFailures, 0 failed (625 test methods).
- `Scripts/lint/lint_check.py --swiftlint all`: no violations.
- `Scripts/lint/platform_build_check.py --platform macos`: passed with zero warnings or errors, public API check clean, Info.plist check clean.

## Not Verified

- Live comparison of the running macOS app against `Downloads-Selection-Mac` (with prepared paused/failed/completed downloads folder and interactive mouse/keyboard/VoiceOver walkthrough): not launched because opening a macOS app window on screen is disallowed under the headless rule (`common-rules.md`).
- Full `FeatureTests` / `FeatureTests-macOS` test plans (scheduled for the second machine).
