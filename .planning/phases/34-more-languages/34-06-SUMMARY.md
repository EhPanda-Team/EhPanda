---
phase: 34-more-languages
plan: "06"
subsystem: localization
tags: [xcstrings, cldr-plurals, knownRegions, rtl, bidi, dynamic-type, catalog-text, cross-platform]
requires:
  - "34-01"
  - "34-02"
  - "34-03"
  - "34-04"
  - "34-05"
provides:
  - "All 41 reviewed native language packs ingested across all 27 .xcstrings catalogs (47 total shipped languages)"
  - "EhPanda.xcodeproj/project.pbxproj knownRegions expanded to Base plus all 47 shipped locales"
  - "Default 47-locale check_catalogs.py gate active (0 problems in 27 catalogs, 1,423 keys across 7 CLDR plural groups)"
  - "CatalogTextTests updated for 47 shipped locales, 3 RTL locales (ar, he, ur), and all-47 LastResort glyph check"
  - "Full cross-platform verification across iOS 27.3, iPadOS, macOS, and visionOS plus LOCALE-07 and LOCALE-08 sign-off"
affects: []
tech-stack:
  added: []
  patterns:
    - "Single-source knownRegions gating in EhPanda.xcodeproj/project.pbxproj driving check_catalogs.py and built .lproj bundle emission"
    - "47-locale CoreText measurement and CatalogText.summary() live widest/tallest/RTL ranking without multiplying the 6-locale pixel baseline"
key-files:
  created:
    - ".planning/phases/34-more-languages/34-06-SUMMARY.md"
  modified:
    - "EhPanda.xcodeproj/project.pbxproj"
    - "App/InfoPlist.xcstrings"
    - "AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/AppFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/AppModels/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/CookieClient/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/DateSeekFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/FavoritesFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/FeedbackFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/FiltersFeature/Resources/Constant.xcstrings"
    - "AppPackage/Sources/FiltersFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/GalleryFeature/Resources/Constant.xcstrings"
    - "AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/GalleryListComponents/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/HomeFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/LiveTextTranslation/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/MyTagEditor/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/ReadingSettingFeature/Resources/Constant.xcstrings"
    - "AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/Resources/Resources/Constant.xcstrings"
    - "AppPackage/Sources/Resources/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/SettingFeature/Resources/Constant.xcstrings"
    - "AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Tests/CatalogTextTests/CatalogTextTests.swift"
    - ".planning/phases/34-more-languages/34-VALIDATION.md"
decisions:
  - "Kept AppPackage/Package.swift defaultLocalization at \"en\" while expanding EhPanda.xcodeproj/project.pbxproj knownRegions to Base plus all 47 shipped locales."
  - "Kept SnapshotMatrix.xctestplan at the 6-locale pixel baseline and verified all 47 locales through CatalogTextTests plus live LOCALE-08 stress renders instead of multiplying pixel baselines by 47."
metrics:
  completed: "2027-01-02"
---

# Phase 34 Plan 06: 47-Language Ingestion, Catalog Gate Activation, and Cross-Platform Verification Summary

## One-Liner

Ingested all 41 reviewed native language packs across all 27 `.xcstrings` catalogs, activated the 47-locale `knownRegions` gate, updated `CatalogTextTests` for 47 locales and 3 RTL picks (`ar`, `he`, `ur`), and verified green builds, tests, `LOCALE-07` bundle reachability, and `LOCALE-08` visual stress renders across iOS, iPadOS, macOS, and visionOS.

## Changes Made

### Task 1: 41-Language Ingestion Across 27 `.xcstrings` Catalogs (`5b19a5a6e`)
- Validated and imported all 41 reviewed native JSON packs (`ar, bg, bn, ca, cs, da, el, es, fi, fr, gu, he, hi, hr, hu, id, it, kk, kn, lt, ml, mr, ms, nb, nl, or, pa, pl, pt-BR, ro, ru, sk, sl, sv, ta, te, th, tr, uk, ur, vi`) via `Scripts/catalog/catalog_strings_io.py import --clone-non-translated`:
  - `56,211` localized entries imported across `1,371` translatable keys, plus `2,132` `shouldTranslate: false` entries cloned across `52` keys (`1,423` total keys across `27` catalogs).
- Verified plural categories across all 7 Xcode 27.3 CLDR plural groups (`ar` 6 forms; `he` and `sl` 4 forms; `ru`, `uk`, `pl`, `cs`, `sk`, `lt` 4 forms; `hr`, `ro` 3 forms; `id`, `ms`, `th`, `vi` `other` only), verified `pa` uses Gurmukhi (`U+0A00`-`U+0A7F`) with zero Arabic/Shahmukhi characters, verified `App/InfoPlist.xcstrings` (`CFBundleName` = `"EhPanda"` and translated `NSPhotoLibraryAddUsageDescription` in all 47 locales), and verified zero em dashes (`U+2014`).

