---
phase: 21-platform-foundation
reviewed: 2026-12-15T13:54:10+08:00
depth: standard
iteration: 9
files_reviewed: 3
files_reviewed_list:
  - .planning/phases/21-platform-foundation/21-REVIEW-FIX.md
  - AppPackage/Tests/SettingFeatureTests/MyTagsReducerTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsMoveTests.swift
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 21: Code Review Report (iteration 5, the fixes of iteration 4)

**Reviewed:** 2026-12-15T07:45:00+08:00
**Depth:** standard
**Files Reviewed:** 12 (`git diff 3aa9cec92 f00fe4d35`: the fix commits `ab887927d` (T-21-71) and `12e86b6e3` (IN-01 of iteration 4), and the record `f00fe4d35`)
**Status:** issues_found

## Summary

The two fixes land at the root cause and I found no defect in the code. Two info items remain, both about what the new tests do not pin: the disk-cache serializer and the empty processor identifier. Both behave correctly today (I wrote the missing tests in a scratch copy and they pass on HEAD); neither needs a source change.

What I checked, and how:

- **The shared bitmap check.** `PlatformImage(decoded:)` is the one check: on macOS it refuses unless every representation of the `NSImage` is an `NSBitmapImageRep` (the T-21-70 rule), and `PlatformImage(imageData:)` on macOS now calls it, so the data path and the decoder-image path cannot drift. On iOS and visionOS it is `init(native:)` wrapped as failable and never fails. Kingfisher 8.17.1 builds its own macOS images from a `CGImage` with an `NSBitmapImageRep` (`Image.swift`, `image(cgImage:scale:refImage:)`), so what its default processor and serializer return passes the check; the format probe of T-21-70 (PNG, JPEG, GIF, TIFF, BMP, HEIC, AVIF, JPEG XL, WebP, raw) already showed bitmap representations only. A bare `NSImage(cgImage:size:)` is different: its single representation is an `NSCGImageSnapshotRep`, which the check refuses (I probed it). The only place that matters is the output of an `ImageModifier` (the app's `CornersModifier` and the crop modifiers build such an image), and the check is applied to none of those: the processor and the serializer see the image before any modifier, the cache stores the image before any modifier, and `GalleryCover`, the only source of Home's `onSuccess` result, sets no modifier. A modifier added before `onSuccess` on that cover would make Home's cover colors silently stop on macOS; nothing does that today.
- **Where the options are read and installed.** `KFImage` and the `KF` builder both start from `KingfisherManager.shared.defaultOptions` when the view's context is made (`ImageContext.swift:36`, `KF.swift:126`), so the options must be in place before the first view is created. `EhPandaApp` holds the delegate through `@NSApplicationDelegateAdaptor`, whose `init` is `AppLaunch()`, which now installs the rules first; that runs when the `App` value is made, before `body`. The `initializeWebImage` effect runs later on every path, including the capture preparation (`live.initializeWebImage()`), and its call is a no-op: `imageDecodingRulesInstalled` is a `static let`, so the assignment `defaultOptions = KingfisherDecoding.options` runs exactly once per process, and nothing else in `App` or `AppPackage/Sources` reads or writes `defaultOptions`, so the second call resets nothing. `UITestAutomation.prepare` runs after the install and does not touch Kingfisher options. SwiftUI previews and test hosts do not run `AppLaunch`; on macOS a preview of a `KFImage` would decode as before (previews only, nothing ships from them), and on iOS the list is empty either way. No `KFImage` site sets a processor, serializer or cache of its own (`git grep` of `.processor(`, `setProcessor`, `cacheSerializer`, `KF.`: none outside the new file), and a per-call option would be appended after the defaults and win, so a later site that adds one would need to compose; none does.
- **The empty identifier.** `ImageProcessor ==` compares identifiers (`ImageProcessor.swift:111`), so a processor with the default's empty identifier is `== DefaultImageProcessor.default`: Kingfisher then takes the same branches it takes for the default (no original-image copy is cached, `needToCacheOriginalImage` is false, the original-cache probe is skipped, the key carries no `@identifier`). No cache entry is orphaned on any platform. Could it serve an unchecked image? On macOS the memory cache is empty at launch and only images that passed `process` are stored in it, so a memory hit is a checked image; a disk entry written before the options existed (a developer build; the app has not shipped on macOS) has the same key as before, which is the point: it is read back through `BitmapOnlyCacheSerializer.image(with:options:)`, so a vector entry is refused, not served. The consequence of a refused disk entry is that Kingfisher reports `imageNotExisting` for that load instead of fetching again (the same as any unreadable entry); for a macOS cache that is purely a developer's. The one place that reads a disk entry as bytes without decoding it, `kingfisherCachedImageData`, returns `Data`, which every later decode takes through `decodedImage`.
- **iOS and visionOS untouched.** `KingfisherDecoding.options` is `[]` off macOS, which is `KingfisherManager`'s own default, so the assignment changes nothing; the two cache lookups pass `defaultOptions` (empty) and give the same call; `PlatformImage(decoded:)` is `init(native:)`; Home's `.analyzeImageColors` guard never fails. The `BitmapOnly*` types compile on every platform and are used only on macOS. The iOS decode refusing SVG and PDF (the reason to leave iOS alone) is the fixer's Simulator measurement, which the tests `anSVGIsNoImage` and `aPDFPageIsNoImage` repeat on every run in the `FeatureTests` plan; I did not rerun it on a Simulator.
- **`PlatformImage(native:)` and the Home cover colors.** `.analyzeImageColors` takes `result.image` from the `onSuccess` of `GalleryCover` (no modifier, so the processed image itself) through `PlatformImage(decoded:)`; a non-bitmap gives `.none`, so nothing is drawn. `kingfisherCachedImage` (memory and disk returns) also goes through it. The remaining `PlatformImage(native:)` calls (`ViewModifiers` corners and crops, the animated page image, the SDWebImage lookups) wrap images that either went through the processor or come from SDWebImage; nothing in the app writes to SDWebImage's caches any more, so the legacy lookup reads only what an older install left, which a fresh macOS install does not have.
- **The tests fail without their change.** Own run on the macOS host (a scratch export of HEAD, SwiftPM testing helper, under the shared mutex): HEAD, `LibraryClientTests` 6 of 6 and `AppToolsTests/PlatformImageTests` 17 of 17 passed. Mutations: without the check in `PlatformImage(decoded:)`, the three new `AppToolsTests` cases and the T-21-70 cases fail (7 issues) and the Kingfisher run traps (exit 133) at the `1e20` SVG; with `defaultOptions = []` the Kingfisher run traps (exit 133), the crash of the security run; without the check in the processor the Kingfisher run traps (exit 133). Without the check in the serializer, and with a non-empty processor identifier, all six `LibraryClientTests` cases still pass (the two info items).
- **Registration of the new test target.** `Package.swift` (the case, the target with `libraryClient`, `appTools`, `kingfisher`), `FeatureTests.xctestplan` (parallelizable) and the target's `.swiftlint.yml` are all there, as for the neighbouring targets; the Python gates pass.
- **IN-01 of iteration 4 (ROADMAP).** The Phase 26 line now also names `LSRequiresIPhoneOS`, `UIRequiredDeviceCapabilities`, `CADisableMinimumFrameDurationOnPhone` and `UIApplicationSupportsIndirectInputEvents`. I read `App/Info-macOS.plist` against it: every iOS-only key is now named or inside a named group (`UIApplicationSupportsMultipleScenes` sits inside the scene manifest; the icon keys, the orientations and `UILaunchScreen` were there). Only that line changed.
- **Hygiene.** No em dash, no private identifier, no home path, no timezone note and no short form of macOS in the added lines; the three commits are `G` and dated `+08:00`; the commit scan prints nothing.

Own runs:

- SwiftLint 0.65.1 with the repository config over every module and the root paths (`lint_check.lint`): 0 findings.
- `python3.10 -m unittest discover -s Scripts/lint -p 'test_*.py'`: 168 tests, OK.
- macOS host, `LibraryClientTests` and `AppToolsTests/PlatformImageTests` as above.

## Disposition of the iteration-4 findings

| Id | Iteration-4 finding | Disposition | Evidence |
|---|---|---|---|
| IN-01 | the Phase 26 plist note listed key groups as if complete | Fixed | `ROADMAP.md` Phase 26 notes: the four missing keys named; the plist has no other iOS-only key left unnamed. |
| T-21-71 (security run 4) | Kingfisher decoded SVG and PDF on macOS; a `1e20` SVG trapped in its cache cost | Fixed at the root cause, with two test gaps (IN-01 and IN-02 below) | One check (`PlatformImage(decoded:)`), applied once in `defaultOptions` before the first view, to the processor, the serializer, the cache lookups and the Home colors; iOS and visionOS unchanged; three mutations fail the tests. |

## Info

### IN-01: no test reads a vector entry back from the disk cache

**File:** `AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift`
**Category:** test coverage (Info)
**Issue:** `BitmapOnlyCacheSerializer.image(with:options:)` is the only check on the path a `KFImage` takes when the bytes are already on disk (`loadDiskFileSynchronously`, then `retrieveImageInDiskCache` reads through `options.cacheSerializer`). Every case of `KingfisherDecodingTests` goes through the processor (a data provider into an empty cache), so none reaches the serializer. I removed the check from the serializer in a scratch copy: all six cases pass. A scratch test that writes SVG bytes (`width="1e20"`) into the cache's disk storage under a key and then retrieves that key through the manager with the default options passes on HEAD (the load fails with a Kingfisher error, nothing is served) and traps (exit 133) in the copy without the check. The gap is small in reach: such an entry exists only if it was written before the options were installed, and the app has not shipped on macOS; the processor already keeps vector bytes out of the cache from now on. It is still the only code between an old entry and the trap.
**Fix:** One test: store the SVG data with `diskStorage.store(value:forKey:)` into a test cache, retrieve that key with `KingfisherManager.shared.defaultOptions + [.targetCache(cache)]` through a provider source, and expect a thrown `KingfisherError` (not an image).

### IN-02: nothing pins the empty processor identifier that the cache keys rest on

**File:** `AppPackage/Sources/LibraryClient/KingfisherDecoding.swift:21`, `AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift`
**Category:** test coverage (Info)
**Issue:** The processor's `identifier` is the default's (empty) so that no key changes: the app's own lookups by plain key (`isCached`, `removeImage`, `kingfisherCachedImage`, the capture preparation's stored covers) and old disk entries keep working, and `==` against the default processor keeps Kingfisher from caching an original copy. The comment says so, and so does the fix record, but no test depends on it. With the identifier changed to a non-empty string in a scratch copy, all six cases pass, while a scratch test that retrieves a bitmap through the options and then asks the cache for the plain key fails (`cache.isCached(forKey:)` is false and `retrieveImageInMemoryCache(forKey:)` is nil), and a bitmap entry written to disk under the plain key is no longer found (the load goes to the provider instead of the disk). A later edit of the identifier (for example to tell the processor apart in a log) would orphan every cached cover and break the lookups on macOS, with green tests.
**Fix:** One test next to the others: retrieve a bitmap through `defaultOptions` into a test cache with `.waitForCache`, then expect `cache.isCached(forKey: key)` and `cache.retrieveImageInMemoryCache(forKey: key) != nil` for the plain key; optionally assert `BitmapOnlyImageProcessor().identifier == DefaultImageProcessor.default.identifier` in the test target (the type is internal, so through the retrieval is simpler).

