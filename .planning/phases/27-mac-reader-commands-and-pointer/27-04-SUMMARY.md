---
phase: 27-mac-reader-commands-and-pointer
plan: "04"
subsystem: macos-reader
tags: [macos, reader, chrome, thumbnail-strip, keyboard, zoom, save-panel, live-text]
requires: [27-01, 27-02]
provides:
  - "Resizable macOS reader in `ReadingView` (`MacReaderPresentationMode.inWindow` and `.standaloneWindow`) supporting single-page paged (LTR/RTL), dual-page spread (`Show Cover Alone`), and vertical (`Page Spacing`, `Landscape Page Width`) modes"
  - "`MacReaderTopBar` floating Liquid Glass title capsule (`Page X of N` / `Pages X-Y of N`), optional Stage 1 `36 x 36` Close button, and 4 circular toolbar buttons (`square.grid.2x2`, `book`, `text.viewfinder`, `gearshape`) with opaque high-contrast surface fallback"
  - "`MacReaderThumbnailStrip` floating bottom tray with spread-grouped or single-page clickable/keyboard-navigable tiles and native macOS 27 scrubber slider"
  - "`MacReaderKeyCommand` RTL-aware keyboard mapper (`←`/`→`, `Space`/`Shift+Space`, `↑`/`↓`, `Page Up`/`Page Down`, `Escape`, `⌘C` for Live Text), canvas focus management, and 3 s idle pointer-hover auto-hide"
  - "Hardened `GestureHandler` trackpad `MagnifyGesture` latching/clamping + `resetZoom()` and macOS page context menu (`Reload`, divider, `Copy`, `Save`, `Save Original`, `Share`) wired to `ImageClient.saveImageData` (`NSSavePanel`)"
  - "Unit test suites `MacReaderKeyboardTests`, `MacReaderZoomTests`, and `MacReaderSaveTests` in `ReadingFeatureTests`"
affects: [27-05, 27-06]
tech-stack:
  added: []
  patterns:
    - "`MacReaderPresentationMode` and `@FocusState` canvas focus lifecycle in `ReadingView+Mac.swift` with `MacReaderKeyCommand` pure mapping"
    - "`MacReaderGlassSurfaceModifier` switching between Liquid Glass and opaque high-contrast `1 pt` hairline surfaces under Increase Contrast / Reduce Transparency"
key-files:
  created:
    - AppPackage/Sources/ReadingFeature/Platform/PointerCursor+AppKit.swift
    - AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift
    - AppPackage/Sources/ReadingFeature/Support/MacReaderThumbnailStrip.swift
    - AppPackage/Sources/ReadingFeature/ReadingView+MacKeyboard.swift
    - AppPackage/Sources/ReadingFeature/ReadingView+Mac.swift
    - AppPackage/Tests/ReadingFeatureTests/MacReaderKeyboardTests.swift
    - AppPackage/Tests/ReadingFeatureTests/MacReaderZoomTests.swift
    - AppPackage/Tests/ReadingFeatureTests/MacReaderSaveTests.swift
  modified:
    - AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift
    - AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift
    - AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift
    - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
    - AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift
    - AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift
    - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
key-decisions:
  - "Kept `showsPanel` defaults unchanged in `ReadingReducer.State` and managed macOS bar/strip auto-hide in `MacReaderControlsState` so existing iOS and cross-platform reducer tests remain untouched while macOS controls start visible and auto-hide after 3 s idle or keyboard turns."
  - "Exposed `MacReaderPresentationMode` and `MacReaderKeyCommand` cross-platform while gating `MacReaderTopBar`, `MacReaderThumbnailStrip`, and `macReaderBody` behind `#if os(macOS)` so iOS and iPadOS reader behavior stays identical and keyboard/zoom/save suites run in both `FeatureTests` and `FeatureTests-macOS`."
  - "Added `ReadingReducer.Destination.errorInfo(ErrorInfo)` plus an optional `onErrorTap` callback on `ReadingView.init` so diagnostic save/image error toasts present `ErrorInfoView` standalone today and allow `AppFeature` to route to `ErrorInfo-Mac` in Plan `27-05`."
requirements-completed: [MAC-06, MAC-07, MAC-11]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 04: macOS Reader Chrome, Thumbnail Strip, Keyboard, Zoom and Save Flow Summary

**Implemented the native macOS reader inside `ReadingFeature` matching `Reader-InWindow-Mac` and `Reader-Mac`: floating Liquid Glass chrome, spread-grouped bottom thumbnail strip and scrubber slider, pointer-hover auto-hide, RTL-aware keyboard navigation and canvas focus, hardened trackpad pinch zoom, Live Text hover/I-beam cursor, and `NSSavePanel` save flow.**

## Performance

- **Completed:** 2026-12-29T02:35:00+08:00
- **Tasks:** 4
- **Files changed:** 18 (8 created, 10 modified)

