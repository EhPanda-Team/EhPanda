# Phase 34: More Languages - Research

**Researched:** 2027-01-02
**Milestone:** New Platforms & Requested Features
**Requirements:** `LOCALE-01` through `LOCALE-09`
**Code HEAD:** `efc463b53` (`develop`)

---

## 1. LOCALE-07: iOS Selectability Pre-check (Gates Translation)

### 1.1 Inspection of Installed iOS 27.3 Simulator Runtime & Host Frameworks

Read-only inspection of the mounted iOS 27.3 Simulator runtime (`iOS 27.3 (24C64)`) and macOS host `IntlPreferences.framework` / `Foundation`:

1. **iOS 27.3 Runtime Localization Bundles (`RuntimeRoot`):**
   - `System/Library/PrivateFrameworks/IntlPreferences.framework/*.lproj` (53 bundles):
     `ar, bg, bn, ca, cs, da, de, el, en, en_AU, en_GB, es, es_419, fi, fr, fr_CA, gu, he, hi, hr, hu, id, it, ja, kk, kn, ko, lt, ml, mr, ms, nl, no, or, pa, pl, pt_BR, pt_PT, ro, ru, sk, sl, sv, ta, te, th, tr, uk, ur, vi, zh_CN, zh_HK, zh_TW`
   - `System/Library/Frameworks/CoreFoundation.framework/*.lproj` (56 bundles): same 47 base UI languages (`no` for Norwegian, `pt_BR` for Brazilian Portuguese, `zh_CN`/`zh_HK`/`zh_TW` for Chinese) plus `en_CA`, `en_IN`, `en_PH`.
   - `System/Library/PrivateFrameworks/UIKitCore.framework/*.lproj` (56 bundles): exact same 56 bundles.
   - `Applications/Preferences.app/*.lproj` (57 bundles): exact same set plus `es_US`.
   - `System/Library/PrivateFrameworks/IntlPreferences.framework/RenderableUILanguages.plist`: contains all 47 codes in `LOCALE-01` (460 entries total, including `fa`).
   - `fa` (Persian) is in `RenderableUILanguages.plist` (`IntlUtility.stdLanguageIDs`) and `Locale.availableIdentifiers`, **but has zero `.lproj` bundles** in `CoreFoundation.framework`, `UIKitCore.framework`, `IntlPreferences.framework`, and `Preferences.app` - confirming why iOS does not run in Persian and why `fa` was declined.
   - Contrast with macOS: host `IntlUtility.baseSystemLanguages` has 34 languages (`IPLanguageListManager.systemLanguages` has 44 entries including regional variants), omitting `bg, bn, gu, kk, kn, lt, ml, mr, or, pa, ta, te, ur` from macOS system UI languages (though `lt` and `sl` are in macOS's 34; the 12 omitted from macOS system UI are `bg, bn, gu, kk, kn, ml, mr, or, pa, ta, te, ur`). On **iOS 27.3**, all 12 of those plus `lt` and `sl` are full iOS system UI languages with `.lproj` bundles in `CoreFoundation`, `UIKitCore`, `IntlPreferences`, and `Preferences.app`.

2. **Exact Mapping Check Across All 41 New Locales (plus 6 Shipped):**
   - `Locale.availableIdentifiers` (1,072 entries) and `Locale.LanguageCode.isoLanguageCodes`: all 47 codes resolve cleanly.
   - `Bundle.preferredLocalizations(from: shipped47, forPreferences: [pref])` verification:
     - `no`, `nb`, `nb-NO`, `nn` -> `["nb"]`
     - `pt`, `pt-PT`, `pt-BR` -> `["pt-BR"]`
     - `iw`, `he` -> `["he"]`
     - `in`, `id` -> `["id"]`
     - `ur-PK`, `ur-IN` -> `["ur"]`
     - `pa-Guru` -> `["pa"]`, whereas `pa-Arab` -> `["en"]`
     - `zh-CN` -> `["zh-Hans"]`, `zh-TW` / `zh-HK` -> `["zh-Hant"]`
     - `es-419` / `es-MX` -> `["es"]`, `fr-CA` -> `["fr"]`, `ar-SA` -> `["ar"]`
   - **Flagged Canonical Code / Script Notes (no blocker found, verify in Mac mini probe):**
     1. **`nb` vs `no`:** Apple frameworks use `no.lproj` internally on iOS, while `RenderableUILanguages.plist`, `IntlUtility.baseSystemLanguages`, `IPLanguageListManager.systemLanguages`, and Xcode `.xcstrings` / `knownRegions` use `"nb"` (Norwegian Bokmal). `Bundle.preferredLocalizations` resolves both `no` and `nb` to `"nb"`. Confirm in Settings -> Apps -> EhPanda -> Language on iOS 27.3 Simulator that `nb` in `knownRegions` appears as Norwegian Bokmal (`Norsk bokmal`).
     2. **`pt-BR`:** Matches `IPLanguageListManager.systemLanguages` (`"pt-BR"`) and `pt_BR.lproj`. Confirm in the per-app Language picker that `pt-BR` appears as Portuguese (Brazil) and matches `pt` / `pt-PT` devices cleanly via `Bundle.preferredLocalizations`.
     3. **`pa` (Punjabi):** Resolves to `pa` (`script=Guru`, Gurmukhi, **LTR**). Note `pa-Aran` (Shahmukhi, RTL) is a distinct script in `RenderableUILanguages.plist` and falls back to `"en"` if only `pa` is shipped. Translators must produce **Gurmukhi (`pa`)** text.
     4. **`or` (Odia), `kk` (Kazakh), `kn` (Kannada), `ml` (Malayalam), `mr` (Marathi), `gu` (Gujarati), `ta` (Tamil), `te` (Telugu), `ur` (Urdu), `bn` (Bengali), `lt` (Lithuanian), `sl` (Slovenian):** All 12 have `.lproj` directories in iOS 27.3 `CoreFoundation.framework`, `UIKitCore.framework`, `IntlPreferences.framework`, and `Preferences.app`. None appears missing from iOS 27.3, though Settings per-app Language picker visibility must be proved by a live iOS 27.3 Simulator probe before translation begins (`LOCALE-07`).

3. **RTL Character Direction Check (`Locale.Language(identifier:).characterDirection`):**
   - Exactly **3** of the 47 locales are `.rightToLeft`: **`ar`** (`Arab`), **`he`** (`Hebr`), **`ur`** (`Aran`).
   - All other 44 locales are `.leftToRight`.

### 1.2 Minimal Mac Mini Simulator Probe for 100% LOCALE-07 Proof

Before starting translation of the 41 new locales, run one fast probe on the Mac mini against a booted iOS 27.3 Simulator:
1. Create a temporary scratch branch (or temporary `knownRegions` + dummy `.lproj` / stubbed `CFBundleName` in `App/InfoPlist.xcstrings` for all 47 locales) and build/install `EhPanda` onto an iOS 27.3 Simulator.
2. Probe via `Settings` UI (`xcrun simctl launch <UDID> com.apple.Preferences` -> Apps -> EhPanda -> Language, or XCUITest reading `IPLanguageListManager` / Settings cells, or `Bundle.main.localizations` + `Settings -> Apps -> EhPanda -> Language` screenshot/element list) to confirm all **47** languages appear as selectable entries (especially `nb`, `pt-BR`, `or`, `kk`, `kn`, `ml`, `mr`, `gu`, `pa`, `ta`, `te`, `ur`, `bn`, `lt`, `sl`).
3. If any locale is absent from Settings -> Apps -> EhPanda -> Language (or fails to launch EhPanda in that language when selected), halt translation for that locale and escalate for an owner decision per `LOCALE-07`.

---

## 2. LOCALE-01 / LOCALE-02 / LOCALE-03: String Inventory & CLDR Plural Rules

### 2.1 Exact `.xcstrings` Catalog Inventory (`HEAD` = `efc463b53`)

Total across repository: **27 catalogs**, **1,422 keys** (**1,370 translatable**, **52 `shouldTranslate: false`**), **6 top-level plural keys**, **73 keys with `%#@variable@` substitutions** (**96 substitution slots**: 38 with `one`/`other`, 58 `other`-only).

Shipped locales today (6): `de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`.
Target locales (47): 6 shipped + 41 new = `66,834` total localization entries (`1,422 * 47`).

| Catalog Path | Total | Translatable | `shouldTranslate: false` | Top-Level Plural | Keys w/ Substitutions (Plural Slots >1) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `App/InfoPlist.xcstrings` | 2 | 1 | 1 | 0 | 0 (0) |
| `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings` | 23 | 23 | 0 | 0 | 2 (1) |
| `AppPackage/Sources/AppFeature/Resources/Localizable.xcstrings` | 21 | 21 | 0 | 0 | 0 (0) |
| `AppPackage/Sources/AppModels/Resources/Localizable.xcstrings` | 488 | 488 | 0 | 0 | 1 (0) |
| `AppPackage/Sources/CookieClient/Resources/Localizable.xcstrings` | 3 | 3 | 0 | 0 | 0 (0) |
| `AppPackage/Sources/DateSeekFeature/Resources/Localizable.xcstrings` | 8 | 8 | 0 | 0 | 0 (0) |
| `AppPackage/Sources/DownloadsFeature/Resources/Localizable.xcstrings` | 36 | 36 | 0 | 0 | 11 (8) |
| `AppPackage/Sources/FavoritesFeature/Resources/Localizable.xcstrings` | 3 | 3 | 0 | 0 | 0 (0) |
| `AppPackage/Sources/FeedbackFeature/Resources/Localizable.xcstrings` | 30 | 30 | 0 | 0 | 1 (1) |
| `AppPackage/Sources/FiltersFeature/Resources/Constant.xcstrings` | 1 | 0 | 1 | 0 | 0 (0) |
| `AppPackage/Sources/FiltersFeature/Resources/Localizable.xcstrings` | 17 | 17 | 0 | 0 | 0 (0) |
| `AppPackage/Sources/GalleryFeature/Resources/Constant.xcstrings` | 3 | 0 | 3 | 0 | 0 (0) |
| `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings` | 180 | 180 | 0 | 0 | 20 (8) |
| `AppPackage/Sources/GalleryListComponents/Resources/Localizable.xcstrings` | 11 | 11 | 0 | 0 | 4 (0) |
| `AppPackage/Sources/HomeFeature/Resources/Localizable.xcstrings` | 29 | 29 | 0 | 0 | 2 (1) |
| `AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings` | 29 | 29 | 0 | 0 | 4 (4) |
| `AppPackage/Sources/LiveTextTranslation/Resources/Localizable.xcstrings` | 3 | 3 | 0 | 0 | 0 (0) |
| `AppPackage/Sources/MyTagEditor/Resources/Localizable.xcstrings` | 18 | 16 | 2 | 0 | 0 (0) |
| `AppPackage/Sources/QuickSearchFeature/Resources/Localizable.xcstrings` | 13 | 13 | 0 | 0 | 2 (1) |
| `AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings` | 36 | 36 | 0 | 0 | 12 (0) |
| `AppPackage/Sources/ReadingSettingFeature/Resources/Constant.xcstrings` | 2 | 0 | 2 | 0 | 1 (0) |
| `AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings` | 23 | 23 | 0 | 0 | 1 (0) |
| `AppPackage/Sources/Resources/Resources/Constant.xcstrings` | 2 | 0 | 2 | 0 | 0 (0) |
| `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | 129 | 129 | 0 | 6 | 5 (5) |
| `AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings` | 32 | 32 | 0 | 0 | 1 (1) |
| `AppPackage/Sources/SettingFeature/Resources/Constant.xcstrings` | 41 | 0 | 41 | 0 | 0 (0) |
| `AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings` | 239 | 239 | 0 | 0 | 6 (5) |
| **Total (27 catalogs)** | **1,422** | **1,370** | **52** | **6** | **73 (35 keys / 38 slots)** |

Notes on key groups:
- **6 top-level plural keys** (all in `AppPackage/Sources/Resources/Resources/Localizable.xcstrings`, using bare `%lld` wrapped by hand in `ResourceStringSymbols.swift`): `days`, `hours`, `minutes`, `pages`, `seconds`, `stars`.
- **9 substitution slots where `en` currently has `['one', 'other']` with identical `en` values**:
  - `GalleryFeature`: `gallery_favorited_stat` (`count`: `'%arg favorited'`)
  - `ImageLimitFeature`: `image_limit.usage_numbers` (`used`: `'%arg'`, `limit`: `'%arg'`), `image_limit.accessibility_progress` (`used`: `'%arg'`, `limit`: `'%arg'`), `image_limit.reset.confirm_message` (`cost`: `'%arg'`), `image_limit.unlock.confirm_message` (`cost`: `'%arg'`)
  - `Resources`: `selection.count` (`count`: `'%arg Selected'`)
  - `SearchFeature`: `image_search_uploading_progress_accessibility` (`percent`: `'%arg'`)
  For languages where `used` / `limit` or `cost` never inflects inside the isolated substitution (e.g. `image_limit.usage_numbers`), either populate all CLDR plural categories with `%arg` or simplify non-inflecting numeric slots (`used`/`limit`) to `other`-only in `en` before bulk generation; conversely, `selection.count`, `gallery_favorited_stat`, `image_limit.reset/unlock.confirm_message` (if `"%#@cost@ Gallery Points"` needs case/plural agreement in Slavic/Arabic), and `image_search_uploading_progress_accessibility` genuinely benefit from plural categories in inflected languages.
- **`App/InfoPlist.xcstrings`** holds 2 keys: `CFBundleName` (`shouldTranslate: false`, `"EhPanda"`) and `NSPhotoLibraryAddUsageDescription` (translatable). `CFBundleDisplayName` is configured via `Config/Flavor.xcconfig` (`$(EHPANDA_DISPLAY_NAME)`), and `ShareExtension/` has no `.xcstrings`.

### 2.2 Xcode 27.3 Authoritative CLDR Plural Categories (`variationConfigFile.plist`)

Extracted directly from Xcode 27.3 (`XCStringsParser.framework/Versions/A/Resources/variationConfigFile.plist` -> `PluralRule.ComplementedPluralKeys`):

| Plural Category Set | Locales (Count = 47) |
| --- | --- |
| `['other']` (8) | `id, ja, ko, ms, th, vi, zh-Hans, zh-Hant` |
| `['one', 'other']` (28) | `bg, bn, ca, da, de, el, en, es, fi, fr, gu, hi, hu, it, kk, kn, ml, mr, nb, nl, or, pa, pt-BR, sv, ta, te, tr, ur` |
| `['one', 'few', 'other']` (2) | `hr, ro` |
| `['one', 'few', 'many', 'other']` (6) | `cs, lt, pl, ru, sk, uk` |
| `['one', 'two', 'few', 'other']` (1) | `sl` |
| `['one', 'two', 'many', 'other']` (1) | `he` |
| `['zero', 'one', 'two', 'few', 'many', 'other']` (1) | `ar` |

**Important Xcode 27.3 vs raw ICU (`uplrules_getKeywords`) delta:**
- Raw ICU `uplrules` includes `many` for Romance languages (`ca, es, fr, it, pt-BR` for `1_000_000`) and omits `many` for `he`.
- **Xcode 27.3's own `XCStringsParser` `ComplementedPluralKeys`** uses `['one', 'other']` for `ca, es, fr, it, pt-BR` and `['one', 'two', 'many', 'other']` for `he`. `LOCALE-03` explicitly specifies *"CLDR categories for the Xcode version in use"*, so `check_catalogs.py` must enforce Xcode 27.3's `ComplementedPluralKeys` table above!

### 2.3 Required Changes to `Scripts/catalog/check_catalogs.py` & `test_check_catalogs.py`

Current state (`Scripts/catalog/check_catalogs.py`):
- Reads `shipped_locales` dynamically from `knownRegions` in `EhPanda.xcodeproj/project.pbxproj` minus `Base`.
- Currently passes on `HEAD` with Homebrew Python 3.15 (`0 problems in 27 catalogs, 1422 keys`), **but crashes on `/usr/bin/python3` (3.9.6)** at line 270 (`held <= other` on `collections.Counter`, which requires Python 3.10+). Fix to `all(held[k] <= other[k] for k in held)`.
- Currently `category_problems()` only checks:
  - `'other'` present,
  - `OTHER_ONLY_LOCALES = ('ja', 'ko', 'zh-Hans', 'zh-Hant')` have only `'other'`,
  - `en` and `de` have identical category sets.
- **Required Phase 34 upgrade:**
  1. Replace the 2-locale `en == de` + 4-locale `OTHER_ONLY_LOCALES` check with a complete `EXPECTED_PLURAL_CATEGORIES` map for all 47 shipped locales matching Xcode 27.3 `ComplementedPluralKeys`.
  2. When a scope in `en` has plural variations (`set(en_scope.forms) != {'other'}`), require every locale `L` in `shipped_locales` to have **exact equality** `set(scope.forms) == EXPECTED_PLURAL_CATEGORIES[L]`.
  3. When a scope in `en` is `{'other'}` only (non-plural numeric slot like `"Preview page %arg"`), require `set(scope.forms) == {'other'}` (or if a locale intentionally pluralizes it, require `set(scope.forms) == EXPECTED_PLURAL_CATEGORIES[L]`, and reject any unknown/unexpected categories outside `EXPECTED_PLURAL_CATEGORIES[L]`).
  4. Update `Scripts/catalog/test_check_catalogs.py` with fixtures covering `ar` (6 forms), `he`, `sl`, `ru/pl/uk/cs/sk/lt`, `hr/ro`, `id/ms/th/vi`, and negative tests for missing `few`/`many`/`two`/`zero` or extraneous `one` in `vi`/`th`/`id`/`ms`.

### 2.4 Every Place the 6 Shipped Languages Are Listed or Hardcoded

1. **Project & Package metadata:**
   - `EhPanda.xcodeproj/project.pbxproj` (`knownRegions` at line 563: currently `en, Base, ja, "zh-Hans", ko, de, "zh-Hant"` -> add all 41 new locale codes, quoting hyphenated `"pt-BR"`).
   - `AppPackage/Package.swift` line 1585: `defaultLocalization: "en"` (keep `"en"`).
2. **In-app Language display & System Settings navigation:**
   - There is **no** in-app language picker; `GeneralSettingView.swift:37-40` shows the current language name and `GeneralSettingReducer.swift:173-174` calls `applicationClient.openSettings()` (system per-app Language on iOS/iPadOS/macOS/visionOS).
   - **Seam in `GeneralSettingView.swift:38`:**
     `Locale.current.language.languageCode.map(\.identifier).flatMap(Locale.current.localizedString(forLanguageCode:))`
     Using `.languageCode` strips script/region (`zh-Hans`, `zh-Hant`, `pt-BR`), showing generic `"Chinese"`/`"Portuguese"` instead of Simplified/Traditional Chinese or Portuguese (Brazil). Using `Bundle.main.preferredLocalizations.first.flatMap(Locale.current.localizedString(forIdentifier:))` resolves the full selected app locale identifier accurately.
3. **Language-code switches in app code:**
   - `AppPackage/Sources/AppComponents/TitleWidowGuard.swift:18,49-54`: `ResolvedAppLanguage.code` extracts `languageCode?.identifier`; `guarded` skips `["ja", "zh"]`. Note Thai (`th`) does not separate words with spaces (spaces separate clauses), so `TitleWidowGuard` joining around a space in Thai could bind across clauses; consider adding `"th"` (and check `km`/`lo` if ever added) if Thai titles look uneven.
   - `AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift:384-391`: `introSeparator(languageCode:)` uses `""` for `"ja", "zh"` and `" "` for all others (all 41 new languages including `th`, `ar`, `he`, `ur` use `" "` between sentences).
   - `AppPackage/Sources/AppModels/Models/TagTranslation.swift` / `TranslatableLanguage`: tag-translation database languages (`zh-Hans`, `zh-Hant`, `ja`, etc.) are separate from app UI locales and should NOT be expanded to 47 unless a translation repo exists.
4. **Test, Visual & CI Scripts (for `LOCALE-08`):**
   - `Scripts/catalog/check_catalogs.py` (reads `knownRegions` dynamically).
   - `Scripts/visual/contracts.py:11`, `Scripts/visual/snapshot_matrix.py:23`, `Scripts/visual/snapshot_precheck.py:58`, `Scripts/visual/run-regression.py:24` (`LOCALES` / `LANGUAGES`).
   - `AppPackage/Tests/SnapshotMatrix.xctestplan`.
   - `EhPandaUITests/Support/LocalizedLaunch.swift` (`Language` enum) and `EhPandaUITests/Support/CaptureLauncher.swift` (`CaptureCoordinate.Locale` - marketing captures, keep as 6 unless website expands).
   - `AppPackage/Tests/VisualSnapshotTests/RenderedContentInspectionTests.swift` (uses `"Other"` labels in 6 locales).
   - `actions-tool/release_notes.py`, `.github/workflows/deploy.yml:482` (Telegram/release-notes channels - out of scope for app UI locales).

---

## 3. LOCALE-04 / LOCALE-05 / LOCALE-06 / LOCALE-09: RTL & Longest-Text Seam Audit (iOS, macOS, visionOS)

A complete read-only audit of SwiftUI views across iOS, iPadOS, macOS, and visionOS (covering RTL mirroring in `ar, he, ur`, tall scripts `ur, ar, th, ml, ta, bn, hi, mr, kn, te, gu, or, pa`, and long-text European strings `de, el, ru, fi, vi, uk, pl, hu` from `xSmall` through `AX5`) identified **18 concrete defects across 5 severity tiers** plus verified-safe seams.

### 3.1 Critical Reader Controls vs. Physical Reading Direction (`R1`-`R5`)

**Core Contract:** In the Reader, **UI chrome** (navigation bars, dismiss button placement, toolbar order, settings sheets/popovers, alerts, and confirmation dialogs) mirrors with system `layoutDirection`. **Physical reading geometry** (page progression, dual-page spread order, horizontal scrubber direction, preview thumbnail progression, tap zones, keyboard arrows, swipe-to-close edges, and Live Text canvas hit boxes) must obey `ReadingDirection` (`leftToRight`, `rightToLeft`, or `vertical`) strictly and never compound with system `layoutDirection`.

| # | Severity | Surface | File & Location | Verified Defect | Required Fix |
| --- | --- | --- | --- | --- | --- |
| **R1** | Critical | iOS, iPadOS | `ReadingFeature/Support/ControlPanel.swift` (`LowerPanel`, `SliderThumb`, `SliderPreivew`, lines 85, 170-295, 320-347) | `LowerPanel` inherits system `layoutDirection` (`ar`/`he`/`ur` = `.rightToLeft`) AND swaps endpoints + applies `.rotationEffect(.degrees(180))` when `isReversed` is true. In RTL UI: (a) manga `rightToLeft` double-flips back to physical LTR; (b) Western `leftToRight` flips to physical RTL; (c) `SliderPreivew` reverses `previewsIndices` inside an RTL `HStack`, double-flipping previews; (d) `SliderThumb.contains` assumes physical LTR `touch.location.x`. | Pin `.environment(\.layoutDirection, .leftToRight)` on `LowerPanel`'s slider `HStack` and `SliderPreivew`'s `HStack` (so `isReversed` alone drives physical reversal and `SliderThumb.contains` matches physical coordinates), OR keep ascending bounds without `.rotationEffect(180)` and set `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)`. |
| **R2** | Critical | visionOS | `ReadingFeature/Support/VisionReaderOrnament.swift` (`VisionSliderPreviewTray`, lines 40-165) | The slider `HStack` sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)`, but sibling `VisionSliderPreviewTray` stays outside that override while still reversing `previewsIndices` when `isReversed` is true, double-flipping previews opposite to the slider in RTL UI. | Add `.environment(\.layoutDirection, .leftToRight)` on `VisionSliderPreviewTray`'s `HStack` (or keep `previewsIndices` ascending and apply `isReversed ? .rightToLeft : .leftToRight`). |
| **R3** | Critical | macOS | `ReadingFeature/Support/MacReaderThumbnailStrip.swift` (`MacReaderThumbnailTile`, lines 237, 397) | `thumbnailScrollStrip` sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)`. Inside each `MacReaderThumbnailTile`, `HStack(spacing: 2)` renders `item.visualPages`, which already arrives pre-swapped from `imageContainerConfigs` (`[3, 2]` for RTL spreads). Under `isReversed == true`, the tile `HStack` double-flips dual-page spreads back to `[2, 3]` (even in English). | Add `.environment(\.layoutDirection, .leftToRight)` to the `HStack(spacing: 2)` of `item.visualPages` inside `MacReaderThumbnailTile` (matching `HorizontalPager` line 880). |
| **R4** | High | All | `ReadingFeature/Support/ReaderPagesAccessibility.swift` (`scroll(toward:)`, lines 148-154) | Maps `(.leftToRight, .trailing)` and `(.rightToLeft, .leading)` to `+1` (`Edge.leading`/`.trailing` flip with system `layoutDirection`). In RTL locales, 3-finger VoiceOver horizontal scroll gestures can invert page-turn direction. | Inspect `@Environment(\.layoutDirection)` (or normalize physical swipe direction) so physical left swipe advances in LTR and retreats in RTL regardless of UI language; verify on iOS 27.3 Simulator/device with VoiceOver in Arabic. |
| **R5** | High | iOS, iPadOS, macOS | `ReadingFeature/Support/AdvancedList.swift` + `LiveTextView.swift` (line 138) | `HorizontalPager` pins `.environment(\.layoutDirection, .leftToRight)` on each page cell, but `AdvancedList` (vertical mode) does not. In `LiveTextView`, `Canvas` draws Vision boxes at physical `topLeft.x`, whereas overlay tap targets use SwiftUI `.position(x: frame.midX, y: frame.midY)`, which mirrors horizontally in RTL UI. In vertical mode under RTL, Live Text tap targets detach from visual highlights. | Pin `.environment(\.layoutDirection, .leftToRight)` on `LiveTextView`'s canvas and hit-target overlay container (keeping `.translationPresentation` popover localized). |

### 3.2 Navigation, Lists, Gallery Detail, Comments & Search (`U1`-`U5`)

| # | Severity | Surface | File & Location | Verified Defect | Required Fix |
| --- | --- | --- | --- | --- | --- |
| **U1** | Critical | All | `GalleryFeature/GalleryReducer.swift` (`updateRating(value:)`, lines 238-241), `GalleryView+Subviews.swift` (`ActionSection`, line 326), `GalleryView+MacHeroHeader.swift` (line 286) | `updateRating(value:)` computes `Int(value.location.x / 31 * 2) + 1`. In RTL, `RatingView` fills stars from physical right (leading) to physical left (trailing), while `DragGesture` reports physical left-to-right `location.x`, inverting tap/drag ratings (`1st` star submits `5.0`, `5th` star submits `0.5`). Hardcoding `31 pt` per star also breaks drag hit-testing at `AX1`-`AX5` where `@ScaledMetric` enlarges stars. | Measure actual rendered width of `RatingView` via `.onGeometryChange`, read `@Environment(\.layoutDirection)`, invert `x = width - location.x` when `.rightToLeft`, and compute `Int((x / max(width, 1)) * 10) + 1` clamped to `1...10`. |
| **U2** | Critical | macOS, visionOS | `GalleryFeature/GalleryView+MacHeroHeader.swift` (`titleView`, line 413) | Applies `.tracking(-0.2)` to gallery titles. Non-zero letter tracking in CoreText breaks Arabic/Urdu Nastaliq cursive letter joining and splits Indic conjunct ligatures (`Devanagari, Bengali, Tamil, Malayalam, Telugu, Kannada, Gujarati, Odia, Punjabi, Thai`). | Remove `.tracking(-0.2)` completely so the system font manages glyph shaping and joining natively. |
| **U3** | High | All | `AppComponents/ViewModifiers.swift` (lines 40, 56), `AppFeature/FirstLaunch/AnalyticsChoiceView.swift` (lines 148, 313), `HomeFeature/HomeGalleryInformation.swift` (line 363) | `.withArrow()` uses `.chevronRight` (physical right, does not mirror in RTL) instead of `.chevronForward`. `.withExternalLinkArrow()`, `AnalyticsChoiceView`, and `HomeDestinationCard` use `.arrowUpRight` (does not mirror) instead of `.arrowUpForward` (or `.flipsForRightToLeftLayoutDirection(true)`). | Replace `.chevronRight` with `.chevronForward` in `.withArrow()`, and replace `.arrowUpRight` with `.arrowUpForward` (or `.flipsForRightToLeftLayoutDirection(true)` if symbol availability requires) across `.withExternalLinkArrow()`, `AnalyticsChoiceView`, and `HomeDestinationCard`. |
| **U4** | High | iOS, iPadOS, macOS | `DateSeekFeature/DateSeekPickerView.swift` (lines 64, 72, 105, 114, 295, 324) | `MacCalendarGrid` uses `.chevronLeft`/`.chevronRight` for previous/next month (points inward in RTL `HStack`). `SeekButton`/`MacSeekButton` use `.chevronLeftChevronLeftDotted` ("Seek Older") and `.chevronRightDottedChevronRight` ("Seek Newer") without `.flipsForRightToLeftLayoutDirection(true)`. | Switch `MacCalendarGrid` to `.chevronBackward` / `.chevronForward` and apply `.flipsForRightToLeftLayoutDirection(true)` to Seek Older / Seek Newer chevron symbols. |
| **U5** | Medium | All | `AppComponents/Skeleton/SkeletonBlock.swift` (lines 60-76) | `SkeletonContainer` reverses shimmer `phase` (`1.0 -> 0.0`) when `isRTL == true`, but `shimmerOverlay` keeps a fixed `+20` degree tilt (`tiltOffset`) instead of mirroring the diagonal slope in RTL. | Mirror `tiltOffset` sign when `layoutDirection == .rightToLeft` so the shimmer band leans naturally with the right-to-left sweep. |

### 3.3 Bidi Text Isolation, Numeral Consistency & Locale Display (`B1`-`B4`)

| # | Severity | Surface | File & Location | Verified Defect | Required Fix |
| --- | --- | --- | --- | --- | --- |
| **B1** | High | All | `SettingFeature/AccountSetting/AccountSettingView.swift` (`CookieRow`, lines 318-368), `GalleryFeature/GalleryInfo/GalleryInfoView.swift` (lines 29-54) | Technical LTR-only values (`https://e-hentai.org/...` URLs, 10-char hex tokens, `gid`, `ipb_member_id`, `ipb_pass_hash`, `igneous` keys and hex values) lack LTR isolation. In RTL UI, UBA reorders slashes, colons, punctuation, and text-field cursors. | Wrap URLs, tokens, hex hashes, cookie keys, and cookie `TextField`s in `.environment(\.layoutDirection, .leftToRight)` (or Unicode LRI `\u{2066}` ... PDI `\u{2069}` for read-only values) while preserving row-level leading/trailing label placement. |
| **B2** | High | All | `ReadingView.swift` (line 336), `ReadingView+MacKeyboard.swift` (`ReaderReadout.compact`, lines 12-16), `GalleryListComponents/DownloadBadgeLabel.swift` (line 18), `ImageLimitFeature/Views/AccountImageLimitSection.swift` (line 158), `GalleryInfoView.swift` (lines 65-93) | (a) Ratio strings with spaces around `/` or `-` (`"1 / 12"`, `"2-3 / 12"`, `"420 / 500"`) visually reorder under UBA in RTL paragraphs as `"12 / 1"` or `"12 / 2-3"` (`MacReaderThumbnailTile.badgeText` pins `.leftToRight`, while `ReadingToolbar`, `MacReaderTitleCapsule`, `VisionReaderOrnament` toolbar, and `AccountImageLimitSection.usageNumbersText` do not). (b) Raw ASCII interpolation (`"\(page)"`, `String(galleryDetail.pageCount)`) mixes Western digits with locale-formatted `format: .number` (Eastern Arabic-Indic digits in `ar`/`ur`) on the same screen. | Standardize user-facing counts/page numbers on `.formatted(.number)` (excluding technical IDs like `gid`), and apply consistent `.environment(\.layoutDirection, .leftToRight)` (or Bidi LRI/PDI isolation) on standalone fraction/range readouts. |
| **B3** | Medium | macOS, visionOS | `GalleryFeature/GalleryView+MacHeroHeader.swift` (`statsRail`, lines 454, 466) | Builds `Text(verbatim: "\(ratingText) (\(ratingsLabel))")` and `"\(count) \(sizeType)"` by raw concatenation, causing parenthesis mirroring glitches and inverted unit order in RTL when mixing LTR decimals with RTL text. | Move compositions into localized catalog format strings (`%@ (%@)` and locale-aware file-size formatting matching `GalleryInfoView`). |
| **B4** | Medium | All | `SettingFeature/GeneralSetting/GeneralSettingView.swift` (lines 37-40) | `Locale.current.language.languageCode.map(\.identifier).flatMap(Locale.current.localizedString(forLanguageCode:))` drops script/region, displaying generic names for `zh-Hans`, `zh-Hant`, and `pt-BR`. | Resolve via `Bundle.main.preferredLocalizations.first.flatMap(Locale.current.localizedString(forIdentifier:))` (or `Locale.current.localizedString(forIdentifier: Locale.current.identifier)`) so script/region variants display distinctly. |

