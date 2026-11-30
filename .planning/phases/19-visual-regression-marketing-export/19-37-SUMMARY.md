---
phase: 19-visual-regression-marketing-export
plan: "37"
subsystem: testing
tags: [hosted-view, swift-testing, dynamic-type, right-to-left, catalog-text, release-isolation]

requires:
  - phase: 19-34
    provides: "`CatalogTextSupport` and `CatalogText.pinLocales(for:)`"
provides:
  - "`CatalogTextSupport` linked into the `HostedViewTests` Xcode target only, and named in `FORBIDDEN_LINKAGE` with a test"
  - "The Front Page pin and both slideshow cases take their locales from `pinLocales(for:)`"
  - "`LeadingEdge`: direction-aware leading edge, trailing edge and clearance, with a hosted right-to-left proof"
  - "`HostedView.withRoot` settles on stable layer geometry (bounded, throws `didNotSettle`); `AccessibilityElements` throws when the accessibility runtime cannot be enabled"
  - "`CatalogTextCalibrationTests`: five keys in six locales against a hosted `Text` within 1 pt"
affects: [19-43, 19-46]

actuals:
  tasks: 3
  commits: 3

plan_head_before: d5a8cd1c3deb1c2623161a3d30188b8bf9e9a4cd
plan_head_after: 5eb45e85b

key-files:
  created:
    - AppPackage/Tests/HostedViewTests/LeadingEdge.swift
    - AppPackage/Tests/HostedViewTests/CatalogTextCalibrationTests.swift
  modified:
    - EhPanda.xcodeproj/project.pbxproj
    - Scripts/visual/verify-release.py
    - Scripts/visual/test_release.py
    - AppPackage/Tests/HostedViewTests/FrontPageCellPageCountTests.swift
    - AppPackage/Tests/HostedViewTests/SlideshowInformationLayoutTests.swift
    - AppPackage/Tests/HostedViewTests/HostedView.swift
    - AppPackage/Tests/HostedViewTests/AccessibilityElements.swift

key-decisions:
  - "The calibration hosts each resolved string as a `Text` tagged with its language (`AttributedString.languageIdentifier`), not `Text(verbatim:)`. A verbatim `Text` has no language and takes the device language's Han glyphs, so two characters measured 22.67 pt where a localized `Text` and the measurement give 24 and 23.84 pt (see Deviations)."
  - "Settling samples the bounds and position of every layer (the presentation layer, so a running animation shows), not transforms: a spinner turning in place does not unsettle a view, a layout that keeps moving does."
  - "The Front Page pin's keys are `Resources/Localizable/pages` only; the cell's other field is a language name (data, not a catalog string of the cell)."

requirements-completed: [VIS-18-01]
status: complete
---

# Phase 19 Plan 37: Hosted pins on the catalog picks Summary

**The blocking hosted pins now choose their locales from `CatalogText.pinLocales(for:)`, lay out and read their edges in the locale's direction, settle until their layout stops changing, fail loudly when the accessibility runtime is unavailable, and the measurement behind the picks is shown to match SwiftUI within 1 pt in all six shipped locales; the measurement module is linked to the hosted test target alone and Release refuses it.**

## Accomplishments

