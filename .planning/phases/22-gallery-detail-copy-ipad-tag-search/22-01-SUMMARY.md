---
phase: 22-gallery-detail-copy-ipad-tag-search
plan: "01"
type: execute
subsystem: gallery-detail-foundation
tags: [models, url, reducer, clipboard, gallery-sheet, swift-testing, cross-platform]
requires: []
provides:
  - GalleryTag.originalName(rawNamespace:text:) and GalleryTag.Content.originalName (D-02)
  - URLUtil.tagPage(host:rawNamespace:text:) with per-segment PHP urlencode behavior (D-04)
  - GalleryReducer.Action.copyText(String) saving via clipboardClient with toast and success haptic (D-05, D-09)
  - GallerySheetReducer.State.containsSearch predicate across nested sheet paths (D-11)
  - Swift Testing suites TagCopyTests and GalleryCopyAndSheetSearchTests
affects: [22-02, 22-03]
actuals:
  tokens: 0
  tasks: 2
  commits: 3
key-files:
  created:
    - AppPackage/Tests/AppModelsTests/TagCopyTests.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryCopyAndSheetSearchTests.swift
  modified:
    - AppPackage/Sources/AppModels/Gallery/GalleryState.swift
    - AppPackage/Sources/AppModels/Utilities/URLUtil.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift
key-decisions:
  - "Left GalleryTag.Content.myTagsName untouched in AppModels/Tags/MyTags.swift so My Tags API calls and highlight matching keep exact behavior (D-02)"
  - "Left GalleryURLParser untouched in AppTools/GalleryURLParser.swift so copied /tag/ links do not reopen in EhPanda (D-04)"
  - "Implemented private phpURLEncoded helper in URLUtil rather than URL.appending(path:) so literal colon separators and + space encoding match live gallery page hrefs (D-04)"
requirements-completed: []
coverage:
  - id: T1-originalName
    description: "GalleryTag.originalName and GalleryTag.Content.originalName return namespace:name for standard namespaces and bare name for temporary or empty namespaces (D-02)"
    requirement: DETAIL-01
    verification:
      - kind: unit-test
        ref: "AppModelsTests/TagCopyTests/originalNameFormatsNamespaceAndOmitsTempOrEmpty (5 cases passed)"
        status: pass
    human_judgment: false
  - id: T1-tagPage
    description: "URLUtil.tagPage returns the active host /tag/ URL with PHP urlencode per segment, literal colon separator, and preserved temp: prefix (D-04)"
    requirement: DETAIL-04
    verification:
      - kind: unit-test
        ref: "AppModelsTests/TagCopyTests/tagPageEncodesNamespacesAndSpacesForHost and tagPageEncodesSpecialCharactersAndUTF8Uppercase (both hosts passed)"
        status: pass
    human_judgment: false
  - id: T2-copyText
    description: "GalleryReducer handles .copyText(String) via clipboardClient.saveText, sets toast to .copiedToClipboardSucceeded, and triggers .success haptic feedback (D-05, D-09)"
    requirement: DETAIL-02
    verification:
      - kind: unit-test
        ref: "GalleryFeatureTests/GalleryCopyAndSheetSearchTests/copyTextSavesToClipboardShowsToastAndTriggersSuccessHaptic (passed)"
        status: pass
    human_judgment: false
  - id: T2-containsSearch
    description: "GallerySheetReducer.State.containsSearch reports true whenever any .gallerySearch element is in path, including nested stacks (D-11)"
    requirement: DETAIL-06
    verification:
      - kind: unit-test
        ref: "GalleryFeatureTests/GalleryCopyAndSheetSearchTests/sheetContainsSearchTracksAnyGallerySearchInPath (passed)"
        status: pass
    human_judgment: false
completed: 2026-12-17
status: complete
---

# Phase 22 Plan 01: Copy Helpers, Reducer Action, and Sheet Search Predicate

**Wave 1 delivers the pure model, URL builder, TCA copy action, and sheet navigation predicate consumed by Wave 2 (`22-02` menus/strings and `22-03` iPad sheet sizing).**

