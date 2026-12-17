---
phase: 22-gallery-detail-copy-ipad-tag-search
plan: "02"
type: execute
subsystem: gallery-detail-copy-menus
tags: [localization, context-menu, accessibility, gallery-detail, hosted-view-tests, cross-platform]
requires: ["22-01"]
provides:
  - 9 approved Phase 22 localization keys across 6 shipped locales in GalleryFeature (D-18)
  - TagRow Copy submenu and signed-out flat full-name copy rows with lifted preview shape (D-01, D-02, D-03, D-04, D-06)
  - HeaderSection two-item gallery title copy menu with HoverTextButtonShape preview (D-07, D-08, D-09)
  - Single-builder reversed VoiceOver accessibility actions omitting disabled items (D-06, D-09)
  - HostedViewTests suite GalleryCopyAccessibilityActionsTests (8 tests)
affects: [22-03]
actuals:
  tokens: 0
  tasks: 3
  commits: 4
key-files:
  created:
    - AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift
  modified:
    - AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/GalleryFeature/GalleryView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift
    - AppPackage/Tests/HostedViewTests/HeaderSectionDownloadLabelTests.swift
key-decisions:
  - "Appended the 9 new string entries preserving existing xcstrings indentation so unchanged catalog lines stayed untouched (D-18)"
  - "Extracted a private menuButton helper in TagRow to keep GalleryView+Subviews.swift under the 1000-line file_length limit and passed GalleryTag.Content into tagCopyButtons to satisfy function_parameter_count"
  - "Matched the shipped Resources localization value \"Details\" for key detail in GalleryCopyAccessibilityActionsTests rather than altering existing menu copy"
requirements-completed: [DETAIL-01, DETAIL-02, DETAIL-03, DETAIL-04, DETAIL-05]
coverage:
  - id: T1-catalog-import
    description: "All 9 approved Phase 22 keys are present in GalleryFeature/Resources/Localizable.xcstrings across de, en, ja, ko, zh-Hans, and zh-Hant with state translated and zero em/en dashes or middle dots (D-18)"
    requirement: DETAIL-01
    verification:
      - kind: script
        ref: "python3 Scripts/catalog/check_catalogs.py (0 problems in 25 catalogs, 1159 keys)"
        status: pass
    human_judgment: false
  - id: T2-tag-copy-menu
    description: "TagRow appends Divider and Copy submenu when preceding items exist, flattens to full-name rows with no submenu or leading divider when signed out with no detail, dims unavailable translations without triggering lookups, and uses URLUtil.tagPage for active-host search links (D-01 to D-04)"
    requirement: DETAIL-02
    verification:
      - kind: hosted-view-test
        ref: "HostedViewTests/GalleryCopyAccessibilityActionsTests (5 tag test cases passed)"
        status: pass
    human_judgment: false
  - id: T2-tag-translation-dimming
    description: "Translation copy reads only the existing lookup result passed into TagRow, disables Translation when absent, and omits Copy Translation from VoiceOver actions (D-03, D-06)"
    requirement: DETAIL-03
    verification:
      - kind: hosted-view-test
        ref: "HostedViewTests/GalleryCopyAccessibilityActionsTests/signedInTagWithoutTranslationOmitsCopyTranslation and signedOutTagWithoutDetailOrTranslationListsOriginalAndSearchLink (passed)"
        status: pass
    human_judgment: false
  - id: T2-title-copy-menu
    description: "HeaderSection title button exposes two plain context menu items (Copy Original Title using full site title, Copy Japanese Title dimmed when nil or whitespace) with HoverTextButtonShape contextMenuPreview on non-macOS and unchanged tap/hover behavior (D-07, D-08)"
    requirement: DETAIL-04
    verification:
      - kind: hosted-view-test
        ref: "HostedViewTests/GalleryCopyAccessibilityActionsTests (3 title test cases passed)"
        status: pass
    human_judgment: false
  - id: T2-voiceover-actions
    description: "One shared menu builder per control drives both .contextMenu and .accessibilityActions, declaring accessibility actions reversed with flattened full names and disabled items omitted, wired to GalleryReducer.Action.copyText (D-05, D-06, D-09)"
    requirement: DETAIL-05
    verification:
      - kind: hosted-view-test
        ref: "HostedViewTests/GalleryCopyAccessibilityActionsTests (8/8 passed)"
        status: pass
    human_judgment: false
