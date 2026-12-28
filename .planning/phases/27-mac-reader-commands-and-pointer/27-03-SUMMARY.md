---
phase: 27-mac-reader-commands-and-pointer
plan: "03"
subsystem: macos-pointer-parity
tags: [macos, context-menu, swipe-actions, keyboard-parity, swift-testing, mac-09]
requires:
  - phase: 27-01
    provides: FeatureTests-macOS unit test plan and EhPanda-macOS scheme
  - phase: 27-02
    provides: NSSavePanel torrent download path for Torrents-Mac
provides:
  - Own-comment Edit in secondary-click context menu and visible trailing header button on macOS (`Comments-Mac`)
  - Saved-search context menu (`Edit`, `Delete`), Delete/Backspace handling, hidden iOS Edit toolbar button, and `520 pt` `MacSheet` framing (`QuickSearch-Mac`)
  - Folder-row context menu (`Rename Folder`, `Delete`), Delete/Backspace handling, `480 pt` `MacSheet` chrome, and `Manage Folders...` entry points in `Downloads-Mac` and `GalleryDetail-Mac` (`FolderManager-Mac`)
  - Verified audit of all 9 `.swipeActions` call sites across 8 views, including adding plain `Delete` / `Backspace` focus handling to `FilterRulesView`
  - Parallel macOS parity unit tests (`CommentsEditParityTests`, `FolderManagerMacParityTests`, `QuickSearchMacParityTests`)
affects: [27-04, 27-05, 27-07]
tech-stack:
  added: []
  patterns:
    - "`CommentModerationActions.editing(isEditable:perform:)` exposes own-comment edit independently of Report/Block moderation items"
    - "Row-focused `.onKeyPress(keys: [.delete, .deleteForward])` paired with list `.onDeleteCommand` provides macOS keyboard deletion without bypassing confirmation dialogs or intercepting `TextField` editing"
key-decisions:
  - "Kept `CommentModerationMenuButton` (`...`) unchanged on `#if !os(macOS)` so iOS `CommentsView` layout and `CommentModerationUITests` stay identical, while rendering the visible `square.and.pencil` Edit button on `#if os(macOS)`."
  - "Used `.editing(isEditable:)` in `CommentsView` while keeping `GalleryView` comment strip previews free of inline composer edit actions."
  - "Added `.onDeleteCommand` and `.onKeyPress(keys: [.delete, .deleteForward])` on macOS to `FilterRulesView` during the 5-view audit so `Delete` and `Backspace` match `FilterRules-Mac` alongside `Command-Delete`."
requirements-completed: [MAC-09]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 03: macOS Mouse and Keyboard Parity for Swipe Actions Summary

**Closed all three remaining `.swipeActions` mouse-parity gaps (`Comments-Mac`, `QuickSearch-Mac`, `FolderManager-Mac`), exposed `Manage Folders…` in `Downloads-Mac` and `GalleryDetail-Mac`, audited all 5 existing `.swipeActions` views (fixing plain `Delete`/`Backspace` handling in `FilterRulesView`), and added parallel parity tests (`CommentsEditParityTests`, `FolderManagerMacParityTests`, `QuickSearchMacParityTests`).**

## Performance

- **Completed:** 2026-12-29T02:40:00+08:00
- **Tasks:** 4
- **Files changed:** 14 (11 modified, 3 created, plus this summary)

## Accomplishments

- **Task 1 (`Comments-Mac` own-comment Edit parity):**
  - Added `editAction: (() -> Void)?` and `.editing(isEditable:perform:)` to `CommentModerationActions` in `AppPackage/Sources/GalleryFeature/Moderation/CommentModerationMenu.swift`, keeping `items` empty (no Report or Block) for own comments while rendering enabled `Edit Comment` (`square.and.pencil`) in `.contextMenu` and `accessibilityActions`.
  - Updated `CommentsView.swift` to wire `.editing(isEditable: comment.editable)` into `moderationActions(for:)` and render a visible plain-symbol `Edit` button (`square.and.pencil`) in the trailing header slot on `#if os(macOS)` where other comments show `…`, leaving iOS/iPadOS `CommentsView` unchanged.
- **Task 2 (`QuickSearch-Mac` context menu, keyboard delete, and `520 pt` sheet):**
  - Updated `AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift` to hide the iOS `pencil.circle` Edit toolbar button on `#if os(macOS)`, add `.contextMenu` (`Edit Saved Search` and destructive `Delete`) on each saved-search row, add `#if os(macOS)` `.focused` + `.onKeyPress(keys: [.delete, .deleteForward])` and `.onDeleteCommand` to trigger the row-anchored delete confirmation dialog, and preserve drag reorder.
  - Updated `SearchRootView.swift` and `SearchView.swift` macOS sheet frames to `.frame(minWidth: 480, idealWidth: 520, minHeight: 420, idealHeight: 520)`.
