---
phase: 27-mac-reader-commands-and-pointer
plan: "02"
subsystem: platform-seams-and-localization
tags: [macos, reader, save-panel, localization, activity-view, torrents, image-client, file-client]
requires: []
provides:
  - "`WindowDeviceObservation` emits `.other` on non-UIKit platforms so `ReadingView` measures `pagerSeed` and renders pages on macOS"
  - "`AppAlertState.saved` and all 10 finalized 6-locale Phase 27 strings (`saved`, `menu.*`) in `AppComponents` and `Resources`"
  - "Platform-isolated `ImageClient` (`ImageSaveResult`, `ImageExportMetadata`, `Platform/ImageSaver+{UIKit,AppKit}.swift`) with `NSSavePanel` on macOS and zero PhotoKit linkage or Photos entitlement"
  - "Platform-isolated `FileClient` (`FileSaveResult`, `saveTorrentWithPanel`, `Platform/TorrentSaver+{UIKit,AppKit}.swift`) and `TorrentsReducer`/`TorrentsView` macOS `NSSavePanel`, `.saved` toast, and diagnostic `ErrorInfo` toast"
  - "macOS `ActivityView` temporary-file `ShareLink` support for `URL`, `Data`, `NSImage`, and `PlatformImage`"
affects: [27-03, 27-04, 27-05, 27-06]
tech-stack:
  added: []
  patterns:
    - "Platform-isolated `NSSavePanel` export seams under `ImageClient/Platform` and `FileClient/Platform` returning value-typed save results (`.saved`, `.cancelled`, `.failed`) with zero UIKit/AppKit leaks in public module APIs"
key-files:
  created:
    - AppPackage/Sources/ImageClient/Platform/ImageSaver+UIKit.swift
    - AppPackage/Sources/ImageClient/Platform/ImageSaver+AppKit.swift
    - AppPackage/Sources/FileClient/Platform/TorrentSaver+UIKit.swift
    - AppPackage/Sources/FileClient/Platform/TorrentSaver+AppKit.swift
    - AppPackage/Tests/ImageClientTests/ImageSavePanelTests.swift
    - AppPackage/Tests/GalleryFeatureTests/TorrentsSavePanelTests.swift
  modified:
    - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
    - AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings
    - AppPackage/Sources/AppComponents/AppAlertState.swift
    - AppPackage/Sources/AppComponents/Platform/ActivityView.swift
    - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
    - AppPackage/Sources/Resources/ResourceStringSymbols.swift
    - AppPackage/Sources/ImageClient/ImageClient.swift
    - AppPackage/Sources/FileClient/FileClient.swift
    - AppPackage/Sources/GalleryFeature/Torrents/TorrentsReducer.swift
    - AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift
key-decisions:
  - "Kept `saveImageDataToPhotoLibrary` forwarding through `PlatformImageSaver` (returning `false` on macOS) so existing iOS callers continue unchanged while Wave 2 (`27-04`) wires Reader save actions to `ImageClient.saveImageData`."
  - "Exposed `presentTorrentSavePanel` and `saveTorrentDone` on `TorrentsReducer.Action` across platforms while gating only `fetchTorrentDone` routing on `#if os(macOS)` so iOS torrent sharing stays intact and save-panel reducer transitions are directly testable."
  - "Used temporary-file preparation with `ImageIO` / `UTType` detection and `ShareLink` plus a `Cancel` button in macOS `ActivityView` so `Data`, `NSImage`, `PlatformImage`, and `URL` items share natively inside sheets."
requirements-completed: [MAC-06, MAC-08, MAC-09, MAC-11]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 02: macOS Reader Unblock, Finalized 6-Locale Strings, NSSavePanel Seams and macOS ActivityView Summary

**Unblocked `WindowDeviceObservation` on macOS, landed all 10 finalized 6-locale Phase 27 strings, isolated PhotoKit and `NSSavePanel` inside `ImageClient/Platform` and `FileClient/Platform` with zero macOS Photos entitlement, wired `Torrents` to `NSSavePanel` and diagnostic toasts, and enabled `Data`/`NSImage`/`PlatformImage` sharing in macOS `ActivityView`.**

## Performance

- **Completed:** 2026-12-29T01:22:08+08:00
- **Tasks:** 4
- **Files changed:** 16 (6 created, 10 modified)

## Accomplishments