## Not checked

- No iOS Simulator or visionOS run in this review: the iOS decode of SVG and PDF, the `FeatureTests` run of `LibraryClientTests` and the two platform gates (`platform_build_check.py` for macOS and visionOS) rest on the fix record; I built the same sources for the macOS host and ran the Python and SwiftLint gates.
- `lint_check.py` end to end (it builds every test plan), UI tests and snapshot matrices.
- The SDWebImage decode path on macOS (`sdWebImageCachedImage`): not reachable from any writer in the app today, so I did not probe what ImageIO does with SVG and PDF bytes there.
- A real `KFImage` view on macOS: the tests use the manager's retrieval with the default options (the same options and processor a view uses); the order of installation was checked by reading `EhPandaApp`, `AppDelegate`, `AppLaunch` and Kingfisher's context code.

---

_Reviewed: 2026-12-15T07:45:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 5_

---

# Iteration 6 (the tests of iteration 5)

**Reviewed:** 2026-12-15T08:40:00+08:00
**Depth:** standard
**Files Reviewed:** 2 (`git diff 81019dabe 0d4993bb6`: the test commit `1cf2554e5`, which takes `KingfisherDecodingTests.swift` from 6 tests to 14, and the record `0d4993bb6`; no source file changed)
**Status:** issues_found

