---
phase: 21-platform-foundation
reviewed: 2026-12-15T07:45:00+08:00
depth: standard
iteration: 5
files_reviewed: 12
files_reviewed_list:
  - .planning/ROADMAP.md
  - .planning/phases/21-platform-foundation/21-REVIEW-FIX.md
  - AppPackage/Package.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
  - AppPackage/Sources/AppTools/Platform/PlatformImage.swift
  - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
  - AppPackage/Sources/LibraryClient/KingfisherDecoding.swift
  - AppPackage/Sources/LibraryClient/LibraryClient.swift
  - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
  - AppPackage/Tests/FeatureTests.xctestplan
  - AppPackage/Tests/LibraryClientTests/.swiftlint.yml
  - AppPackage/Tests/LibraryClientTests/KingfisherDecodingTests.swift
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
  necessity: 0
status: issues_found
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