### Task 2: `knownRegions` Expansion & `CatalogTextTests` Update (`5b19a5a6e`, plus Wave 2 test fix `9157a7084` & CI follow-up `745269782`)
- Expanded `EhPanda.xcodeproj/project.pbxproj` `knownRegions` to `Base` plus all 47 shipped locales (`"pt-BR"`, `"zh-Hans"`, `"zh-Hant"` quoted), keeping `AppPackage/Package.swift` `defaultLocalization: "en"`.
- Updated `AppPackage/Tests/CatalogTextTests/CatalogTextTests.swift`:
  - `measuresOnePlainKeyInEveryShippedLocale`: asserted all 47 expected shipped locales (`en` first).
  - `aKeyOrLocaleTheCatalogsLackHasNoVariants`: replaced `"fr"` (now shipped) with unshipped sentinel `"xx"`.
  - `everyNonSpokenKeyMeasuresInEveryLocaleWithNoLastResortGlyph`: asserted `metrics.width > 0` and `!metrics.usesLastResort` across all 47 locales at both `.large` and `.accessibility5`.
  - Replaced `noShippedLocaleIsRightToLeftToday` with `shippedRightToLeftLocalesAreArabicHebrewAndUrdu`: asserted `ranking.rightToLeft == ["ar", "he", "ur"]` and non-nil `picks.rtl` in `["ar", "he", "ur"]` across all keys and both sizes.
  - `theSummaryCountsAreIntegersThatSumToTheKeyCount`: asserted `locales.count == 47`, `perKind["rtl"]` sums to `keys.count`, and `sample["rtl"]` is a string in `["ar", "he", "ur"]`.
- Fixed Wave 2 test isolation and assertions (`9157a7084`, `745269782`) so `RTLAndTallScriptLayoutTests` and `GalleryRTLAndLayoutTests` run cleanly on both iOS and macOS.

## Verification

### Automated Gates & Cross-Platform Builds / Tests
- **SwiftLint (`python3 Scripts/lint/lint_check.py --swiftlint all`)**: `0` issues across `304` files.
- **Default 47-Locale String Catalog Gate (`/usr/bin/python3 Scripts/catalog/check_catalogs.py`)**: `0 problems in 27 catalogs, 1423 keys` (`1,371` translatable + `52` `shouldTranslate: false`, all 7 Xcode 27.3 CLDR plural groups).
- **Fast Lint (`Scripts/lint/fast_check.sh`)**: `1,550` script tests OK (55 + 205 + 52 + 9 + 115 + 485 + 629), cookie logging audit passed, lint suppression check passed, Ruff, ShellCheck, shfmt, and actionlint passed.
- **Public API Guard (`Scripts/lint/public_api_check.py`)**: `0` UIKit leaks.
- **Built Bundle `LOCALE-07` Check**: Built `EhPanda.app` contains `47` `.lproj` localizations; live iOS 27.3 (Build `24C64`) Simulator probe confirmed `47/47` selectable and `0` unreachable (`kk-Cyrl -> kk`, `pt-BR -> pt-BR`, `nb/no -> nb`, `pa -> pa` Gurmukhi LTR).
- **`CatalogTextTests` (iOS 27.3 Simulator)**: PASSED across all 47 locales with `0` `LastResort` glyphs at `.large` and `.accessibility5`. Live `CatalogText.summary()` picks:
  - `.large`: widest `ml` (190), tallest `bn` (1,196), RTL `ar` (688) / `he` (597) / `ur` (138).
  - `.accessibility5`: widest `ml` (226), tallest `bn` (1,261), RTL `he` (694) / `ar` (569) / `ur` (160).
- **`RTLAndTallScriptLayoutTests` (`745269782`, iOS 27.3 Simulator)**: `10/10` PASSED (`** TEST SUCCEEDED **`, `21.68s`) covering `ar`, `he`, `ur`, `de`, `ru`, `el`, `ml`, `th` at `.large` and `.accessibility5`.
- **Cross-Platform Test Plans (`ios-uitests-bft` / `UITests`, `macos-tests` / `FeatureTests-macOS`, `visionos-bft` / `FeatureTests-visionOS`)**: ALL PASSED (`** TEST SUCCEEDED **`).

### `LOCALE-08` Visual Stress Inspection
- Inspected on iPhone Air iOS 27.3: verified baseline `en-large` Light and `de-accessibility5` Dark Account/Image Limit captures plus live full-app renders in `ar`, `he`, `ur`, `ml`, `bn`, `th` at `.large` Light and `ar`, `ur`, `ml`, `bn` at `.accessibility5` Dark.
- Confirmed zero text clipping, accurate RTL mirroring of navigation/tab chrome and cards, clean Nastaliq/Indic/Thai ascender/descender clearance, and zero 47x pixel-baseline multiplication.
