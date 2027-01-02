---
phase: "34"
slug: "more-languages"
status: verified
nyquist_compliant: true
wave_0_complete: true
created: "2027-01-02"
updated: "2027-01-02"
---

# Phase 34 - Validation Strategy

> How Phase 34 (More Languages: 47 languages + RTL across iOS, iPadOS, macOS, and visionOS) is checked across Waves 1 through 3, mapping every requirement (`LOCALE-01` through `LOCALE-09`) and roadmap success criterion to automated tests, CI gates, catalog checks, and visual/simulator sign-off checks. Plan summaries fill in executed results as each wave completes.

## Verified Pre-Translation Gate (`LOCALE-07`)

- **Status:** PASSED (`47/47` reachable, zero unreachable locales) on live **iOS 27.3 Simulator (Build 24C64)**.
- **Verified Runtime Facts:**
  - All **47** target locales match `IntlUtility.baseSystemLanguages` (47 entries) + `NSLocale.systemLanguages` (57 entries, explicitly including `kk-Cyrl` and `pt-BR`).
  - `Bundle.preferredLocalizations` and `IntlUtility._proposedOverrideLanguageFromLanguage:forLocalizations:preferredLanguages:regionCode:` resolve:
    - `kk-Cyrl -> kk`
    - `pt-BR -> pt-BR`
    - `nb` / `nb-NO` / `no` -> `nb`
    - `pa` -> `pa` (Gurmukhi LTR; translators must produce Gurmukhi script, not Shahmukhi `pa-Arab`)
  - Exact RTL set (`Locale.Language(identifier:).characterDirection == .rightToLeft`): **`ar`**, **`he`**, **`ur`** (3 locales). All other 44 locales are `.leftToRight`.
  - Built-bundle re-check PASSED in Plan `34-06`: built `EhPanda.app` contains `47` `.lproj` localizations (`47/47` selectable, `0` unreachable on live iOS 27.3 Simulator Build `24C64`).

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift Testing (package unit tests & `HostedViewTests`), XCTest (`VisualSnapshotTests`, `EhPandaUITests`), Python `unittest` (`Scripts/catalog/`, `Scripts/visual/`) |
| **Test plans** | `AppPackage/Tests/FeatureTests.xctestplan` (iOS + `CatalogTextTests` + `HostedViewTests`), `FeatureTests-macOS.xctestplan`, `FeatureTests-visionOS.xctestplan` |
| **Quick local check** | `Scripts/lint/fast_check.sh` + `/usr/bin/python3 Scripts/catalog/check_catalogs.py` (no heavy local `xcodebuild` while build-host exclusive lock is active) |
| **Catalog & plural gates** | `Scripts/catalog/check_catalogs.py` (7-group Xcode 27.3 CLDR `ComplementedPluralKeys`, Python 3.9+), `Scripts/catalog/catalog_strings_io.py`, `CatalogTextTests` (`CatalogTextMeasure` all-47 `usesLastResort == false`) |
| **Platform build gates** | `Scripts/lint/lint_check.py --swiftlint all`, `Scripts/lint/public_api_check.py`, `Scripts/lint/platform_build_check.py --platform macos`, `--platform visionos` |
| **Visual stress subset (`LOCALE-08`)** | Representative 10-locale stress subset (`ar, he, ur, de, ru, el, ml, th, ja, zh-Hans`) via `Scripts/visual/snapshot_advisory.py --with-picks`, `snapshot_precheck.py`, `LocalizedLaunch.StressLanguage`, and `HostedViewTests`; the 6-locale pixel baseline (`SnapshotMatrix.xctestplan`, 18 configs, 144 coords/scenario) is NOT multiplied by 47 |

## Wave Structure & Parallel Seam

**Critical Architectural Seam:** Waves 1 and 2 have **ZERO** dependency on the 41-language `.xcstrings` translations. Engineering executes Waves 1-2 in parallel while native translation runs; Wave 3 (`34-06`) ingests the reviewed native packs and flips the 47-locale catalog gate ON.

