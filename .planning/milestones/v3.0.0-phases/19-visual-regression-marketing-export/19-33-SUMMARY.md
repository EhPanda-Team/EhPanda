---
phase: 19-visual-regression-marketing-export
plan: "33"
subsystem: testing
tags: [string-catalog, xcstrings, lint-workflow, python, localization]

requires:
  - phase: 19-27
    provides: "the Lint workflow's script-test discovery that picks up a new `test_*.py` directory"
provides:
  - "`Scripts/catalog/check_catalogs.py`: the deterministic string-catalog check (exit 0 clean, 1 problems, 2 usage or unreadable) with eight rules, no exemption table"
  - "`Scripts/catalog/test_check_catalogs.py`: 43 tests, a failing and a passing fixture per rule, the output contract, and one test over the real repository"
  - "`point_value` is a labeled substitution in all six locales, called as `pointValue(value:)`"
affects: [19-43, 19-46]

actuals:
  tasks: 3
  commits: 5

plan_head_before: 9ed7c89c357700c30bdb196f06f17eba41300ec9
plan_head_after: 44d08052a3caf7472cc09c0b11ee7d701df9d0e6

key-files:
  created:
    - Scripts/catalog/check_catalogs.py
    - Scripts/catalog/test_check_catalogs.py
  modified:
    - AppPackage/Sources/ReadingSettingFeature/Resources/Constant.xcstrings
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
    - AppPackage/Sources/AppModels/Resources/Localizable.xcstrings
    - AppPackage/Sources/AppModels/Support/Greeting.swift
    - AppPackage/Tests/AppModelsTests/GreetingContentTests.swift
    - AppPackage/Sources/SettingFeature/Resources/Constant.xcstrings
    - AppPackage/Sources/SettingFeature/Components/AboutView.swift

key-decisions:
  - "The non-empty rule stays as written and there is no exemption: the 8 empty values the real tree held were fixed at their root (owner decision B, 2026-11-30), see Deviations."
  - "A `shouldTranslate: false` key missing a locale is reported once, as `non-translated`; a translatable key missing a locale is `missing-locale`. The two rules would otherwise report one fault twice (owner accepted this reading)."
  - "A catalog shape the checker does not understand (a variation kind other than `plural`, a variant that is more than a `stringUnit`, a localization with unknown members) exits 2 instead of passing, so the check cannot pass by not having looked."
  - "The only exemption is the rule-level one AGENTS.md names: `bare-numeric` is not applied to the shared `Resources` catalog, written as that rule's definition with the reason in a comment."

requirements-completed: [VIS-18-01]
status: complete
---

# Phase 19 Plan 33: The string-catalog check and the point_value fix Summary

**Every push now runs a stdlib checker over all 24 string catalogs (1,075 keys) for the eight AGENTS.md catalog rules, through the Lint workflow's existing script-test discovery, and the tree passes it with no exemption table because the three entries that broke a rule were fixed at their root.**

## Accomplishments

