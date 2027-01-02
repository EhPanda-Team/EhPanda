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

### 3.1 Critical RTL Reader & UI Bugs Found in Current Code

1. **CRITICAL DOUBLE-FLIP BUG - `ControlPanel.swift` (`LowerPanel`, iOS/iPadOS):**
   - `ControlPanel.swift:85` passes `.environment(\.layoutDirection, layoutDirection)` to `LowerPanel`, so in `ar`, `he`, `ur` UI `LowerPanel` inherits `.rightToLeft`.
   - Inside `LowerPanel` (`ControlPanel.swift:170-210`):
     ```swift
     HStack {
         Text(isReversed ? Int(range.upperBound) : Int(range.lowerBound), format: .number)
         Slider(value: $sliderValue, in: range)
             .rotationEffect(.init(degrees: isReversed ? 180 : 0))
         Text(isReversed ? Int(range.lowerBound) : Int(range.upperBound), format: .number)
     }
     ```
   - Because SwiftUI automatically mirrors `HStack` and `Slider` in `.rightToLeft` UI, combining UI `.rightToLeft` with manual `isReversed` + `.rotationEffect(180)` **double-flips** manga `.rightToLeft` reading mode (`1` appears on the left, `N` on the right, slider drags backward!) and flips `.leftToRight` / `.vertical` mode to right-to-left (`1` on right, `N` on left), and breaks `SliderThumb.contains` (`touch.location.x` vs mirrored/rotated thumb coordinates)!
   - **Fix:** Pin `LowerPanel`'s slider `HStack` (or `LowerPanel`'s body) to `.environment(\.layoutDirection, .leftToRight)` OR match `VisionReaderOrnament`'s pattern (put `lowerBound` first, `upperBound` second, drop `.rotationEffect(180)`, and apply `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` while pinning `SliderThumb` coordinates accordingly). Keeping `.environment(\.layoutDirection, .leftToRight)` on `LowerPanel`'s `HStack` + `SliderPreivew` makes `SliderThumb.contains`, `.rotationEffect`, `1`/`N` placement, and `SliderPreivew` behave identically across all UI languages!

2. **CRITICAL DOUBLE-FLIP BUG - `SliderPreivew` (`ControlPanel.swift:320-347`) & `VisionSliderPreviewTray` (`VisionReaderOrnament.swift:136-160`):**
   - Both compute `previewsIndices` as `isReversed ? indices.reversed() : indices` and place them inside an `HStack` that inherits UI `layoutDirection`.
   - In `ar`/`he`/`ur` UI (`layoutDirection == .rightToLeft`), SwiftUI mirrors the `HStack` a second time, reversing the thumbnail strip back into wrong order!
   - **Fix:** Add `.environment(\.layoutDirection, .leftToRight)` to `SliderPreivew`'s `HStack` and `VisionSliderPreviewTray`'s `HStack` (since `previewsIndices` already handles `isReversed`).

3. **RTL Bidi Reversal in Page / Limit / Progress Fraction Strings:**
   - Strings formatted with spaces around `/` or `-`:
     - `ReadingToolbar.swift:127`: `"\(max(Int(store.sliderValue), 1)) / \(store.gallery.pageCount)"`
     - `ReadingView+MacKeyboard.swift:14-18` (`ReaderReadout.compact`): `"\(first)-\(last) / \(total)"` and `"\(pages.first ?? 1) / \(total)"`
     - `ImageLimitFeature` (`image_limit.usage_numbers`): `"%#@used@ / %#@limit@"`
   - Under the Unicode Bidirectional Algorithm in an RTL paragraph (`ar`, `he`, `ur`), `"1 / 20"` (`EN WS CS WS EN`) and `"1-2 / 20"` reorder visually as **`"20 / 1"`** and **`"20 / 1-2"`**!
   - **Fix:** Pin standalone numeric readout `Text` views (`ReadingToolbar` title, `MacReaderTitleCapsule` `readoutText`, `AccountImageLimitSection.usageNumbersText`) to `.environment(\.layoutDirection, .leftToRight)` (note `MacReaderThumbnailTile` at `MacReaderThumbnailStrip.swift:423` already does this for `badgeText`), or wrap inside LRI/PDI isolates (`\u{2066}...\u{2069}`).

4. **Directional SF Symbols Not Mirroring in RTL:**
   - `AppComponents/ViewModifiers.swift:40` (`withArrow()`): uses `Image(systemSymbol: .chevronRight)`. `chevron.right` is fixed physical right and does **not** flip in RTL; switch to `.chevronForward` so Settings / Detail / Account disclosure chevrons point left (`<`) in `ar`/`he`/`ur`.
   - `AppComponents/ViewModifiers.swift:56` (`withExternalLinkArrow()`), `AnalyticsChoiceView.swift:148,313`, `HomeGalleryInformation.swift:363`: use `Image(systemSymbol: .arrowUpRight)` (`arrow.up.right` does not mirror; use `.arrowUpForward` if available in `SFSafeSymbols`, or `.flipsForRightToLeftLayoutDirection(true)`).
   - `DateSeekFeature/DateSeekPickerView.swift:64,72,105,114,295,324`: uses `.chevronLeft`/`.chevronRight` for previous/next month in `MacCalendarGrid`, and `.chevronLeftChevronLeftDotted`/`.chevronRightDottedChevronRight` for Older/Newer seek buttons. Use `.chevronBackward`/`.chevronForward` (or `.flipsForRightToLeftLayoutDirection(true)`) if calendar layout flips in RTL.

