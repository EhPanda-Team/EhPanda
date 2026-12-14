---
phase: 21-platform-foundation
fixed_at: 2026-12-15T04:22:00+08:00
review_path: .planning/phases/21-platform-foundation/21-REVIEW.md
iteration: 2
findings_in_scope: 6
fixed: 5
skipped: 0
status: all_fixed
---

# Phase 21: Code Review Fix Report

**Fixed at:** 2026-12-15T04:22:00+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit ead546f8f, iteration 2)
**Iteration:** 2

**Summary:**
- Findings in scope: 6 (WR-01, IN-01, IN-02, IN-03, IN-04, IN-05)
- Fixed: 5 (WR-01, IN-01, IN-03, IN-04 and the test half of IN-05)
- No code change on purpose: IN-02 (MAC-16 runs the macOS tests later) and the plist half of IN-05 (Phases 26 and 32 own the macOS bundle)
- Skipped: 0

Every fix is one signed commit. Where the behavior is testable, the test fails without the fix and passes with it, except IN-03 (see below: on iOS the number does not change, so its tests pass before and after, which is what the finding asks for). Work ran in the isolated worktree `.airbuild/worktree/ph21-fix2`, on a branch cut at `56e2fff54`.

## Fixed Issues

### WR-01: the platform gates' step summary opened with the iOS lint gate's clean sentence