completed: 2026-12-17
status: complete
---

# Phase 22 Plan 02: Tag and Title Copy Menus, Strings, and VoiceOver Actions

**Wave 2 (`22-02`) imports all 9 approved 6-language copy strings into `GalleryFeature`, adds the tag and gallery title copy menus with single-builder VoiceOver custom actions, and verifies runtime action ordering and payloads with `HostedViewTests`.**

## Outcome

- **Task 1 (`9817a0d11`):** Merged the 9 approved Phase 22 keys (`copy.menu`, `copy.original_name`, `copy.translation`, `copy.search_link`, `copy.original_title`, `copy.japanese_title`, `accessibility.copy_original_name`, `accessibility.copy_translation`, `accessibility.copy_search_link`) across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`; 54 values, `extractionState: "manual"`, `state: "translated"`) into `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings`. Left `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings` untouched.
- **Task 2 (`32147c053`):**
  - Updated `TagsSection` and `TagRow` in `AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift` to accept `galleryHost` and `copyTextAction`, added `copiedTranslation(for:)` reading only the existing lookup result, guarded `.contentShape(.contextMenuPreview, .rect(cornerRadius: 5))` with `#if !os(macOS)`, and replaced `tagContextMenu` with a shared `tagMenuContent(content:translation:forAccessibilityActions:)` builder. When `translation?.detail != nil || didLogin`, `.contextMenu` appends a `Divider()` and `Copy` submenu (`.documentOnDocument`) with `Original Name` (`.textformat`), `Translation` (`.characterBubble`, `.disabled(true)` when absent), and `Search Link` (`.link`). When signed out with no translation detail, `.contextMenu` renders the three full-name copy buttons directly at top level with no submenu and no leading divider. `.accessibilityActions` emits the flattened full-name items in reverse declaration order so UIKit presents them in menu order with disabled items omitted.
  - Updated `HeaderSection` in `AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift` to accept `copyTextAction`, added `originalTitle` (full `galleryDetail.title`, falling back to `gallery.title`, never `trimmedTitle`) and trimmed optional `japaneseTitle`, guarded `.contentShape(.contextMenuPreview, HoverTextButtonShape())` with `#if !os(macOS)`, and attached `titleCopyMenu(forAccessibilityActions:)` to both `.contextMenu` and `.accessibilityActions` with two plain `.documentOnDocument` items (`Copy Original Title`, `Copy Japanese Title` dimmed when absent and omitted in VoiceOver).
  - Wired `copyTextAction: { store.send(.copyText($0)) }` into `HeaderSection` and `TagsSection`, and `galleryHost: store.setting.galleryHost` into `TagsSection`, in `AppPackage/Sources/GalleryFeature/GalleryView.swift`. Updated both `#Preview` call sites.
- **Task 3 (`caf064d1c`):** Updated `HeaderSection` initializers in `AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift` and `AppPackage/Tests/HostedViewTests/HeaderSectionDownloadLabelTests.swift`, and added `AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift` (8 tests covering signed-in/signed-out tag action order, disabled translation omission, standard and `temp` tag copy payloads with host-aware URLs, and header title action order/payloads for present, `nil`, and whitespace-only Japanese titles).

## Prohibitions Check

- No Search, Block, Hide item, or original-name header was added to the tag context menu.
- `TagRow` reads only the existing `translateAction` lookup result; no translations are loaded when `translateTags` is false.
- No `.docOnDoc`, `.translate`, `systemName:`, or `systemImage:` symbols are used in modified files; `.contentShape(.contextMenuPreview, ...)` is guarded with `#if !os(macOS)`.
- `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings` has an empty diff.

