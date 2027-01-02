---
phase: 34-more-languages
plan: "01"
subsystem: localization-tooling
tags: [localization, xcstrings, cldr-plurals, python39, visual-stress, uitests]
requires: []
provides:
  - "Python 3.9-safe check_catalogs.py enforcing Xcode 27.3 ComplementedPluralKeys across all 7 CLDR plural groups and 47 target locales"
  - "Unit test coverage in test_check_catalogs.py for all 7 CLDR plural groups, missing/extra categories, and --locales / --all-47 CLI options"
  - "Deterministic .xcstrings export/import/status pipeline (catalog_strings_io.py) with shouldTranslate: false auto-cloning and pre-write validation"
  - "LOCALE-08 10-locale stress subset (ar, he, ur, de, ru, el, ml, th, ja, zh-Hans) wired into snapshot_precheck.py, snapshot_advisory.py, visual README, and LocalizedLaunch.StressLanguage without multiplying the 6-locale pixel baseline"
  - "Recorded LOCALE-07 pre-translation iOS 27.3 Simulator selectability verification (47/47 reachable)"
affects:
  - "34-05"
  - "34-06"
tech-stack:
  added: []
  patterns:
    - "EXPECTED_PLURAL_CATEGORIES / ALL_47_LOCALES encoding Xcode 27.3 XCStringsParser ComplementedPluralKeys across 7 CLDR plural groups"
    - "Non-mutating --dry-run and full check_catalogs validation prior to writing imported .xcstrings packs"
    - "LocalizedLaunch.StressLanguage and LocalizedStressLaunch additive stress API preserving exhaustive LocalizedLaunch.Language switches"
key-files:
  created:
    - "Scripts/catalog/catalog_strings_io.py"
    - "Scripts/catalog/test_catalog_strings_io.py"
  modified:
    - "Scripts/catalog/check_catalogs.py"
    - "Scripts/catalog/test_check_catalogs.py"
    - "Scripts/visual/snapshot_advisory.py"
    - "Scripts/visual/test_snapshot_advisory.py"
    - "Scripts/visual/snapshot_precheck.py"
    - "Scripts/visual/test_snapshot_precheck.py"
    - "Scripts/visual/README.md"
    - "EhPandaUITests/Support/LocalizedLaunch.swift"
decisions:
  - "Enforced Xcode 27.3 ComplementedPluralKeys (one/other for Romance locales ca, es, fr, it, pt-BR; one/two/many/other for he) in check_catalogs.py rather than raw ICU uplrules."
  - "Added LocalizedLaunch.StressLanguage and LocalizedStressLaunch beside LocalizedLaunch.Language so existing exhaustive switches in BlockedUsersTitleLayoutUITests and FirstLaunchTitleLayoutUITests compile unchanged."
  - "Preserved each .xcstrings file's JSON key-value separator spacing and trailing newline style in catalog_strings_io.py to avoid noisy diffs during Wave 3 translation ingestion."
metrics:
  completed: "2027-01-02"
---

# Phase 34 Plan 01: Catalog CLDR Validation, String IO, and LOCALE-08 Stress Subset Summary

## One-Liner

Upgraded `check_catalogs.py` for Python 3.9 and 47-locale Xcode 27.3 CLDR plural enforcement, built deterministic `catalog_strings_io.py` export/import tooling, and configured the 10-locale `LOCALE-08` stress subset without expanding the 6-locale snapshot matrix.

## Changes Made

### Task 1: Python 3.9 Safety and 47-Locale Xcode 27.3 CLDR Plural Validation
- **`Scripts/catalog/check_catalogs.py`**:
  - Fixed the Python 3.9 `Counter <= Counter` `TypeError` in `specifier_problems` by replacing `not held <= other` with `not all(held[token] <= other[token] for token in held)`.
  - Replaced the 2-locale `en == de` + 4-locale `OTHER_ONLY_LOCALES` logic with `EXPECTED_PLURAL_CATEGORIES` and `ALL_47_LOCALES` matching Xcode 27.3 `XCStringsParser` `ComplementedPluralKeys` across all 7 CLDR plural groups (8 `other`-only, 28 `one/other`, 2 `one/few/other`, 6 `one/few/many/other`, 1 `one/two/few/other` [`sl`], 1 `one/two/many/other` [`he`], and 1 `zero/one/two/few/many/other` [`ar`]).
  - Updated `category_problems` to fail closed on unregistered locales, require `'other'`, reject unexpected categories, enforce exact `EXPECTED_PLURAL_CATEGORIES[locale]` equality when `en` has plural variations, and allow `{'other'}` or full `EXPECTED_PLURAL_CATEGORIES[locale]` (rejecting partial subsets) on non-plural numeric slots.
  - Added `--locales` and `--all-47` CLI options plus `check(root, locales=None)` while preserving `knownRegions` discovery by default.
- **`Scripts/catalog/test_check_catalogs.py`**:
  - Added unit tests covering all 7 CLDR plural groups (`ar`, `he`, `sl`, `ru/pl/uk/cs/sk/lt`, `hr/ro`, `one/other`, `id/ms/th/vi`), negative fixtures for missing required categories and extraneous categories (including ICU `many` in Romance locales and `one` in `other`-only locales), non-plural slot rules, unknown locale fail-closed checks, repeated-specifier checks, and `--locales` / `--all-47`.

