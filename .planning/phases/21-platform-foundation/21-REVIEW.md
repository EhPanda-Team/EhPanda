---
phase: 21-platform-foundation
reviewed: 2026-12-15T05:55:00+08:00
depth: deep
iteration: 4
files_reviewed: 9
files_reviewed_list:
  - .planning/ROADMAP.md
  - .planning/phases/21-platform-foundation/21-REVIEW-FIX.md
  - .swiftlint.yml
  - AppPackage/Sources/AppModels/Gallery/PagePixelSize.swift
  - AppPackage/Sources/AppTools/Platform/PlatformImage.swift
  - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
  - AppPackage/Tests/AppModelsTests/PagePixelSizeTests.swift
  - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
  - Scripts/lint/test_uikit_boundary.py
findings:
  critical: 0
  warning: 0
  info: 1
  total: 1
  necessity: 0
status: issues_found
---

# Phase 21: Code Review Report (iteration 4, the fixes of iteration 3)

**Reviewed:** 2026-12-15T05:55:00+08:00
**Depth:** deep
**Files Reviewed:** 9 (`git diff 5e0774b6d 0678a20e2`: the four fix commits `f270480e6`, `9d67d332b`, `1d6f1eb24` and the record `0678a20e2`)
**Status:** issues_found

## Summary

The four fixes land at the root cause and I found no defect in the code. One info item remains, in a ROADMAP line (an enumeration that reads as complete and is not). Nothing needs a code change.

What I checked, and how:

- **IN-01 (NSLock off the allow list).** `Lock|` is gone from the lookahead of `uikit_boundary` and the sample moved to `MUST_MATCH`. I put `Lock|` back in a scratch export: `test_samples_that_name_a_platform_type_match` fails on `let lock = NSLock()` (the other seven failures of that scratch run are the allow-list path test, which cannot find the repository paths in a bare export, not the change). No file under `App` or `AppPackage` names `NSLock`, so the tree stays clean: SwiftLint over every module and the root paths through `lint_check.lint`: 0 findings.
- **IN-02 (REVIEW-FIX hashes).** Every hash in `21-REVIEW-FIX.md` (13 distinct) resolves with `git cat-file -e` and is an ancestor of HEAD; each `Commit:` line names the commit whose subject matches the finding (`354c36e08` WR-01, `e3806cd83` IN-01, `c0a324a7b` IN-03, `19a431bf8` IN-04, `930b18701` IN-05, `f270480e6`, `9d67d332b`, `1d6f1eb24`). The one line that cannot hold a hash ("this record's commit") is the record's own and is right.
- **IN-03 (ROADMAP deferrals).** Two added lines, nothing else. The plist trim sits in Phase 26 (it owns MAC-01, the macOS bundle, MAC-13, no alternate icon setting, and MAC-15; `REQUIREMENTS.md` traceability maps all three to Phase 26). Running `AppToolsTests` and `AppComponentsTests` for macOS sits in Phase 27 (MAC-16 is mapped there, as is its success criterion 5). Phase 32 owns MACDIST-01 to 05 (signing, notarization, DMG, Sparkle, release job) and has no plist content, so no line there is right. `Build macOS` is the real check name (`platforms.yml:35`). The lines carry no date and no who-decided note. One enumeration is incomplete (IN-01 below).
- **T-21-70, the bitmap check.** I probed `NSImage(data:)` on the macOS host (27.2.1) for the representation class of every format I could produce or find: PNG, JPEG, GIF (still and 3 frames), TIFF (1 and 3 pages), BMP, HEIC, HEICS, AVIF, JPEG 2000, TGA, PSD, OpenEXR, PBM, WebP (still and animated), JPEG XL, a camera raw (NEF), APNG: every one is `NSBitmapImageRep` (several of them one per frame or page), so `allSatisfy` accepts all of them. SVG is `_NSSVGImageRep` and PDF is `NSPDFImageRep`: refused. `NSImage(data:)` returns nil for EPS, ICO (my 1x1 sample), plain text and empty data. A multi-representation image with a bitmap and a vector representation cannot be made from one byte string (a PNG with a PDF or an SVG appended decodes as the PNG alone, a PDF header in front of a PNG decodes as a PDF alone, size 0 by 0), so that case does not arise through `PlatformImage(imageData:)`; were it to, `allSatisfy` refuses it, the safe side. An empty representation list is refused too. The animated path (`SDAnimatedImage(data:)` in `decodedImage`) does not go through this check, but SDWebImage's coders decode GIF, APNG and WebP bitmaps only, and the gate in front of it is a byte signature, so a vector file never reaches it.
- **T-21-70, the size.** `PagePixelSize(rounding:)` rounds each side and converts with `Int(exactly:)`: NaN, both infinities, `1e20`, `1e300` and `9.3e18` (above `Int.max`) give nil without trapping; zero, `0.4`, `-5` and `-0.0` convert to a non-positive `Int` and the failable `init(width:height:)` gives nil. Nothing else in the reader does integer arithmetic on the size (`UnloadedPage` converts to `CGFloat`). `readerPixelSize` is the only caller, and nil takes the branch it already had for "an image without a pixel to draw": `onFailed()` before anything is stored. The decode refusal sends a vector page down the older path, `fetchReaderImageAsset` returns nil and `readerImageData` throws `parseFailed` before the bytes are cached, so a vector page is never cached, drawn or measured. The other callers of `decodedImage` (pasteboard, library save, export) now refuse a vector page on macOS as they already do on iOS.
- **iOS and visionOS unchanged.** The UIKit branch of `PlatformImage.swift` is not touched (both hunks are after `#elseif canImport(AppKit)`). In the shared reader code, for every finite size that fits an `Int` the new `PagePixelSize(rounding:)` gives what `PagePixelSize(width: Int(w.rounded()), height: Int(h.rounded()))` gave (`Int(exactly:)` of an integral `Double` equals `Int(_:)`); the only inputs whose result changes are the ones that trapped before, and they now fail the page. No UIKit decoder reports such a size, so the iOS result is identical for every size it can produce.
- **The new tests fail without their change.** Own run on the macOS host (scratch export of HEAD under the shared mutex, SwiftPM testing helper): with the fix, `PlatformImageTests` 14 passed and `PagePixelSizeTests` 7 passed; with the `holdsOnlyBitmaps` check removed, `aPDFPageGivesNoImage` and the three `anSVGGivesNoImage` cases fail (4 issues, the rest pass); with `Int(pixelSize.width.rounded())` in `PagePixelSize(rounding:)` the test process traps (exit 133). The fixer's iOS result (the SVG and PDF tests pass on the Simulator) is in its result bundle.
- **AppModelsTests on macOS.** See the section below.
- **Hygiene.** No em dash, no private identifier, no home path, no timezone note, no short form of macOS in the added lines or the four commit messages; the worktree path in the record is a path, not an identifier. The commit scan prints nothing for `origin/develop..HEAD`; the four commits are `G` and dated `+08:00`.