## Verification

| Check | Scope / Output | Result |
|---|---|---|
| `Scripts/catalog/check_catalogs.py` | 25 catalogs, 1159 keys | Passed: `0 problems in 25 catalogs, 1159 keys` |
| `xcodebuild test` (`FeatureTests`, iOS Simulator) | Full `HostedViewTests` + `GalleryFeatureTests` (`.capture/phase-22/dd-22-02`) | 336/338 tests passed (712 device test runs passed); 2 failures: `GalleryCopyAccessibilityActionsTests/signedInTagWithDetailTranslationAndMyTagSetListsActionsInOrder` (expected `"Detail"` vs shipped `"Details"`, fixed in `caf064d1c`) and pre-existing unrelated `ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit` (`contentSize.height` 692.67 pt == `visibleHeight` 692.67 pt) |
| `xcodebuild test` (`FeatureTests`, iOS Simulator) | Re-run `HostedViewTests/GalleryCopyAccessibilityActionsTests` and `HostedViewTests/ReportFormCentredStateTests` | `GalleryCopyAccessibilityActionsTests` 8/8 passed; `ReportFormCentredStateTests/theSentMessageStaysCentredWhileItFits` passed; unrelated `theSentMessageScrollsWhenItDoesNotFit` still failed with the same measurement |
| `Scripts/lint/platform_build_check.py --platform macos` | Default schemes `AppFeature` and `EhPanda` (`.capture/phase-22/22-02/platform-macos`) | Passed: 0 warnings/errors, 0 AppKit types in shared public API, macOS `Info.plist` keys clean |
| `Scripts/lint/platform_build_check.py --platform visionos` | Default schemes `AppFeature` and `EhPanda` (`.capture/phase-22/22-02/platform-visionos`) | Passed: 0 warnings/errors, 0 UIKit types in shared public API, visionOS `Info.plist` keys clean |
| `Scripts/lint/lint_check.py` | All 7 test plans, app-storage isolation check, SwiftLint across all modules, iOS public API guard, iOS `Info.plist` key check (`.capture/phase-22/22-02/lint`) | Exit 0, 0 findings |

## Deviations

1. **SwiftLint line-count and parameter-count adjustments in `GalleryView+Subviews.swift`.** Adding the menu builder initially pushed `GalleryView+Subviews.swift` to 1002 lines (limit 1000) and gave `tagCopyButtons` 6 parameters (limit 5). Extracting a private `menuButton` helper brought the file to 959 lines, and passing `GalleryTag.Content` directly into `tagCopyButtons` reduced its parameter count to 5.
2. **Shipped `"Details"` label in `GalleryCopyAccessibilityActionsTests`.** The existing `Resources` string catalog entry for `detail` localizes to `"Details"` in English rather than `"Detail"`. The test expectation was updated to `"Details"` while keeping existing menu copy unchanged.
3. **Default schemes for `platform_build_check.py`.** Passing `--scheme GalleryFeature` alone caused `public_api_check.py` to report missing build products for unbuilt sibling modules (12 modules). Re-running with the script's default schemes (`AppFeature` and `EhPanda`) built all production modules and verified the full public API guard and `Info.plist` key check on both macOS and visionOS (matching `22-01`).
4. **Python 3 runtime for `check_catalogs.py` and isolated derived data.** Ran `check_catalogs.py` with Homebrew Python (the system `/usr/bin/python3` raised `TypeError` on `Counter <= Counter`). Used isolated derived data directories under `.capture/phase-22/` and shared `.capture/phase-22/dd-ios/SourcePackages` (passed as an absolute path to `lint_check.py`) to avoid colliding with the parallel `22-03` worktree.
5. **Pre-existing unrelated test failure.** `HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit` failed on both runs (`692.6666666666666 pt` content in `692.6666666666666 pt` visible room). `ReportFormView` and its tests were not modified in this plan, so it was left untouched.