**Files modified:** `Scripts/lint/lint_check.py`, `Scripts/lint/platform_build_check.py`, `Scripts/lint/test_lint_check.py`, `Scripts/lint/test_platform_build_check.py`
**Commit:** 219edbd1b
**Applied fix:** `lint_check.summary` takes the clean sentence as a parameter (`clean`, the lint gate's own sentence stays the default as `lint_check.CLEAN`). The platform gate passes `clean_line(target)`: "No compiler warning or error in repository code for macOS." (or visionOS), the sentence its console report already printed, because that is all the `Build macOS` and `Build visionOS` build step checks. SwiftLint and the app-storage isolation rule run in the lint gate, and the public API guard and the bundle key check have their own sections of the summary. A failing run shows the findings table and no clean sentence.
**Evidence:** New tests in `test_platform_build_check.py`: the summary of a clean macOS and visionOS run starts with the platform's own line and has no "SwiftLint", "isolation rule", "public declaration" or "Info.plist" above the `Public API` section; a failing guard run has no "no public declaration" and no "no wrong key" anywhere (the sentence sat above the finding before); a failing build lists its findings and no clean sentence; the allowed third-party warnings still follow the clean line. `test_lint_check.py` pins the lint gate's full sentence and the `clean` parameter. Against the old `platform_build_check.py` and `lint_check.py`, four of the new tests fail (the clean-run, failing-guard, allowed-warnings and `clean` parameter tests) and the failing-build test passes (it is a regression guard); with the fix all pass.
**Status:** fixed

### IN-01: `uikit_boundary` was a deny-list of AppKit names

**Files modified:** `.swiftlint.yml`, `Scripts/lint/test_uikit_boundary.py`
**Commit:** eae79b5b2
**Applied fix:** The rule bans `\bNS[A-Z]\w*` except an allow list, a negative lookahead of whole names: `NSAttributedString`, `NSCache`, `NSCocoaErrorDomain`, `NSData`, `NSDataDetector`, `NSError`, `NSFileAccessIntent`, `NSFileCoordinator`, `NSHTTPCookieManagerCookiesChanged`, `NSHomeDirectory`, `NSLocalizedDescriptionKey`, `NSLock`, `NSMutableURLRequest`, `NSNull`, `NSNumber`, `NSObject`, `NSObjectProtocol`, `NSPredicate`, `NSRange`, `NSString`, `NSTextCheckingResult`, `NSURLErrorDomain`, `NSUserCancelledError`. All are Foundation. The list is what the broadened rule found in the tree (22 names, run through SwiftLint with the repository config) plus `NSLock`, which the existing `MUST_NOT_MATCH` sample uses. The old name list and the separate `NSApp` alternative are gone (the new pattern covers them).
**Evidence:** `test_uikit_boundary.py` keeps every old sample, adds a sample for each AppKit name the review lists (`NSScrollView`, `NSTableView`, `NSCollectionView`, `NSStackView`, `NSBitmapImageRep`, `NSGraphicsContext`, `NSAppearance`, `NSSharingService`, `NSVisualEffectView`, `NSPopover`, `NSPanel`, `NSSlider`, `NSControl`, `NSDocument`, `NSStatusBar`, `NSTrackingArea`, `NSAnimationContext`, `NSTouchBar`, `NSSplitView`, `NSTextAttachment`), samples that a longer name beginning with an allowed one (`NSDataAsset`, `NSStringDrawingContext`) is still banned, and an SDK check: the test extracts the macOS SDK's own AppKit symbol graph (as the public API guard does) and asserts that no allowed name is an AppKit name and that every top-level `NS` name AppKit declares (the graph has 804 top-level names that begin with `NS`) is banned by the regex. Against the old regex these tests fail (all the new AppKit samples, the whole-name test, and the SDK test lists the missed AppKit names); with the fix all 13 pass. SwiftLint with the repository config over every module and the root paths (`lint_check.lint`, the SwiftLint binary of the plug-in): 0 findings before and after the change, so the rule adds no violation to today's tree. A planted `NSScrollView()` in a shared module is reported by the new rule and a planted `NSString()` is not.
**Status:** fixed

### IN-03: `readerPixelSize` read a representation-based scale, with a stale comment

**Files modified:** `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`, `AppPackage/Tests/AppToolsTests/PlatformImageTests.swift`, `AppPackage/Tests/ReadingFeatureTests/ReaderPixelSizeTests.swift`
**Commit:** 2efbbb72a
**Applied fix:** `readerPixelSize` is `PagePixelSize(width: Int(pixelSize.width.rounded()), height: Int(pixelSize.height.rounded()))` over `PlatformImage.pixelSize`, the one source, and the comment is deleted. The extension is internal instead of private so `ReadingFeatureTests` can reach it.
**iOS check, before changing anything:** on iOS `PlatformImage.pixelSize` is `native.size * native.scale`, which is exactly what `readerPixelSize` computed, and `UIImage.size` has the EXIF orientation applied. So the iOS value is identical for a rotated image (both round the same product), and no fix to `PlatformImage` was needed.
**Evidence:** a JPEG written with EXIF orientation 6 (24 by 16 pixels, shown 16 by 24) decodes to `pixelSize` 16 by 24 (`PlatformImageTests.theOrientationOfAnImageIsAppliedToItsPixelSize`), and `ReaderPixelSizeTests` pins the reader's size for an upright JPEG, the rotated JPEG (16 by 24) and an image made from a bitmap. I ran `AppToolsTests` and `ReaderPixelSizeTests` on the iOS Simulator against the previous formula (made internal for the run) and they passed, then the whole `AppToolsTests` and `ReadingFeatureTests` against the new code and they passed: so these tests do not fail without the fix, because on iOS the behavior is the same by design; they pin that it stays so. **The macOS case was run:** `AppToolsTests` on the macOS host (SwiftPM testing helper) passed with the rotated-JPEG test, so a macOS `NSImage` made from the same data also reports 16 by 24; `PlatformImage` needed no change there. `ReaderPixelSizeTests` itself is not run on macOS (`ReadingFeatureTests` has iOS-only dependencies); it needs MAC-16.
**Status:** fixed

### IN-04: AGENTS.md "Platform boundary" did not name the public API guard

**Files modified:** `AGENTS.md`
**Commit:** 1c98cd9ed
**Applied fix:** one sentence at the end of the paragraph, shorter than the suggestion: a public declaration of a shared module never names a UIKit or AppKit type (the public API guard, `Scripts/lint/public_api_check.py`, fails `Build macOS`, `Build visionOS` and the lint gate on it); use the neutral vocabulary or `package` access, as `PlatformImage.native` does. Nothing else in the file changed.
**Status:** fixed

### IN-05: the guard's hard-coded deployment version (test half)

**Files modified:** `Scripts/lint/test_public_api_check.py`
**Commit:** c18ed0475
**Applied fix:** `PlatformTableTests.test_the_deployment_version_is_the_floor_of_every_platform_in_package_swift` reads the `platforms:` list of `AppPackage/Package.swift` and asserts the floor of iOS, macOS and visionOS each equals `public_api_check.DEPLOYMENT`.
**Evidence:** with `DEPLOYMENT` set to `27.1` the test fails for all three platforms; with `27.0` it passes.
**The other half stays as it is:** trimming `App/Info-macOS.plist` (the iOS-only keys the bundle check does not look at) is for Phases 26 and 32, which build the real macOS bundle and own the scene, icon and background decisions. No change here.
**Status:** fixed (test half); plist half deferred to Phases 26 and 32

### IN-02: the tests added for the macOS fixes run on no gate

**Files modified:** none
**Applied fix:** none, as the review says: running them on macOS belongs to MAC-16. Recorded for the phase verification: the macOS results of `FirstLineCapMetricsTests`, `PlatformImageTests` and the macOS leg of `QuickSearchListEditingTests` from iteration 1, and the macOS results of this iteration (`PlatformImageTests` including the rotated-JPEG test), are one-time local evidence. When MAC-16 lands, run `AppToolsTests` and `AppComponentsTests` in `Build macOS`.
**Status:** no code change on purpose

## Gates

Run on HEAD of the worktree after the last code commit, packages from a clone of an earlier derived-data package folder, own derived data under `.capture/fix2/` (deleted after the run).

- `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'`: 168 tests, 0 failures.
- SwiftLint with the repository config over every module and the root paths (the run `lint_check.py` makes, with the plug-in's binary): 0 findings.
- `Scripts/lint/app_storage_isolation.py check`: 0 breaks (`ReaderPixelSizeTests` carries the trait).
- iOS Simulator `EhPanda iPhone Air`, `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -only-testing:AppToolsTests -only-testing:ReadingFeatureTests`: `** TEST SUCCEEDED **`, no failed case.
- `Scripts/lint/platform_build_check.py --platform macos` (`AppFeature` and `EhPanda` schemes): exit 0, "No compiler warning or error in repository code for macOS", the guard and the bundle key check clean.
- Public API guard on the iOS products of the test build: "No public declaration of a shared module names a UIKit type on iOS" (0 findings).
- macOS host: `AppToolsTests` built with `swift build --target AppToolsTests` and run with SwiftPM's testing helper (60 tests in 9 suites passed, the rotated-JPEG test among them).
- Not run: `Scripts/lint/lint_check.py` end to end (it builds every test plan), the visionOS platform gate (nothing touched changes visionOS compilation beyond what the macOS gate compiles: one internal extension and Swift tests), UI tests and snapshot matrices.

---

_Fixed: 2026-12-15T04:22:00+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 2_
