---
phase: 21-platform-foundation
plan: "08"
type: execute
subsystem: clients
tags: [swift, platform-image, image-client, library-client]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - ImageAsset.image as PlatformImage
  - LibraryClient.cachedImage and analyzeImageColors on PlatformImage

affects: [21-14, 21-16]
actuals:
  tokens: 15000
  tasks: 2
  commits: 2
key-files:
  created:
    []

  modified:
    - AppPackage/Sources/ImageClient/ImageClient.swift
    - AppPackage/Sources/LibraryClient/LibraryClient.swift

key-decisions:
  - "Kingfisher and SDWebImage return the platform image on each platform, so no conversion line was needed and no Platform file was added"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "No client below the UI layer names a UIKit image type in its public API"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-10: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w5/feature-iphone.xcresult)"
        status: pass
    human_judgment: false
  - id: D2
    description: "ImageClient and LibraryClient build for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "platform_build_check.py on macOS and visionOS over ImageClient, LibraryClient, LiveTextTranslation, ReadingSettingFeature and DateSeekFeature: no finding, exit 0 (.capture/phase-21/w5, macos and visionos, macos2 and visionos2)"
        status: pass
    human_judgment: false

duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 08: The image clients on PlatformImage

**`ImageClient` and `LibraryClient` name `PlatformImage` in their public API and read the bitmap through `cgImageValue`, so the colors on iOS are unchanged.**

## Accomplishments

- `ImageAsset.image` is a `PlatformImage`; the routing comment names the alias.
- `LibraryClient.cachedImage`, `analyzeImageColors`, the initializer and the two private readers use `PlatformImage`; color analysis reads `image.cgImageValue` (the UIKit image's `cgImage` on iOS). `AppTools` is imported publicly because the public API now names the alias.

## Verification

| Check | Result |
|---|---|
| Gate, macOS and visionOS, `ImageClient` and `LibraryClient` | no finding, exit 0 |
| FeatureTests, iPhone (ImageClientTests, HomeFeatureTests, DownloadsFeatureTests, SettingFeatureTests included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |

## Task Commits

1. **Task 1: ImageClient on PlatformImage** - `4f7a418e4` (feat)
2. **Task 2: LibraryClient on PlatformImage and cgImageValue** - `1dd2e12e4` (feat)

## Deviations from Plan

None.

## Issues Encountered

None.

## Next Phase Readiness

The UI modules can pass `PlatformImage` to both clients.

## Self-Check: PASSED
