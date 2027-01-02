---
phase: 34-more-languages
plan: "02"
subsystem: reader-rtl-localization
tags: [rtl, bidi, reader, accessibility, livetext, ios, macos, visionos]
requires: []
provides:
  - "Physical .leftToRight pinning on LowerPanel slider row and SliderPreivew HStack (R1), plus pure ControlPanel.previewPageOrder(current:count:isReversed:)"
  - "Physical .leftToRight pinning on VisionSliderPreviewTray HStack matching VisionReaderOrnament slider progression (R2)"
  - "Physical .leftToRight pinning on MacReaderThumbnailTile dual-page spread HStack (R3) and locale-formatted thumbnail badge/readout"
  - "RTL-aware VoiceOver 3-finger swipe step calculation via ReaderPagesAccessibility.scrollStep(readingDirection:edge:layoutDirection:) (R4)"
  - "Physical .leftToRight pinning on LiveTextView Canvas and hit-target overlay while keeping .translationPresentation localized (R5)"
  - "Locale-aware ReaderReadout.compact(pages:total:locale:) without grouping separators and .leftToRight bidi isolation on Reader page indicators (B2)"
affects:
  - "34-05"
  - "34-06"
tech-stack:
  added: []
  patterns:
    - "Physical .environment(\\.layoutDirection, .leftToRight) isolation on reader geometry and fraction readouts while keeping reader UI chrome mirroring with system layoutDirection"
    - "Pure static helpers ControlPanel.previewPageOrder and ReaderPagesAccessibility.scrollStep for Wave 2 RTL unit testing"
key-files:
  created: []
  modified:
    - "AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift"
    - "AppPackage/Sources/ReadingFeature/Support/VisionReaderOrnament.swift"
    - "AppPackage/Sources/ReadingFeature/Support/MacReaderThumbnailStrip.swift"
    - "AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift"
    - "AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift"
    - "AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift"
    - "AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift"
    - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
    - "AppPackage/Sources/ReadingFeature/ReadingView+MacKeyboard.swift"
decisions:
  - "Left AdvancedList.swift unmodified because NarrowedStripRow already places pages via symmetric physical SwiftUI Layout bounds, and pinning .leftToRight directly on LiveTextView's inner content avoids forcing .leftToRight onto vertical-mode translationPresentation popovers or ReaderImageLimitView."
  - "Added ReaderReadout.compact(pages:total:locale:) with default locale: Locale = .current and kept ASCII hyphen/slash output free of Unicode Bidi control characters so existing MacReaderKeyboardTests and VisionReaderKeyboardTests remain compatible while SwiftUI Text views enforce .environment(\\.layoutDirection, .leftToRight)."
  - "Added MacReaderThumbnailItem.badgeText(locale:) alongside existing badgeText property so MacReaderThumbnailTile renders locale-consistent digits without breaking MacReaderKeyboardTests."
metrics:
  completed: "2027-01-02"
---

# Phase 34 Plan 02: Reader RTL, Physical Direction, and Page Indicator Bidi Summary

## One-Liner

Resolved Reader physical-direction double-flips across iOS/iPadOS, macOS, and visionOS (`R1`-`R5`) and standardized locale numeral formatting plus LTR bidi isolation on Reader page indicators (`B2`) while keeping Reader UI chrome mirroring natively.

## Changes Made

### Task 1: Slider, Preview Tray, and Dual-Page Thumbnail Spread Physical Direction (`R1`, `R2`, `R3`)
- **`AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift` (`R1`)**:
  - Pinned `.environment(\.layoutDirection, .leftToRight)` on `LowerPanel`'s slider `HStack` so `isReversed` alone controls endpoint placement, `.rotationEffect(180)`, and `SliderThumb.contains(_:...)` coordinates in both LTR and RTL UI locales.
  - Pinned `.environment(\.layoutDirection, .leftToRight)` on `SliderPreivew`'s `HStack(spacing: previewSpacing)` so reversed preview indices never double-flip in RTL UI.
  - Extracted `ControlPanel.previewPageOrder(current:count:isReversed:)` as an internal static helper for shared reuse and unit testing.
- **`AppPackage/Sources/ReadingFeature/Support/VisionReaderOrnament.swift` (`R2`)**:
  - Updated `VisionSliderPreviewTray` to use `ControlPanel.previewPageOrder(current:count:isReversed:)` and pinned `.environment(\.layoutDirection, .leftToRight)` on its `HStack(spacing: previewSpacing)` so previews match the ornament slider in RTL UI.
  - Passed `@Environment(\.locale)` (`ReadingView.locale`) into `ReaderReadout.compact(pages:total:locale:)` for `visionReadoutText`.