## Accomplishments

- Added 6-locale strings (`thumbnails`, `mac_reader.page_of`, `mac_reader.pages_of`, `accessibility.thumbnail_page`, `accessibility.thumbnail_pages`) in `AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings`.
- Updated `ReadingReducer` and `ReadingReducer+Body` with `ImageAction.save(page: Int)`, `saveImage(page:url:)`, `saveImageDone(ImageSaveResult)`, `saveCurrentPage`, `reloadCurrentPage`, `copyLiveText`, `canSaveCurrentPage`, `suggestedPageFileName(gid:page:pageCount:)`, `.saved` toast on macOS, silent `.cancelled`, and diagnostic `ErrorInfo` toast on `.failed`.
- Hardened `GestureHandler` (`isMagnifying` base-scale latch for macOS trackpad `MagnifyGesture`, smooth bound clamping in `setScale`, `newOffset` reset on double-click zoom out, and `resetZoom()` for page turn / direction change / window resize).
- Built `MacReaderChrome.swift` (`MacReaderPresentationMode`, `MacReaderTopBar`, `MacReaderGlassSurfaceModifier`) and `MacReaderThumbnailStrip.swift` (`MacReaderThumbnailItem` spread grouping honoring `Show Cover Alone`, clickable and keyboard-navigable tiles, macOS 27 scrubber `Slider`, and opaque high-contrast surface fallbacks).
- Implemented `MacReaderKeyCommand` (`ReadingView+MacKeyboard.swift`), `MacReaderControlsState` + `macReaderBody` (`ReadingView+Mac.swift`), vertical step scrolling in `AdvancedList`, `.pointerStyle(.horizontalText)` I-beam + hover highlight in `LiveTextView`, and the fixed-order macOS `PageActions` context menu (`Reload`, divider, `Copy`, `Save`, `Save Original`, `Share`, disabled while loading/failed).
- Added `MacReaderKeyboardTests`, `MacReaderZoomTests`, and `MacReaderSaveTests` in `ReadingFeatureTests`.

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `69b58552f` | `feat(macos): build macOS reader chrome, thumbnail strip, keyboard nav, zoom, and save flow` |

Local GPG-signed commit (`G`, `+08:00`); not pushed.

## Verification

- **`FeatureTests-macOS` (`xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" -only-testing:ReadingFeatureTests ...`):** Passed (`433` test runs across `230` test cases, `0` failed, `0` skipped, `0` runtime warnings).
- **Platform Gates (`Scripts/lint/platform_build_check.py` for `AppFeature` and `EhPanda`):**
  - macOS: `0` compiler warnings/errors, `0` AppKit public API leaks (`public_api_check.py`), `bundle_keys.py` passed.
  - visionOS: `0` compiler warnings/errors, `0` UIKit public API leaks (`public_api_check.py`), `bundle_keys.py` passed.
- **SwiftLint:** `0` violations across `ReadingFeature` (`36` files) and `ReadingFeatureTests` (`32` files).
- **Fast Checks & Inventories:** `Scripts/lint/fast_check.sh` passed (`43 + 201 + 52 + 115 + 483 + 608 = 1,502` script tests, cookie logging audit, Ruff, ShellCheck, shfmt, actionlint); `Scripts/lint/app_storage_isolation.py check` reported `0` breaks; `Scripts/catalog/check_catalogs.py` reported `0 problems in 26 catalogs, 1280 keys`.
- **Unverified Gap:** Interactive macOS window hosting (`MacMainWindowRootView` Stage 1 overlay / `WindowGroup` Stage 2 window) and Menu Bar `Commands` (`⌘S`, `⌘R`, `⌘W`, `⌃⌘F`) are scheduled for Wave 3 Plans `27-05` and `27-06`.

## Deviations from Plan

- Kept `MacReaderControlsState` view-local in `ReadingView+Mac.swift` instead of mutating `ReadingReducer.State.showsPanel` inside `.onPresented`, preserving existing cross-platform `ReadingCaptureRouteTests` and `ReadingReducerImageFetchTests` expectations unchanged.
- Used `PointerStyle.horizontalText` in `ReadingFeature/Platform/PointerCursor+AppKit.swift` (instead of manual `NSCursor.push`/`pop`) to avoid cursor-stack leaks on hover exit or view teardown.

## Next Phase Readiness

- Wave 3 Plans `27-05` and `27-06` can host `ReadingView(store:macPresentationMode:onErrorTap:)` in `AppFeature` and wire Menu Bar `Commands` to `ReadingReducer.Action.saveCurrentPage`, `.reloadCurrentPage`, `.onPerformDismiss`, and `canSaveCurrentPage`.

---
*Phase: 27-mac-reader-commands-and-pointer*
*Completed: 2026-12-29*
