---
phase: 21-platform-foundation
reviewed: 2026-12-15T04:35:00+08:00
depth: deep
iteration: 3
files_reviewed: 11
files_reviewed_list:
  - .swiftlint.yml
  - AGENTS.md
  - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
  - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
  - AppPackage/Tests/ReadingFeatureTests/ReaderPixelSizeTests.swift
  - Scripts/lint/lint_check.py
  - Scripts/lint/platform_build_check.py
  - Scripts/lint/test_lint_check.py
  - Scripts/lint/test_platform_build_check.py
  - Scripts/lint/test_public_api_check.py
  - Scripts/lint/test_uikit_boundary.py
findings:
  critical: 0
  warning: 0
  info: 3
  total: 3
  necessity: 1
status: issues_found
---

# Phase 21: Code Review Report (iteration 3, the fixes of iteration 2)

**Reviewed:** 2026-12-15T04:35:00+08:00
**Depth:** deep
**Files Reviewed:** 11 (the code of `git diff 12542563b f9c99a4b7 -- . ':!.planning'`: the five fix commits `354c36e08`, `e3806cd83`, `19a431bf8`, `930b18701`, `c0a324a7b`; the sixth commit, `f9c99a4b7`, is the fix report and was read as well)
**Status:** issues_found

## Summary

The five fixes land at the root cause and I found no defect in them: no critical issue, no warning, three info items. None touches runtime behavior; one is a rule entry that is not needed, two are errors or thin spots in the written record.

What I checked, and how:

- **WR-01.** `lint_check.summary(failing, allowed, clean=CLEAN)` takes the clean sentence, `platform_build_check.clean_line(target)` is the sentence of the two platform gates and `report()` shares it, and the lint gate still calls `summary(failing, allowed)` and so keeps its own sentence (pinned word for word by a new test). I rendered `step_summary` for macOS: "### Build macOS", then "No compiler warning or error in repository code for macOS.", then the guard and bundle sections; the same for visionOS through `target.name`. I ran the four new test files against the code of `12542563b` in a clean export of that tree: the clean-run test (both platforms), the failing-guard test, the allowed-warnings test and the `clean` parameter test fail there, and the failing-build test passes there (a regression guard, as the fixer says). All pass on the new code.
- **IN-01.** I read the regex, ran SwiftLint over the tree and the planted samples, ran the whole `Scripts/lint` suite on Python 3.10 and mutated the allow list (details below).
- **IN-03.** On iOS and visionOS `PlatformImage.pixelSize` is `CGSize(width: native.size.width * native.scale, height: native.size.height * native.scale)` (`PlatformImage.swift:48`), and the old `readerPixelSize` was `Int((native.size.width * native.scale).rounded())` and the same for the height. The new one is `Int(pixelSize.width.rounded())`: the same product, rounded the same way, into the same failable `PagePixelSize` (nil for a side under 1). No orientation handling was ever in either formula: both read `UIImage.size`, which UIKit already gives with the EXIF orientation applied. So the iOS value is identical by construction, EXIF included. Nothing else reads `readerPixelSize` (one call site, `ReadingViewComponents.swift:449`).
- **IN-05.** `test_the_deployment_version_is_the_floor_of_every_platform_in_package_swift` reads the one-line `platforms:` list of `AppPackage/Package.swift` (`.iOS(.v27), .macOS(.v27), .visionOS(.v27)`), maps `.v27` to `27.0` and `.v26_1` to `26.1`, and compares each of the three to `public_api_check.DEPLOYMENT`. It fails closed when the list is not on one line. With `DEPLOYMENT = '27.1'` it fails for all three platforms (I ran it), with `'27.0'` it passes.
- **IN-04.** The one added sentence of `AGENTS.md` is accurate against `public_api_check.py` and `PlatformImage.native` (`package`), and nothing else in the file changed.
- **Hygiene.** The added lines of the five code commits and of the fix report carry no em dash, no private identifier, no home path, no short form of macOS and no timezone note; the commit scan prints nothing for `12542563b..f9c99a4b7`; the six commits are signed (`G`) and dated `+08:00`.

