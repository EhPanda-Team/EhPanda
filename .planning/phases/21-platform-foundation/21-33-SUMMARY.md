---
phase: 21-platform-foundation
plan: "33"
type: execute
subsystem: platform
tags: [public-api, platform-image, platform-neutral]
requires:
  - phase: 21-platform-foundation
    provides: the public API guard (21-30), the neutral helpers and representables (21-31), the application delegate in the app shell (21-32)
provides:
  - PlatformImage as a public neutral struct with a package bridge (init(native:), native)
  - package-level Kingfisher image modifiers
  - ShareItemTests: the share sheet receives the identical platform image
affects: [21-34]
actuals:
  tokens: 0
  tasks: 1
  commits: 2
key-files:
  created:
    - AppPackage/Tests/ReadingFeatureTests/ShareItemTests.swift
  modified:
    - AppPackage/Sources/AppTools/Platform/PlatformImage.swift
    - AppPackage/Sources/AnimatedImageFeature/AnimatedImage+.swift
    - AppPackage/Sources/AnimatedImageFeature/Platform/AnimatedImage+PlatformImage.swift
    - AppPackage/Sources/AppComponents/ViewModifiers.swift
    - AppPackage/Sources/AppComponents/PreviewImageView.swift
    - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+UIKit.swift
    - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift
    - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
    - AppPackage/Sources/ImageClient/ImageClient.swift
    - AppPackage/Sources/LibraryClient/LibraryClient.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
    - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
    - AppPackage/Tests/ImageClientTests/ImageClientTests.swift

key-decisions:
  - "The platform framework import in PlatformImage.swift is a plain (internal) import, not `package import`: the compiler reports a package import of UIKit or AppKit there as unused, because the package declarations reach the type through SwiftUI's public import"
  - "A package `size` member on the struct keeps the reader's `image.size` call sites unchanged"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "No public declaration of a shared module names UIImage, KFCrossPlatformImage or an alias of them on iOS"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "public_api_check.py --platform ios on the rebuilt products: exit 0, public-api-ios.txt has 0 lines (27 findings before)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The reader, the pasteboard and the share sheet get the same UIImage objects as before"
    requirement: PLAT-01
    verification:
      - kind: test
        ref: "xcodebuild test-without-building FeatureTests on EhPanda iPhone Air, ten test targets: exit 0, no failed test; ShareItemTests (2 cases) and PlatformImageTests (new native bridge case among them) pass"
        status: pass
      - kind: other
        ref: "platform_build_check.py --platform macos: exit 0, no warning or error in repository code (AppFeature and EhPanda schemes)"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 33: PlatformImage becomes a neutral value type

## Outcome

`PlatformImage` is a `public struct PlatformImage: Sendable, Equatable` in both twins of `PlatformImage.swift`. It holds the platform image in `package let native` (`package typealias Native` is `UIImage`, or `NSImage` on macOS) and is built with `package init(native:)`. The public members keep their names and signatures (`init?(imageData:)`, `init(platformCGImage:)`, `init?(named:in:)`, `cgImageValue`, `pixelSize`, `cropping(to:)`, `cropping(size:offset:)`, `withRoundedCorners(radius:)`, `Image.init(platformImage:)`); their bodies are the WR-02 bodies reading `native`. `hasAnimatedFrames` and `animatedSourceData` are public members of the struct. The public API guard writes an empty finding file on iOS (27 findings before).

## What changed

- Bridge sites: `LibraryClient` wraps the Kingfisher and SDWebImage images it returns and reads `PlatformImage(native: image).animatedSourceData`; `HomeReducer+Body` passes `PlatformImage(native: result.image)`; `Data.decodedImage` wraps the `SDAnimatedImage`; both pasteboard twins write `image.native`; `ShareItem.associatedValue` returns `image.native`; `readerPixelSize` reads `native.size` and `native.scale`; `PreviewImageView`'s `NSCache` holds a private final `Entry` class around the value.
- `CornersModifier`, `OffsetModifier`, `RoundedOffsetModifier` and `WebtoonModifier` are `package` structs with `package` initializers and `package func modify(_:)`; their bodies wrap the Kingfisher image, call the struct members and return `.native`, falling back to the input as before. `KFImage.defaultModifier` and `PreviewResolver` stay public.
- Tests: `PlatformImageTests` keeps every expectation and gains one case for the bridge (the identical object comes back, equality holds); `ShareItemTests` pins that `.image(...).associatedValue` is the identical platform image and not the `PlatformImage` value, and that `.data(d).associatedValue` is `d`.