`requirements-completed` stays empty here because `22-01` supplies the shared foundation for `DETAIL-01` through `DETAIL-06`; the user-facing UI and completion of those requirements land in `22-02` and `22-03`.

## Outcome

- **Task 1 (`8a9d276d9`):** Added `GalleryTag.originalName(rawNamespace:text:)` and `GalleryTag.Content.originalName` in `AppPackage/Sources/AppModels/Gallery/GalleryState.swift`, plus `URLUtil.tagPage(host:rawNamespace:text:)` with a private `phpURLEncoded(_:)` helper in `AppPackage/Sources/AppModels/Utilities/URLUtil.swift`. Added `AppPackage/Tests/AppModelsTests/TagCopyTests.swift` covering standard/temp/empty namespaces, both `GalleryHost` cases, punctuation (`+`, `$`, `'`, `%`, `/`), and uppercase UTF-8 percent-encoding.
- **Task 2 (`2b3ace2d3`):** Added `import ClipboardClient`, `case copyText(String)`, and `@Dependency(\.clipboardClient)` to `AppPackage/Sources/GalleryFeature/GalleryReducer.swift`; handled `.copyText(let text)` in `AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift` (`state.toast = .copiedToClipboardSucceeded`, `clipboardClient.saveText(text)`, and `hapticsClient.generateNotificationFeedback(.success)`); and added `public var containsSearch: Bool` on `GallerySheetReducer.State` in `AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift`. Added `AppPackage/Tests/GalleryFeatureTests/GalleryCopyAndSheetSearchTests.swift`.

## Prohibitions Check

- `git diff -- AppPackage/Sources/AppModels/Tags/MyTags.swift AppPackage/Sources/AppTools/GalleryURLParser.swift` is empty.

## Verification

| Check | Scope / Output | Result |
|---|---|---|
| `xcodebuild test` (`FeatureTests`, iOS Simulator) | `AppModelsTests/TagCopyTests` (9 parameterized invocations) and `GalleryFeatureTests/GalleryCopyAndSheetSearchTests` (2 tests) | `** TEST SUCCEEDED **` (11/11 passed) |
| `Scripts/lint/platform_build_check.py --platform macos` | Default schemes `AppFeature` and `EhPanda` (`.capture/phase-22/22-01/platform-macos`) | Passed: 0 warnings/errors, 0 AppKit types in shared public API, macOS `Info.plist` keys clean |
| `Scripts/lint/platform_build_check.py --platform visionos` | Default schemes `AppFeature` and `EhPanda` (`.capture/phase-22/22-01/platform-visionos`) | Passed: 0 warnings/errors, 0 UIKit types in shared public API, visionOS `Info.plist` keys clean |
| `Scripts/lint/lint_check.py --output .capture/phase-22/22-01/lint` | All 7 test plans, app-storage isolation check, SwiftLint across all modules, iOS public API guard, iOS `Info.plist` key check | Exit 0, 0 findings |

## Deviations

1. **Combined `AppModels` and `GalleryFeature` verification into single runs.** Both `TagCopyTests` and `GalleryCopyAndSheetSearchTests` were executed in one `xcodebuild test` invocation (`.capture/phase-22/dd-ios`), and `platform_build_check.py` ran with its default schemes (`AppFeature` and `EhPanda`), which build every production package module (including `AppModels` and `GalleryFeature`) along with the app target, public API guard, and `Info.plist` key check.
2. **Explicit `AppComponents` and `ClipboardClient` imports in `GalleryReducer+Actions.swift`.** Added alongside `case .copyText` so the file compiles cleanly with explicit module imports.
3. **Absolute `--cloned-packages` path for `lint_check.py`.** `Scripts/lint/lint_check.py` runs `swiftlint` with `cwd` set to each module directory without resolving `--cloned-packages`; passing the absolute repository path to `.capture/phase-22/dd-ios/SourcePackages` resolved the binary cleanly without modifying `lint_check.py`.