- **Task 1, the tracer** (`305a5a763`): `CatalogTextSupport` linked to `HostedViewTests` exactly as `VisualSnapshotSupport` is (`A1800000000000000000000F`, `A18000000000000000000010`, neither existed). `CatalogTextSupport` added to `FORBIDDEN_LINKAGE`; the new `test_linked_catalog_text_measurement_module_fails` was seen failing (`link-object` not found) before the change. The Front Page pin takes `try CatalogText.pinLocales(for: pinKeys)` (`try` works in the arguments expression; the key list needs `nonisolated`). The picks for `Resources/Localizable/pages` are `en, de, ja, ko`: 4 locales times 24 environments = 96 cases, from 6 times 24 = 144.
- **Task 2** (`071a9f8ab`): `LeadingEdge` (`direction(ofLocale:)`, `offset`, `trailingOffset`, `clearance`, `rect(of:)`) with tests: the arithmetic on a synthetic layout, the locale directions (`ar` and `he` included), and a hosted `HStack` in `.leftToRight` and `.rightToLeft` whose first child is at the right edge and reads offset 0 in the second. Both slideshow cases take `pinLocales(for:)` over the keys they render: the compact card over `home_metadata_rating`, `_pages`, `_category`, the regular card over `_pages`, `_category`. Both give `en, de, ja` (the regular case was `en, de`; `ja` is the Large and AX5 tallest pick, so the case grew by one). Every pin sets `\.layoutDirection` from the locale and reads its leading edges through `LeadingEdge`. `HostedView.withRoot` waits 0.2 s, then samples layer geometry every 0.05 s until two samples match, at most 2 s (`settleTimeout`), else throws `HostedView.Failure.didNotSettle(size:timeout:)`. `AccessibilityElements.enable(library:symbol:)` throws `runtimeUnavailable` for a missing library or symbol; `read` calls it once per process and a failure repeats on every call.
- **Task 3** (`5eb45e85b`): `CatalogTextCalibrationTests`, 30 cases (five keys by six locales, every plural and substitution variant of each), each resolved string hosted as a `fixedSize` `Text` in its role's font at Large and compared with `CatalogTextMeasure.width` within 1 pt. All 30 pass; the largest difference seen in the diagnostic was 0.16 pt (24.0 hosted, 23.84 measured).

## Checks run

All on `EhPanda iPhone Air (phase19)` (iOS 27.2), `-testPlan FeatureTests`, `-collect-test-diagnostics never`, one `xcodebuild` at a time.