5. **VoiceOver Scroll Action in RTL (`ReaderPagesAccessibility.swift:148-156`):**
   - `scroll(toward edge: Edge)` maps `(.leftToRight, .trailing)` -> `+1`, `(.rightToLeft, .leading)` -> `+1`. Verify on iOS 27.3 Simulator / device with VoiceOver enabled in Arabic (`ar`) whether SwiftUI's `.accessibilityScrollAction` passes `.leading`/`.trailing` relative to `layoutDirection` (which could invert 3-finger horizontal swipe in RTL UI if VoiceOver maps physical left swipe to `.trailing` in RTL).

6. **Audited & Confirmed Already RTL-Safe Seams:**
   - `HorizontalPager` (`ReadingView.swift:880,894`): sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` on the `ScrollView` and resets `.environment(\.layoutDirection, .leftToRight)` on each page cell (`HorizontalImageStack` spreads stay in `imageContainerConfigs` order with zero double-flip).
   - `MacReaderThumbnailStrip.swift:237,314,423`: explicitly sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` on `thumbnailScrollStrip` and `sliderRow`, uses `.leading`/`.trailing` `scrollAnchor`, and pins `badgeText` to `.leftToRight`. Note: verify `MacReaderTopBar` (`MacReaderChrome.swift:141`) `leadingInset(isFullScreen: false) = 80` on macOS RTL (where AppKit moves NSWindow traffic lights to top-right, matching `.padding(.leading, 80)`).
   - `VisionReaderOrnament.swift:55,77,79`: explicitly sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` on the slider `HStack` and `.leftToRight` on the `lowerBound`/`upperBound` `Text` views (only `VisionSliderPreviewTray` needs `.leftToRight`).
   - `SwipeCloseBubbleView.swift:246`: pins `.environment(\.layoutDirection, .leftToRight)` so `CloseSwipeEdge.left`/`.right` stay physical.
   - `GestureHandler.swift:93-97`: tap zones use physical `location.x` (`< 0.2 * width` / `> 0.8 * width`) keyed solely off `readingDirection == .rightToLeft`.
   - `MacReaderKeyCommand` (`ReadingView+MacKeyboard.swift:80-88`, shared by macOS and visionOS via `VisionReaderKeyCommand` typealias): `leftArrow`/`rightArrow` reverse solely on `readingDirection == .rightToLeft`, invariant to UI `layoutDirection` (`LOCALE-09`).
   - `HomeView.swift:36-60`: pins outer split container to `.leftToRight` for the physical fold hinge while restoring `@Environment(\.layoutDirection)` on both navigation panes (`HomePrimaryNavigationView`, `HomeToplistsNavigationView`). `HomeView+Sections.swift:377-390` explicitly handles `.leftToRight` vs `.rightToLeft` in the carousel nearest-card observer.
   - `SkeletonContainer.swift:9,48` and `LiveTextScanCapsuleView.swift:14,50`: read `@Environment(\.layoutDirection)` and pass `isRTL: layoutDirection == .rightToLeft` to the shimmer.

### 3.2 Longest-Text & Mixed-Direction Seams (`LOCALE-06`, `LOCALE-08`)

1. **Longest-text risk areas to check at `large` and `accessibility5`:**
   - `SettingFeature/EhSetting/EhSettingView+Sections3.swift:173-220` (`ExcludedLanguagesSection`): at `dynamicTypeSize <= .large`, language names get `width * 0.25` (`containerRelativeFrame`) and the 3 column headers (`Original`, `Translated`, `Rewrite`) use `.lineLimit(1).fixedSize()`. Long translations in `de, ru, uk, el, fi, hu` can collide or clip at `large`.
   - `GalleryListComponents/Cells/GalleryThumbnailCell.swift:250-258`: at `dynamicTypeSize <= .large`, `pageCountAndLanguageArrangement` puts page count/download badge + favorite heart beside `languageText` in a ~150 pt grid column (`lineLimit(1)`).
   - `GalleryListComponents/Cells/GalleryDetailCell.swift` & `GalleryView+HeaderSection.swift`: mixed-direction titles (e.g., Arabic UI wrapping a Japanese/English gallery title `[Circle] Title [English]`) rely on SwiftUI `Text` automatic first-strong direction per paragraph; `Text(...).multilineTextAlignment(.leading)` aligns to the UI leading edge (right in RTL). Verify mixed LTR/RTL punctuation at line-wraps (`[English]`, `(C99)`) does not misplace trailing brackets in `ar`/`he`/`ur`.
   - `AppComponents/AdaptiveStack.swift` & `FlowLayout.swift`: protect all paired stat rows and tag clouds at AX sizes; `CatalogTextSupport` (`CatalogTextMeasure` + `CatalogTextPicks`) already measures every catalog string across all shipped locales at `large` and `accessibility5` and flags any `LastResort` missing glyphs (`usesLastResort`).

2. **LOCALE-08 Chosen Subset Strategy (No 47x Baseline Multiplication):**
   - Keep the pixel-comparison baseline (`Scripts/visual/snapshot_matrix.py`, `contracts.py`, `SnapshotMatrix.xctestplan` or baseline slice) pinned to its existing 6-locale core rather than multiplying 170+ scenarios by 47.
   - Run targeted RTL + longest-text coverage (`LOCALE-08`) using the **3 RTL languages (`ar`, `he`, `ur`)** plus a **data-driven longest-text subset** selected after translation via `CatalogText.summary()` (typically `de`, `ru`, `el`, `fi`, `uk`, and tallest/widest Indic/Dravidian scripts such as `ml` / `ta` / `te` / `or` to stress line height and `usesLastResort == false`), exercised via `CatalogTextTests`, `LocalizedLaunch` UI tests, and `snapshot_advisory.py --add` / `--with-picks`!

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