## Verification

| Check | Result |
|---|---|
| acceptance before the change (read at HEAD before the edit, by `git show` / `git grep` on the committed files) | `public struct PlatformImage` count 0; `public typealias PlatformImage` present in both twins; four `public struct ...Modifier` (the failing direction) |
| `xcodebuild build-for-testing` FeatureTests, EhPanda iPhone Air, derived data `.capture/phase-21/21-30/dd-ios` | exit 0, `** TEST BUILD SUCCEEDED **`, no `warning:` or `error:` line in the final build; earlier builds of this task showed the warnings and errors listed under Deviations, all fixed |
| `xcodebuild test-without-building ... -only-testing:` the ten targets, under the test mutex | exit 0, `** TEST EXECUTE SUCCEEDED **`, 2108 test case lines passed, 0 failed, both `ShareItemTests` cases present |
| `public_api_check.py --platform ios --derived-data .capture/phase-21/21-30/dd-ios --output .capture/phase-21/21-30/api-t4` | exit 0, `public-api-ios.txt` has 0 lines |
| acceptance after: `public struct PlatformImage` 2; `public typealias PlatformImage/PlatformColor` none; `public struct ...Modifier` in `ViewModifiers.swift` 0; guard file 0 lines | all as expected |
| extra, not in the plan: `platform_build_check.py --platform macos` into `.capture/phase-21/21-30/gate-macos-t4` | exit 0, no warning or error in repository code, after the AppKit twin import fix below |

Not verified: no UI test, snapshot matrix or advisory run (the plan runs none; nothing on screen is expected to change); the macOS app was built, not launched or tested; visionOS was not built (21-34 runs the guard and the gates on every platform).

## Deviations

1. **Files outside the plan's list** (each needed by the type change; no behavior change):
   - `AppPackage/Sources/ImageClient/ImageClient.swift`: `public import SwiftUI` became `import SwiftUI` (the compiler warned it was no longer used in public declarations).
   - `AppPackage/Tests/ImageClientTests/ImageClientTests.swift`: three `asset.image.cgImage` reads became `asset.image.native.cgImage` (same expectation, reached through the bridge).
   - `AppPackage/Sources/AnimatedImageFeature/AnimatedImage+.swift`: the `SDAnimatedImage` result is wrapped in `PlatformImage(native:)` (the plan keeps `decodedImage`'s signature and names the wrap implicitly), and its unused `public import SwiftUI` is removed; the same removal in `AnimatedImage+PlatformImage.swift` (a listed file).
2. **Imports narrowed to stay warning-free**: `LibraryClient.swift` `public import SDWebImage` became `import SDWebImage`; `PlatformImage.swift` uses a plain `import UIKit` / `import AppKit`, not `package import` (see key-decisions); `Pasteboard+UIKit.swift` gained `import AppTools` (`native` is a member of the AppTools type and `MemberImportVisibility` needs the import).
3. **`AppTools.PlatformImage` spelled out in `ReadingViewComponents.swift`** (two places): SDWebImageSwiftUI declares its own `PlatformImage`; the two names were the same type while both were aliases of `UIImage`, and are ambiguous now.
4. **Package `size` member** added to the struct (not in the plan's member list): `ReadingView.swift` reads `image.size` on the decoded image for Live Text, `ReadingView.swift` is outside the plan's list, and the member keeps that call site unchanged. It is package access, not public API, and returns `native.size`.
5. **Tests build the platform image through the struct**: the new bridge and share tests decode with `PlatformImage(imageData:)` and use `image.native` for the identity check, so they need no UIKit or AppKit import.
6. **Mutex wait**: the test run waited several minutes for another holder, then ran under its own mutex, released by its trap. I never removed a mutex I did not take.
7. **State files not touched**: the orchestrator updates STATE.md and ROADMAP.md centrally; no gsd-tools state command was run.

## Next

Ready for 21-34 (the guard green on every platform and in both gates).

## Self-Check: PASSED

- The code commit is signed with a +0800 date and holds the fifteen paths of the change.
- The build, the tests and the guard were run on the committed code (the macOS gate on the same tree).