- `python3 -m unittest discover -s Scripts/visual -p 'test_release.py'`: 21 tests, OK (was 20).
- `grep -c CatalogTextSupport EhPanda.xcodeproj/project.pbxproj`: 5 (the plan expected at least 4).
- Front Page pin (`FrontPageCellPageCountTests`): Passed, locales `en, de, ja, ko`, 24 environments each.
- Whole `HostedViewTests` after the last commit: `TEST SUCCEEDED`, 43 of 43 passed, 0 failed, 0 skipped.
- `CatalogTextCalibrationTests` alone: `TEST SUCCEEDED`, 30 of 30 cases.
- Strict SwiftLint (the build plug-in's binary, `--no-cache`) over `AppPackage/Tests/HostedViewTests`: 0 violations in 22 files. The build's own lint plug-in also ran in every build.
- `grep -rn -F '"zh-Hant"' AppPackage/Tests/HostedViewTests`: no result; no hosted test lists the six locales; no `@Test(arguments: ["en"` remains; the fixed `addingTimeInterval(0.2))` wait is gone.
- No em dash, middle dot or absolute home path in any file this plan changed.
- Red runs (each new test seen failing before its implementation): the settle test and the two accessibility tests failed against stubs that kept the old behaviour (a 0.2 s wait and a silent return). The `LeadingEdge` tests were written together with their implementation; to see them fail, the right-to-left branch of `offset` was temporarily made a copy of the left-to-right one, and the synthetic-layout case and the hosted right-to-left case failed, then the file was restored from a copy.

## Deviations from Plan

- **[Rule 1, technical, test side] The calibration tags the text with its language.** The first run of `CatalogTextCalibrationTests` failed 6 of 30 cases, all `zh-Hans` and `zh-Hant`, with the plan's instruction to stop and report the cases. Measured:

  | key | locale | text | measured | hosted `Text(verbatim:)` |
  |---|---|---|---|---|
  | `home_metadata_category` | zh-Hans | 类别 | 23.84 | 22.67 |
  | `home_metadata_category` | zh-Hant | 類別 | 23.84 | 22.67 |
  | `home_metadata_pages` | zh-Hant | 頁數 | 23.84 | 22.67 |
  | `home_metadata_rating` | zh-Hant | 評分 | 23.84 | 22.67 |
  | `app_activity_logs_view.run` | zh-Hans | 第 88 次运行 | 96.96 | 94.33 |
  | `app_activity_logs_view.run` | zh-Hant | 第 88 次執行 | 96.96 | 93.33 |

  A throw-away diagnostic (deleted, not committed) showed the cause is the test, not the measurement. `Text(verbatim:)` carries no language, so SwiftUI takes the Han glyphs of the device language: the same 22.67 pt came from a `UILabel` and from CoreText without a language attribute. The same strings as a `Text` tagged with `languageIdentifier` gave 24.0 and 97.0 pt, and the real localized `Text(.homeMetadataCategory)`, `Text(.homeMetadataPages)` and `Text(.RLocalizable.pages(count: 88))` in `zh-Hans` and `zh-Hant` gave 24.0, 24.0 and 30.67 pt, as the measurement (which sets the locale as the language attribute) models. The measurement and tolerance are unchanged; only the hosted text is now tagged, which is what a localized `Text` carries. Because the tag is the only thing that makes the comparison faithful, a future change that makes the app's localized text stop carrying its language would not be caught by this test; the pins that host the real resources (`FrontPageCellPageCountTests`, the slideshow cases) would still show it. File: `CatalogTextCalibrationTests.swift`, commit `5eb45e85b`.
- **Waiting for `xcodebuild`.** The plan's verify scripts wait for any `xcodebuild` process on the Mac. Other projects' runs were present throughout, so only this plan's own runs were serialised.
- **The plan's task-1 hint on `try`.** It was unknown whether `try` is allowed in a `@Test` arguments expression; it is, and the only change needed was `nonisolated` on the key list (the macro expansion reads it outside the main actor).
- **Red runs** for the right-to-left helper were by temporary sabotage rather than a stub (see Checks).

## Risks and notes for later plans

- **The Front Page cell is not right-to-left safe.** `HomeFrontPageCellLayout` places its subviews at `bounds.minX` with a `.topLeading` anchor, which a custom `Layout` does not mirror. No shipped locale is right to left, so the pin passes, but the first right-to-left pick would make `everyCellKeepsItsFieldsWholeAndOnItsLeadingEdge` fail on the cover and fields (the pin now reads edges in the locale's direction, so the failure would be real). No production code was changed here.
- The Front Page pin keys only `pages`: the cell's language field (`AppModels/Localizable/language.german`) is not in `catalog-text-roles.json` as a caption key, so its picks would use the body role. Adding it to the manifest is a 19-34 file and was left alone.
- The picks are `en, de, ja, ko` for the Front Page key and `en, de, ja` for both slideshow key sets, so no case is at the four-locale cap. If a pin key's picks ever exceed four locales, `pinLocales` caps, and the 19-34 test that every pick is pinned names the key.

## State tooling

`state advance-plan` refused (`plan_position_unreadable`) and `state update-progress` skipped (milestone `v3.0.0` against a ROADMAP with no milestone headings), as expected for this worktree; neither was worked around and STATE.md was not hand-edited. `state record-metric`, `state record-session` and `roadmap update-plan-progress` ran (the progress row now reads 33/43). `requirements mark-complete` was not run: VIS-18-01 is declared by plans of this phase that have no summary yet, so it stays Pending.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-74 is mitigated: `CatalogTextSupport` is linked only to `HostedViewTests`, `FORBIDDEN_LINKAGE` names it with a test, and 19-46 runs the full Release scan (V-23).

## Self-Check: PASSED

Commits `305a5a763`, `071a9f8ab` and `5eb45e85b` are in the branch history, signed (`G`), with +08:00 author and committer dates; the created files exist; the acceptance criteria V-6, V-8, V-23 (unit part) and V-24 were re-run on the final tree.