Own runs (the worktree, no xcodebuild):

- `python3.10 -m unittest discover -s Scripts/lint -p 'test_*.py'`: 168 tests, 0 failures, with the macOS SDK present so the three `SdkTests` ran (they skip without `xcrun`).
- SwiftLint 0.65.1 (the version pinned in `Package.resolved`) with the repository config over every module and the root paths, through `lint_check.lint`: 0 findings. As a control, a planted shared module with `NSString()`, `NSScrollView()`, `NSAttributedString()` and `NSBox()` is flagged on exactly the `NSScrollView` and `NSBox` lines.

### IN-01 in detail (the allow list)

- **Every name is Foundation and every name but one is in use.** The 23 names are `NSAttributedString`, `NSCache`, `NSCocoaErrorDomain`, `NSData`, `NSDataDetector`, `NSError`, `NSFileAccessIntent`, `NSFileCoordinator`, `NSHTTPCookieManagerCookiesChanged`, `NSHomeDirectory`, `NSLocalizedDescriptionKey`, `NSLock`, `NSMutableURLRequest`, `NSNull`, `NSNumber`, `NSObject`, `NSObjectProtocol`, `NSPredicate`, `NSRange`, `NSString`, `NSTextCheckingResult`, `NSURLErrorDomain`, `NSUserCancelledError`. I grepped each in `App` and `AppPackage/Sources` outside `Platform` directories and comment lines: 22 have a real use in a rule-scanned file (for example `DataCache.swift:52`, `LinkedText.swift:8`, `FileClient.swift:138`, `CookieClient.swift:61`, `DownloadClient+ResponseValidationHelpers.swift:361-382`). `NSLock` has none (IN-01 below).
- **Whole-name matching.** The lookahead ends in `\b`, so a longer name that begins with an allowed one is still banned: `NSDataAsset`, `NSStringDrawingContext`, `NSRangeSpecifier`, and `NSDataDetector` is tried after `NSData` by backtracking inside the alternation. The shipped test covers each allowed name with an appended suffix.
- **It still catches the AppKit names a shared module could reach.** All 20 names of the iteration-2 review match (`NSScrollView` ... `NSTextAttachment`), the old samples (`NSImage`, `NSPasteboard`, `NSApp`, `NSHostingView`, `NSViewRepresentable`, `NSApplicationDelegateAdaptor`, ...) match, and so does every other `NS` name that is not on the list, SwiftUI's and UIKit's included. I extracted the macOS SDK's AppKit symbol graph as the guard does: 803 top-level names begin with `NS[A-Z]`, and the regex bans all 803. Besides those the graph holds only the `Preview` macros and `NS_USER_ACTIVITY_SUPPORTED`, a Boolean constant that no `NS[A-Z]` pattern reaches and no code needs.
- **The AppKit test really fails if an AppKit name enters the allow list.** I copied `.swiftlint.yml` and `Scripts/lint` to a scratch tree and added `ScrollView`, then `Box`, to the lookahead: `test_no_allowed_name_is_an_appkit_name` and `test_every_appkit_name_is_banned` both fail with the name in the diff (`['NSBox'] != []`), and for a name that has a sample (`NSScrollView`, `NSSlider`) the sample test fails as well. Run against the old regex and the old rule file the new tests fail too (all 20 AppKit samples, the three whole-name samples, the allow-list test, both SDK tests).
- **Limits of the SDK test, not defects.** It reads AppKit's own graph, so it cannot see an `NS` name that only UIKit or SwiftUI declares (a UIKit-only name added to the list would pass the test), nor the C functions and constants of AppKit that the graph does not carry (`NSBeep` and `NSAppKitVersionNumber` are not in it). The rule itself bans all of them; only a wrong edit of the list could let one through, and the comment above the rule says what may be added.

