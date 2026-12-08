---
phase: 01-isolated-dependency-modernization
verified: 2026-12-08T19:51:55+08:00
status: passed
score: 5/5 must-haves verified
covered_files:
  - ".planning/phases/01-isolated-dependency-modernization/01-01-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-01-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-02-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-02-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-03-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-03-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-04-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-04-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-05-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-05-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-06-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-06-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-07-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-07-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-08-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-08-SUMMARY.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-09-PLAN.md"
  - ".planning/phases/01-isolated-dependency-modernization/01-09-SUMMARY.md"
  - "AppPackage/Package.resolved"
  - "AppPackage/Package.swift"
  - "AppPackage/Sources/HomeFeature/GalleryCardCell.swift"
  - "AppPackage/Sources/ImageColors/ImageColors.swift"
  - "AppPackage/Sources/LegacyCFReadStream/LegacyCFReadStream.swift"
  - "AppPackage/Sources/LibraryClient/LibraryClient.swift"
  - "AppPackage/Sources/MarkdownExt/MarkdownUtil.swift"
  - "AppPackage/Sources/NetworkingFeature/DFExtensions.swift"
  - "AppPackage/Sources/TagTranslationFeature/TagTranslation+Markdown.swift"
covered_digest: "v4:sha256:303a57b6448868a788f46c045a66ee69475e936db2b8e9581a6eb74648b935cd"
behavior_unverified: 0
overrides_applied: 0
behavior_unverified_items: []
re_verification:
  previous_status: passed
  previous_score: 5/5
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 01: Isolated Dependency Modernization Verification Report

**Phase Goal:** Shrink and modernize the isolated third-party surface (the swaps that do not couple to other work) with behavior parity.
**Verified:** 2026-12-08 (re-verification of the 2026-07-11 report)
**Status:** passed
**Re-verification:** Yes. The previous report passed 5/5; `verification.status` read it as stale because 037c27dd0 (2026-10-02) rewrote commit hashes in every SUMMARY of the phase after the report was written. This run re-checks every truth against the current tree (develop `d29ccc437`, code identical to `3db67e285`).

## Goal Achievement

### Observable Truths

| # | Truth (Success Criterion) | Status | Evidence |
| --- | --- | --- | --- |
| 1 | SC1: the Chinese conversion path no longer depends on the unmaintained upstream package | ✓ VERIFIED (as amended) | DEP-01 was amended on 2026-12-08: OpenCC was removed from the app by quick 261102 (`0a019046b`, tag database consolidation). `Package.swift` and `Package.resolved` name no OpenCC or SwiftyOpenCC; no source references `ChineseConverter`. The parity truth as written in July (converter output identical) no longer applies because the converter is gone. |
| 2 | SC2: dominant-color extraction unchanged on the local color module | ✓ VERIFIED | `ImageColors/ImageColors.swift` present; `LibraryClient.swift` does `import ImageColors`; no `jathu` pin in `Package.resolved`. `ImageColorsParityTests` passed in Test run 48033268618. |
| 3 | SC3: markdown parsing on swift-markdown with identical TagTranslation output; SwiftCommonMark removed | ✓ VERIFIED | `MarkdownExt/MarkdownUtil.swift` is the only `import Markdown`; swift-markdown `from: "0.9.0"` in `Package.swift`; no CommonMark package resolved (its name survives only in a doc comment). `MarkdownUtilParityTests` and `TagTranslationMarkdownTests` passed in run 48033268618. |
| 4 | SC4: DeprecatedAPI gone; the `getCFReadStream` path inlined warning-free with domain-fronting behavior unchanged | ✓ VERIFIED | `LegacyCFReadStream.swift` wraps the single `CFReadStreamCreateForHTTPRequest` call; `DFExtensions.swift` imports it; no DeprecatedAPI in `Package.resolved`. `DFRequestSemanticsTests` and `DFStreamEventHandlerTests` passed in run 48033268618. |
| 5 | SC5: GalleryCardCell's animated gradient on the current Colorful successor, pin updated | ✓ VERIFIED | `GalleryCardCell.swift` imports ColorfulX and wraps `ColorfulView` in the gated gradient view; `Package.swift` pins ColorfulX exact `6.2.1` (moved on from 6.1.0); the old Colorful package is absent. The visual parity UAT (01-UAT.md test 1) stands; the gate around the gradient is unchanged in kind. |