### 3.4 Longest-Text & Tall-Script Vertical Clipping (`T1`-`T6`)

Stress scripts among the 47 languages:
- **Tall vertical ascent/descent:** Urdu Nastaliq (`ur`, ~1.5x-1.8x Latin line height), Arabic diacritics (`ar`), Thai stacked marks (`th`), Malayalam (`ml`), Tamil (`ta`), Bengali (`bn`), Devanagari (`hi`, `mr`), Kannada (`kn`), Telugu (`te`), Odia (`or`).
- **Horizontal expansion (+35% to +65% vs. English):** `de, el, ru, uk, fi, vi, ml, ta, pl, hu`.

| # | Severity | Surface | File & Location | Verified Seam | Required Fix |
| --- | --- | --- | --- | --- | --- |
| **T1** | Critical | macOS, visionOS | `GalleryFeature/GalleryInspector.swift` (lines 171, 181, 201-204) | `inspectorHeader` pins `.frame(height: 52)`, `tabStrip` pins `.frame(height: 32)`, and each tab button (`Comments`, `Archives`, `Torrents`, `Metadata`) pins `.frame(height: 28)` + `.lineLimit(1)` (~74 pt/tab). Long labels (`de, ru, el, ml, ta`) truncate heavily and fixed `28 pt` height vertically clips `ur, th, ml, ta`. | Replace fixed `height: 28`/`32`/`52` with `minHeight` + vertical padding, add compact wrapping or `.minimumScaleFactor` / horizontal scroll fallback, and verify vertical clearance with `ur` Nastaliq. |
| **T2** | High | macOS, visionOS | `GalleryFeature/GalleryView+Subviews.swift` (`TagsSection.TagRow`, lines 543-578) | Namespace column pins fixed `.frame(width: 72, alignment: .trailing)` on macOS (`76 pt` on visionOS) with `.lineLimit(1)`, truncating localized namespaces (`Reclass`, `Character`, `Language`) in `de, ru, el, fi, ml, ta` even at default size. | Replace fixed `72`/`76 pt` single-line frame with flexible width (`minWidth: 72, maxWidth: 120` aligned across rows, or stacked layout when exceeded). |
| **T3** | High | All | `AppComponents/CategoryView.swift` (`CategoryLabel` lines 42, 65; `CategoryCell` lines 107, 178-209) | `CategoryCell` pins `.lineLimit(1)` and `horizontalInset = 0` at `<= .large` inside `80-100 pt` columns (`76 pt` minimum on 5-column macOS), truncating long category names (`de, ru, el, ml, ta`) at Default `Large`. `CategoryLabel` uses `top: 1, bottom: 1` vertical insets (tight for `ur, th, ml, ta` ascenders/descenders). | Allow 2-line wrapping or wider adaptive minimum / fewer columns via `ViewThatFits` when localized category names exceed column width at `.large`; add horizontal inset and ensure minimum `2 pt` scaled vertical padding on `CategoryLabel`. |
| **T4** | High | macOS, visionOS | `DownloadsFeature/DownloadsView+Subviews.swift` (lines 146, 170), `GalleryFeature/Archives/ArchivesView.swift` (line 594) | macOS Download Inspector places 3 equal-width capsule buttons (`Pause/Resume`, `Retry`, `Verify`) with fixed `.frame(height: 28)` + `.lineLimit(1)`. `MacDownloadFooterButton` (`ArchivesView`) pins fixed `.frame(height: 30)`. Both truncate long European labels and vertically clip tall scripts (`ur, ta, ml`). | Switch `.frame(height: ...)` to `.frame(minHeight: ...)` with vertical padding and `.fixedSize(horizontal: false, vertical: true)`; use `ViewThatFits`/`FlowLayout` to wrap the 3 inspector buttons when labels exceed width. |
| **T5** | Medium | iOS, iPadOS, macOS | `SettingFeature/GeneralSetting/GeneralSettingView.swift` (lines 65-87, 198-219), `ReadingSettingFeature/ReadingSettingView.swift` (line 154), `DateSeekFeature/DateSeekPickerView.swift` (line 82), `AppFeature/FirstLaunch/MacFirstLaunchSidebar.swift` (lines 71, 96, 319) | (a) `GeneralSettingView` `Language` stacks only at `isAccessibilitySize` (colliding at `xLarge`-`xxxLarge` in long languages) and `Clear Image Cache` never stacks at `AX1`-`AX5`. (b) macOS popovers fix `ReadingSettingView` at `width: 320` and `DateSeekPickerView` at `width: 296`. (c) `MacFirstLaunchSidebar` pins fixed footer heights (`52/84/51 pt`). (d) `EhSettingView+Sections3.swift:173-220` (`ExcludedLanguagesSection`) constrains language column to `0.25 * width` and headers to `.lineLimit(1).fixedSize()` at `<= .large`. | Use `AdaptiveStack(hSpaceBetween: true)` on `GeneralSettingView` Language and Clear Image Cache rows; widen/relax macOS popover `minWidth` (`340-360 pt`) + `ViewThatFits`; replace fixed footer heights with `minHeight`; verify `ExcludedLanguagesSection` headers/rows in `de, ru, el, uk`. |
| **T6** | Low (Verify) | All | `GalleryFeature/GalleryView+Subviews.swift` (`DescriptionSection`, lines 191, 234), `ArchivesView.swift` (line 220), `GalleryInfoView.swift` (line 148), `ReadingSettingView.swift` (line 118) | `.textCase(.uppercase)` on `.caption` headers is locale-aware, but `DescriptionSection` pins fixed `rowHeight: 60` at `<= .large`, which can clip 2-line wrapped uppercase headers (`de, el, ru`) or tall scripts (`ur, ml, ta, th`). | Change `DescriptionSection`'s `.frame(height: rowHeight)` at `<= .large` to `.frame(minHeight: rowHeight)` unconditionally. |