- **`AppPackage/Sources/ReadingFeature/Support/MacReaderThumbnailStrip.swift` (`R3`)**:
  - Pinned `.environment(\.layoutDirection, .leftToRight)` on `MacReaderThumbnailTile`'s inner `HStack(spacing: 2)` iterating `item.visualPages` so pre-swapped dual-page spreads (such as `[3, 2]` in RTL mode) are never double-flipped back to `[2, 3]` by `thumbnailScrollStrip` or RTL UI.
  - Added `.environment(\.layoutDirection, .leftToRight)` to `sliderRow`'s `Text(readoutText)` and added `MacReaderThumbnailItem.badgeText(locale:)` used by `MacReaderThumbnailTile` with `@Environment(\.locale)`.

### Task 2: VoiceOver 3-Finger Swipe Normalization (`R4`) and Live Text Vertical-Mode Hit Alignment (`R5`)
- **`AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift` (`R4`)**:
  - Added `@Environment(\.layoutDirection) private var layoutDirection` to `ReaderPagesAccessibility`.
  - Extracted `ReaderPagesAccessibility.scrollStep(readingDirection:edge:layoutDirection:)` to swap `Edge.leading` and `Edge.trailing` when `layoutDirection == .rightToLeft` before mapping against `ReadingDirection`, keeping physical left/right 3-finger VoiceOver swipes consistent across LTR and RTL UI locales.
- **`AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift` (`R5`)**:
  - Extracted `liveTextContent(translatedPage:)` containing the highlight `Canvas`, translated-page `Canvas`, and hit-target `ForEach` overlay (`.position(x: frame.midX, y: frame.midY)`), and pinned `.environment(\.layoutDirection, .leftToRight)` on that content.
  - Kept `.translationPresentation(...)` (guarded by `#if !os(visionOS)`) outside the `.leftToRight` override with `.environment(\.layoutDirection, uiLayoutDirection)` so system translation popovers stay localized in RTL UI.
- **`AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift` (checked for `R5`)**:
  - Verified `NarrowedStripRow` centers children symmetrically via physical `Layout` bounds and does not depend on `layoutDirection`; left unmodified so vertical-mode `.translationPresentation` popovers and `ReaderImageLimitView` inherit system `layoutDirection`.

### Task 3: Reader Page/Range Readout Numerals & Bidi LTR Isolation (`B2`)
- **`AppPackage/Sources/ReadingFeature/ReadingView+MacKeyboard.swift`**:
  - Added `import Foundation` (`MemberImportVisibility`) and updated `ReaderReadout.compact(pages:total:locale:)` (defaulting `locale: Locale = .current`) to format `first`, `last`, and `total` using `IntegerFormatStyle<Int>.number.grouping(.never).locale(locale)`.
- **`AppPackage/Sources/ReadingFeature/ReadingView.swift`**:
  - Added `@Environment(\.locale) var locale` and updated `readingToolbar()` to pass `ReaderReadout.compact(pages: [max(Int(store.sliderValue), 1)], total: store.gallery.pageCount, locale: locale)` instead of raw string interpolation.
- **`AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift` & `MacReaderChrome.swift`**:
  - Pinned `.environment(\.layoutDirection, .leftToRight)` on the page-indicator `Text(title)` in both `visionBody` and `iosBody` (`ReadingToolbar.swift`) and on `MacReaderTitleCapsule`'s `Text(readoutText)` (`MacReaderChrome.swift`), leaving `galleryTitle` in the inherited `layoutDirection` and keeping semantic `.leading`/`.trailing` insets on `MacReaderTopBar`.

## Verification

- **Fast Lint (`Scripts/lint/fast_check.sh`)**: Passed with exit code 0 (dependency allowlist, SwiftLintPlugins pins, test plans, string catalogs, script tests: 55 + 205 + 52 + 9 + 115 + 485 + 629 tests OK, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **Line-Length & Trailing-Newline Check**: Verified all 9 modified Swift files under `AppPackage/Sources/ReadingFeature/` have `<= 120` characters per line and trailing newlines.
- **Deferred to Mac mini CI / Wave 2**: `public_api_check.py` (requires `--platform`, `--derived-data`, `--output`), `lint_check.py --swiftlint all` (SwiftLint binary not built/fetched in this worktree), cross-platform `xcodebuild` builds (`ios`, `macos`, `visionos`), and `ReadingFeatureTests` (including new Wave 2 RTL tests in Plan `34-05`).
