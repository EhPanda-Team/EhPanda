---
phase: 21-platform-foundation
fixed_at: 2026-12-14T19:45:00+08:00
review_path: .planning/phases/21-platform-foundation/21-REVIEW.md
iteration: 1
findings_in_scope: 4
fixed: 4
skipped: 0
status: all_fixed
---

# Phase 21: Code Review Fix Report

**Fixed at:** 2026-12-14T19:45:00+08:00
**Source review:** `.planning/phases/21-platform-foundation/21-REVIEW.md` (commit d9d2121de)
**Iteration:** 1

**Summary:**
- Findings in scope: 4 (WR-01, WR-02, WR-03 and IN-03)
- Fixed: 4
- Skipped: 0
- Left as they are on purpose: IN-01 (Phase 26 and Phase 33 build the macOS and visionOS share sheets and web views) and IN-02 (Phase 26 decides the cache policy). Both are recorded in the review so the later phases pick them up; neither is a defect of this phase.

Every fix is one signed commit, each with a test that failed before the fix and passes after it. Verification ran in the isolated worktree `.airbuild/worktree/ph21-close`, not the main checkout.

## Fixed Issues

### WR-01: the macOS symbol-ink measure always returned 0

**Files modified:** `AppPackage/Sources/AppComponents/Platform/FirstLineCapMetrics.swift`, `AppPackage/Package.swift`, `AppPackage/Tests/FeatureTests.xctestplan`, `AppPackage/Tests/AppComponentsTests/FirstLineCapMetricsTests.swift`, `AppPackage/Tests/AppComponentsTests/.swiftlint.yml`
**Commit:** 374aa70d6
**Applied fix:** The AppKit `SymbolInk.firstOpaqueRow` draws into a premultiplied RGBA sRGB context (as the review suggested) and `firstRow(reaching:in:)` takes the alpha afterwards, as it does for the UIKit twin. Nothing tested this code on any platform, so `AppComponentsTests` is a new test target (package, the `FeatureTests` plan, its own `.swiftlint.yml`). Its tests assert a positive padding for five symbols at 11, 17 and 28 pt, that the padding grows with the point size, that a stack has at least the largest padding of its symbols, and that the glyph guide sits the padding below the cap height.
**Evidence:** On a retina macOS host the four tests failed before the fix (padding 0, 18 issues) and pass after it. The padding of `circle`, `checkmark.circle.fill`, `xmark.circle`, `heart.fill` at 17 pt is 2.08 pt on macOS, `star.fill`, `arrow.up`, `arrow.down` and `tray.fill` 2.0 pt; the iOS Simulator measures 2.0 pt for all of them (the two differ by at most one of the 12 render rows, 0.083 pt), so the macOS bitmap is not flipped. The tests also pass on the iOS Simulator.
**Status:** fixed

### WR-02: macOS `PlatformImage.pixelSize` and cropping used the display backing scale

**Files modified:** `AppPackage/Sources/AppTools/Platform/PlatformImage.swift`, `AppPackage/Tests/AppToolsTests/PlatformImageTests.swift`, `AppPackage/Tests/AppToolsTests/PlatformColorTests.swift`
**Commit:** e28e2db57
**Applied fix:** `pixelSize` and the points-to-pixels factor are read off the bitmap itself (`cgImageValue`), and `withRoundedCorners` draws into a bitmap of the source's own pixel size, keeping the source's RGB color space and falling back to sRGB for any other model. `PlatformColorTests`, which imports UIKit, is wrapped in `#if canImport(UIKit)` so `AppToolsTests` compiles on macOS. Two tests are added: a crop of a bitmap-made image takes the requested region (a red half and a blue half show which pixels the crop took), and rounded corners of a bitmap-made image keep the bitmap's pixels.
**Evidence:** On a retina macOS host five of the nine `PlatformImageTests` failed before the fix (including both new ones) and all pass after it, as do the 58 tests of `AppToolsTests`. The 65 tests of the iOS Simulator run, `PlatformImageTests` among them, pass.
**Status:** fixed

