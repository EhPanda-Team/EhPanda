---
phase: 21-platform-foundation
plan: "09"
type: execute
subsystem: live-text
tags: [swift, translation, visionos, fonts, platform]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - LiveTextTranslationAvailability, the availability status name (framework alias on iOS and macOS, module enum on visionOS)
  - the visionOS seam: translation off behind the client (D-22)
  - layout font and DEBUG preview drawing behind Platform

affects: [21-17]
actuals:
  tokens: 45000
  tasks: 2
  commits: 2
key-files:
  created:
    - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextFont+UIKit.swift
    - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextFont+AppKit.swift
    - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextPreviewDrawing+UIKit.swift

  modified:
    - AppPackage/Sources/LiveTextTranslation/LiveTextTranslationClient.swift
    - AppPackage/Sources/LiveTextTranslation/LiveTextTranslations.swift
    - AppPackage/Sources/LiveTextTranslation/LiveTextTranslator.swift
    - AppPackage/Sources/LiveTextTranslation/LiveTextLanguageResolver.swift
    - AppPackage/Sources/LiveTextTranslation/LiveTextTextLayout.swift
    - AppPackage/Sources/LiveTextTranslation/LiveTextTranslationPreviews.swift

key-decisions:
  - "The layout font is a CTFont returned by an internal function plus a separate line-height function, so the CoreText attributes and the line-height ratio read the same font on every platform"
  - "The CoreText font attribute is written as NSAttributedString.Key(kCTFontAttributeName), the same string as the UIKit/AppKit key, so the shared file needs neither import"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "On visionOS translation is off behind the existing client; iOS and macOS keep the framework types and LiveTextTranslationTests are unchanged"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D2
    description: "LiveTextTranslation builds for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py over LiveTextTranslation on macOS and visionOS: no finding, exit 0 (w5 macos2 and visionos2)"
        status: pass
    human_judgment: false

duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 09: Live Text translation compiles everywhere

**`LiveTextTranslation` builds on macOS and the visionOS Simulator: visionOS has translation off behind the client, the layout font and the DEBUG preview drawing sit behind `Platform/`, and iOS keeps its types and tests.**

## Accomplishments

- `LiveTextTranslationAvailability`: `LanguageAvailability.Status` on iOS and macOS, a three-case enum on visionOS. Under `os(visionOS)`: the live `availability` returns `.unsupported` without importing Translation, `liveTextTranslations(for:)` returns the view unchanged, the translator drops `configuration` and the session configuration, each branch commented with Phase 33 (D-22).
- `LiveTextTextLayout.swift` imports no UIKit: `liveTextLayoutFont(size:)` and `liveTextLayoutLineHeight(size:)` come from `Platform/LiveTextFont+UIKit.swift` (the semibold system font and its line height, as before) or `+AppKit.swift`.
- `LiveTextTranslationPreviews.swift` keeps groups, translations and previews; the page drawing and the line width moved into `Platform/LiveTextPreviewDrawing+UIKit.swift` under `DEBUG`; elsewhere the page is nil and the width 0, with the Phase 26 comment (D-13). The lettering struct became internal so the Platform file can name it.

## Verification

| Check | Result |
|---|---|
| Gate, macOS and visionOS, `LiveTextTranslation` | no finding, exit 0 |
| FeatureTests, iPhone (LiveTextTranslationTests, ReadingFeatureTests included) | 2705 passed, 0 failed, 145 skipped; no file under `Tests/LiveTextTranslationTests` changed |
| `lint_check.py` | exit 0 |
| Standalone typecheck of the Platform files for iOS, visionOS and macOS 27 with warnings as errors | clean |

## Task Commits

1. **Task 1: visionOS seam** - `4dc63ddec` (feat)
2. **Task 2: layout font and preview drawing behind Platform** - `45e6c3cd4` (feat)

## Deviations from Plan

- The first gate run failed on both platforms with "static property 'font' is not available due to missing import of defining module" (MemberImportVisibility) for `.font:` in the attribute dictionary; the key is now written with `kCTFontAttributeName` (Rule 1). The attribute string is identical.
- Font function names: `liveTextLayoutFont` returns a `CTFont` (toll-free bridged, as the plan says) and a second function gives the line height, because `NSFont` has no `lineHeight`.

## Issues Encountered

None beyond the above.

## Next Phase Readiness

`ReadingFeature`'s Live Text view (21-17) imports Translation itself and follows the visionOS seam there.

## Self-Check: PASSED
