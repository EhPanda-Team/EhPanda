---
phase: 03-native-reader-paging-swap-spike-gated
verified: 2026-12-08T18:40:42+08:00
status: passed
score: 4/4 must-haves verified
behavior_unverified: 0
overrides_applied: 0
requirement: DEP-05
basis: records
notes: "Written on 2026-12-08 from the phase's existing records (03-UAT.md, 03-GO-NO-GO.md, the 03-01 to 03-05 SUMMARYs and their commits). No new check was run for this report and it claims nothing beyond those records. The device rows are owner-verified on iPhone Air, iOS 26.5, over 4 rounds ending 2026-07-12."
---

# Phase 3: Native Reader Paging Swap (spike-gated): Verification Report

**Phase Goal:** Replace SwiftUIPager with a native horizontal paging `ScrollView` for reading, validated by a spike first, preserving all paging UX. (Requirement DEP-05)
**Verified:** 2026-12-08 (assembled from records dated 2026-07-12 and 2026-07-13)
**Status:** passed
**Re-verification:** No. This is the first VERIFICATION.md for the phase; the phase was closed on its UAT and GO/NO-GO records.

## Basis

This report adds no new evidence. Every row below cites a record that already existed:

- `03-GO-NO-GO.md`: the D-11 all-or-nothing parity checklist, 16 rows, all `Pass`, decision **GO**, signed by the owner on device on 2026-07-12.
- `03-UAT.md`: `status: passed`, 16 of 16 rows passed, 0 issues, 0 pending. It holds the per-row evidence the checklist was transcribed from.
- `03-01` to `03-05` SUMMARYs: all `status: complete`, all with `requirements-completed: [DEP-05]`.
- Commits `4e873b902` (drop SwiftUIPager, DEP-05) and `27aa184df` (remove spike throwaway logs), both 2026-07-12.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence (record) |
| --- | --- | --- | --- |
| 1 | A feasibility spike confirms a native horizontal paging `ScrollView` reaches reading-paging parity (horizontal, RTL, dual-page, page-index mapping, gesture coexistence) before commit, or surfaces the gap | VERIFIED (owner) | `03-GO-NO-GO.md`: the spike from plans 03-02 to 03-04 was walked against all 16 parity rows before SwiftUIPager was removed; decision **GO** on 2026-07-12. Two findings surfaced during the walk and were settled before sign-off: G-03-C5 (loop re-center defect) fixed and re-verified on device; G-03-C2 (binary-step fade) accepted as is. The spike is KEEP. |
| 2 | Reading paging behaves identically: horizontal and RTL direction, dual-page mode, and correct page-index mapping | VERIFIED (owner) | `03-UAT.md` rows R1 (horizontal), R2 (RTL and logical index), R3 (dual-page landscape snap, FB16486510 not observed), R4 (RTL by dual-page spread order), R5 (index mapping incl. cover math), R6 (slider seek), R7 (autoplay), R8 (tap-to-turn), R9 (resume seed), R11 (vertical shared index): all `pass`. Mapping is also covered by `PageHandlerTests` (8 tests, 58 cases) and `ContainerDataSourceTests` (4 tests, 13 cases), green per `03-01-SUMMARY.md`. |
| 3 | Reader gestures (zoom, pan, tap) continue to coexist with paging | VERIFIED (owner) | `03-UAT.md` row R10: paging frozen while zoomed, zoomed image pans, scale returns to 1x, RTL edge taps turn correctly, center tap toggles the panel. All four checklist observations recorded. |
| 4 | SwiftUIPager is removed from the dependency set | VERIFIED | `03-UAT.md` outstanding section and `03-GO-NO-GO.md`: SwiftUIPager dropped from `AppPackage/Package.swift`, both `Package.resolved` files, the `AboutView` acknowledgement row and the two `acknowledgement.swiftUIPager` xcstrings keys in commit `4e873b902`. |

**Score:** 4/4 truths verified (1 by the removal commit, 3 by the owner's device sign-off backed by the unit suites above). 0 behavior-unverified.

### Carousel (in scope through plan 03-02)

The Home carousel moved off SwiftUIPager in the same phase. `03-UAT.md` rows C1 (centered snap and symmetric peek), C2 (off-center fade, binary step accepted), C3 (20pt spacing), C4 (pageIndex synchronization) and C5 (infinite-loop invisibility, after the G-03-C5 fix) all `pass` with owner device sign-off on 2026-07-12.

## Requirements Coverage

| Requirement | Source plans | Status | Evidence |
| --- | --- | --- | --- |
| DEP-05: Replace SwiftUIPager with a native horizontal paging `ScrollView` (spike-gated) | 03-01 to 03-05 | SATISFIED | All 16 D-11 parity rows passed with owner sign-off (GO, 2026-07-12); SwiftUIPager removed in `4e873b902`. REQUIREMENTS.md already marks DEP-05 complete. |

**Coverage:** 1/1 requirement satisfied.

## Human Verification

None outstanding. The device-judgment rows were done by the owner during the four UAT rounds and are recorded in `03-UAT.md`; this report does not reopen them.

## Gaps Summary

No gaps. One out-of-scope item from the UAT (F-2, a blank slider-preview tray that predates the phase) was fixed anyway and is not a phase-3 regression.