- **Task 3 (`FolderManager-Mac` context menu and `Manage Folders…` entry points):**
  - Updated `AppPackage/Sources/GalleryFeature/FolderManager/FolderManagerView.swift` to add `.contextMenu` (`Rename Folder` and destructive `Delete`) on each folder row, `#if os(macOS)` row focus + `Delete`/`Backspace` (`.onKeyPress` / `.onDeleteCommand`) gated on `store.editingField == nil && store.confirmationDialog == nil`, `.onExitCommand` for cancelling inline rename or dismissing, `.navigationTitle(.RLocalizable.manageFolders)`, and a `.confirmationAction` Done button on macOS.
  - Updated `TabBarView.swift` (`showsFolderManagement: true` on `MacSidebarItem.downloads`), `DownloadsView.swift` (`.RLocalizable.menuManageFolders` on macOS), `GalleryView+HeaderSection.swift` (`Label(.RLocalizable.menuManageFolders, systemSymbol: .folderBadgeGearshape)`), and `GalleryView.swift` (`480 pt` `MacSheet` frame).
- **Task 4 (5-view audit & macOS parity unit tests):**
  - Audited all 5 previously covered `.swipeActions` views (`DownloadGalleryItem.swift`, `TorrentsView.swift`, `BlockedUsersView.swift`, `FilterRulesView.swift`, `MyTagsView.swift`) against `27-UI-SPEC.md` Section 4:
    1. `DownloadGalleryItem.swift`: verified macOS `.grid` `.contextMenu` exposes `Download Status`, `Move to` folder submenu, queue actions, signed-in Favorites actions, and `Delete`.
    2. `TorrentsView.swift`: verified `#if os(macOS)` `.contextMenu` exposes `Copy` (magnet) and `Download` (`NSSavePanel`).
    3. `BlockedUsersView.swift`: verified `.contextMenu` exposes immediate `"Unblock <name>"`.
    4. `FilterRulesView.swift`: verified `.contextMenu` (`Edit`, `Delete`) and `⌘⌫`, and fixed a gap where plain `Delete` / `Backspace` lacked `.onDeleteCommand` and `.onKeyPress(keys: [.delete, .deleteForward])` on `#if os(macOS)`.
    5. `MyTagsView.swift`: verified `.contextMenu` exposes `Select`, `Edit`, `Show Galleries`, and immediate `Remove`.
  - Added `CommentsEditParityTests.swift` (4 tests), `FolderManagerMacParityTests.swift` (3 tests), and `QuickSearchMacParityTests.swift` (3 tests).

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `e19bfe49a` | `feat(macos): complete mouse and keyboard parity for swipe actions` |

Local GPG-signed commit (`G`, `+08:00`); not pushed.

## Verification

- **macOS Unit Tests (`xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS,arch=arm64" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO`):**
  - **Overall:** 2,975 test cases (4,952 runs), **2,966 passed, 9 expected failures, 0 failed, 0 skipped** across all 31 targets.
  - **New Suites:**
    - `CommentsEditParityTests`: 4 passed, 0 failed
    - `FolderManagerMacParityTests`: 3 passed, 0 failed
    - `QuickSearchMacParityTests`: 3 passed, 0 failed
  - **Touched Module Targets:** `GalleryFeatureTests` (312 passed), `QuickSearchFeatureTests` (12 passed), `DownloadsFeatureTests` (570 passed, 6 expected failures), `AppFeatureTests` (237 passed), `AppToolsTests` (74 passed), `SettingFeatureTests` (262 passed, 1 expected failure), `SearchFeatureTests` (32 passed).
- **Platform Build Gates:**
  - `python3 Scripts/lint/platform_build_check.py --platform macos`: Exit 0 (`AppFeature` + `EhPanda` schemes, 0 compiler warnings/errors, 0 AppKit public API leaks, bundle keys valid).
  - `python3 Scripts/lint/platform_build_check.py --platform visionos`: Exit 0 (`AppFeature` + `EhPanda` schemes, 0 compiler warnings/errors, 0 UIKit public API leaks, bundle keys valid).
- **iOS Simulator Parity Build (`xcodebuild build-for-testing -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "generic/platform=iOS Simulator" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO`):**
  - `** TEST BUILD SUCCEEDED **` (exit 0).
- **Lint & Hygiene:**
  - SwiftLint (`--strict --config .swiftlint.yml` across `GalleryFeature`, `QuickSearchFeature`, `SearchFeature`, `DownloadsFeature`, `AppFeature`, `SettingFeature`, `GalleryFeatureTests`, `QuickSearchFeatureTests`): 0 violations in 202 files.
  - `bash Scripts/lint/fast_check.sh`: Exit 0 (`Fast lint passed`).
  - `python3 Scripts/lint/app_storage_isolation.py check`: Exit 0 (`0 break(s) of the app-storage isolation rule.`).
  - `python3 Scripts/catalog/check_catalogs.py`: Exit 0 (`0 problems in 26 catalogs, 1275 keys`).