| Wave | Plans | Focus | Parallelizable | File Disjointness |
|------|-------|-------|----------------|-------------------|
| **Wave 1** | `34-01`, `34-02`, `34-03`, `34-04` | `34-01`: Catalog CLDR checker (Python 3.9 fix + 7-group Xcode 27.3 rules), `catalog_strings_io.py` export/import helper, `LOCALE-08` stress subset infra. `34-02`: Reader RTL & physical-direction fixes (`R1`-`R5`, Reader `B2`). `34-03`: Gallery Detail interactive rating (`U1`), ligature-safe title (`U2`), `statsRail` (`B3`), bidi isolation (`B1`/`B2`), Inspector/Tags/Description/Archives clearance (`T1`, `T2`, `T4`, `T6`). `34-04`: Shared semantic symbols (`U3`, `U4`), RTL shimmer tilt (`U5`), Thai `TitleWidowGuard`, `CookieRow` (`B1`), `GeneralSettingView` script+region name (`B4`), Category/Downloads/Settings/Sidebar clearance (`T3`, `T4`, `T5`). | Yes (4 parallel plans) | 100% disjoint (`Scripts/` + `EhPandaUITests/` vs `ReadingFeature` vs `GalleryFeature`/`GalleryListComponents`/`ImageLimitFeature` vs `AppComponents`/`AppFeature`/`HomeFeature`/`DateSeekFeature`/`SettingFeature`/`ReadingSettingFeature`/`DownloadsFeature`) |
| **Wave 2** | `34-05` | Cross-platform unit tests (`ReadingFeatureTests`, `GalleryFeatureTests`, `AppComponentsTests`, `SettingFeatureTests`) + iOS `HostedViewTests` covering `R1`-`R5`, `U1`-`U5`, `B1`-`B4`, `T1`-`T6`, and `LOCALE-09` parity | Depends on Wave 1 (`01`-`04`) | Independent test targets |
| **Wave 3** | `34-06` | Ingest 41 reviewed native language packs into all 27 `.xcstrings` catalogs, expand `project.pbxproj` `knownRegions` to 47 locales, update `CatalogTextTests` for 47 locales + 3 RTL picks (`ar, he, ur`), enable 47-locale `check_catalogs.py` gate, verify built-bundle `LOCALE-07`, and run cross-platform builds/tests + `LOCALE-08` visual review | Depends on Wave 2 (`05`) + reviewed native translation packs | Catalogs + `project.pbxproj` + `CatalogTextTests.swift` |

## Sampling & Execution Rules

- Every test target in every `.xctestplan` keeps `"parallelizable": true` (`Scripts/lint/check_repo.py`); zero `@Suite(.serialized)`.
- Suites touching app storage use `@Suite(.isolatedAppStorage)`.
- Any new key added in Wave 1 (`34-03` `GalleryFeature/Resources/Localizable.xcstrings`) ships in all 6 currently shipped locales immediately so Wave 1 passes `check_catalogs.py`, and is included in the Wave 3 export for the 41 new locales.
- Non-translated keys (`shouldTranslate: false`, 52 keys) clone the English `stringUnit` into every shipped locale (`AGENTS.md`).
- Zero UIKit or AppKit imports or public type leaks in shared modules (`uikit_boundary`, `public_api_check.py`), zero `// swiftlint:disable`, zero Python/Shell lint suppression comments.

## Coverage: Requirements (`LOCALE-01` through `LOCALE-09`)

