---
phase: 33-visionos-app
plan: "07"
subsystem: spatial-reader
tags: [visionos, reading, ornament, keyboard, gestures, toolbar]
requires: ["33-01", "33-05"]
provides:
  - "ReadingView visionReaderBody with native bottom .ornament(visibility:attachmentAnchor:contentAlignment:) hosting VisionReaderOrnament"
  - "Minimal visionOS ReadingToolbar showing Close, centered gallery title + page range, Dual-Page Mode, and Reading Settings"
  - "Excluded ControlPanel, CloseSwipeGesture, SwipeCloseBubbleView, and Live Text translation on visionOS"
  - "Shared hardware keyboard mapping (Left/Right RTL-aware, Up/Down/PageUp/PageDown, Space/Shift-Space, Escape sheet-first precedence)"
  - "VisionReaderKeyboardTests covering keyboard navigation and preprocessed visionOS reader exclusions"
affects:
  - "33-08"
  - "33-09"
tech-stack:
  added: []
  patterns:
    - "Native .ornament(visibility:attachmentAnchor:.scene(.bottom),contentAlignment:.center) hosting VisionReaderOrnament with .glassBackgroundEffect(in:displayMode:) and opaque accessibility fallback"
    - "Shared ReaderReadout and MacReaderKeyCommand / VisionReaderKeyCommand mapping reused across macOS and visionOS"
    - "Hardware Escape handling via SwiftUI .onKeyPress(.escape) (onExitCommand is @available(visionOS, unavailable) in XROS27.3.sdk)"
key-files:
  created:
    - "AppPackage/Sources/ReadingFeature/Support/VisionReaderOrnament.swift"
    - "AppPackage/Tests/ReadingFeatureTests/VisionReaderKeyboardTests.swift"
  modified:
    - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
    - "AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift"
    - "AppPackage/Sources/ReadingFeature/ReadingView+MacKeyboard.swift"
    - "AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift"
    - "AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift"
metrics:
  completed: "2027-01-01"
---

# Phase 33 Plan 07: Spatial Reader & `VisionReaderOrnament` Summary

## One-Liner

Implemented the native spatial `ReadingView` (`visionReaderBody`) with a bottom `.ornament` `VisionReaderOrnament`, minimal visionOS `ReadingToolbar`, omitted swipe-to-close and Live Text translation, RTL-aware look-and-tap/pinch-zoom interactions, and hardware keyboard navigation.

## Changes Made

### Task 1: `VisionReaderOrnament` & Minimal visionOS `ReadingToolbar`
- **`AppPackage/Sources/ReadingFeature/Support/VisionReaderOrnament.swift`**:
  - Created `#if os(visionOS)` `VisionReaderOrnament` hosted inside `.ornament(visibility:attachmentAnchor:.scene(.bottom),contentAlignment:.center)`.
  - Uses `.glassBackgroundEffect(in: .rect(cornerRadius: 24, style: .continuous), displayMode: usesOpaqueSurface ? .never : .always)` with an opaque `Color(system: .secondaryBackground)` + hairline border fallback when `accessibilityReduceTransparency` or `colorSchemeContrast == .increased` is active.
  - Displays leading/trailing monospaced page numbers and a `Slider(value:in:label:onEditingChanged:)` reversed natively in `.rightToLeft` via `.environment(\.layoutDirection, ...)`, `.interactiveHover(.highlight, in: SliderHoverShape())`, `@AccessibilityFocusState` focus shift when controls appear, and `.accessibilityLabel(.accessibilityPageSlider)` / `.accessibilityValue(.accessibilityPageOf(current:total:))`.
  - Integrated `VisionSliderPreviewTray` directly above the slider row when scrubbing (`showsSliderPreview`), showing 5 centered thumbnails (`PreviewImageView`), RTL-reversed ordering, bounds visibility gating, and `fetchPreviewURLsAction` triggers while honoring `accessibilityReduceMotion`.
- **`AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift`**:
  - Added `#if os(visionOS)` `visionBody` rendering **only** leading `Close` (`xmark`), `.principal` centered gallery title + monospaced page range (`AccessibilityIdentifiers.readingPageIndicator`), trailing `Dual-Page Mode` (`rectangle.split.2x1` menu with `Dual-Page Mode` and `Show Cover Alone`, disabled when `forcesVerticalReading || !isLandscape`), and trailing `Reading Settings` (`gearshape`).
  - Strictly omitted Live Text `.translate`, `AutoPlayMenu`, `PlatformToolbarOverflowMenu`, `reloadAllImagesAction`, and `retryAllFailedImagesAction` under `#if os(visionOS)`, keeping `iosBody` untouched.