### Task 2: Deterministic `.xcstrings` Export/Import Pipeline
- **`Scripts/catalog/catalog_strings_io.py`**:
  - Implemented `export` (`--locale`, `--out`, `--root`, `--missing-only`) walking all 27 `.xcstrings` catalogs in sorted order, emitting schema-1 JSON packs with comments, format specifiers, substitution metadata, required target CLDR plural slots, and existing target translations while excluding `shouldTranslate: false` keys.
  - Implemented `import` (`--in`, `--root`, `--clone-non-translated` / `--no-clone-non-translated`, `--dry-run`) accepting a file or directory of packs, validating every updated catalog through `check_catalogs.key_problems` before writing, preserving per-catalog separator and trailing-newline formatting, and auto-cloning English `stringUnit` values into imported locales for `shouldTranslate: false` keys.
  - Implemented `status` reporting per-locale translation, missing, and problem counts across all 47 locales and 27 catalogs.
- **`Scripts/catalog/test_catalog_strings_io.py`**:
  - Added round-trip tests covering `ar`, `ru`, `he`, `vi`, and `pt-BR` across plain strings, top-level plurals, `%#@variable@` substitutions (`one/other` and `other`-only), and `shouldTranslate: false` cloning, plus `--dry-run` rejection of malformed plurals/specifiers, `--missing-only`, `status`, and live-repo export (`>= 1,370` translatable keys).

### Task 3: `LOCALE-08` Representative Stress Subset Configuration
- **`Scripts/visual/snapshot_precheck.py` & `Scripts/visual/test_snapshot_precheck.py`**:
  - Added `STRESS_LOCALES = ('ar', 'he', 'ur', 'de', 'ru', 'el', 'ml', 'th', 'ja', 'zh-Hans')` and extended `LANGUAGES` with Vision OCR language hints for `ar`, `he`, `ur`, `ru`, `el`, `ml`, and `th`.
  - Added unit test verifying every `STRESS_LOCALES` entry has a valid `LANGUAGES` OCR hint mapping.
- **`Scripts/visual/snapshot_advisory.py`, `Scripts/visual/test_snapshot_advisory.py`, & `Scripts/visual/README.md`**:
  - Linked `STRESS_LOCALES` in `snapshot_advisory.py`, added a regression test verifying `ar`/`ur`/`ml` `--with-picks` entries outside the 18 baseline configurations are reported cleanly under `skippedPicks` alongside `de`, and documented the `LOCALE-08` stress strategy in `Scripts/visual/README.md`.
  - Kept `snapshot_matrix.py`, `contracts.py`, and `SnapshotMatrix.xctestplan` untouched at 6 baseline locales (18 configurations, 144 coordinates per scenario, 177 scenarios / 25,488 coordinates total).
- **`EhPandaUITests/Support/LocalizedLaunch.swift`**:
  - Added `LocalizedLaunch.StressLanguage` (`ar, he, ur, de, ru, el, ml, th, ja, zh-Hans`) and `LocalizedStressLaunch` sharing stubbed launch and screenshot helpers without altering `LocalizedLaunch.Language`.

## `LOCALE-07` Pre-Translation Selectability Gate

- **Verified Result:** Passed (`47/47` selectable, zero unreachable locales) on iOS 27.3 Simulator (Build 24C64) per `.planning/phases/34-more-languages/34-RESEARCH.md`:
  - `IntlUtility.baseSystemLanguages` (47 entries) + `NSLocale.systemLanguages` (57 entries, including `kk-Cyrl` and `pt-BR`).
  - `kk-Cyrl -> kk`, `pt-BR -> pt-BR`, `nb/nb-NO/no -> nb`, `pa -> pa` (Gurmukhi, LTR).
  - Exact `.rightToLeft` set: `ar`, `he`, `ur` (44 `.leftToRight`).

## Verification Results

All Python checks ran after the final edit; `xcodebuild` was not run locally per host-lock coordination rules:
- `/usr/bin/python3 Scripts/catalog/check_catalogs.py`: exit `0` (`0 problems in 27 catalogs, 1423 keys`)
- `/opt/homebrew/bin/python3 Scripts/catalog/check_catalogs.py`: exit `0` (`0 problems in 27 catalogs, 1423 keys`)
- `/usr/bin/python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'`: `55` tests passed (`OK`)
- `/opt/homebrew/bin/python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'`: `55` tests passed (`OK`)
- `/usr/bin/python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_precheck.py'`: `29` tests passed (`OK`)
- `/opt/homebrew/bin/python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_precheck.py'`: `29` tests passed (`OK`)
- `/usr/bin/python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_advisory.py'`: `35` tests passed (`OK`)
- `/opt/homebrew/bin/python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_advisory.py'`: `35` tests passed (`OK`)
- `/usr/bin/python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_matrix.py'`: `16` tests passed (`OK`)
- `/opt/homebrew/bin/python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_matrix.py'`: `16` tests passed (`OK`)
- `/usr/bin/python3 Scripts/lint/check_repo.py` and `/opt/homebrew/bin/python3 Scripts/lint/check_repo.py`: exit `0`
- `PATH="/opt/homebrew/bin:$PATH" Scripts/lint/fast_check.sh`: exit `0` (all script test suites: 55 + 205 + 52 + 9 + 115 + 485 + 629 tests passed, cookie audit passed, Ruff passed, ShellCheck passed, shfmt passed, actionlint passed)
- `/opt/homebrew/bin/ruff check --no-cache` on all 8 modified/created Python files (including untracked `catalog_strings_io.py` and `test_catalog_strings_io.py`): `All checks passed!`
- `Scripts/lint/lint_check.py --swiftlint all`: not executed locally because no prebuilt SwiftLint 0.65.1 binary is present without `xcodebuild` / SPM resolution; SwiftLint rules for `EhPandaUITests/Support/LocalizedLaunch.swift` must be verified during coordinator/remote Xcode build & lint.
