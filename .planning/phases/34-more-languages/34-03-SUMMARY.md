---
phase: 34-more-languages
plan: "03"
subsystem: ui-localization
tags: [rtl, bidi, typography, dynamic-type, tall-scripts, gallery, macos, visionos, ios]
requires: []
provides:
  - "Dynamic-width RTL-aware 5-star rating calculation via GalleryReducer.ratingValue(locationX:width:layoutDirection:)"
  - "Ligature-safe MacGalleryHeroHeader title (removed .tracking(-0.2)) and localized statsRail formatting (gallery_rating_with_count + SiteFileSize.formatted(locale:))"
  - "Adaptive minHeight and ViewThatFits horizontal scroll fallback in GalleryInspector header and tab strip"
  - "Adaptive NamespaceColumnLayout (72/76..112 pt) and accessibility stacking in TagsSection.TagRow, plus unconditional minHeight in DescriptionSection and MacDownloadFooterButton"
  - "LTR bidi isolation on technical IDs/tokens/URLs in GalleryInfoView and ratio readouts in DownloadBadgeLabel and AccountImageLimitSection, plus locale-formatted counts"
affects:
  - "34-05"
  - "34-06"
tech-stack:
  added: []
  patterns:
    - "GalleryReducer.ratingValue(locationX:width:layoutDirection:) pure static helper for RTL/AX-safe star drag rating"
    - "NamespaceColumnLayout (SwiftUI Layout) preserving 72/76 pt column alignment while expanding up to 112 pt for long localized namespaces"
    - "LocalizedStringResource.galleryRatingWithCount(_:_:) across all 6 shipped locales"
key-files:
  created: []
  modified:
    - "AppPackage/Sources/GalleryFeature/GalleryReducer.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryInspector.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift"
    - "AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift"
    - "AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/GalleryListComponents/DownloadBadgeLabel.swift"
    - "AppPackage/Sources/ImageLimitFeature/Views/AccountImageLimitSection.swift"
decisions:
  - "Changed Action.updateRating and Action.confirmRating from DragGesture.Value to Int computed in the view via GalleryReducer.ratingValue(locationX:width:layoutDirection:), keeping GalleryView.swift call sites compatible without modification and making the actions trivially Equatable/Sendable."
  - "Used ViewThatFits(in: .horizontal) fallback to horizontal ScrollView in GalleryInspector tabStrip instead of .minimumScaleFactor because SwiftLint bans .minimumScaleFactor (no_minimum_scale_factor)."
  - "Placed NamespaceColumnLayout inside #if os(macOS) || os(visionOS) in GalleryView+MacHeroHeader.swift (983 lines) to keep GalleryView+Subviews.swift (990 lines) below SwiftLint's 1000-line file_length limit."
metrics:
  completed: "2027-01-02"
---

# Phase 34 Plan 03: Gallery Detail, Inspector, Archives, Badge, and Image Limit Localization Summary

## One-Liner

Fixed interactive 5-star rating RTL and Dynamic Type math (`U1`), removed ligature-splitting tracking (`U2`), localized `statsRail` (`B3`), added LTR bidi isolation and locale number formatting (`B1`/`B2`), and cleared fixed-height/fixed-width layout seams (`T1`, `T2`, `T4`-Archives, `T6`) across `GalleryFeature`, `GalleryListComponents`, and `ImageLimitFeature`.

## Changes Made

### Task 1: Interactive Rating RTL & Width (`U1`), Ligature-Safe Hero Title (`U2`), and Localized `statsRail` (`B3`)
- **`AppPackage/Sources/GalleryFeature/GalleryReducer.swift`** & **`GalleryReducer+Actions.swift`**: Added `public static func ratingValue(locationX:width:layoutDirection:) -> Int` that guards `width > 0`, mirrors `effectiveX = width - locationX` in `.rightToLeft`, and maps `(effectiveX / width) * 10` clamped to `1...10`. Updated `Action.updateRating(Int)`, `Action.confirmRating(Int)`, and `State.updateRating(_:)` accordingly (`GalleryView.swift` call sites `{ store.send(.updateRating($0)) }` / `{ store.send(.confirmRating($0)) }` already matched `Int` without modification).
- **`AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift`** (`ActionSection`) & **`GalleryView+MacHeroHeader.swift`** (`MacGalleryHeroHeader`): Measured rendered `RatingView` width via `.onGeometryChange(for: CGFloat.self, of: \.size.width)`, read `@Environment(\.layoutDirection)`, and forwarded `GalleryReducer.ratingValue(locationX:width:layoutDirection:)` from `DragGesture(minimumDistance: 0)`.
- **`AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift`** & **`AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings`**: Removed `.tracking(-0.2)` from `titleView`. Added `"gallery_rating_with_count"` across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) and updated `statsRail` to render `Text(.galleryRatingWithCount(ratingText, ratingsLabel))`, locale-formatted `ratingText`, and `galleryDetail.fileSize.formatted(locale: locale)`.