- **Task 1, the tracer** (`572a91394`): `check_catalogs.py` finds `AppPackage/Sources/*/Resources/*.xcstrings` and `App/InfoPlist.xcstrings`, reads the shipped locales from `knownRegions` minus `Base` (source language first, then alphabetical), and prints one sorted line per problem plus `<N> problems in <C> catalogs, <K> keys`; `missing-locale`, `not-translated` and `empty-value` first. `find Scripts actions-tool -name 'test_*.py' -exec dirname {} \; | sort -u` now lists `Scripts/catalog`.
- **Task 2, the fix** (`467396beb`): `point_value` is `%#@value@pt` with a `lld` substitution whose `other` variant is `%arg`, in all six locales (still `shouldTranslate: false`, `extractionState: manual`); the call site is `Text(.Constant.pointValue(value: value))`. The rendered text stays `0pt` to `20pt`. The commit lists exactly its two files.
- **Task 3, the remaining rules** (`44d08052a`): `non-translated`, `specifier-mismatch` (normalised, plural-aware: positional equals plain, `%arg` is its substitution's `formatSpecifier`, `%%` ignored, `other` compared with the source language, every other category a sub-multiset of `other`, substitution names equal), `bare-numeric`, `string-substitution`, `plural-categories`. The fixtures were written first and failed (24 failures) before the rules went in. The old `point_value` shape (read from its parent commit) fails with six `bare-numeric` lines; the days-style key (`en` `one` and `other`, `ja` `other`) passes.

## point_value fix commit

467396beb9e93ec3d89e141e2a97825fb932f445

## Checks run

- `python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'`: 43 tests, OK.
- `python3 Scripts/catalog/check_catalogs.py`: `0 problems in 24 catalogs, 1075 keys`, exit 0. The eight rule names appear on eight code lines of the checker.
- `xcodebuild build-for-testing` (FeatureTests plan, `EhPanda iPhone Air (phase19)`, iOS 27.2) after the string fixes and again after Task 2: TEST BUILD SUCCEEDED.
- `xcodebuild test -only-testing:AppModelsTests/GreetingContentTests` on the same simulator: TEST SUCCEEDED, 9 of 9 (4 existing, 6 per-language cases; the existing four assert the joined rewards list unchanged).
- Strict SwiftLint (the build plug-in's binary, `--no-cache`) over `AppModels`, `SettingFeature`, `AppModelsTests` and `ReadingSettingFeature`: 0 violations each.
- No em dash and no absolute home path in the files written.

## Deviations from Plan

- **Owner decision B (2026-11-30), two string fixes before Task 1** (`4ad1f5046`, plan files list amended in `4fe5d47ad`). With the non-empty rule as written, the real tree had 8 empty values, which the research prototype had missed.
  1. `special_thanks.luminescent_yq_link` (empty in all six locales on purpose: the row names a person and has no link). It was not dead: `AboutView.swift` read it. The key is removed, `Info.urlString` and `LinkRow.urlString` are optional, and the row passes `nil`; `LinkRow` already showed plain text when no URL parses, so the rendering is identical.
  2. `greeting.start` and `greeting.end` (Japanese and Korean had an empty start because their verb comes last) are replaced by one format string per locale, `greeting.gain_content`, called as `.greetingGainContent(rewards)` from `Greeting.gainContent`: en "You gain %@!", de "Du erhältst %@!", ja "%@を手に入れた！", ko "%@ 획득!", zh-Hans "你获得了 %@！", zh-Hant "你獲得了 %@！", each equal to the old start + rewards + end. The rewards list is still joined with `greeting.and` and `greeting.separator` as before. A parametrised test checks the sentence in all six languages.
  - Consequences: the plan's expected count of keys is 1,075 (1,077 minus three removed plus one added), amended in the plan's verify lines; D-41's "no other catalog changes" is amended to name these two fixes.
- The plan's Task 2 verify waits with `while pgrep -x xcodebuild`; an unrelated project's long UI test run was on the machine, so only this project's `xcodebuild` was waited for (none was running).
- Task 2's verify runs a build and lint, not tests; the Greeting tests were run in addition because of the string fixes.

## Out of scope, noted

- No test covers `AboutView` rendering; the build and the unchanged `LinkRow` fallback are the evidence for the identical row.
- `.planning/phases/16-dynamic-type-accessibility/16-CONTRAST-AUDIT.md` still mentions the "Luminescent_yq" row text, which is unchanged.

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. T-19-69 is mitigated: the checker has no exemption table, the real-repository test fails on any new violation, and a malformed or unrecognised catalog exits 2, never 0.

## Self-Check: PASSED

Commits `4ad1f5046`, `4fe5d47ad`, `572a91394`, `467396beb` and `44d08052a` are in the branch history, signed (`G`) with +08:00 author and committer dates; the created files exist.
