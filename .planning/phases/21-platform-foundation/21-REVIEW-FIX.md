---
phase: 21-platform-foundation
fixed_at: 2026-12-15T13:50:08+08:00
review_path: .planning/phases/21-platform-foundation/21-REVIEW.md
iteration: 8
findings_in_scope: 2
fixed: 2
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

Every fix is one signed commit. Where the behavior is testable, the test fails without the fix and passes with it, except IN-03 (see below: on iOS the number does not change, so its tests pass before and after, which is what the finding asks for). Work ran in the isolated worktree `.airbuild/worktree/ph21-fix2`, on a branch cut at `56e2fff54`. The commits are the ones on `gsd/phase-21-close` (`354c36e08` to `930b18701` and `c0a324a7b`); this record is `f9c99a4b7`.

## Fixed Issues

### WR-01: the platform gates' step summary opened with the iOS lint gate's clean sentence

**Files modified:** `Scripts/lint/lint_check.py`, `Scripts/lint/platform_build_check.py`, `Scripts/lint/test_lint_check.py`, `Scripts/lint/test_platform_build_check.py`
**Commit:** 354c36e08
**Applied fix:** `lint_check.summary` takes the clean sentence as a parameter (`clean`, the lint gate's own sentence stays the default as `lint_check.CLEAN`). The platform gate passes `clean_line(target)`: "No compiler warning or error in repository code for macOS." (or visionOS), the sentence its console report already printed, because that is all the `Build macOS` and `Build visionOS` build step checks. SwiftLint and the app-storage isolation rule run in the lint gate, and the public API guard and the bundle key check have their own sections of the summary. A failing run shows the findings table and no clean sentence.
**Evidence:** New tests in `test_platform_build_check.py`: the summary of a clean macOS and visionOS run starts with the platform's own line and has no "SwiftLint", "isolation rule", "public declaration" or "Info.plist" above the `Public API` section; a failing guard run has no "no public declaration" and no "no wrong key" anywhere (the sentence sat above the finding before); a failing build lists its findings and no clean sentence; the allowed third-party warnings still follow the clean line. `test_lint_check.py` pins the lint gate's full sentence and the `clean` parameter. Against the old `platform_build_check.py` and `lint_check.py`, four of the new tests fail (the clean-run, failing-guard, allowed-warnings and `clean` parameter tests) and the failing-build test passes (it is a regression guard); with the fix all pass.
**Status:** fixed

### IN-01: `uikit_boundary` was a deny-list of AppKit names

**Files modified:** `.swiftlint.yml`, `Scripts/lint/test_uikit_boundary.py`
**Commit:** e3806cd83
**Applied fix:** The rule bans `\bNS[A-Z]\w*` except an allow list, a negative lookahead of whole names: `NSAttributedString`, `NSCache`, `NSCocoaErrorDomain`, `NSData`, `NSDataDetector`, `NSError`, `NSFileAccessIntent`, `NSFileCoordinator`, `NSHTTPCookieManagerCookiesChanged`, `NSHomeDirectory`, `NSLocalizedDescriptionKey`, `NSLock`, `NSMutableURLRequest`, `NSNull`, `NSNumber`, `NSObject`, `NSObjectProtocol`, `NSPredicate`, `NSRange`, `NSString`, `NSTextCheckingResult`, `NSURLErrorDomain`, `NSUserCancelledError`. All are Foundation. The list is what the broadened rule found in the tree (22 names, run through SwiftLint with the repository config) plus `NSLock`, which the existing `MUST_NOT_MATCH` sample uses. The old name list and the separate `NSApp` alternative are gone (the new pattern covers them).
**Evidence:** `test_uikit_boundary.py` keeps every old sample, adds a sample for each AppKit name the review lists (`NSScrollView`, `NSTableView`, `NSCollectionView`, `NSStackView`, `NSBitmapImageRep`, `NSGraphicsContext`, `NSAppearance`, `NSSharingService`, `NSVisualEffectView`, `NSPopover`, `NSPanel`, `NSSlider`, `NSControl`, `NSDocument`, `NSStatusBar`, `NSTrackingArea`, `NSAnimationContext`, `NSTouchBar`, `NSSplitView`, `NSTextAttachment`), samples that a longer name beginning with an allowed one (`NSDataAsset`, `NSStringDrawingContext`) is still banned, and an SDK check: the test extracts the macOS SDK's own AppKit symbol graph (as the public API guard does) and asserts that no allowed name is an AppKit name and that every top-level `NS` name AppKit declares (the graph has 804 top-level names that begin with `NS`) is banned by the regex. Against the old regex these tests fail (all the new AppKit samples, the whole-name test, and the SDK test lists the missed AppKit names); with the fix all 13 pass. SwiftLint with the repository config over every module and the root paths (`lint_check.lint`, the SwiftLint binary of the plug-in): 0 findings before and after the change, so the rule adds no violation to today's tree. A planted `NSScrollView()` in a shared module is reported by the new rule and a planted `NSString()` is not.
**Status:** fixed

### IN-03: `readerPixelSize` read a representation-based scale, with a stale comment

**Files modified:** `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`, `AppPackage/Tests/AppToolsTests/PlatformImageTests.swift`, `AppPackage/Tests/ReadingFeatureTests/ReaderPixelSizeTests.swift`
**Commit:** c0a324a7b
**Applied fix:** `readerPixelSize` is `PagePixelSize(width: Int(pixelSize.width.rounded()), height: Int(pixelSize.height.rounded()))` over `PlatformImage.pixelSize`, the one source, and the comment is deleted. The extension is internal instead of private so `ReadingFeatureTests` can reach it.
**iOS check, before changing anything:** on iOS `PlatformImage.pixelSize` is `native.size * native.scale`, which is exactly what `readerPixelSize` computed, and `UIImage.size` has the EXIF orientation applied. So the iOS value is identical for a rotated image (both round the same product), and no fix to `PlatformImage` was needed.
**Evidence:** a JPEG written with EXIF orientation 6 (24 by 16 pixels, shown 16 by 24) decodes to `pixelSize` 16 by 24 (`PlatformImageTests.theOrientationOfAnImageIsAppliedToItsPixelSize`), and `ReaderPixelSizeTests` pins the reader's size for an upright JPEG, the rotated JPEG (16 by 24) and an image made from a bitmap. I ran `AppToolsTests` and `ReaderPixelSizeTests` on the iOS Simulator against the previous formula (made internal for the run) and they passed, then the whole `AppToolsTests` and `ReadingFeatureTests` against the new code and they passed: so these tests do not fail without the fix, because on iOS the behavior is the same by design; they pin that it stays so. **The macOS case was run:** `AppToolsTests` on the macOS host (SwiftPM testing helper) passed with the rotated-JPEG test, so a macOS `NSImage` made from the same data also reports 16 by 24; `PlatformImage` needed no change there. `ReaderPixelSizeTests` itself is not run on macOS (`ReadingFeatureTests` has iOS-only dependencies); it needs MAC-16.
**Status:** fixed

### IN-04: AGENTS.md "Platform boundary" did not name the public API guard

**Files modified:** `AGENTS.md`
**Commit:** 19a431bf8
**Applied fix:** one sentence at the end of the paragraph, shorter than the suggestion: a public declaration of a shared module never names a UIKit or AppKit type (the public API guard, `Scripts/lint/public_api_check.py`, fails `Build macOS`, `Build visionOS` and the lint gate on it); use the neutral vocabulary or `package` access, as `PlatformImage.native` does. Nothing else in the file changed.
**Status:** fixed

### IN-05: the guard's hard-coded deployment version (test half)

**Files modified:** `Scripts/lint/test_public_api_check.py`
**Commit:** 930b18701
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

---

# Iteration 3

**Fixed at:** 2026-12-15T05:40:00+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit 79ad70449, iteration 3), and the security run `21-SECURITY.md` (commit 5e0774b6d) for T-21-70
**Iteration:** 3