- Updated `AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift` so the non-UIKit branch emits `.other` once via `.onChange(of: true, initial: true)`, letting `ReadingView.updateReadingLayout()` measure `pagerSeed` on macOS instead of rendering blank.
- Added `saved` to `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings` and `AppAlertState.saved` to `AppPackage/Sources/AppComponents/AppAlertState.swift`, plus all 9 `menu.*` keys (`menu.open_gallery_from_clipboard`, `menu.save_page`, `menu.close_reader`, `menu.close_window`, `menu.find`, `menu.copy_link`, `menu.manage_folders`, `menu.gallery`, `menu.download`) across `en`, `de`, `ja`, `ko`, `zh-Hans`, and `zh-Hant` in `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` with matching symbols in `AppPackage/Sources/Resources/ResourceStringSymbols.swift`.
- Removed `public import Photos` from `AppPackage/Sources/ImageClient/ImageClient.swift`, added `ImageSaveResult` and `ImageExportMetadata` (`detectedType(for:)`, `preferredExtension(for:)`, `suggestedFileName(baseName:data:)`), added `saveImageData`, and moved PhotoKit / `NSSavePanel` implementations behind `Platform/ImageSaver+UIKit.swift` and `Platform/ImageSaver+AppKit.swift`. Verified zero PhotoKit linkage in the built macOS `EhPanda.app` binary (`otool -L`).
- Added `FileSaveResult`, `saveTorrentWithPanel`, and `sanitizedTorrentFileName(_:)` to `AppPackage/Sources/FileClient/FileClient.swift` with `Platform/TorrentSaver+AppKit.swift` (`NSSavePanel` prefilled with `.torrent`) and `Platform/TorrentSaver+UIKit.swift`.
- Updated `AppPackage/Sources/GalleryFeature/Torrents/TorrentsReducer.swift` and `AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift` so macOS torrent downloads route through `NSSavePanel` (silent cancel, `.saved` toast, persistent diagnostic `ErrorInfo` toast opening `ErrorInfoView` sheet on tap, and diagnostic error toast on network/empty-payload failure) while preserving iOS `ActivityView` sharing.
- Updated `AppPackage/Sources/AppComponents/Platform/ActivityView.swift` on macOS to prepare temporary files with detected image extensions for `Data`, `NSImage`, `PlatformImage`, and `URL` items and present `ShareLink` with a keyboard-shortcut-enabled `Cancel` action.
- Added `AppPackage/Tests/ImageClientTests/ImageSavePanelTests.swift` and `AppPackage/Tests/GalleryFeatureTests/TorrentsSavePanelTests.swift`.

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `7fb9ddf05` | `feat(macos): unblock reader observation, 6-locale strings, NSSavePanel seams, and ActivityView` |

Local GPG-signed commit (`G`, `+08:00`); not pushed.

## Verification

- **macOS Build (`xcodebuild -project EhPanda.xcodeproj -scheme EhPanda -destination "platform=macOS,arch=arm64" -derivedDataPath .derivedData-p27-02 ... build`):** Succeeded with 0 errors and 0 project warnings; `otool -L` confirmed zero PhotoKit linkage on macOS.
- **Platform Gates (`Scripts/lint/platform_build_check.py` for `AppFeature` and `EhPanda`):**
  - macOS: 0 compiler warnings/errors, 0 AppKit public API leaks (`public_api_check.py`), Info.plist bundle key check passed (`bundle_keys.py`).
  - visionOS: 0 compiler warnings/errors, 0 UIKit public API leaks (`public_api_check.py`), Info.plist bundle key check passed (`bundle_keys.py`).
- **SwiftLint:** 0 violations across `AppComponents`, `Resources`, `ImageClient`, `FileClient`, `GalleryFeature`, `ImageClientTests`, and `GalleryFeatureTests`.
- **Fast Checks & Inventories:** `Scripts/catalog/check_catalogs.py` reported `0 problems in 26 catalogs, 1275 keys`; `Scripts/lint/app_storage_isolation.py check` reported `0 break(s)`; `Scripts/lint/fast_check.sh` passed (all 1,502 script tests across 6 unittest suites, cookie logging audit, Ruff, ShellCheck, shfmt, actionlint).
- **Unit Tests (`xcodebuild test ... -testPlan FeatureTests -destination "platform=iOS Simulator,id=68935E27-ECFB-454C-ACA9-9D568AEEF5F0" -only-testing:ImageClientTests -only-testing:GalleryFeatureTests`):** 572 test cases passed (`ImageSavePanelTests`: 3/3, `PhotoLibraryPurposeTests`: 1/1, `TorrentsFeatureTests`: 2/2, `TorrentsSavePanelTests`: 4/4 cross-platform cases, plus remaining `ImageClientTests` and `GalleryFeatureTests` cases).
- **Unverified Gap:** `FeatureTests-macOS` does not exist yet (scheduled for Wave 3 Plan `27-06`), and unrelated files in `ImageClientTests` and `GalleryFeatureTests` still import `UIKit`, so `TorrentsSavePanelTests.macFetchTorrentDoneRoutesToSavePanelAndSurfacesNetworkErrors` (guarded `#if os(macOS)`) has not yet been executed on macOS.

## Deviations from Plan

- None in production scope; unit tests were executed on iOS Simulator (`FeatureTests`) instead of `FeatureTests-macOS` because `FeatureTests-macOS` and cross-platform test-target cleanup belong to Plan `27-06`.

## Next Phase Readiness

- Wave 2 plans (`27-03` mouse parity and `27-04` macOS reader core) can consume `WindowDeviceObservation`, `AppAlertState.saved`, `.RLocalizable.menu*`, `ImageClient.saveImageData`, `ImageExportMetadata`, and macOS `ActivityView` without catalog or platform-boundary conflicts.

---
*Phase: 27-mac-reader-commands-and-pointer*
*Completed: 2026-12-29*