**Score:** 5/5 truths verified (0 present but behavior-unverified).

### Required Artifacts

| Artifact | Status | Details |
| --- | --- | --- |
| `AppPackage/Sources/ImageColors/ImageColors.swift` | ✓ VERIFIED | present, wired from LibraryClient |
| `AppPackage/Sources/MarkdownExt/MarkdownUtil.swift` | ✓ VERIFIED | sole owner of the `Markdown` product |
| `AppPackage/Sources/LegacyCFReadStream/LegacyCFReadStream.swift` | ✓ VERIFIED | one deprecated call, isolated |
| `AppPackage/Sources/NetworkingFeature/DFExtensions.swift` | ✓ VERIFIED | imports LegacyCFReadStream |
| `AppPackage/Sources/HomeFeature/GalleryCardCell.swift` | ✓ VERIFIED | ColorfulX gradient |
| `AppPackage/Sources/FileClient/TagTranslation+ChtConverted.swift` | removed (expected) | deleted with OpenCC in `0a019046b`; see truth 1 |
| `AppPackage/Package.swift`, `Package.resolved` | ✓ VERIFIED | ColorfulX 6.2.1, swift-markdown 0.9.0 or later; none of the removed packages resolved |

### Key Link Verification

| From | To | Status |
| --- | --- | --- |
| `LibraryClient` | `ImageColors` | ✓ WIRED |
| `TagTranslation+Markdown` | `MarkdownExt.MarkdownUtil` | ✓ WIRED |
| `NetworkingFeature.DFExtensions` | `LegacyCFReadStream` | ✓ WIRED |
| `GalleryCardCell` | ColorfulX `ColorfulView` | ✓ WIRED |

### Behavioral Spot-Checks

No local test ran in this pass (the Mac is shared). Behavioral evidence is the hosted Test workflow run 48033268618 (push, develop `3db67e285`, the same code as the verified tree): FeatureTests plan, `** TEST SUCCEEDED **`, 361 Swift Testing suites passed and none failed, among them `ImageColorsParityTests`, `MarkdownUtilParityTests`, `TagTranslationMarkdownTests`, `DFRequestSemanticsTests` and `DFStreamEventHandlerTests`.

### Requirements Coverage

| Requirement | Source Plan(s) | Status | Evidence |
| --- | --- | --- | --- |
| DEP-01 | 01-01, 01-03 | ✓ SATISFIED (as amended) | OpenCC later removed by quick 261102; no dependency left to modernize |
| DEP-02 | 01-01, 01-04 | ✓ SATISFIED | truth 2 |
| DEP-03 | 01-02, 01-05 | ✓ SATISFIED | truth 3 |
| DEP-06 | 01-02, 01-06, 01-09 | ✓ SATISFIED | truth 4 |
| DEP-07 | 01-07, 01-08 | ✓ SATISFIED | truth 5 |

### Anti-Patterns Found

None blocking. The July Info item (acknowledgements crediting SwiftCommonMark) is resolved: the acknowledgements now list ColorfulX, and SwiftCommonMark appears only in a doc comment of `MarkdownUtil.swift`.

### Human Verification Required

None. The Colorful visual parity check (01-UAT.md test 1, 01-COLORFUL-UAT.md) and the domain-fronting check were recorded as passed in July and nothing in their path changed in kind.

### Gaps Summary

No gaps. Every success criterion holds in the current tree; SC1 holds as amended, because the dependency it modernized was later removed altogether.

---

_Verified: 2026-12-08_
_Verifier: gsd-verifier role, run inline by the orchestrator (no separate agent was dispatched)_