| Requirement | Plans | Automated Tests / CI Checks | Simulator / Visual / Human Sign-off |
|-------------|-------|-----------------------------|-------------------------------------|
| **LOCALE-01** | `34-01`, `34-06` | `check_catalogs.py` reading 47-locale `knownRegions`, `CatalogTextTests` (`locales.count == 47`) | Confirm all 47 languages appear in `Bundle.main.localizations` and iOS Settings -> Apps -> EhPanda -> Language |
| **LOCALE-02** | `34-01`, `34-06` | `check_catalogs.py` (`0 problems in 27 catalogs`, including `App/InfoPlist.xcstrings` `CFBundleName` + `NSPhotoLibraryAddUsageDescription`), `catalog_strings_io.py status`, `CatalogTextMeasurementTests` (`usesLastResort == false` across all 47 locales) | Native-quality translation review sign-off for all 41 new languages (no unreviewed machine output; `pa` confirmed Gurmukhi script) |
| **LOCALE-03** | `34-01`, `34-06` | `test_check_catalogs.py` (all 7 Xcode 27.3 CLDR plural groups, positive & negative tests, Python 3.9+), `check_catalogs.py` passing on all 27 catalogs | Spot-check `ar` (6 forms), `he` (4 forms), `sl` (4 forms), `ru/pl/uk/cs/sk/lt` (4 forms), `hr/ro` (3 forms), and `id/ms/th/vi` (`other` only) |
| **LOCALE-04** | `34-03`, `34-04`, `34-05` | `GalleryRTLAndLayoutTests`, `AppComponentsRTLAndLayoutTests`, `SettingsLocaleAndBidiTests`, `RTLAndTallScriptLayoutTests` | Visual check of lists, Gallery Detail (rating stars, info URLs/tokens, `statsRail`), and Settings (`CookieRow`, `GeneralSettingView`, `AccountImageLimitSection`, directional arrows, shimmer) in `ar`, `he`, `ur` |
| **LOCALE-05** | `34-02`, `34-05` | `ReaderRTLAndDirectionTests` (`R1`-`R5`, Reader `B2`: `SliderThumb.contains`, `ReaderPagesAccessibility.scrollStep`, `ReaderReadout.compact`, source pinning invariants) | Simulator/device check in `ar`/`he`/`ur` across LTR, RTL, and vertical reader modes: slider, preview strip, tap zones, page indicator, swipe-close edges, Live Text vertical taps, and VoiceOver 3-finger horizontal swipes |
| **LOCALE-06** | `34-03`, `34-04`, `34-05`, `34-06` | `GalleryRTLAndLayoutTests`, `AppComponentsRTLAndLayoutTests`, `SettingsLocaleAndBidiTests`, `RTLAndTallScriptLayoutTests`, `CatalogTextTests` (`large` & `accessibility5`) | Visual check at `.large` and `.accessibility5` in `ar, he, ur, de, ru, el, ml, th`: zero clipped text in Gallery Inspector, Tags, Description, Archives, Category grid, Downloads Inspector, DateSeek, Settings, and First Launch sidebar |
| **LOCALE-07** | `34-01`, `34-06` | **PASSED (47/47 on iOS 27.3 Simulator Build 24C64)**; built `EhPanda.app` confirmed `47` `.lproj` bundles and `47/47` selectable (`0` unreachable) in `34-06` | Built `.app` confirmed selectable in iOS 27.3 Settings -> Apps -> EhPanda -> Language for all 47 locales (incl. `nb`, `pt-BR`, `kk`, `pa`, `or`, `ur`, `ml`, `ta`) |
| **LOCALE-08** | `34-01`, `34-05`, `34-06` | `test_snapshot_matrix.py` (confirms pixel baseline stays at 6 locales / 144 coords, NOT multiplied by 47), `test_snapshot_precheck.py`, `test_snapshot_advisory.py`, `LocalizedLaunch.StressLanguage` | Advisory report (`Scripts/visual/snapshot_advisory.py --with-picks`) + `LOCALE-08` 10-locale stress subset (`ar, he, ur, de, ru, el, ml, th, ja, zh-Hans`) review linked in `34-06-SUMMARY.md` |
| **LOCALE-09** | `34-02`, `34-05`, `34-06` | `FeatureTests-macOS` (`ReadingFeatureTests`, `GalleryFeatureTests`, `AppComponentsTests`, `SettingFeatureTests`), `FeatureTests-visionOS` (same targets), `platform_build_check.py --platform macos` & `--platform visionos` | Confirm macOS (`MacReaderThumbnailTile` spreads, `MacReaderTitleCapsule`, `MacReaderKeyCommand`, `GalleryInspector`) and visionOS (`VisionReaderOrnament` + `VisionSliderPreviewTray`, hardware arrows, `GalleryInspector`) match iOS RTL reader behavior |

## Coverage: Roadmap Success Criteria