## Summary

The eight new tests pin what iteration 5 found unpinned (IN-01 the cache serializer, IN-02 the empty processor identifier). Each fails when its guard is removed, none depends on another, and the record says what the commit did. One info item: the tests leave their cache directories behind.

What I checked, and how:

- **The tests name the right guards.** `theInstalledProcessorRefusesAnSVG`, `theInstalledProcessorRefusesAPDFPageAndKeepsABitmap`, `theInstalledCacheSerializerRefusesAnSVGItReadsBack` and `theInstalledCacheSerializerRefusesAPDFPageAndKeepsABitmap` read the processor and the serializer from `KingfisherParsedOptionsInfo(KingfisherManager.shared.defaultOptions)`, the options a `KFImage` starts from, after `installImageDecodingRules()`; so they test the installed objects, not a copy. Each pairs the refusal (SVG 300 and `1e20`, a PDF page) with a PNG that must pass, so a guard that refuses everything fails too. `aVectorFileAlreadyOnDiskIsNotServed` and `aBitmapAlreadyOnDiskIsServed` are a pair on the same flow (a file stored under the plain key, retrieved through a provider source with the default options): the bitmap must come back as `.disk`, the vector file must not come back at all, so the vector test cannot pass because the disk plumbing is broken. `theProcessorHasTheDefaultProcessorsIdentifier` and `aCachedImageIsFoundByItsPlainKey` pin the identifier and its effect (`isCached(forKey:)`, the memory cache, the disk storage, all under the plain key, after `.waitForCache` so the disk write is done).
- **The mutation evidence is consistent with the tests, so I did not rerun it.** Serializer check removed: 4 issues, which are exactly the PDF serializer test (1), the SVG serializer test (2 widths) and the vector-on-disk test (1), and no crash: the direct cases only decode the bytes (`NSImage(data:)` of the `1e20` SVG does not trap, I probed it in iteration 4; the trap is in the cache cost on store), and the disk case uses the 300-wide SVG so that a served image is recorded as an issue before any cost is computed. Identifier changed: 7 issues, which are the two identifier expectations, the three plain-key lookups, the bitmap-on-disk test (the file is no longer found) and the vector-on-disk test (the entry is not found, the provider answers, so it records "served": the red direction, not a vacuous pass). The processor tests have no recorded mutation; with the processor check removed, `process` returns an image for the SVG and the PDF, so the nil expectations fail cleanly, and the older retrieval tests already trap there (my iteration-5 run). The tests I wrote in iteration 5 (1e20 on disk) trap without the serializer check; the 300-wide variant gives the same coverage with a clean failure, as the fix report says.
- **Deterministic.** No timing, network or ordering: the bytes are generated in the test, the cache is the test's own, the only global read is `KingfisherManager.shared.defaultOptions`, set once by a `static let` that every test calls first, so parallel tests cannot see it half set. The vector-on-disk test asserts "not served" and relies on Kingfisher reporting `imageNotExisting` for an entry its serializer refuses (no fall-back to the provider); the bitmap twin would not catch a Kingfisher that starts to fall back, but the vector test would then record an issue, which is the safe direction. Both run on iOS (the option list is empty and Kingfisher's own defaults refuse the same bytes), as the fixer measured.
- **The record.** `21-REVIEW-FIX.md` iteration 5 names the right review (`81019dabe`), the two findings with the one test commit and the record's own, "no source file changed", the 14 tests, the mutation counts above, the gates and what was not run; the frontmatter moved to iteration 5. The SwiftLint and Python numbers match mine from iteration 5 (the tree has no source change since).

Own runs: none. A verifier runs the builds and tests in the same worktree; I read the diff, the fix report and the record, the Kingfisher sources from iteration 5, and the temporary directory.

## Info

### IN-01: the tests leave a cache directory in the temporary folder for every cache they make