### Task 2: `visionReaderBody`, Exclusions, and Hardware Keyboard Wiring
- **`AppPackage/Sources/ReadingFeature/ReadingView.swift`**:
  - Routed `#elseif os(visionOS)` in `body` to `visionReaderBody` covering the full-screen cover without any tab ornament or `.inspector`.
  - Attached `.ornament(visibility: store.showsPanel && store.gallery.pageCount > 1 ? .visible : .hidden, attachmentAnchor: .scene(.bottom), contentAlignment: .center)` hosting `VisionReaderOrnament`.
  - Presented `ReadingSettingView(store: readingSettingStore, showsDoneButton: true)` inside a `.sheet` sized to `480 x 560` ideal (`minWidth: 440, minHeight: 480`).
  - Set `effectiveToastBottomInset` to `0` on visionOS.
  - Gated `closeSwipeController`, `closeSwipeMode`, `lowerPanelHeight`, `iosReaderBody`, `content` (`ControlPanel`, `.closeSwipeGesture`, `SwipeCloseBubbleView`), and `readingToolbar()` behind `#if os(iOS)`, and gated `liveTextHandler`, `.liveTextTranslations`, and Live Text analysis triggers/methods behind `#if !os(visionOS)`.
  - Wired `visionVerticalScrollRequest` into `AdvancedList` for vertical-mode keyboard scrolling, `@FocusState` + `.defaultFocus($visionFocusTarget, .canvas)` for immediate keyboard input, focus restoration on sheet dismissal, zoom reset on window resize/page turn/direction change, and `0.15 s` crossfade for `store.showsPanel` under `accessibilityReduceMotion`.
- **`AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift`**:
  - Guarded `closeSwipeController.cancel()` inside `magnificationGesture` with `#if os(iOS)`.
- **`AppPackage/Sources/ReadingFeature/ReadingView+MacKeyboard.swift`** & **`AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift`**:
  - Shared `MacReaderKeyCommand` (with `typealias VisionReaderKeyCommand = MacReaderKeyCommand`) and `ReaderReadout` (with `typealias MacReaderReadout = ReaderReadout` on macOS) across macOS and visionOS.
  - Wired `handleVisionKeyPress` and `handleVisionEscape` so `Left`/`Right` turn pages/spreads RTL-aware, `Up`/`Down`/`PageUp`/`PageDown` scroll vertically, `Space`/`Shift-Space` step forward/backward, `Tab` cycles visible top bar buttons and ornament slider, and `Escape` dismisses an active destination sheet first before closing the reader.

### Task 3: `VisionReaderKeyboardTests`
- **`AppPackage/Tests/ReadingFeatureTests/VisionReaderKeyboardTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` parameterized tests verifying `.leftToRight`, `.rightToLeft`, `.vertical`, `Escape`, `Command-C` (ignored with `hasFocusedLiveText: false`), non-shift modifier rejection, and `ReaderReadout.compact`.
  - Added preprocessed-source tests asserting `visionReaderBody` uses `.ornament(` and omits `closeSwipeGesture`, `SwipeCloseBubbleView`, `ControlPanel`, and `liveTextHandler`, while `ReadingToolbar` omits `.translate` and `AutoPlayMenu` on visionOS and preserves `iosReaderBody` and `macReaderBody`.

## SDK & API Findings (`XROS27.3.sdk`)

Inspected `SwiftUI.swiftinterface` and `SwiftUICore.swiftinterface` in `XROS27.3.sdk`:
- **`.ornament(...)`:** The public overload takes `contentAlignment: SwiftUICore.Alignment3D` (with `Alignment3D.center` available), whereas the `Alignment` overload is `@_disfavoredOverload internal`. `OrnamentAttachmentAnchor.scene(.bottom)` resolves cleanly to `UnitPoint.bottom`.
- **`.onExitCommand`:** Marked `@available(visionOS, unavailable)` in `SwiftUI.swiftinterface`; visionOS uses `.onKeyPress(.escape)` (available alongside `.focusable()`, `.focusEffectDisabled()`, `FocusState`, and `.defaultFocus`).
- **`.navigationSubtitle`:** Marked `@available(visionOS, unavailable)` in `SwiftUI.swiftinterface`; the visionOS reader top bar uses `ToolbarItem(placement: .principal)` (available on visionOS) to center the gallery title above the monospaced page range.
- **`.glassBackgroundEffect(in:displayMode:)` and `Slider(value:in:label:onEditingChanged:)`:** Verified available in `XROS27.3.sdk` (`GlassBackgroundDisplayMode.always` / `.never`).

## Verification Results

- **Strict SwiftLint on all 7 touched Swift files:** Passed (`0 violations, 0 serious in 7 files`).
- **`python3 Scripts/lint/lint_check.py --swiftlint all`:** Passed (`SwiftLint: no violation.`).
- **`python3 Scripts/lint/app_storage_isolation.py check`:** Passed (`0 break(s) of the app-storage isolation rule.`).
- **`Scripts/lint/fast_check.sh`:** Passed (`Fast lint passed`, exit 0, including Xcode dependency allowlist, pins, test plans, string catalogs, script tests `43`, `202`, `52`, `115`, `483`, `608`, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **Xcode builds and unit tests (`platform_build_check.py`, `VisionReaderKeyboardTests`):** Not run locally per quiet-Mac policy (`xcodebuild` and `swift build` prohibited on this host); deferred to CI / authorized build host.

## Working Tree State

- All changes remain unstaged and uncommitted in the working tree (no `git add`, `git commit`, or `git push` executed).