Own runs:

- SwiftLint 0.65.1 with the repository config over every module and the root paths (`lint_check.lint`): 0 findings.
- `python3.10 -m unittest discover -s Scripts/lint -p 'test_*.py'`: 168 tests, OK (the SDK tests ran).
- `platform_build_check.py --platform macos` (AppFeature and EhPanda): exit 0, "No compiler warning or error in repository code for macOS", the public API guard and the bundle key check clean.
- `platform_build_check.py --platform visionos`: exit 0, "No compiler warning or error in repository code for visionOS", guard and bundle check clean.
- iOS Simulator `EhPanda iPhone Air`, `FeatureTests` plan, `-only-testing` `AppToolsTests`, `ReadingFeatureTests` and `AppModelsTests`: `** TEST SUCCEEDED **`, result bundle summary 433 passed, 0 failed, 0 skipped (the fixer's number, reproduced).

## `UserRatingTintColorTests` imports UIKit, so `AppModelsTests` does not build on macOS: a Phase 21 gap?

No. It belongs to a later phase: Phase 27, through MAC-16. Evidence:

- **The phase boundary.** `21-CONTEXT.md` (domain): "Running unit or UI tests on macOS or visionOS belongs to MAC-16 and VISION-07"; D-07 (owner decision): "Build only: no unit or UI tests run on macOS or visionOS in this phase"; D-02: "iOS test targets, UI test plans and the capture plan stay iOS-only"; deferred ideas: "Unit tests on macOS and the visionOS Simulator: MAC-16 (Phases 26/27) and VISION-07 (Phase 33)". `21-VERIFICATION.md:131` says the same.
- **The goal and criteria.** The Phase 21 goal and its four success criteria (`ROADMAP.md`, Phase 21) are that the package and the app build for macOS and the visionOS Simulator, a CI build gate, a UIKit-only change in a shared module failing that build, and a neutral vocabulary. None asks a test target to build or run off iOS. The gate builds the `AppFeature` and `EhPanda` schemes, which contain no test target. PLAT-01 to PLAT-03 (`REQUIREMENTS.md`) say the same.
- **The owner.** MAC-16 (`REQUIREMENTS.md:53`, traceability to Phase 27) is "covered by a macOS unit test plan and a macOS UI test plan that pass", and Phase 27 success criterion 5 repeats it; VISION-07 (Phase 33) is the visionOS twin.
- **The file is a deliberate iOS test, not a miss of the phase.** It predates the phase (`008f84d78`) and plan 21-07 kept it unchanged on purpose ("the plan's commits leave `UserRatingTintColorTests.swift` unchanged", `21-07-PLAN.md:138`; its summary: "unchanged and green"), because it pins the iOS values per appearance with `UIColor`.
- **It is not alone.** 13 test directories under `AppPackage/Tests` import UIKit (AppFeatureTests, DownloadsFeatureTests, GalleryFeatureTests, HomeFeatureTests, HostedViewTests, ImageClientTests, ReadingFeatureTests and others). In my scratch export, `AppModelsTests` built and ran on macOS as soon as that one file was removed, so for this target it is the only blocker. Making each target buildable on macOS is the work of MAC-16, which has the whole plan to do it in. No change is needed here, and the Phase 27 notes need not name it (success criterion 5 and MAC-16 cover it).

## Disposition of the iteration-3 findings

| Id | Iteration-3 finding | Disposition | Evidence |
|---|---|---|---|
| IN-01 | `NSLock` on the `uikit_boundary` allow list, unused | Fixed at the root cause | `.swiftlint.yml:445` has no `Lock`; sample moved to `MUST_MATCH`; mutation fails the sample test; 0 SwiftLint findings. |
| IN-02 | `21-REVIEW-FIX.md` named commits not in the branch | Fixed at the root cause | All 13 hashes in the file resolve and are ancestors of HEAD; each `Commit:` line matches its finding's subject. |
| IN-03 | the two deferrals tracked in review documents only | Fixed in the right phases; one enumeration is incomplete (IN-01 below) | `ROADMAP.md` Phase 26 notes (MAC-01, MAC-13, MAC-15) and Phase 27 notes (MAC-16); Phase 32 rightly has none. |
| T-21-70 | macOS reader pages decoded SVG and PDF; `Int(_:)` traps on a huge declared size | Fixed at the root cause (both halves) | Bitmap-only decode on macOS, `PagePixelSize(rounding:)` with `Int(exactly:)`; formats probed; new tests fail without the change (4 issues; a trap); iOS and visionOS code paths unchanged. |

## Info

### IN-01: the Phase 26 line lists five groups of keys as if they were all of them

**File:** `.planning/ROADMAP.md` (Phase 26 notes, the plist line)
**Category:** accuracy of a tracked deferral (Info)
**Issue:** The line says to trim `App/Info-macOS.plist` of "the keys that describe nothing on macOS (background task identifiers, scene manifest, launch screen, orientations, alternate icons)". The plist holds more keys that describe nothing on macOS: `LSRequiresIPhoneOS` (true), `UIRequiredDeviceCapabilities` (`armv7`) and `CADisableMinimumFrameDurationOnPhone`. The parenthesis is the five groups the iteration-2 finding named, and a planner of Phase 26 reading it as the list trims those and leaves `LSRequiresIPhoneOS` and `UIRequiredDeviceCapabilities` in a macOS bundle. The phase, the requirement ownership and the pointer are right; only the enumeration is short.
**Fix:** The orchestrator's call, no code: say "for example" before the parenthesis, or add `LSRequiresIPhoneOS`, `UIRequiredDeviceCapabilities` and `CADisableMinimumFrameDurationOnPhone`. ROADMAP.md is not edited by this review.

## Not checked

- `lint_check.py` end to end (it builds every test plan) was not run; its parts were (SwiftLint over the tree, the Python tests, and both platform gates).
- No UI tests and no snapshot matrices.
- Formats I could not produce or find a sample of (a real-world animated WebP aside from the library's samples, ICNS, Radiance, DDS and the like): they follow the same `NSImage` path, but I did not probe them. A format whose macOS decoder returns a non-bitmap representation would be refused; none of the 20 or so I tried does.
- Large vector pages were not drawn (the fix removes the drawing, so there is nothing left to measure).

---

_Reviewed: 2026-12-15T05:55:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: deep_
_Iteration: 4_