| Criterion | Plans |
|-----------|-------|
| 1. All 41 new languages confirmed selectable on iOS before translation starts | Pre-translation probe PASSED (47/47 on iOS 27.3 Build 24C64); recorded in `34-01` & re-verified on built bundle in `34-06` |
| 2. User can choose from 47 languages; reviewed native text + app name/permission strings + correct CLDR plurals; catalog checker passes | `34-01`, `34-06` |
| 3. Arabic, Hebrew, Urdu mirror lists/details/Settings cleanly with readable mixed-direction text/numerals; every Reader mode follows reading direction without double-flipping on iOS, Mac, and visionOS | `34-02`, `34-03`, `34-04`, `34-05`, `34-06` |
| 4. No clipped text at large Dynamic Type sizes in Arabic, Hebrew, Urdu, and longest-text languages | `34-03`, `34-04`, `34-05`, `34-06` |
| 5. Test and visual-regression language lists cover chosen stress subset without multiplying the pixel baseline | `34-01`, `34-05`, `34-06` |

## Human-Check & Sign-Off Items

1. **Native translation review (`LOCALE-02`):** Confirm all 41 locale packs passed native review (with `pa` in Gurmukhi LTR, `nb` Bokmal, `pt-BR` Brazilian Portuguese, and natural UI terminology) before Wave 3 (`34-06`) merges.
2. **VoiceOver RTL 3-finger swipe check (`R4` / `LOCALE-05`):** Verify 3-finger horizontal swipe direction with VoiceOver enabled in Arabic on iOS 27.3 Simulator/device in both LTR and RTL reading directions.
3. **Advisory & stress visual inspection (`LOCALE-06`, `LOCALE-08`):** Verified (`34-06`) on iPhone Air iOS 27.3: baseline `en-large` Light & `de-accessibility5` Dark Account/Image Limit captures plus live full-app renders in `ar`, `he`, `ur`, `ml`, `bn`, `th` at `.large` Light and `ar`, `ur`, `ml`, `bn` at `.accessibility5` Dark showed zero clipping, accurate RTL mirroring, and clean Nastaliq/Indic/Thai clearance.
4. **Companion `ehpanda-design` documentation sync (non-blocking follow-up):** Update `../ehpanda-design/docs/design-rules.md` (6 -> 47 languages + 4 global RTL/bidi/tracking rules) and `app/behavior/` notes per `34-RESEARCH.md` section 3.6.

## Executed Wave 3 Verification Record (`34-06`, Head `745269782`)

- **SwiftLint (`lint_check.py --swiftlint all`)**: `0` issues across `304` files.
- **Default 47-locale `check_catalogs.py`**: `0 problems in 27 catalogs, 1423 keys` (`1,371` translatable + `52` `shouldTranslate: false`, 7 Xcode 27.3 CLDR plural groups).
- **`Scripts/lint/fast_check.sh`**: `1,550` script tests OK.
- **`public_api_check.py`**: `0` UIKit leaks.
- **Built `EhPanda.app` `.lproj` bundle count**: `47` (`47/47` selectable, `0` unreachable on iOS 27.3 Build `24C64`).
- **`CatalogTextTests` (iOS 27.3 Simulator)**: PASSED across all 47 locales with `0` `LastResort` glyphs at `.large` and `.accessibility5` (`.large`: widest `ml` 190, tallest `bn` 1,196, RTL `ar` 688 / `he` 597 / `ur` 138; `.accessibility5`: widest `ml` 226, tallest `bn` 1,261, RTL `he` 694 / `ar` 569 / `ur` 160).
- **`RTLAndTallScriptLayoutTests` (`745269782`, iOS 27.3 Simulator)**: `10/10` PASSED (`** TEST SUCCEEDED **`, `21.68s`) covering `ar`, `he`, `ur`, `de`, `ru`, `el`, `ml`, `th` at `.large` and `.accessibility5`.
- **Cross-platform test plans (`ios-uitests-bft` `UITests`, `macos-tests` `FeatureTests-macOS`, `visionos-bft` `FeatureTests-visionOS`)**: ALL PASSED (`** TEST SUCCEEDED **`).