### IN-03: what pins the iOS value

Three tests pin it on iOS, where `PlatformImage` is a `UIImage` and the test run is the `FeatureTests` plan: `PlatformImageTests.theOrientationOfAnImageIsAppliedToItsPixelSize` (an EXIF-6 JPEG of 24 by 16 pixels reads 16 by 24), and in `ReaderPixelSizeTests` an upright JPEG (24 by 16), the rotated JPEG (the page is 16 wide and 24 tall) and an image made from a bitmap (9 by 5). A regression that took the size from the bitmap (`cgImage.width`) instead of the orientation-applied size, or dropped the rounding or the failable size, would fail them. What they do not cover is a scale other than 1: `PlatformImage(imageData:)` decodes at scale 1, and every reader image comes through `data.decodedImage` (`ImageClient.swift:94`), so the reader never sees another scale. For a refactor whose old and new formulas are the same product, three real pins on the observable result (orientation, upright, bitmap) are enough; a scale-2 case would be pinning a state the reader cannot produce. The fixer is right that the tests pass with both formulas, so they do not prove the refactor, they guard its result. I did not run them on a simulator (the logic is identical and the fix report records the iOS run).

## Disposition of the iteration-2 findings

| Id | Iteration-2 finding | Disposition | Evidence |
|---|---|---|---|
| WR-01 | the platform gates' step summary said "no public declaration" and "no SwiftLint violation" above the guard's findings | Fixed at the root cause | `lint_check.py:295-316` (the `clean` parameter, `CLEAN` as its default), `platform_build_check.py:181-185,224`. Four of the five new tests fail on the old code; the lint gate keeps its sentence, pinned by `test_lint_check.py:141`. |
| IN-01 | `uikit_boundary` was a deny-list of AppKit names | Fixed at the root cause, with one entry too many (IN-01 below) | `.swiftlint.yml:445`: every `NS` name is banned except 23 Foundation names; the tests (13) fail on the old regex and on a mutated allow list. |
| IN-02 | the tests of the macOS fixes run on no gate | Rightly no change | Running them on macOS is MAC-16 (`REQUIREMENTS.md:53`, Phase 27); `21-VERIFICATION.md:131` states that native macOS runs do not exist by design. The one-time local results are written down in `21-REVIEW-FIX.md` only (IN-03 below). |
| IN-03 | `readerPixelSize` read a representation-based scale; stale comment | Fixed at the root cause | `ReadingViewComponents.swift:471-475`: one source, `PlatformImage.pixelSize`; the comment is gone. The iOS value is identical by construction; the macOS case was run by the fixer (60 `AppToolsTests` on the host). |
| IN-04 | AGENTS.md did not name the public API guard | Fixed | One sentence, accurate; the rest of the paragraph and file unchanged. |
| IN-05 | the bundle keeps iOS-only keys; the guard hard-codes the version | Test half fixed; plist half rightly no change | The test reads `AppPackage/Package.swift`, not a copy of its value. The plist trim belongs to Phases 26 and 32 (they build the real macOS bundle); that pointer is thin (IN-03 below). |

## Info

### IN-01: `NSLock` is on the allow list and nothing uses it

**File:** `.swiftlint.yml:445`, `Scripts/lint/test_uikit_boundary.py:145`
**Category:** necessity (generality without instantiation, Info: it rests on judgment)
**Issue:** The allow list is meant to be the Foundation names the shared code uses. `NSLock` is the one entry with no use: no Swift file of `App` or `AppPackage/Sources` names it outside a comment, and the fix record says why it is there ("an existing sample must stay non-matching"): the sample `'let lock = NSLock()'` in `MUST_NOT_MATCH` was written for the iteration-1 deny-list, where a Foundation name simply did not match. Nothing is lost by dropping the entry: the repository bans the type outright (`no_nslock`, `.swiftlint.yml:302`, "use Mutex"), so a future `NSLock` is a violation of that rule already, and with the entry removed it would be reported by `uikit_boundary` as well, with a message about UIKit that does not fit. Keeping it makes the list read as if a lock were an accepted shared-module name, against the other rule. A reader asking "is each name really in use?" gets a "no" for one of 23.
**Fix:** Remove `Lock|` from the lookahead and the `'let lock = NSLock()'` line from `MUST_NOT_MATCH` (the allow-list test and the SDK tests need no change; the count of names stays above its floor of 20). If the owner wants a deliberate "a lock is fine for this rule" statement, keep it and say so in the comment above the rule instead.