### 3.5 Verified Already RTL-Safe Seams

- `HorizontalPager` (`ReadingView.swift:880,894`): sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` on the `ScrollView` and resets `.environment(\.layoutDirection, .leftToRight)` on each page cell (`HorizontalImageStack` spreads stay in `imageContainerConfigs` order with zero double-flip).
- `MacReaderThumbnailStrip.swift:237,314,423`: explicitly sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` on `thumbnailScrollStrip` and `sliderRow`, uses `.leading`/`.trailing` `scrollAnchor`, and pins `badgeText` to `.leftToRight`. (Verify `MacReaderTopBar` `leadingInset(isFullScreen: false) = 80` on macOS RTL where AppKit flips traffic lights to top-right.)
- `VisionReaderOrnament.swift:55,77,79`: explicitly sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` on the slider `HStack` and `.leftToRight` on `lowerBound`/`upperBound` `Text` views.
- `SwipeCloseBubbleView.swift:246` & `GestureHandler.swift:93-97`: pin physical `.leftToRight` coordinates for edge bubbles and tap zones keyed solely off `readingDirection == .rightToLeft`.
- `MacReaderKeyCommand` / `VisionReaderKeyCommand` (`ReadingView+MacKeyboard.swift:80-88`): `leftArrow`/`rightArrow` reverse solely on `readingDirection == .rightToLeft`, invariant to UI `layoutDirection` (`LOCALE-09`).
- `HomeView.swift:36-60` & `HomeView+Sections.swift:377-390`: pin split fold hinge to `.leftToRight` while restoring `@Environment(\.layoutDirection)` on both navigation panes and adjusting carousel midpoint inequalities for `.rightToLeft`.
- `RatingView.swift`, `GalleryThumbnailCell.swift:161` (`bottomLeadingRadius` + `.topTrailing`), `GalleryDetailCell.swift`, `FlowLayout.swift`, `AdaptiveStack.swift`, `swipeActions`, and clockwise circular progress rings (`-90` degrees) all mirror/behave cleanly in RTL.

### 3.6 `ehpanda-design` Updates & `LOCALE-08` Chosen Verification Subset

1. **Design Docs (`ehpanda-design`) Recommendations:**
   - Update `docs/design-rules.md` (§12 Localization) from 6 to 47 languages and record the 4 global rules (Reader chrome vs. physical reading direction, semantic mirroring SF Symbols, zero `.tracking` on localized/user text, and Bidi isolation + `.formatted(.number)` consistency).
   - Update `app/README.md` (Typography & Icons) and targeted `app/behavior/` docs (`01`, `02`, `10`, `12`, `13`, `14`, `17`, `18`, `19`, `22`) with the 18 verified seam rules; add one compact `Reader-RTL-States` board (plus optional `Localization-Stress-States` board) rather than duplicating screen boards 47x.
2. **`LOCALE-08` Chosen Subset (No 47x Baseline Multiplication):**
   - Keep the pixel-comparison baseline (`Scripts/visual/snapshot_matrix.py`, `contracts.py`, `SnapshotMatrix.xctestplan`) scoped to its existing 6-locale core rather than multiplying 170+ scenarios by 47.
   - Run targeted RTL + longest-text coverage (`LOCALE-08`) using:
     - **RTL trio (3):** `ar` (cursive Arabic), `he` (non-cursive RTL), `ur` (Urdu Nastaliq extreme vertical height + RTL).
     - **Longest-text European (2-3):** `de`, `ru`, and `el` or `fi` (selected/confirmed via `CatalogText.summary()` after translation).
     - **Tall Indic / Southeast Asian scripts (2):** `ml` or `ta` (widest/tallest Indic) and `th` (no word spaces + stacked tone marks).
     - **Catalog glyph coverage:** run `CatalogTextMeasure` across all **47** locales at `large` and `accessibility5` to assert `usesLastResort == false` for every catalog string.

---

## 4. ROADMAP.md & STATE.md Sync Check (Report Only - Do Not Hand-Edit)

Observed discrepancies between git/phase artifacts and `.planning/ROADMAP.md` / `.planning/STATE.md`:

| Phase | Actual Repo State (`HEAD` = `efc463b53`) | `.planning/ROADMAP.md` State | `.planning/STATE.md` State |
| --- | --- | --- | --- |
| **Phase 29 (Image Search)** | 5/5 plans executed; `29-VERIFICATION.md` (`status: human_needed`, `449447f59`); merged into `develop` (`823873c54`) | Unchecked `[ ]`; Progress table `0/TBD \| Not started \| -` | Frontmatter still says `current_phase: 29`, `status: planning`, `stopped_at: Phase 25.1 complete` |
| **Phase 30 (Image Limit)** | 7/7 plans executed; `30-VERIFICATION.md` (`status: human_needed`, `99c7f722f`); merged into `develop` (`4ceecbcb9`) | Unchecked `[ ]`; Progress table `0/TBD \| Not started \| -` | Not recorded in frontmatter (`completed_phases: 4`, stale `state_head: b0e1f8b1...`) |
| **Phase 31 (Site Profile Copy)** | Complete (5/5 plans, `2026-12-28`) | Checked `[x]` | Stale `completed_phases: 4` |
| **Phase 32 (Mac Distribution)** | Waves 1-3 (`32-01`..`32-03`) verified (`32-VERIFICATION.md` `partial_waves_1_to_3_verified`, `9fb9b5c13`), merged into `develop` (`41454fa7a`); Wave 4 (`32-04`) blocked on Developer ID cert | Unchecked `[ ]`; Progress table `0/TBD \| Not started \| -` | Not reflected |
| **Phase 33 (visionOS App)** | 9/9 plans executed; `33-VERIFICATION.md` (`status: human_needed`, `2cd7bfb2e`); merged into `develop` (`1bfb99c5d`) | Unchecked `[ ]`; Progress table `0/TBD \| Not started \| -` | Not reflected |
| **Phase 35 (Skeleton & Hero)** | 11/11 plans executed; `35-VERIFICATION.md` (`status: human_needed`, `52dd652f1`); merged into `develop` (`efc463b53`) | Unchecked `[ ]`; says `Depends on: Phase 34`, but already merged ahead of Phase 34 | Not reflected |

*(Per GSD workflow rules, closed phase checkboxes are only updated via `gsd-tools phase complete` and were left untouched.)*