### Task 2: Adaptive Layout Clearance in `GalleryInspector` (`T1`), `TagsSection` (`T2`), `DescriptionSection` (`T6`), and `ArchivesView` (`T4`)
- **`AppPackage/Sources/GalleryFeature/GalleryInspector.swift`**: Replaced fixed `52`/`32`/`28 pt` heights on `inspectorHeader`, `tabStrip`, and `tabButton` with `minHeight` + vertical padding, 2-line centered wrapping with `.allowsTightening(true)` and `.fixedSize(horizontal:vertical:)`, and a `ViewThatFits(in: .horizontal)` fallback to a horizontal `ScrollView` when all 4 localized tab labels exceed the inspector width.
- **`AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift`** & **`GalleryView+MacHeroHeader.swift`**: Replaced the fixed `72`/`76 pt` single-line namespace column in `TagsSection.TagRow` on macOS/visionOS with `NamespaceColumnLayout(minWidth: namespaceColumnWidth, maxWidth: 112)` (preserving baseline alignment and `72`/`76 pt` alignment for short labels while expanding up to `112 pt` with 2-line wrap for long namespaces) and stacked at `dynamicTypeSize.isAccessibilitySize`. Updated `DescriptionSection` to apply `.frame(minHeight: rowHeight)` unconditionally, lifted single-line caps on `DescScrollItem.value` and `DescScrollRatingItem` titles, and formatted `favoritedCount` and `pageCount` via `.formatted(.number.locale(locale))`.
- **`AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift`**: Replaced fixed `.frame(height: 30)` on `MacDownloadFooterButton` with `.padding(.vertical, 6)`, `.padding(.horizontal, 12)`, `.frame(maxWidth: .infinity, minHeight: 30)`, `.multilineTextAlignment(.center)`, and `.fixedSize(horizontal: false, vertical: true)`.

### Task 3: Bidi Isolation & Locale Numeral Consistency (`B1`/`B2`)
- **`AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift`**: Added `isolatesLTR` to `Info` (enabled on `metadataId`, `metadataToken`, and all 5 `linkInfos` URLs) and applied `.environment(\.layoutDirection, effectiveLayoutDirection(for: info))` when `info.value != nil`, keeping `"None"` localized and outer row leading/trailing alignment natural. Formatted `pageCount`, `favoritedCount`, `ratingCount`, `rating`, `userRating`, and `torrentCount` using `.formatted(.number.locale(locale)...)`.
- **`AppPackage/Sources/GalleryListComponents/DownloadBadgeLabel.swift`**: Applied `.environment(\.layoutDirection, .leftToRight)` to `Text(progressText)` so `"completed / total"` ratio order stays intact in RTL UI without mirroring the outer icon/label `HStack`.
- **`AppPackage/Sources/ImageLimitFeature/Views/AccountImageLimitSection.swift`**: Applied `.environment(\.layoutDirection, .leftToRight)` to `usageNumbersText(used:limit:)` so `"used / limit"` does not visually swap in RTL UI.

## Verification

- **String Catalog Check (`python3 Scripts/catalog/check_catalogs.py`)**: Passed (`0 problems in 27 catalogs, 1423 keys`).
- **Catalog Unit Tests (`python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'`)**: Passed (`Ran 55 tests in 0.230s - OK`).
- **Fast Lint (`Scripts/lint/fast_check.sh --no-tests`)**: Passed (repo allowlist, catalog check, lint suppression check, Ruff, ShellCheck, shfmt, actionlint all exited 0).
- **Line-length & Static Rule Checks**: Verified all 9 modified Swift files have `<= 120` chars per line, `< 1000` lines per file (`GalleryView+Subviews.swift` = 990, `GalleryView+MacHeroHeader.swift` = 983), and zero banned patterns (`// swiftlint:disable`, `.minimumScaleFactor`, `GeometryReader`, `try?`, `.onAppear`/`.onDisappear`/`.task`, UIKit/AppKit imports).
- **Deferred to Mac mini CI / Wave 2**: Full `SwiftLint` binary check (`lint_check.py --swiftlint all`, binary not yet built/fetched in this worktree), `public_api_check.py` (requires `--derived-data` build output), `xcodebuild` builds (`ios`, `macos`, `visionos`), and test suites (`GalleryFeatureTests`, `GalleryListComponentsTests`, `ImageLimitFeatureTests`, `HostedViewTests`) skipped locally per policy.