### IN-02: `21-REVIEW-FIX.md` names five commits that are not in the phase branch

**File:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md` (the `Commit:` lines of WR-01, IN-01, IN-03, IN-04, IN-05)
**Issue:** The record cites `219edbd1b`, `eae79b5b2`, `2efbbb72a`, `1c98cd9ed` and `c18ed0475` (the fixer's report also names the record's own commit, `8dcb40b70`). They are the commits of the fixer's side branch before it was applied to `gsd/phase-21-close`; `git merge-base --is-ancestor <hash> HEAD` fails for each, no branch contains them, and they will go with the next garbage collection. The commits in the branch are `354c36e08` (WR-01), `e3806cd83` (IN-01), `19a431bf8` (IN-04), `930b18701` (IN-05) and `c0a324a7b` (IN-03), with the record at `f9c99a4b7`. A later reader who follows a `Commit:` line to see a fix finds nothing.
**Fix:** In the five `Commit:` lines, replace the hashes by the ones above (the diff of this record against its own source is the only change). No code changes.

### IN-03: the two "tracked elsewhere" deferrals are tracked in review documents only

**File:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md` (IN-02 and IN-05 sections), `.planning/ROADMAP.md` (Phase 26, Phase 32 notes)
**Issue:** The no-change dispositions are right, but their pointers are thin. IN-02 is tracked through MAC-16 (`REQUIREMENTS.md:53`, mapped to Phase 27), which is a real home for "run `AppToolsTests` and `AppComponentsTests` on macOS"; but the fix record says the one-time macOS results are "recorded for the phase verification", and `21-VERIFICATION.md` (line 131, unchanged by the fixes) still only says that native macOS runs do not exist, with no mention of the local one-time runs. The plist half of IN-05 (drop the iOS-only keys `BGTaskSchedulerPermittedIdentifiers`, `UIApplicationSceneManifest`, `UILaunchScreen`, the orientation keys, the alternate icon dictionaries from `App/Info-macOS.plist`) is named nowhere outside the review and fix documents; Phase 26's goal and notes in the ROADMAP do not mention the bundle's plist, and Phase 32 is about distribution. Whoever plans Phase 26 finds it only by reading this phase's review.
**Fix:** The orchestrator's call, no code: add one line to the Phase 26 notes (or its context) saying the macOS plist is trimmed there ("keys of the iOS bundle that describe nothing on macOS: background task identifiers, scene manifest, launch screen, orientations, alternate icons"), and one line to the verification's macOS paragraph pointing at the REVIEW-FIX evidence. ROADMAP.md is not edited by this review.

## Not checked

- No xcodebuild, simulator or Swift test run in this review. The iOS result of `AppToolsTests` and `ReadingFeatureTests`, the macOS host run of `AppToolsTests` and the macOS gate run rest on the fix report; the logic of IN-03 is checked by reading.
- `lint_check.py` end to end (it builds every test plan) and the visionOS gate were not run, as in the fix report: nothing in the five commits changes what compiles on visionOS beyond one internal extension and Swift tests, but I did not build it.
- The hosted effect of WR-01 (the step summary page of a real `Build macOS` / `Build visionOS` run) is not provable offline; the rendered text and the tests are the evidence.

---

_Reviewed: 2026-12-15T04:35:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: deep_
_Iteration: 3_
