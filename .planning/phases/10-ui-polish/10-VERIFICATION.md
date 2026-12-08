---
phase: 10-ui-polish
verified: 2026-12-08T18:40:42+08:00
status: passed
score: 11/11 in-scope must-haves verified (criterion 5 deferred to Phase 16)
behavior_unverified: 0
owner_attested_uat_items: 4
overrides_applied: 0
requirements: [POLISH-01, POLISH-02, POLISH-03]
basis: records
notes: "Written on 2026-12-08 from the phase's existing records (10-UAT.md, the 10-12 phase-final gate SUMMARY and the 10-01 to 10-11 SUMMARYs). No new check was run for this report and it claims nothing beyond those records. The four device-visual items (UAT tests 3 to 6) were recorded as passed on the owner's blanket sign-off instruction and were not agent-verified; this report keeps that distinction."
---

# Phase 10: UI Polish: Verification Report

**Phase Goal:** Apply monospaced digits and numeric-text transitions to number-bearing text, reduce `ZStack` usage in favor of `.overlay` and `.background` where a child overlays or underlays primary content, and land the accompanying UI-modernization sweeps (deprecated-API removal, custom corner-modifier removal, `\.inSheet` removal, Label conversions, `SystemNotificationExt` module rename, `#Preview` migration), all at appearance and layout parity. Comprehensive Dynamic Type support is deferred to Phase 16. (Requirements POLISH-01, POLISH-02, POLISH-03)
**Verified:** 2026-12-08 (assembled from records dated 2026-07-17 to 2026-07-20)
**Status:** passed
**Re-verification:** No. This is the first VERIFICATION.md for the phase; the phase was closed on its UAT record.

## Basis

This report adds no new evidence. It rests on:

- `10-UAT.md`: `status: complete`, 7 tests: 6 passed, 1 skipped, 0 issues. Tests 1 and 2 are automated and were re-run at `e24d697c5` (2026-07-20): `xcodebuild test` on iPhone Air, `TEST SUCCEEDED`, 503 tests, 0 failures, 0 code warnings, and the phase grep battery all at zero. Tests 3 to 6 are owner sign-off: "Recorded as passed on the owner's blanket sign-off instruction only", not agent-verified. Test 7 (Dynamic Type) is skipped because commit `178df64e8` moved criterion 5 to the later Dynamic Type phase.
- `10-12-SUMMARY.md`: the phase-final gate (2026-07-18, commit `2fa69bcae`) with the criterion-by-criterion table, 496 tests green at that time, and the grep battery and count checks.
- `10-05-SUMMARY.md` to `10-09-SUMMARY.md` for the Label conversions, empty-string audit, ZStack verdicts, numeric text and `#Preview` migration.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence (record) |
| --- | --- | --- | --- |
| 1 | Counts, page numbers, sizes, ratings and similar numeric text use `.monospacedDigit()` and `.contentTransition(.numericText())` where it makes sense | VERIFIED (static) + owner attestation | 10-07 paired both modifiers on the D-05 changing-value set; the 10-12 pair-check found them co-located in all 6 treated files. Motion judgment: UAT test 6, owner sign-off. |
| 2 | Numeric values animate as numeric transitions on change | VERIFIED (static) + owner attestation | `contentTransition(.numericText())` applied per 10-07; the animation itself is UAT test 6, owner sign-off. |
| 3 | No layout jitter occurs on value change | VERIFIED (static) + owner attestation | `monospacedDigit()` width guarantee per 10-07 and 10-12; the jitter judgment is UAT test 6, owner sign-off. |
| 4 | `ZStack`s that express an overlay or background relationship are converted to `.overlay` or `.background` at layout parity; genuine union-sized stacks remain | VERIFIED + owner attestation | 10-06 per-site verdicts: 3 CONVERT, 32 KEEP; build and lint green. Placeholder sizing and centering: UAT test 5, owner sign-off. |
| 5 | Every screen readable and operable across the full Dynamic Type range | DEFERRED to Phase 16 | Not in this phase's scope since `178df64e8`. Foundation work (10-10, 10-11) recorded; UAT test 7 skipped for this reason. Not claimed here. |
| 6 | The `\.inSheet` environment value is removed, with its logic reimplemented natively | VERIFIED + owner attestation | 10-04 replaced it with the `userInterfaceLevel` trait; grep `inSheet` = 0 at the 10-12 gate and again in UAT test 2. The base-gray shift on modal Detail surfaces is UAT test 4, owner sign-off. |
| 7 | Deprecated SwiftUI APIs are swept, with no new SwiftLint or deprecation warnings | VERIFIED | 10-12 greps 4 to 8 (`.foregroundColor(`, `.accentColor(`, `.cornerRadius(`, `disableAutocorrection`, `.statusBar(hidden`) all 0; 0 code warnings; SwiftLint runs as an error-level build plugin, so `TEST SUCCEEDED` is the lint proof. Re-confirmed in UAT tests 1 and 2. |
| 8 | The custom `cornerRadius(_:corners:)` modifier is removed and replaced by `.clipShape(.rect(cornerRadii:))` | VERIFIED + owner attestation | 10-03; `struct RoundedCorner` = 0 at the 10-12 gate (the 6 `withRoundedCorners` hits are the unrelated Kingfisher helper). Corner appearance: UAT test 3, owner sign-off. |
| 9 | Empty-string literals passed to views are audited | VERIFIED | 10-05 audit returned zero matches; no edits needed. |
| 10 | Text-plus-image buttons (and toolbar text-only or image-only labels) are converted to `Label` where fitting | VERIFIED | 10-05 converted the three `ToolbarItems` buttons and the text-plus-image menu rows in `ControlPanel` and the Detail tag context menu to `Label`, and recorded a convert or leave verdict for every other candidate; build and lint green. |
| 11 | `SystemNotificationExt` is renamed to `SystemNotification` with every reference updated | VERIFIED | 10-01; grep `SystemNotificationExt` = 0 in sources, `Package.swift` and the test plan; the renamed `SystemNotificationTests` target executed in the 10-12 gate and in UAT test 1. |
| 12 | Every `PreviewProvider` is migrated to `#Preview`, with previews enriched | VERIFIED | 10-08 and 10-09; grep `PreviewProvider` = 0 at the 10-12 gate and in UAT test 2. |

**Score:** 11/11 in-scope truths verified; criterion 5 deferred. Six truths (1 to 4, 6 and 8) carry an owner attestation from UAT tests 3 to 6 for their visual part, which no agent observed.

## Requirements Coverage

| Requirement | Source plans | Status | Evidence |
| --- | --- | --- | --- |
| POLISH-01: monospaced digits and numeric transitions on number-bearing text | 10-07, 10-12 | SATISFIED (owner-attested motion) | Criteria 1 to 3 above; UAT test 6. |
| POLISH-02: `ZStack` to `.overlay`/`.background` where it expresses that relationship | 10-06, 10-12 | SATISFIED (owner-attested placeholders) | Criterion 4 above; UAT test 5. |
| POLISH-03: `#Preview` migration, no `PreviewProvider` left | 10-08, 10-09, 10-12 | SATISFIED | Criterion 12 above; UAT tests 1 and 2. |

**Coverage:** 3/3 requirements satisfied. REQUIREMENTS.md already marks all three complete.

## Human Verification

None outstanding inside this phase's scope. The owner's sign-off on UAT tests 3 to 6 is recorded in `10-UAT.md` ("mark all verification passed"); the record states that no agent ran a device walkthrough for those items. The Dynamic Type device UAT belongs to Phase 16.

## Gaps Summary

No gaps in scope. One documentation drift is recorded in the UAT and left as is: 10-12 counted `.privacyMask()` as 41 with a narrower count, while the same code counts 42; the code did not change.
