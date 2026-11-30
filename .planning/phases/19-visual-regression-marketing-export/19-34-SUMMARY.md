---
phase: 19-visual-regression-marketing-export
plan: "34"
subsystem: testing
tags: [string-catalog, xcstrings, coretext, swift-testing, dynamic-type, localization]

requires:
  - phase: 19-27
    provides: "the FeatureTests plan and the package test layout the new target joins"
provides:
  - "`CatalogTextSupport`: a test-only library module that reads every string catalog from the source tree, resolves plural and substitution variants, measures single-line width and height per shipped locale with CoreText, and picks locales per key"
  - "`CatalogTextTests`: 27 Swift Testing cases in `FeatureTests` (parallel, no hosted view)"
  - "`Scripts/catalog/catalog-text-roles.json`: the role manifest (`body` default, six roles, four seeded keys)"
  - "`CatalogText.pinLocales(for:)` and `CatalogText.summary()` for the hosted pins (19-37) and the advisory slices (19-43 `--with-picks`)"
affects: [19-37, 19-43]

actuals:
  tasks: 3
  commits: 3

plan_head_before: 9d8f6344254f136217a2695ba2dd2e569e69536c
plan_head_after: b809a61bdf05c881d580e5b1104a0e7121ac9ea6

key-files:
  created:
    - AppPackage/Sources/CatalogTextSupport/.swiftlint.yml
    - AppPackage/Sources/CatalogTextSupport/CatalogStrings.swift
    - AppPackage/Sources/CatalogTextSupport/CatalogTextMeasure.swift
    - AppPackage/Sources/CatalogTextSupport/CatalogTextPicks.swift
    - AppPackage/Tests/CatalogTextTests/.swiftlint.yml
    - AppPackage/Tests/CatalogTextTests/CatalogTextTests.swift
    - Scripts/catalog/catalog-text-roles.json
  modified:
    - AppPackage/Package.swift
    - AppPackage/Tests/FeatureTests.xctestplan

key-decisions:
  - "pinLocales covers the picks at both Large and AX5 (owner-side decision relayed 2026-11-30): `en`, then the picks deduplicated in the order Large widest, Large tallest, Large right-to-left, AX5 widest, AX5 tallest, AX5 right-to-left, key by key; at most four; a pin key whose picks do not fit fails its test naming the key and its picks."
  - "The plan's Large-equals-AX5 assertion is replaced by a test that every pick at both sizes is in `pinLocales` for each pin key (research A2 is false, see Deviations)."
  - "The measurement stays as the plan specifies: CoreText typographic bounds, language attribute per locale, 0.01 pt rounding."

requirements-completed: [VIS-18-01, CAP-17-02]
status: complete
---

# Phase 19 Plan 34: The catalog text-measurement check Summary

**A test-only module measures all 1,075 catalog keys in six locales at their role's text style at Large and AX5, picks the widest, the tallest and the widest right-to-left locale per key, and answers `pinLocales(for:)` and a picks export at run time, with 27 parallel tests in FeatureTests and no committed generated file.**

## Accomplishments

- **Task 1, the tracer** (`dee512182`): `CatalogTextSupport` (no dependencies, a package library product through the existing filter; no Xcode project link) and `CatalogTextTests` with their `.swiftlint.yml`, and a `CatalogTextTests` entry in `FeatureTests.xctestplan`. `CatalogStrings.load()` finds `AppPackage/Sources/*/Resources/*.xcstrings` and `App/InfoPlist.xcstrings` from `#filePath`, names keys `<Module>/<Table>/<key>`, and reports the shipped locales (source language first, then alphabetical: en, de, ja, ko, zh-Hans, zh-Hant). One key was measured in six locales and ranked.
- **Task 2** (`34ce58f61`): `variants(of:locale:samples:)` resolves the outer value's plural categories times every substitution's categories, with `%arg` and the format specifiers replaced by the manifest samples (88, "Sample"). `CatalogTextRoles` reads the manifest and `problems(in:)` names any key, role, style or weight that does not exist. `CatalogTextMeasure.Table.measure` measures every non-spoken key in every locale at both sizes (widest and tallest variant), with a `LastResort` glyph check. The manifest has roles body, caption (caption1), subheadline, footnote, headline and title2Bold, and the four pin keys as `caption` (the `.font(.caption)` at `HomeGalleryInformation.swift` line 20 for `pages`, and the caption labels in the slideshow information).
- **Task 3** (`b809a61bd`): `CatalogText.picks(for:size:)`, `pinLocales(for:)` and `summary()` (schema 1, locales, per-key picks at `large` and `accessibility5`, integer counts per pick kind and locale, explicit `rtl: null`). The ranking takes an injectable table, so a synthetic `ar`/`he` table shows the right-to-left pick and the pin taking it with no code change. The export test is enabled only by `EHPANDA_CATALOG_PICKS_OUTPUT`.