**File:** `AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift` (`isolatedCache()` and its callers)
**Category:** test hygiene (Info)
**Issue:** `isolatedCache()` makes `<tmp>/kingfisher-decoding-<UUID>` and an `ImageCache` over it; `ImageCache(name:cacheDirectoryURL:)` creates the directory at once, and nothing removes it. The isolation itself is right (a unique key and directory per test, so no state leaks between tests or runs), but every run adds one directory per cache even for the memory-only retrievals, and the new tests add files: the three disk tests (`aVectorFileAlreadyOnDiskIsNotServed`, `aBitmapAlreadyOnDiskIsServed`, `aCachedImageIsFoundByItsPlainKey`) write a PNG or SVG each. I counted 153 such directories (11 files, 44 KB) in this host's temporary folder after the runs of the last two iterations. It is small, the system clears the temporary folder, and a hosted runner starts clean, so it is housekeeping and not a failure; the first six tests already did this before iteration 5.
**Fix:** Have `isolatedCache()` hand back a way to remove the directory, or wrap the tests in a helper that makes the cache, runs the body and removes the directory afterwards (`defer { try? FileManager.default.removeItem(at: directory) }`), after `.waitForCache` where a write is pending.

## Not checked

- No build or test run by me in this iteration (the verifier's job); the mutation numbers rest on the fix report and are consistent with the test code as read. The processor-check mutation against the new direct processor tests was not run.
- iOS Simulator, the platform gates and `lint_check.py` end to end, as in the fix record.

---

_Reviewed: 2026-12-15T08:40:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 6_

---

# Iteration 7 (the cache cleanup and the default profile test)

**Reviewed:** 2026-12-15T10:25:00+08:00
**Depth:** standard
**Files Reviewed:** 8 (`git diff ee47e0289 60aaed673`: `f9568dadb` the cache cleanup, `f5b199b9e` the iteration-6 record, `60aaed673` the default profile effect and its test; `MyTagsReducerTests.swift` is outside the delta and is listed because the run of the touched target failed in it, see WR-01)
**Status:** issues_found

## Summary

Both changes are right and the delta's own tests are deterministic. Two items: a test of the same target, outside the delta, that fails one run in ten (WR-01), and a record that says "no source file changed" for a commit that changes three (IN-01).

What I checked, and how:

- **The production change is neutral for users.** `createDefaultEhProfile` used to build `EhProfileRequest(host:, action: .create, name: "EhPanda")` and call `.response()`; it now calls `ehSettingClient.performProfileAction(host, .create, "EhPanda", nil)`, whose live closure is `EhProfileRequest(host:, action:, name:, set:).response()`. The request type and its defaults are the same (`urlSession` defaults to `.shared` in both), `set` is nil as before (the request adds `profile_set` only for a non-nil value, so a create sends none), and the host is the argument the effect was started with, so the routing after a shared host change is unchanged. The only other caller of `performProfileAction` is `EhSettingReducer.performAction`, which passes its `Int` set (promoted to `Int?`) with the action and name it had; the one other user of the `set` type is the test double `ProfileCall`, now `Int?`. The dependency's live value is `.live`; its test value is `unimplemented`, and the only tests that reach `createDefaultEhProfile` are the two lines of `SettingReducerTests` (`fetchEhProfileIndexDone` is not sent anywhere else), so no other test newly hits an unimplemented client. The changed comment on the client is accurate.
- **The default profile test is exhaustive and deterministic.** It stubs `performProfileAction`, which records `ProfileRequest(host:action:name:set:)` in a `LockIsolated` array and answers `.empty` at once; it receives `createDefaultEhProfile(.ehentai)` after the shared host was set to `.exhentai`, then `await store.finish()` (the effect ends when the stub returns, and the effect sends nothing back), then asserts the single request with host `.ehentai`, action `.create`, name `EhPanda`, set nil. The assertion runs after the effect has finished, so the array is complete when it is read. There is no `skipInFlightEffects`, no `withExpectedIssue` and no `strict: false` in the touched test file or in `LibraryClientTests`. My run: 10 of 10 iterations passed.
- **The cleanup cannot delete outside its folder, and a failure is recorded.** `withIsolatedCache` builds `directory` as the temporary directory plus a fresh `kingfisher-decoding-<UUID>` component and removes exactly that URL with `removeItem(at:)`, after the body returned or threw; the cache the body gets is made over that directory, so everything it writes (the cache's own sub-folder, the stored files) is below it. A removal error is `Issue.record(...)` (no `try?`), and the body's result or error is returned afterwards. If `ImageCache` itself cannot be made, the removal also reports "no such folder" on top of the original error: noise on a path that already fails, not a defect. The disk tests that write wait for the write (`.waitForCache`) or write synchronously (`diskStorage.store`), so no write is pending when the folder goes; the memory-only retrievals write nothing. My iOS run: all 22 `KingfisherDecodingTests` cases passed in each of 10 iterations (220 of 220), and the host's temporary folder holds no `kingfisher-decoding-*` folder now.
- **Gates and hygiene.** SwiftLint 0.65.1 over the tree (`lint_check.lint`): 0 findings. No private identifier, agent name, home path, em dash or timezone note in the added lines of the three commits; the commit scan prints nothing; the three commits are `G` and dated `+08:00`, the project's convention.

Own run (iOS Simulator `EhPanda iPhone Air`, `FeatureTests` plan, `-only-testing:SettingFeatureTests -only-testing:LibraryClientTests -test-iterations 10`, HEAD `60aaed673`, under the shared lock): 209 of 211 test results passed and 1 failed (result summary); the failure is the test of WR-01, in one of the ten iterations. Everything else passed in every iteration, including every test of the delta.

## Warning

### WR-01: `MyTagsReducerTests.aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet` fails one run in ten

**File:** `AppPackage/Tests/SettingFeatureTests/MyTagsReducerTests.swift:614` (with the helper `confirmDelete`, line 800)
**Issue:** Outside the delta (the file and `MyTagsReducer` are unchanged by this phase: the test is as of the Reducer-suffix refactor of 2026-11-30, and the phase touched one line pair of `MyTagsView`), but it is in the target the run was asked for and it is the same kind of defect the default profile test had. In iteration 8 of 10 the second `send` of `confirmDelete` failed with "A state change does not match expectation": the test expected `isChangingTagSets: true` and the state already had `false`; then the `receive(\.deleteTagSetDone)` found no action to receive, and the three `#expect`s after it failed (the set was still in the state with `isDeletable: false`, so `canDeleteTagSet` and `showsDeleteTagSetRow` were false). The stubbed `deleteTagSet` answers at once with nothing to hold it, so on a busy host the effect finishes and its action is applied before the test's assertion of the intermediate state: the test races its own effect. Nothing about the delta is involved (`MyTagsReducer` does not use `EhSettingClient`). The failure text is kept in the run's result data (`/tmp/ehp-ph21close/rev7/tests.json`).
**Fix:** The same remedy as the profile test: have the stub wait for the test (the repository's `ProfileCall` / held-answer pattern of `EhSettingReducerTests`: an `AsyncStream` the test yields to), so the in-flight state is asserted while the effect is held and the answer is released before `receive`. The neighbouring tests that use `confirmDelete` (for example `aRefusalThatWithdrawsTheOfferKeepsTheRowUntilItsAlertIsDismissed`) have the same shape and are likely to share the race; run the whole `MyTagsReducerTests` with `-test-iterations` after the fix.

## Info

### IN-01: the iteration-6 record says no source file changed, and dates itself after its own commit

**File:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md` (iteration 6: summary, addendum, frontmatter)
**Issue:** The summary says "Fixed: 1 (tests only; no source file changed)" and the frontmatter has `findings_in_scope: 1`, but `60aaed673` (which the addendum describes) changes three production files: `EhSettingClient.swift` (the `set` type and the doc comment), `SettingReducer.swift` (the new dependency) and `SettingReducer+Body.swift` (the effect). The addendum describes the change correctly, names no commit hash (it says the commit "follows this record"; the hash is `60aaed673`) and does not list the source files. The commit is typed `test(21)` although it changes behaviour-carrying code; that cannot be changed now, but the record can say so. `fixed_at` is `11:00:00+08:00` while the record's commit is at 10:09 and the work ended before 10:20.
**Fix:** Correct the iteration-6 summary line to "tests, and three source files for the default profile effect (the addendum)", add the hash `60aaed673` and the three source files to the addendum, and use the time of the work for `fixed_at`.

## Not checked

- The visionOS and macOS platform gates and the macOS host tests: no source change in this delta touches a platform branch, and I ran none. `SettingReducer` and `EhSettingClient` compile for all three platforms through the shared code only, but I did not build them.
- `lint_check.py` end to end, UI tests and snapshot matrices.
- Whether WR-01 reproduces on the code before this phase: I did not run it there; the test and the reducer are unchanged by the phase, so it is expected to.

---

_Reviewed: 2026-12-15T10:25:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 7_

---

# Iteration 8 (the My Tags test gate)

**Reviewed:** 2026-12-15T13:34:31+08:00
**Depth:** standard
**Files Reviewed:** 2 (`git diff bc8744549 62a56b5a9`: the test commit `2e378c303`, which touches `MyTagsReducerTests.swift`, and the record `62a56b5a9`; no production file changed)
**Status:** issues_found

## Summary

The gate is correct code and does what its comment says: in the 15 tests the stub cannot answer before the test opens it, and a test that forgets to open it fails after a second instead of hanging. But it does not remove the failure of iteration 7. My iteration-7 diagnosis of that failure (the answer is applied before the test asserts the request is in flight) was wrong, and the fix followed it. The failure text I recorded shows a different cause, and a scratch mutation reproduces that failure with the gate in place (WR-01). One info item: the record and the commit message state the wrong cause (IN-01).

What I checked, and how:

- **The iteration-7 failure was not an early answer.** The failing step was the second `send` of `confirmDelete`: expected `isChangingTagSets: true`, actual `false`, then `receive(\.deleteTagSetDone)` found no action, then the cache read back with set 2 `isDeletable: false`. In TCA 1.26.2 a `send` compares its closure against `TestReducer.state` (`TestStore.swift:950`), which only a sent action sets (`:2383`); an effect's action is only appended to `receivedActions` (`:2387`) until `receive` takes it. So an answer that landed early cannot turn `isChangingTagSets` back to `false` in that comparison, and cannot make `receive` find nothing. What does both is the reducer's delete guard returning `.none` (`MyTagsReducer.swift:588-589`: `tagSet.isDeletable`): no effect is started, so there is nothing to receive and `isChangingTagSets` is never raised. `isDeletable` is never stored (`MyTags.swift:147`, `CodingKeys` at `:160`), so anything that decodes the stored `user` into the live shared reference clears it. See WR-01 for the reproduction.
- **Ordering is enforced.** `Gate.wait()` suspends on an `AsyncStream<Void>` that only `open()` feeds, so the stub cannot return before the test opens it. `open()` comes after the step that asserts the in-flight state: at the end of `create(_:in:releasing:)` (line 835) and `confirmDelete(of:in:releasing:)` (line 875), and inline after the `send` in the four other tests (lines 82, 107, 153, 179). I probed the helper alone (standalone program, `swiftc -swift-version 6`): a waiter is held until `open()`; `open()` before `wait()` returns at once; two waiters are both released; repeated `wait()` and `open()` return; a cancelled waiter returns; a gate that is never opened holds its waiter (it does not return by itself). Struct of two `Sendable` members, compiled under Swift 6 with no diagnostic, and the package built in the iOS run.
- **A test that forgets to open fails; it does not hang.** Scratch export of `62a56b5a9`, iOS Simulator, under the shared lock: `aFailedDeleteShowsTheErrorOnTheRowAndKeepsTheSet` and `aFailedCreateShowsTheErrorOnTheRowAndChoosesNothing` with the helper given a different gate than the stub's. Each failed in 2 s with four issues (`Expected to receive an action, but received none after 1.0 seconds`, `didn't get one`, `Expected effects to finish, but there are still effects in-flight after 1.0 seconds`, `An effect returned for this action is still running`), and the run ended normally. The unmutated `aConfirmedDeleteChoosesTheFirstSetTheAnswerShows` passed in the same run.
- **No shared state between tests.** `Gate` is a file-private struct made per test (`let gate = Gate()`), with no static; no other `Gate` exists in the packages.
- **The changed tests' endings.** All 15 end in `await store.finish()`. None has `skipInFlightEffects`, `withExpectedIssue` or `strict: false`. The file still has one `skipInFlightEffects(strict: false)`, in `theAccountRowPushesThePageWhichReads` (line 334): not one of the 15 and not touched by the commit.
- **Other tests of the same shape.** Nineteen tests in five other suites keep an answer-at-once stub with a `send` that asserts an in-flight flag (`MyTagsMoveTests` 6, `MyTagsDeleteTagsTests` 4, `MyTagsRenameTests` 5, `MyTagsSessionTests` 3, `MyTagsSelectTests` 1; found by a script over `@Test` bodies, a sample read by hand), and `aDefaultColourWaitsForTheLastChangeAndIsSentOnce` waits on its test clock. By the brief's test they "keep the shape", but the shape is not what failed: none of them has failed in the runs I know of (my iteration-7 run, the fixer's 30 iterations, 20 iterations under load below), and by the source above an early answer cannot fail a `send`. I do not count them as a finding.
- **The run the previous reviewer made.** HEAD `62a56b5a9`, iOS Simulator, nine My Tags suites, `-test-iterations 20` with 16 CPU-burning processes (result bundle read with `xcresulttool`): 81 test cases Passed, 0 failed, 0 expected failures; 77 cases show 20 of 20 repetitions Passed and the 4 parameterized containers show none (1,760 results in all). `aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet` is 20 of 20. This is consistent with a fix and does not show one: the unfixed rate was 1 in 10 for the whole target and the fixer's mutation also passed 30 of 30.
- **IN-01 of iteration 7 (the iteration-6 record): fixed.** The summary says `60aaed673` changed three production files (`EhSettingClient.swift`, `SettingReducer.swift`, `SettingReducer+Body.swift`) and two test files; `git show --stat 60aaed673` lists exactly those five. The default profile test has its own section with the hash and the evidence, findings in scope are 2, the platform-gates line says the change was compiled for iOS only, and `Fixed at 10:10:04+08:00` is the commit time of `60aaed673`, the last commit of the iteration (the record's first commit, `f5b199b9e`, is 10:09:15; the record is now amended). The iteration-7 entry's `fixed_at` 12:14:43 lies between its two commits (12:14:17, 12:15:08). Two nits, no finding: the section of the default profile test is a `###` under `## Gates`, and the iteration-7 evidence line says every repetition of every case Passed (30 of 30) where 4 parameterized containers have no repetition.
- **Hygiene.** The added lines have no em dash, private identifier, agent name, home path or timezone note; the commit scan prints nothing for the range; both commits are `G` and `+08:00`.

Own runs: the standalone `Gate` probe; a scratch export of `62a56b5a9` (`git archive`, so the worktree was not touched) with the mutations M1 and M2 below, `build-for-testing` and `test-without-building` of four test cases on the iOS Simulator `EhPanda iPhone Air`, `FeatureTests` plan, under the shared lock. I did not run the nine suites again (`-test-iterations 10`): the evidence above and the reproduction below settle the question. The derived data, the cloned packages and the scratch export are deleted; the mutated diff and the two result dumps are in `/tmp/ehp-ph21close/rev8b/`.

## Warning

### WR-01: the My Tags delete tests still fail when the shared My Tags cache is reloaded from app storage; the gate does not touch that

**File:** `AppPackage/Tests/SettingFeatureTests/MyTagsReducerTests.swift:797-820` (`makeStore`), `:865-877` (`confirmDelete`) and the six tests that call it (`:598-761`)
**Issue:** The cache the tests build is the app's `@Shared(.user)`, which is app-storage backed, and `makeStore` writes the test's sets into it (`:808`). `MyTagSet.isDeletable` is not stored, so a decode of the stored value (what the app-storage key does when it reloads its live reference from the suite on a change notification that was not its own write; the `IsolatedAppStorageTrait` note of quick 261123-bcj describes the reload) gives sets that offer nothing. `MyTagsReducer` then refuses the delete (`:588-589`) and the test fails exactly as it did in iteration 7. Reproduction with the gate in place: in a scratch copy of `62a56b5a9`, `aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet` writes the stored `user` value with one trailing space to its suite between `makeStore` and `confirmDelete` (the reload is then certain) and checks `canDeleteTagSet`. It fails with the five issues of the iteration-7 run and my own probe: `canDeleteTagSet` false (the probe), `A state change does not match expectation` in the second `send` of `confirmDelete` (`isChangingTagSets` expected `true`, actual `false`), `Expected to receive an action matching case path, but didn't get one` for `deleteTagSetDone`, and the three expectations after it (the cache holds set 2 with `isDeletable: false`, `canDeleteTagSet` and `showsDeleteTagSetRow` false). The unmutated `aConfirmedDeleteChoosesTheFirstSetTheAnswerShows` passed in the same run. A first variant that wrote the same bytes did not fail: the reload needs a changed stored value or a late notification, so the natural trigger is a delayed change notification for the test's own write, which I did not catch; the failure text matches it in every part.
The gate cannot help: the reload lands before the second `send`, while the gate is still closed, and the fixer's mutation (the gate opened at once) could not fail for the same reason (30 of 30). The six tests that read the cache's `isDeletable` through `confirmDelete` are the exposed ones; the other tests' sets keep their stored fields through a reload.
**Fix:** Give these tests a cache that nothing reloads. For example, in `makeStore` replace the app-storage reference before writing: `state.$user = Shared(value: User())` (`Shared.projectedValue` has a non-mutating setter), then `state.$user.withLock({ $0.myTags = myTags })`; the tests assert no persistence, and the suite keeps `.isolatedAppStorage` for `setting`. I did not compile this; if it does not suit the reducer's `@Shared(.user)`, any way that makes `isDeletable` survive (reading a page into the cache after the reload, or building the cache inside the store's dependency scope with an in-memory key) is as good. Check it with the mutation above kept in the test for the run (the write must not change the outcome), then `-test-iterations 20` of `MyTagsReducerTests` under load. The 15 gates can stay: they are harmless and they hold the answer until the in-flight step is asserted, but they are not the fix.

## Info

### IN-01: the iteration-7 record and the commit message give a cause that the failure text contradicts, and claim the race is removed

**File:** `.planning/phases/21-platform-foundation/21-REVIEW-FIX.md` (iteration 7, WR-01: "Applied fix" and "Evidence")
**Issue:** The record says the effect's action "could be applied before the test asserted that the delete was in flight ... and the test then received nothing", that the gate "removes it by construction", and its own evidence says the mutation (the gate opened at once) did not make the test fail. The failure text (see the first bullet above and WR-01) shows the delete guard refusing for want of `isDeletable`, so neither the cause nor the claim holds. The commit message of `2e378c303` has the same sentence and cannot be changed; the record can.
**Fix:** In the iteration-8 fix record state the actual cause and the fix of WR-01, say that the gate of `2e378c303` does not address it, and mark WR-01 of iteration 7 as fixed only when the reproduction above passes.

## Not checked

- Whether the natural reload (a late notification of the test's own write) happens at the rate seen in iteration 7: I reproduced the failure by a write that forces it, not by catching the notification; I did not run the pre-gate commit under the mutation.
- That the suggested `makeStore` change compiles and ends the flake: not tried.
- Whether an answer that lands early can fail a `send` that compares the shared cache in its closure (the four gated tests that do, and the ungated Move, Rename and Select tests that do): no failure seen in the four runs I know of (10, 30, 30 and 20 repetitions), and I did not build a case.
- macOS and visionOS builds and tests (no production file changed), `lint_check.py` end to end, UI tests, snapshot matrices.

## Disposition of the iteration-7 findings

| Id | Iteration-7 finding | Disposition | Evidence |
|---|---|---|---|
| WR-01 | `aRefusedDeleteShowsTheSitesReasonOnTheRowAndKeepsTheSet` fails one run in ten | Not fixed: the gate (15 tests) is sound but the failing mechanism is the shared cache's reload, and my diagnosis of an early answer was wrong | WR-01 above: the failure reproduces with the gate; the unfixed failure text and TCA's `send` agree |
| IN-01 | the iteration-6 record said no source file changed | Fixed | `21-REVIEW-FIX.md` iteration 6 names `60aaed673` and its five files; times consistent with the commits |

---

_Reviewed: 2026-12-15T13:34:31+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 8_

---

# Iteration 9 (the My Tags test cache fix)

**Reviewed:** 2026-12-15T13:54:10+08:00
**Depth:** standard
**Files Reviewed:** 3 (`git diff edf0070e9 b4c8dd63c`: the test commit `137565855`, three added lines in each of `MyTagsReducerTests.swift` and `MyTagsMoveTests.swift`, and the record `b4c8dd63c`, `21-REVIEW-FIX.md`; no production file changed)
**Status:** clean

## Summary

WR-01 of iteration 8 is fixed and IN-01 is fixed. I found no defect. The one line, `state.$user = Shared(value: User())` in both `makeStore` helpers, gives the tests a reference that has no storage key behind it, the reducer reads and writes that same reference, and the fixer's mutation pair is a sound proof for the six delete tests. No assertion changed.

What I checked, and how:

- **The replacement really detaches the cache (swift-sharing 2.10.1 and TCA 1.26.2, as pinned in `AppPackage/Package.resolved`; I read the pinned checkouts).** `Shared.projectedValue` has a non-mutating setter that does `reference.touch()` and `reference = newValue.reference` (`Shared.swift:218-226`), and `Shared.reference` is stored in a `Box` class (`:24-28`, `:361-396`), so the assignment changes the reference inside the box that every copy of the state's `Shared` holds. `TestStore` copies the `State` value, not the box, so the reducer's state, `store.state` and the closures of `send` all read the one in-memory `_BoxReference`. The old `_PersistentReference` for the key is only held weakly by `PersistentReferences` (`PersistentReferences.swift:14-17`, `:33-42`), so once the box lets go of it nothing of the test is attached to the app-storage key: a reload of the key changes a reference the test no longer holds. The suite's own tests in swift-sharing do the same assignment (`SharedTests.swift:123`, `:139`).
- **Nothing re-attaches the key during a test.** `@Shared(.user)` and `@SharedReader(.user)` appear in the sources only as state or view properties of the Setting, My Tags, editor, Gallery, Favorites and list-cell features and the UI-test automation; `MyTagsReducer` reads it only through `state.user` and `state.$user.withLock` (no `@Shared` or `@SharedReader` inside its body or in `MyTagsClient`, `cookieClient`). `MyTagsReducer.State.init` itself still makes the app-storage share, but `makeStore` replaces it before anything is written or read, so what that first share does is discarded. The one place the reducer makes another `@Shared(.user)` is `MyTagEditorReducer.State` (`MyTagsReducer.swift:373`, `:380`, two tests: `MyTagsReducerTests` around lines 226 and 243). It is a separate share of the editor's own state, attached to app storage; the host's reference is not touched by it, and those tests assert only the editor's mode, name, set id and colour, none of which reads the user's cache.
- **The mutation pair is a sound proof for the delete tests.** The reload mutation (the stored `user` written with a changed value, then a yield) is my own iteration-8 mutation; it reproduced the failure with certainty, and the control (one `Shared(value:)` line removed, 6 of 6 fail) shows it bites in the place the fixer put it, at the start of `confirmDelete`, where all six tests take it. With the line, 6 of 6 pass. A reload before the replacement is harmless (the replaced reference is discarded), and one after it cannot reach the new reference, so the pair covers the whole window. The 20-iteration run (81 cases, 1,760 repetitions, no load) is described honestly as consistent with the fix and not as its proof.
- **The three `MyTagsMoveTests` are right to be included.** They read `MyTagSet.tagCount`, which is `listedTagCount ?? tags.count`, and `listedTagCount` is outside `CodingKeys` like `isDeletable`: the Move menu's targets are asserted as `[1, 0]` and `[6, 2]` (`MyTagsMoveTests.swift:63`, `:72`) and the other two tests feed pages with `tagCounts: [1: 1, 2: 3]` (`:82`, `:88`, `:132`). A reload would turn those counts into the stored tag counts. They have no mutation of their own (the pair ran on the six delete tests only); the argument is the same mechanism, and I accept it.
- **No other suite is exposed the same way.** `isDeletable` and `listedTagCount` are set or read only in `MyTagsReducerTests` and `MyTagsMoveTests` (and in `AppModelsTests/MyTagsTests`, which makes no shared share). `MyTagsSelectTests` and `MyTagsDeleteTagsTests` pass `tagCounts` with the default `[:]` and never assert `isDeletable`, `listedTagCount` or `tagCount`; `moveTargets` is asserted only in the Move suite. Of the models behind `.user`, `User`, `MyTags` and `MyTag` have no `CodingKeys` and every stored property of them is coded; `MyTagSet` is the only one with fields outside its keys, and those two are the fields above. The Gallery, Download and Setting presentation tests that put `myTags` in the cache use none of them.
- **The tests assert what they did.** `git diff 137565855~1 137565855 -- AppPackage/Tests` is six added lines, three each (a two-line comment and the assignment) before the existing `withLock`; no line is removed or changed. The 15 gates, every `store.finish()`, and every existing assertion are untouched; no `skipInFlightEffects`, `withExpectedIssue` or `strict: false` is added.
- **IN-01 (the record) is fixed.** The iteration-7 entry of `21-REVIEW-FIX.md` opens with a note that gives the cause as the reload (`isDeletable` is not stored, so the delete guard started no effect), says that in TCA 1.26.2 a `send` compares against the state only sent actions set, that the gate of `2e378c303` is harmless and was not the fix, that its own evidence (the mutation that opened the gate at once did not fail in 30 iterations) already pointed to it, and that the message of `2e378c303` states the same wrong cause and cannot be changed. The heading of that entry changed and the body is kept as written, as the note says. The iteration-8 entry lists the two commits (`137565855` for WR-01, "this record's commit" for IN-01, the style of the iteration-6 and iteration-7 entries); `fixed_at` 13:50:08+08:00 lies between `137565855` (13:49:34) and `b4c8dd63c` (13:50:11), the "source review" is `edf0070e9`, and the frontmatter says iteration 8, two findings in scope, two fixed. The iteration-7 times (`2e378c303` 12:14:17, `62a56b5a9` 12:15:08, `fixed_at` 12:14:43) are unchanged and still agree with the commits. The record's gate line says honestly that no run under load was made.
- **Hygiene.** The added lines of the commits have no em dash, private identifier, agent name, home path or timezone note, and say "macOS" where they name the platform; both commits are `G` and `+08:00`.

One nit, not a finding: the iteration-8 cause is stated as a fact, while the natural trigger (a late change notification of the test's own write) was never caught, only the forced reload (the failure text matches it in every part, and the pair proves the fix against it).

Own runs: none. The evidence (the library source, the diff, the mutation pair and the 20-iteration run of the fixer, my own iteration-8 reproduction) leaves no doubt that needs a rerun.

## Not checked

- A reload mutation on the three Move tests (the pair covers the six delete tests; the Move tests rest on the same mechanism).
- The natural reload rate, and a run under CPU load after the fix (the fixer made none; the previous reviewer's loaded run was before the fix).
- macOS and visionOS builds and tests (no production file changed), `lint_check.py` end to end, UI tests, snapshot matrices.

## Disposition of the iteration-8 findings

| Id | Iteration-8 finding | Disposition | Evidence |
|---|---|---|---|
| WR-01 | the My Tags delete tests still fail when the shared cache is reloaded from app storage | Fixed | the two `makeStore` helpers replace the cache with an in-memory share; the library source shows no path back to the key; the mutation pair is 6 of 6 against 0 of 6 |
| IN-01 | the iteration-7 record and commit message give the wrong cause | Fixed (record); the commit message cannot change and the note says so | `21-REVIEW-FIX.md` iteration-7 note and iteration-8 entry |

---

_Reviewed: 2026-12-15T13:54:10+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 9_