### WR-03: the quick-search list animation no longer followed `EditMode.transient` on iOS

**Files modified:** `AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift`, `AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift`, `AppPackage/Tests/QuickSearchFeatureTests/QuickSearchListEditingTests.swift`
**Commit:** 3916ba750
**Applied fix:** The state names `listEditAnimationValue`: the whole `EditMode` on every platform that has one (the trigger iOS had before the phase), the `isListEditing` flag on macOS. The view reads that one value, so no platform branch is left in the view, and the macOS and visionOS builds still compile through it. Tests show the value tells all three modes apart and changes when a row's swipe actions open while `isListEditing` stays false.
**Evidence:** The tests pass on the iOS Simulator (10 tests of `QuickSearchFeatureTests`). The tests could not exist before the fix (the property is new); the old trigger, `isListEditing`, reads false in `.transient`, which the second test pins.
**Status:** fixed

### IN-03: the `uikit_boundary` regex missed most AppKit types SwiftUI re-exports

**Files modified:** `.swiftlint.yml`, `Scripts/lint/test_uikit_boundary.py`
**Commit:** dbc79fada
**Applied fix:** The `NS` prefixes now run on through the type name (`\w*`) and `Hosting`, `Event`, `Cursor`, `Menu`, `Alert`, `BezierPath`, `OpenPanel`, `SavePanel`, `TextView`, `TextField`, `Button`, `Toolbar` and `Responder` are added, plus the `NSApp` global. `NSViewRepresentable`, `NSViewControllerRepresentable`, `NSHostingView`, `NSHostingController`, `NSApplicationDelegateAdaptor` and the rest match. `test_uikit_boundary.py` gains a `MUST_MATCH` sample for each name and Foundation samples (`NSTextCheckingResult`, `NSRange`, `NSPredicate`, `NSNumber`) in `MUST_NOT_MATCH`.
**Evidence:** The rule's test fails with 18 subtests against the old regex and passes with the new one. A scan of every tracked Swift file outside the rule's allow-list finds no hit in the sources, the app shell or the tests; the only hits are four evidence probes under `.planning/quick/`, which no target builds, and which the old regex matched in the same way. `lint_check.py` result is in the gates below.
**Status:** fixed

## Gates

Run on HEAD of the worktree (the four fix commits and `1db33f78d`, which gives `AppComponentsTests` the app-storage isolation the lint gate asks for), packages shared from one clone.

- `Scripts/lint/lint_check.py`: exit 0 (the app-storage isolation rule, every test plan built, no violation).
- `Scripts/lint/platform_build_check.py --platform macos`: exit 0, "No compiler warning or error in repository code for macOS" (`AppFeature` and `EhPanda` schemes).
- `Scripts/lint/platform_build_check.py --platform visionos`: exit 0, "No compiler warning or error in repository code for visionOS" (`AppFeature` and `EhPanda` schemes).
- Package unit tests on the iOS Simulator `EhPanda iPhone Air`, `xcodebuild test -scheme AppPackage-Package -only-testing:AppComponentsTests -only-testing:AppToolsTests -only-testing:QuickSearchFeatureTests`: `** TEST SUCCEEDED **`; `AppToolsTests` 65 tests in 10 suites (`PlatformImageTests` among them), `AppComponentsTests` 4 tests in 1 suite, `QuickSearchFeatureTests` 10 tests in 2 suites (`QuickSearchListEditingTests` among them), all passed.
- macOS host: `swift build --target AppToolsTests` / `AppComponentsTests`, then each test bundle run with SwiftPM's testing helper (`swift test` itself builds every test target, among them iOS-only ones, and stops at `CatalogTextSupport`): `AppToolsTests` 58 tests in 9 suites passed, `AppComponentsTests` 4 tests in 1 suite passed.
- `python3 -m unittest Scripts.lint.test_uikit_boundary`: 9 tests pass.
- No UI test and no snapshot matrix was run. No temporary probe test is left in the worktree.

---

_Fixed: 2026-12-14T19:45:00+08:00_
_Fixer: the code fixer (gsd-code-fixer)_
_Iteration: 1_