## Checks run

- `xcodebuild test -testPlan FeatureTests -only-testing:CatalogTextTests` on `EhPanda iPhone Air (phase19)` (iOS 27.2), `-collect-test-diagnostics never`: Task 1 1 of 1, Task 2 15 of 15, Task 3 (final) TEST SUCCEEDED, 27 of 27 passed, 0 skipped (the export test ran because the variable was set).
- Picks export check: schema 1, `locales[0]` `en`, six locales, 1,075 keys, `rtl` null at Large for every key: 1.
- Strict SwiftLint (the build plug-in's binary, `--no-cache`) over `AppPackage/Sources/CatalogTextSupport` and `AppPackage/Tests/CatalogTextTests`: 0 violations. The build's own lint plug-in also ran clean.
- Calibration (V-8, first half): Large body is 17 pt with line height 20.287109375, equal to `regression-environment.json`.
- No em dash, middle dot or absolute home path in the files written. The export stays under `.capture/agent-work/phase19-34` (ignored).

## Deviations from Plan

- **[Rule 4 - decision relayed] Research A2 is false; the Large-equals-AX5 assertion is replaced.** Found during Task 3. With the specified measurement the picks at Large and AX5 differ for all four pin keys: `home_metadata_category` (tallest en at Large, ja at AX5), `home_metadata_pages` (tallest en, ja), `home_metadata_rating` (tallest en, ja) and `Resources/Localizable/pages` (widest de at Large, ja at AX5; tallest en, ko). Two causes, measured:
  - Widths do not scale alike. The system font tightens its tracking as the size grows and the CJK fonts do not: `home_metadata_pages` in de is 35.6 pt at Large and 115.54 pt at AX5 (ratio 3.25), in ja 44.9 pt and 160.9 pt (ratio 3.58). The widest locale changes with size.
  - CoreText reports whole-number line heights for the Latin text (en caption1 16.0 pt at Large against `UIFont.lineHeight` 14.32, and 51.0 against 51.31 at AX5) and unrounded ones for CJK (ja 14.32, ko 12.36 at Large). So at Large `tallest` is `en` for all 1,075 keys, and at AX5 it is ja for 479 and ko for 526.
  - Fix, as decided: `pinLocales` takes both sizes (order and cap above), and `theRealPinKeysPinEveryPickAtLargeAndAX5` asserts every pick at both sizes is pinned, failing with a message naming the key and its picks if the union exceeds four (today's four pin keys fit). The plan's measurement is unchanged. Where the plan said "in shipped-locale order", the order is now the pick order above (an interpretation of the relayed rule); when the picks of several keys exceed the cap, the locales picked by the most keys stay, ties in pick order. The right-to-left pick sits after the tallest of each size (the relayed order did not name it).
  - Files modified: `CatalogTextPicks.swift`, `CatalogTextTests.swift`. Commit `b809a61bd`.
- **[Assumption disproved] Measurement cost.** The research assumed about 13,000 measurements in well under 5 s. Measuring all keys takes 12 to 15 s in a Debug test process (about 25,000 line measurements with variants). It is computed once per process and shared; no gate depends on it.
- The plan's verify waits with `while pgrep -x xcodebuild`; only this project's xcodebuild was waited for (other projects' runs were on the machine and were not).
- Tests for Tasks 2 and 3 were written, but the implementation was written before their first run, so the first run was not a pure red run; the manifest-dependent Task 2 tests failed until the manifest existed.
- `CatalogTextRoles` and its nested types have public initialisers, and the tests use `@testable import CatalogTextSupport` for the internal table and ranking initialisers the plan asks for.

**Total deviations:** 1 relayed decision (A2), 1 disproved assumption (cost), 3 minor notes. **Impact:** the pins in 19-37 and the slices in 19-43 receive a pin set that covers both sizes; nothing else in the plan changes.

## State tooling

`gsd-tools state advance-plan` refused (`plan_position_unreadable`) and `state update-progress` skipped (milestone mismatch) in this worktree, as expected; STATE.md and ROADMAP.md were not edited by hand.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-70 is mitigated (0.01 pt rounding, shipped-order tie-break, fixed samples, and a test that measures twice and compares). T-19-71 holds: the module is linked only by `CatalogTextTests` here, and 19-37 adds it to `FORBIDDEN_LINKAGE`.

## Self-Check: PASSED

Commits `dee512182`, `34ce58f61` and `b809a61bd` are in the branch history, signed (`G`) with +08:00 author and committer dates; the created files exist; every acceptance criterion was re-run (V-7, V-8 first half, V-24, the Wave 0 row).