**Summary:**
- Findings in scope: 4 (IN-01, IN-02, IN-03 of the review; T-21-70, the security run's finding, which the orchestrator ruled to fix in code)
- Fixed: 4
- Skipped: 0

Every code fix is one signed commit; IN-02 and this record share the last commit. Work ran in the worktree of branch `gsd/phase-21-close`.

## Fixed Issues

### IN-01: `NSLock` was on the `uikit_boundary` allow list and nothing used it

**Files modified:** `.swiftlint.yml`, `Scripts/lint/test_uikit_boundary.py`
**Commit:** f270480e6
**Applied fix:** `Lock|` is gone from the lookahead, and `'let lock = NSLock()'` moved from `MUST_NOT_MATCH` to `MUST_MATCH` (`no_nslock` bans the type; the sample now pins that `uikit_boundary` flags it too, and the allow list holds only Foundation names the shared code uses).
**Evidence:** In a scratch copy with `Lock|` put back, `test_samples_that_name_a_platform_type_match` fails on `let lock = NSLock()`; with the fix, `test_uikit_boundary` passes (13 tests). SwiftLint 0.65.1 (the plug-in's binary, repository config, every module and the root paths): 0 findings. `Scripts/lint` on Python 3.10: 168 tests, 0 failures.
**Status:** fixed

### IN-02: `21-REVIEW-FIX.md` named five commits that are not in the phase branch

**Files modified:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md`
**Commit:** this record's commit
**Applied fix:** the five `Commit:` lines of iteration 2 now name the commits on this branch: WR-01 `354c36e08`, IN-01 `e3806cd83`, IN-03 `c0a324a7b`, IN-04 `19a431bf8`, IN-05 `930b18701`; the iteration-2 record is `f9c99a4b7`. Each was checked with `git cat-file -e` and its subject matches the finding.
**Status:** fixed

### IN-03: the two deferrals were tracked in review documents only

**Files modified:** `.planning/ROADMAP.md` (the notes of Phase 26 and Phase 27, nothing else)
**Commit:** 9d67d332b
**Applied fix:** one line in the Phase 26 notes (it owns MAC-01 and MAC-15, the macOS bundle): trim `App/Info-macOS.plist` of the keys that describe nothing on macOS (the macOS half of iteration-2 IN-05). One line in the Phase 27 notes (it owns MAC-16): run `AppToolsTests` and `AppComponentsTests` in `Build macOS` and carry the one-time macOS results into its verification (iteration-2 IN-02). Phase 32 (MACDIST-01 to 05: signing, notarization, DMG, Sparkle, release job) does not cover the plist trim, so it has no line.
**Status:** fixed

### T-21-70: a vector page crashed the macOS reader (security run 3, finding A)

**Files modified:** `AppPackage/Sources/AppTools/Platform/PlatformImage.swift`, `AppPackage/Sources/AppModels/Gallery/PagePixelSize.swift`, `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`, `AppPackage/Tests/AppToolsTests/PlatformImageTests.swift`, `AppPackage/Tests/AppModelsTests/PagePixelSizeTests.swift`
**Commit:** 1d6f1eb24
**Applied fix:** (1) on macOS `PlatformImage(imageData:)` returns nil unless the `NSImage` has at least one representation and every representation is an `NSBitmapImageRep`, so SVG (`_NSSVGImageRep`), PDF (`NSPDFImageRep`) and the other vector formats are refused as `UIImage(data:)` refuses them on iOS and visionOS; the reader's fetch check (`decodedImage`) therefore never caches such a page, and `pixelSize` is the pixel count of a bitmap, with no vector drawing. The iOS and visionOS branch is unchanged. (2) `PagePixelSize(rounding:)` converts a decoded size with `Int(exactly:)` on each rounded side and gives nil for a side that is not finite, does not fit an `Int` or rounds below one; `readerPixelSize` uses it instead of `Int(_:)`.
**Evidence:**
- Probe of the formats on the macOS host (`NSImage(data:)` representation class): PNG, JPEG, GIF (still and three frames), TIFF, BMP, HEIC and WebP give one `NSBitmapImageRep`; SVG gives `_NSSVGImageRep` and PDF gives `NSPDFImageRep`.
- New tests in `PlatformImageTests`: an SVG of width 300, `1e20` and `1e300` and a one-page PDF give no image; PNG, JPEG, GIF, TIFF and BMP still decode to 20 by 12; the EXIF orientation 6 test still gives 16 by 24. In `PagePixelSizeTests`: rounding, and nine sizes (`1e20`, `1e300`, 9.3e18, infinity, negative infinity, NaN, 0.4, negative, zero) that give no size.
- macOS host (SwiftPM testing helper): `AppToolsTests` 63 tests in 9 suites passed; `PagePixelSizeTests` 7 tests passed.
- Scratch copy without the bitmap check: the SVG (3 cases) and PDF tests fail on macOS, the rotated-JPEG and format tests pass. Scratch copy with `Int(pixelSize.width.rounded())` in `PagePixelSize(rounding:)`: the test process traps (exit 133) at the infinity case.
- iOS Simulator `EhPanda iPhone Air`, `AppToolsTests`, `ReadingFeatureTests` and `AppModelsTests`: 433 tests, 0 failed; the existing reader pixel size tests and the rotated-JPEG test pass unchanged, and the SVG and PDF tests pass on iOS too (so the two platforms now agree, measured, not only through Catalyst).
- SwiftLint over the tree: 0 findings; `Scripts/lint` on Python 3.10: 168 tests, 0 failures; app-storage isolation check: 0 breaks.
**Not covered:** `ReaderPixelSizeTests` is not run on macOS (`ReadingFeatureTests` has iOS-only dependencies; MAC-16). `AppModelsTests` does not build for macOS as a whole (`UserRatingTintColorTests` imports UIKit), so `PagePixelSizeTests` ran on the macOS host with that one file set aside for the run only (restored, not committed).
**Status:** fixed

## Gates

- SwiftLint 0.65.1 (the plug-in's binary, repository config, every module and the root paths, as `lint_check.lint` runs it): 0 findings before and after each code commit.
- `Scripts/lint` unittest on Python 3.10: 168 tests, 0 failures (the SDK tests ran).
- `Scripts/lint/app_storage_isolation.py check`: 0 breaks.
- Not run: `Scripts/lint/lint_check.py` end to end (it builds every test plan), the visionOS gate, UI tests and snapshot matrices.

---

_Fixed: 2026-12-15T05:40:00+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 3_

---

# Iteration 4

**Fixed at:** 2026-12-15T07:10:00+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit a8f21768e, iteration 4), and the security run `21-SECURITY.md` (commit 3aa9cec92) for T-21-71
**Iteration:** 4

**Summary:**
- Findings in scope: 2 (T-21-71, the security run's finding, which the orchestrator ruled to fix in code; IN-01 of the review)
- Fixed: 2
- Skipped: 0

## Fixed Issues

### T-21-71: Kingfisher decoded vector images on macOS (security run 4)

**Files modified:** `AppPackage/Sources/LibraryClient/KingfisherDecoding.swift` (new), `AppPackage/Sources/LibraryClient/LibraryClient.swift`, `AppPackage/Sources/AppTools/Platform/PlatformImage.swift`, `AppPackage/Sources/HomeFeature/HomeReducer+Body.swift`, `AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift`, `AppPackage/Package.swift`, `AppPackage/Tests/FeatureTests.xctestplan`, `AppPackage/Tests/LibraryClientTests/` (new target), `AppPackage/Tests/AppToolsTests/PlatformImageTests.swift`
**Commit:** ab887927d
**Applied fix:**
- One rule, one check. `PlatformImage(decoded:)` (package access) is the bitmap check of T-21-70 (`holdsOnlyBitmaps`), now shared by `PlatformImage(imageData:)` on macOS. On iOS and visionOS it is `init(native:)` itself.
- `KingfisherDecoding.options` is a processor and a cache serializer that wrap Kingfisher's default ones and refuse an image `PlatformImage(decoded:)` refuses. On macOS they are `KingfisherManager.shared.defaultOptions`; on iOS and visionOS the list is empty.
- `LibraryClient.installImageDecodingRules()` sets it once (a `static let`, thread-safe). `AppLaunch.init` calls it before the first view, because a `KFImage` copies the default options when it is made and `initializeWebImage` runs later as an effect; `initializeWebImage` calls it too.
- Every `KFImage` site starts from the default options (`KF.Builder` and the SwiftUI image context both read `KingfisherManager.shared.defaultOptions`), and none sets a processor, serializer or cache of its own: `ViewModifiers.defaultModifier` and `commentDefaultModifier` add only an image modifier, a fade and a placeholder; `PreviewImageView`, `GalleryCover`, `GalleryThumbnailCell`, `TagDetailView`, `TagCloudView` and `TagSuggestionView` add a modifier, placeholder or `onSuccess`. So nothing is replaced and nothing needed composing.
- The second way in: `kingfisherCachedImage` (two returns) and the Home cover colors (`.analyzeImageColors`) now use `PlatformImage(decoded:)`, so a non-bitmap image gives nil and no colors, and nothing is redrawn. The two cache lookups in `LibraryClient` also pass the default options.
- A new test target `LibraryClientTests` (in `Package.swift`, `FeatureTests.xctestplan`, with its `.swiftlint.yml`) holds the Kingfisher tests.
**iOS and visionOS decision, from evidence:** on the iOS Simulator the same retrieval, with no option installed, throws a Kingfisher processing error for the SVG (300, `1e20`, `1e300`) and the PDF page, and loads PNG, JPEG, TIFF, BMP, GIF (still and three frames), WebP and an EXIF-6 JPEG at the right size. So Kingfisher's iOS decode (`UIImage(data:scale:)`) already refuses these bytes, and the options are left out there: iOS and visionOS behaviour is unchanged. visionOS shares the UIKit code and compiles it in the gate; it was not run.
**Cache keys:** the processor has the empty identifier of Kingfisher's default processor, so every cache key stays as it was. A non-empty identifier would append `@<identifier>` to the key and the app's own lookups by plain key (`isCached`, `removeImage`, `cachedImage`, the capture preparation's stored covers) would miss. On iOS nothing is installed, so no image already in a user's disk cache is invalidated or downloaded again; macOS has no cache yet (the app has not shipped there).
**Evidence:**
- Format probe on the macOS host (`NSImage(data:)` representation): PNG, JPEG, GIF, TIFF, BMP, HEIC, WebP give only `NSBitmapImageRep`; SVG and PDF give a vector representation (see T-21-70).
- macOS host (SwiftPM testing helper), `LibraryClientTests`: 6 tests passed (SVG 300, `1e20`, `1e300` and a 2000 by 1000 pt PDF page are refused with no trap; PNG, JPEG, TIFF, BMP and GIF load at 20 by 12; a three-frame GIF and a 1 by 1 WebP load; an EXIF-6 JPEG of 24 by 16 loads at 16 by 24). `AppToolsTests`: 66 tests passed (3 new: an SVG and a PDF page from a decoder are refused by `PlatformImage(decoded:)`, a bitmap is kept).
- Scratch copy without the bitmap check in `PlatformImage(decoded:)`: the AppTools decoder tests and the T-21-70 tests fail (SVG, PDF), and the Kingfisher run traps (exit 133) at the `1e20` SVG. Scratch copy with `defaultOptions = []` in `installImageDecodingRules`: the Kingfisher run traps (exit 133) at the `1e20` SVG, the same trap the security run found.
- iOS Simulator `EhPanda iPhone Air`: `AppToolsTests`, `LibraryClientTests`, `HomeFeatureTests` and the `AppFeatureTests` LibraryClient suites: 170 passed, 0 failed, 0 skipped.
- Gates: SwiftLint over the tree 0 findings; `Scripts/lint` on Python 3.10 168 tests, 0 failures; `platform_build_check.py` for macOS and visionOS exit 0 (no compiler warning, public API guard and bundle keys clean).
**Not covered:** `ViewModifiers` (rounded corners, crop) still wrap images with `PlatformImage(native:)`; they only ever see images that went through the processor, so they are unchanged. The SDWebImage path (`sdWebImageCachedImage`) is a separate decoder and was not in the finding.
**Status:** fixed

### IN-01 (review iteration 4): the Phase 26 Info.plist note listed the key groups as if complete

**Files modified:** `.planning/ROADMAP.md` (that one line)
**Commit:** 12e86b6e3
**Applied fix:** the line now also names `LSRequiresIPhoneOS`, `UIRequiredDeviceCapabilities`, `CADisableMinimumFrameDurationOnPhone` and, found while checking the plist against the iOS one, `UIApplicationSupportsIndirectInputEvents`.
**Status:** fixed

---

_Fixed: 2026-12-15T07:10:00+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 4_

---

# Iteration 5

**Fixed at:** 2026-12-15T08:35:00+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit 81019dabe, iteration 5); security run 5 (`85b6be568`) closed T-21-71 and raised nothing for code
**Iteration:** 5

**Summary:**
- Findings in scope: 2 (IN-01, IN-02, both test gaps of the T-21-71 fix)
- Fixed: 2 (one commit, tests only; no source file changed)
- Skipped: 0

## Fixed Issues

### IN-01: no test reached the cache serializer's bitmap check

**Files modified:** `AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift`
**Commit:** 1cf2554e5
**Applied fix:** tests read the processor and the cache serializer from the options a `KFImage` starts from (`KingfisherParsedOptionsInfo(KingfisherManager.shared.defaultOptions)`) and assert that each returns nil for an SVG (300 and `1e20`) and a PDF page, and a non-nil image for a PNG; and a test that stores an SVG on disk under the plain key and retrieves it with the default options asserts it is not served, while a PNG stored the same way is served from the disk cache. The direct tests fail with a nil check, not a crash; the disk test uses the 300-wide SVG, so without the check it records an issue instead of trapping in the cache cost.
**Evidence:** scratch copy without the serializer's check: 4 issues (the PDF test, both SVG widths of the serializer test, the disk test), no crash. With the check: `LibraryClientTests` 14 tests pass on the macOS host.
**Status:** fixed

### IN-02: nothing pinned the processor's empty identifier

**Files modified:** `AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift`
**Commit:** 1cf2554e5
**Applied fix:** one test pins the installed processor's identifier to `DefaultImageProcessor.default.identifier` and to the empty string, and one retrieves an image with the default options (waiting for the cache) and asserts `isCached(forKey:)`, the memory cache and the disk storage all find it under the plain key.
**Evidence:** scratch copy with the identifier `"app.bitmap-only"`: 7 issues (both identifier expectations, the three plain-key lookups, the bitmap-on-disk test and the vector-on-disk test, which now look under another key). With the empty identifier all pass.
**Status:** fixed

## Gates

- macOS host (SwiftPM testing helper, mutex): `LibraryClientTests` 14 tests passed; `PlatformImageTests` 17 passed.
- iOS Simulator `EhPanda iPhone Air`: `AppToolsTests` and `LibraryClientTests` 87 passed, 0 failed, 0 skipped (the new tests pass on iOS, where the option list is empty and Kingfisher's own defaults apply).
- SwiftLint 0.65.1 over the tree (plug-in binary, repository config): 0 findings. `Scripts/lint` on Python 3.10: 168 tests, 0 failures; app-storage isolation check: 0 breaks.
- Not run: `lint_check.py` end to end, the platform gates (no source file changed since iteration 4's gates), UI tests and snapshot matrices.

---

_Fixed: 2026-12-15T08:35:00+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 5_

---

# Iteration 6

**Fixed at:** 2026-12-15T10:10:04+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit ee47e0289, iteration 6)
**Iteration:** 6

**Summary:**
- Findings in scope: 2 (IN-01, test hygiene; and the flaky default profile test, which the orchestrator asked to fix)
- Fixed: 2
- Skipped: 0
- IN-01 changed a test file only. The default profile test needed a small production seam: `60aaed673` changed three production files (`EhSettingClient.swift`, `SettingReducer.swift`, `SettingReducer+Body.swift`) and two test files.

## Fixed Issues

### IN-01: the Kingfisher decoding tests left their cache folders in the temp directory

**Files modified:** `AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift`
**Commit:** f9568dadb
**Applied fix:** `isolatedCache()` is replaced by `withIsolatedCache { cache, key in ... }`, an async helper generic over the result. It makes the cache and its folder, runs the body, and removes the folder when the body returns or throws; a folder that cannot be removed is recorded as a test issue (no `try?`). `retrieve` and the three disk tests go through it. No assertion changed.
**Evidence:**
- macOS host (SwiftPM testing helper): `LibraryClientTests` 14 tests passed. The temp folder held 153 `kingfisher-decoding-*` folders before the run and 153 after: the run left none. The 153 old ones are in the host's temp directory (`$TMPDIR` of the user session, `/var/folders/.../T/`); this fix does not delete them.
- iOS Simulator `EhPanda iPhone Air`: `LibraryClientTests` 14 passed, 0 failed. The count of such folders under the simulator device folders and the test clones was 0 before and 0 after; that count says little (earlier simulator runs left none that were found either, so a test clone's data is probably removed with the clone), so the host count is the evidence.
- SwiftLint 0.65.1 with `--strict` on the changed file: 0 findings; over the tree: 0 findings.
**Status:** fixed

## Gates

- SwiftLint over the tree (plug-in binary, repository config): 0 findings; `--strict` on the test directory: 0.
- Not run: `lint_check.py` end to end, the platform gates (the production change of `60aaed673` was compiled for iOS only, not for macOS or visionOS), UI tests and snapshot matrices.

### The default profile test was nondeterministic (the orchestrator's request)

**Files modified:** `AppPackage/Sources/EhSettingClient/EhSettingClient.swift`, `AppPackage/Sources/SettingFeature/SettingReducer.swift`, `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`, `AppPackage/Tests/SettingFeatureTests/EhSettingReducerTests.swift`, `AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift`
**Commit:** 60aaed673
**Applied fix:** `SettingReducerTests.defaultProfileCreationUsesOriginatingHostAfterSharedHostChanges` ended with `skipInFlightEffects(strict: false)` because the effect it starts built an `EhProfileRequest` with no injectable session; the offline network guard failed it on its own schedule, so a hosted run scored it Expected Failure and a local run Passed (2,704 against 2,705 passed). The effect now asks the site through the existing `EhSettingClient` dependency (`performProfileAction` takes an optional profile number so the create request keeps sending no `profile_set`), the test stubs it, drives the store to its end with `finish()`, and asserts the request (host `.ehentai`, action `.create`, name `EhPanda`, no profile number) as well as the received `.createDefaultEhProfile(.ehentai)`.
**Evidence:** on the iOS Simulator, `-test-iterations 20` over `SettingReducerTests`: 20 repetitions of the test, all Passed, 0 expected failures; `SettingFeatureTests` once: 269 passed, 0 failed (and `SettingPresentationTests.pushingAccountLoadsCookies()`, an older deliberate expected failure); with the routing sent to `.exhentai` the test fails on the received action and on the request.
**Status:** fixed

---

_Fixed: 2026-12-15T10:10:04+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 6_

---

# Iteration 7

**Fixed at:** 2026-12-15T12:14:43+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit bc8744549, iteration 7)
**Iteration:** 7

**Summary:**
- Findings in scope: 2 (WR-01, a flaky My Tags test; IN-01, the iteration-6 record)
- Fixed: 2 (WR-01 in a test file only, no production file; IN-01 in this record)
- Skipped: 0

## Fixed Issues

### WR-01: `MyTagsReducerTests.aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet` failed one run in ten

**Corrected in iteration 8 (IN-01 of that review).** The cause and the fix below are wrong, and the claim that the gate removes the failure "by construction" does not hold; the entry is kept as it was written, apart from this note and the heading, and the fix of this finding is WR-01 of iteration 8. The answer could not be applied early: in TCA 1.26.2 a `send` compares its closure against the state that only sent actions set, and an effect's action waits in the received actions until `receive` takes it. The failure was the cache being reloaded: the tests' `@Shared(.user)` is backed by app storage, `isDeletable` is not stored, so a reload from the suite gave sets that offer no delete, the reducer's delete guard started no effect, and the test found no `isChangingTagSets` and no `deleteTagSetDone`. The gate of `2e378c303` is harmless and stays, and it was not the fix. The message of `2e378c303` states the same wrong cause and cannot be changed; this note is the correction. Its own evidence already hinted at it: the mutation that opened the gate at once did not fail in 30 iterations, as it could not for this cause.

**Files modified:** `AppPackage/Tests/SettingFeatureTests/MyTagsReducerTests.swift`
**Commit:** 2e378c303
**Applied fix:** the stub answered at once, so the effect's action could be applied before the test asserted that the delete was in flight (`isChangingTagSets == true`), and the test then received nothing. The test file now has a `Gate`: the stub waits on it, the test opens it after the step that asserts the in-flight state, and the test ends with `await store.finish()` (no `skipInFlightEffects`, `withExpectedIssue` or `strict: false`). The shared helpers `create(_:in:releasing:)` and `confirmDelete(of:in:releasing:)` take the gate and open it after their last assertion.
**Same shape, fixed in the same commit (15 tests):** the six delete tests that use `confirmDelete` (`aConfirmedDeleteChoosesTheFirstSetTheAnswerShows`, `aConfirmedDeleteReadsTheFirstSetWhenTheAnswerShowsAnother`, `aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet`, `aRefusalThatWithdrawsTheOfferKeepsTheRowUntilItsAlertIsDismissed`, `aDeleteWhoseAnswerStillListsTheSetShowsTheUnknownError`, `aFailedDeleteShowsTheErrorOnTheRowAndKeepsTheSet`); the five create tests that use `create` (`aNameIsPostedAndTheNewSetIsChosenAndRead`, `aRefusedCreateShowsTheSitesReasonOnTheRowAndChoosesNothing`, `aCreateWhoseAnswerListsNoNewSetShowsTheUnknownError`, `aFailedCreateShowsTheErrorOnTheRowAndChoosesNothing`, `aCreateWhoseAnswerListsTwoNewSetsReadsEverySetAgain`); and four that assert a state their own answer resets (`aFailedReadShowsTheError`, `choosingATagSetKeepsTheChoiceAndReadsThatSet`, `turningATagSetOffSendsItAtOnceAndTakesThePage`, `aFailedTagSetChangePutsTheSetBackWithTheAlertOnItsControl`). Left as they are: `aDefaultColourWaitsForTheLastChangeAndIsSentOnce` (its answer waits on a test clock the test advances), the tests that assert no in-flight state, and the ones with exhaustivity off and no such assertion.
**Evidence:** iOS Simulator, `-test-iterations 30` over the nine My Tags suites of `SettingFeatureTests`: 81 test cases passed, 0 failed, and every repetition of every case Passed (30 of 30). Mutation, the stub answering at once again (`Gate.wait()` returning immediately): 30 iterations of `MyTagsReducerTests` also passed (32 cases with 30 repetitions each), so the mutation did not make the race fail. The race is load dependent (the reviewer saw it once in ten runs); the gate removes it by construction, and this run does not show it failing without the gate. SwiftLint over the tree and `--strict` on the test directory: 0 findings.
**Status:** fixed

### IN-01: the iteration-6 record said no source file changed

**Files modified:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md`
**Commit:** this record's commit
**Applied fix:** the iteration-6 summary now says that `60aaed673` changed three production files (`EhSettingClient.swift`, `SettingReducer.swift`, `SettingReducer+Body.swift`) and two test files, names the commit and files in a section of its own, counts two findings in scope (IN-01 and the default profile test), and its time (`10:10:04+08:00`) is that of the last commit of the iteration instead of a later one.
**Status:** fixed

## Gates

- SwiftLint 0.65.1 over the tree: 0 findings; `--strict` on `AppPackage/Tests/SettingFeatureTests`: 0.
- Not run: the macOS and visionOS platform gates (no production file changed in this iteration), `lint_check.py` end to end, UI tests and snapshot matrices.

---

_Fixed: 2026-12-15T12:14:43+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 7_

---

# Iteration 8

**Fixed at:** 2026-12-15T13:50:08+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit edf0070e9, iteration 8)
**Iteration:** 8

**Summary:**
- Findings in scope: 2 (WR-01, the My Tags delete tests still failing when the shared cache is reloaded; IN-01, the iteration-7 record)
- Fixed: 2 (WR-01 in two test files, no production file; IN-01 in this record)
- Skipped: 0

## Fixed Issues

### WR-01: the My Tags tests used a cache that app storage can reload

**Files modified:** `AppPackage/Tests/SettingFeatureTests/MyTagsReducerTests.swift`, `AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift`
**Commit:** 137565855
**Cause:** `MyTagsReducer.State.user` is `@Shared(.user)`, an app-storage-backed share. The tests wrote their sets into it, and a reload of that share from the suite decodes the stored value, which leaves out `MyTagSet.isDeletable` and `listedTagCount` (`CodingKeys` in `MyTags.swift`). Sets read back that way offer no delete, so the reducer's delete guard (`tagSet.isDeletable`) started no effect: the second `send` of `confirmDelete` found `isChangingTagSets` false and `receive(\.deleteTagSetDone)` found nothing, which is the failure text of iteration 7. It is not an early answer (see the correction in iteration 7).
**Applied fix:** the `makeStore` of `MyTagsReducerTests` and of `MyTagsMoveTests` replaces the share before it writes the sets: `state.$user = Shared(value: User())`, then the existing `withLock`. An in-memory share has no storage to reload from. The reducer and the model's coding are untouched. The project had no earlier use of `Shared(value:)` in its tests; TCA's `Shared.projectedValue` has a setter and Sharing's own tests use `Shared(value:)` the same way.
**Tests that rely on a field the stored `user` drops, and got the treatment (through `makeStore`):**
- `isDeletable`, all in `MyTagsReducerTests`: the six `confirmDelete` tests (`aConfirmedDeleteChoosesTheFirstSetTheAnswerShows`, `aConfirmedDeleteReadsTheFirstSetWhenTheAnswerShowsAnother`, `aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet`, `aRefusalThatWithdrawsTheOfferKeepsTheRowUntilItsAlertIsDismissed`, `aDeleteWhoseAnswerStillListsTheSetShowsTheUnknownError`, `aFailedDeleteShowsTheErrorOnTheRowAndKeepsTheSet`), and the four that read it without `confirmDelete` (`theDeleteRowShowsOnlyWhileTheShownSetsPageOffersIt`, `theDeleteRowOpensTheConfirmationAndCancelSendsNothing`, `aDeleteWhileACreateOrADeleteIsOnItsWaySendsNothing`, `aDeleteOfASetNotShownOrNotOfferedSendsNothing`).
- `listedTagCount`, in `MyTagsMoveTests`: `theMoveMenuListsEveryOtherSetWithTheCountItsPickerListed`, `aMoveSendsTheSelectedTagsInThePagesOrderAndEndsSelectMode` and `aFailedReadOfTheTargetSetAfterAMoveChangesNothing`, which read or compare the counts a page's picker listed. The review named only `isDeletable`; this one is the same exposure.
**Checked and left alone:** the other seven My Tags suites (`MyTagsDeleteTagsTests`, `MyTagsInFlightTests`, `MyTagsLaunchFetchTests`, `MyTagsRenameTests`, `MyTagsSelectTests`, `MyTagsSessionTests`, `MyTagsShowGalleriesTests`) and the Gallery, Download and Setting presentation tests that touch My Tags: none sets or reads `isDeletable` or `listedTagCount` (their pages list no tag counts), so a reload leaves what they assert unchanged. The 15 gates of `2e378c303` stay.
**Evidence (iOS Simulator `EhPanda iPhone Air`, `FeatureTests` plan, under the shared lock; results read with `xcresulttool`):**
- The reviewer's reload mutation (the stored `user` value written with one trailing space, then a 50-step yield, at the start of `confirmDelete`, so all six tests take it): with the fix, the six `confirmDelete` tests Passed (6 of 6). The control, the same mutation with the one `Shared(value:)` line taken out: the six Failed (0 passed, 6 failed). The mutation was a temporary local change and is not in any commit.
- `-test-iterations 20` over the nine My Tags suites: 81 test cases Passed, 0 failed, 0 expected failures; 1,760 repetition results, all Passed (77 cases show 20 of 20, the 4 parameterized containers carry the repetitions on their arguments). This run had no CPU load, and the failure it addresses came once in ten runs before; the 20 of 20 is consistent with the fix and is not the proof of it. The mutation pair above is.
- `SettingFeatureTests` once: 196 Passed, 1 expected failure (`SettingPresentationTests.pushingAccountLoadsCookies()`, deliberate and older), 0 failed, 197 cases.
**Status:** fixed

### IN-01: the iteration-7 record gave a cause the failure text contradicts

**Files modified:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md`
**Commit:** this record's commit
**Applied fix:** the iteration-7 entry carries a note that names the actual cause (the reload, not an early answer: in TCA 1.26.2 a `send` compares against the state only sent actions set), says the gate was not the fix and does not remove the failure, points to this iteration for the fix, and says that the message of `2e378c303` cannot be changed.
**Status:** fixed

## Gates

- SwiftLint 0.65.1 on the two touched files, `--strict`: 0 findings.
- Not run: the macOS and visionOS platform gates (no production file changed), `lint_check.py` end to end, UI tests and snapshot matrices. A run under CPU load was not made.

---

_Fixed: 2026-12-15T13:50:08+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 8_
