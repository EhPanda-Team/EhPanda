---
phase: 22-gallery-detail-copy-ipad-tag-search
verified: 2026-12-18T02:25:00Z
status: passed
score: 21/21 plan must-haves verified in code, simulator, and physical iPad
covered_files: [".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-01-PLAN.md", ".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-01-SUMMARY.md", ".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-02-PLAN.md", ".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-02-SUMMARY.md", ".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-03-PLAN.md", ".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-03-SUMMARY.md", ".planning/phases/22-gallery-detail-copy-ipad-tag-search/22-UI-SPEC.md", "AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift", "AppPackage/Sources/AppModels/Gallery/GalleryState.swift", "AppPackage/Sources/AppModels/Utilities/URLUtil.swift", "AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift", "AppPackage/Sources/GalleryFeature/GalleryReducer.swift", "AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift", "AppPackage/Sources/GalleryFeature/GallerySheetView.swift", "AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift", "AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift", "AppPackage/Sources/GalleryFeature/GalleryView.swift", "AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift", "AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings", "AppPackage/Tests/AppModelsTests/TagCopyTests.swift", "AppPackage/Tests/GalleryFeatureTests/GalleryCopyAndSheetSearchTests.swift", "AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift", "AppPackage/Tests/HostedViewTests/GallerySheetSizingBridgeTests.swift", "AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift", "AppPackage/Tests/HostedViewTests/HeaderSectionDownloadLabelTests.swift", "AppPackage/Tests/HostedViewTests/HostedView.swift", "EhPandaUITests/GallerySheetResizePadUITests.swift", "UITests-iPad.xctestplan"]
covered_digest: "v4:sha256:fcab5bc0572cff7c366ea5396df110211389b5b20b5e286454d7afffedace7ee"
behavior_unverified: 0
overrides_applied: 0
overrides: []
coincidental_reliance_items: []
human_verification:
  - test: "D-17 physical iPad live regular/compact window resize (Stage Manager / Split View)"
    expected: "Dragging the window across the regular/compact horizontal size class boundary drops prefersPageSizing in compact width and restores it in regular width while Detail Search is in the stack, without flicker or clipped layout."
    why_human: "Automated XCUITest on the simulator cannot interactively drag Stage Manager or Split View window handles. Code reading confirms GallerySheetSizingBridge reads the optional presented.presentingViewController.traitCollection.horizontalSizeClass == .regular via activePresentationController and registers for UITraitHorizontalSizeClass changes."
  - test: "D-17 physical iPad Reduce Motion toggle"
    expected: "With system Reduce Motion enabled, pushing Detail Search and navigating Back shrink/grow transitions stay smooth with no custom app animation or empty edge strip."
    why_human: "Requires interactive inspection on a physical iPad with Reduce Motion enabled. Code reading confirms GallerySheetSizingBridge adds zero custom app animations or timers and delegates strictly to UISheetPresentationController.animateChanges."
  - test: "D-17 physical iPad live VoiceOver focus retention across sheet grow/shrink"
    expected: "Navigating into Detail Search and back with VoiceOver enabled keeps focus coherent across grow and shrink transitions and does not land on the hidden sizing bridge."
    why_human: "Accessibility audit passed in simulator and GallerySheetSizingBridge carries .accessibilityHidden(true) with no announcements, but live VoiceOver focus movement across animated sheet resizing requires a physical iPad."
  - test: "D-17 physical iPad App Switcher privacy mask coverage at form, page, and mid-resize"
    expected: "Opening the App Switcher while the gallery sheet is at form size, page size, or mid-resize shows .privacyMask() covering the full sheet bounds with no uncovered strip."
    why_human: "PrivacyMaskModifier wraps GallerySheetView in TabBarView.swift via .blur(radius:) on the sheet root rather than a fixed-frame overlay, but live App Switcher snapshot framing requires a physical iPad."

---

# Phase 22: Gallery Detail Copy & iPad Tag Search - Verification Report

**Goal:** Users can copy a tag's name, translation or search URL and the gallery's titles from a gallery page, and tag search on iPad gets a full-size sheet while it is open.
**Verified:** 2026-12-18T02:25:00Z
**Status:** `passed`
**Repository range:** `origin/develop` (`ecd75522b296da72a5c5d4f1eaef06ecc81f98ee`) .. `HEAD` (`ffd7f19bb77c609a572b5c53f26d26d9f82cb9ce`), 11 commits, 26 files changed (3030 insertions, 59 deletions).
**Design contract:** `.planning/phases/22-gallery-detail-copy-ipad-tag-search/22-UI-SPEC.md` (design snapshot `1796711602-1b7f`).

## 1. Combined `develop` HEAD and Cherry-Pick Integrity

Plans `22-02` and `22-03` executed in parallel after Wave 1 (`22-01`). All three `22-03` commits were cherry-picked cleanly onto `develop` with zero merge/conflict markers (`<<<<<<<`, `=======`, `>>>>>>>` count = 0).

### Cherry-Pick Mapping (`22-03`)

| Original Worktree SHA | Landed `develop` SHA | Subject |
|---|---|---|
| `245db9358` | `586a62ca6` | `feat(22-03): add iPad gallery sheet sizing bridge for tag search` |
| `deccf0f41` | `a27609ff9` | `test(22-03): add iPad gallery sheet resize and AX5 grid UI tests` |
| `6f9ec439e` | `ffd7f19bb` | `docs(22-03): record phase 22 plan 03 summary and verification` |

Note: `22-03-SUMMARY.md` lines 69 and 76 record the pre-cherry-pick SHAs `245db9358` and `deccf0f41` from its worktree run (left untouched because this verification does not edit repository files).

### Plan File Disjointness

- Planning commit (`4f87e11bd`): 4 files (`22-01-PLAN.md`, `22-02-PLAN.md`, `22-03-PLAN.md`, `22-UI-SPEC.md`).
- Plan `22-01` (`4f87e11bd..a9f49533c`): 8 files.
- Plan `22-02` (`a9f49533c..e21cc93e9`): 8 files.
- Plan `22-03` (`e21cc93e9..ffd7f19bb`): 6 files.
- Pairwise file overlap across `22-01`, `22-02`, and `22-03`: **0 files** (`[]`, `[]`, `[]`).
- Untracked working tree files: 12 pre-existing `.planning/notes/2026-12-17-*` files; 0 modified tracked files.

### Artifact & Key-Link Checks (`gsd-tools verify`)

| Plan | Artifacts | Key Links | Notes |
|---|---|---|---|
| `22-01` | 7/7 passed | 2/2 verified | All present and wired. |
| `22-02` | 5/5 passed | 2/3 regex-matched (3/3 verified) | Regex `URLUtil\.tagPage` missed only because `GalleryView+Subviews.swift` wraps `URLUtil` / `.tagPage(...)` across lines 618-620 for `multiline_function_chains`; confirmed by direct inspection and runtime payload test. |
| `22-03` | 5/5 passed | 2/2 verified | All present and wired. |

## 2. Requirements Coverage (`DETAIL-01` to `DETAIL-06`)

| Req | Description | Evidence | Status |
|---|---|---|---|
| `DETAIL-01` | Long-press tag -> `Copy` submenu with original name, translation (unavailable when none), and current-host tag search URL; flat full-name fallback when signed out with no Detail. | `GalleryState.swift` (`GalleryTag.originalName`), `URLUtil.swift` (`URLUtil.tagPage` with per-segment PHP urlencode, literal `:`, `temp:` preserved, active `GalleryHost`), `GalleryView+Subviews.swift` (`tagMenuContent`, `tagCopyButtons`, `copyTranslationButton`), `Localizable.xcstrings` (9 keys x 6 locales). Verified by `TagCopyTests` (9/9) and `GalleryCopyAccessibilityActionsTests` (5 tag tests). | Verified |
| `DETAIL-02` | Existing tag menu items (Detail, votes, My Tags actions) unchanged; Copy submenu added as one entry; no Search, Block, Hide, or original-name header added. | `GalleryView+Subviews.swift` keeps existing `Details`, vote, and My Tags items and guards unchanged; appends `Divider()` + `Menu(.copyMenu)` only when `hasLeadingItems` is true. Verified by `GalleryCopyAccessibilityActionsTests/signedInTagWithDetailTranslationAndMyTagSetListsActionsInOrder`. | Verified |
| `DETAIL-03` | Confirmation toast after each Copy; VoiceOver exposes the same items as actions (omitting disabled items). | `GalleryReducer+Actions.swift` (`.copyText` sets `state.toast = .copiedToClipboardSucceeded`, calls `clipboardClient.saveText(text)`, triggers `.success` haptic). Single builders (`tagMenuContent`, `titleCopyMenu`) drive both `.contextMenu` and `.accessibilityActions` in reverse declaration order so VoiceOver exposes menu order with flattened full names and disabled rows omitted. Verified by `GalleryCopyAndSheetSearchTests` (2/2) and `GalleryCopyAccessibilityActionsTests` (8/8). | Verified |
| `DETAIL-04` | Long-press gallery title -> `Copy Original Title` (full site title, never shortened or setting-dependent display title) and `Copy Japanese Title` as two plain items without a submenu. | `GalleryView+HeaderSection.swift` (`originalTitle` reads `galleryDetail.title`, falling back to `gallery.title`; `titleCopyMenu` renders two plain `Button` items with `.documentOnDocument`). Verified by `headerTitleWithJapaneseTitleListsBothCopyActionsAndCopiesFullOriginal` (asserts full title copied while `displayJapaneseTitle == true`). | Verified |
| `DETAIL-05` | `Copy Japanese Title` disabled when missing or blank after trimming; tapping title still expands and collapses it; hover and non-macOS preview shape preserved. | `GalleryView+HeaderSection.swift` (`japaneseTitle` trims whitespace/newlines, returns `nil` if empty; `.disabled(japaneseTitle == nil)` in menu, omitted in accessibility actions; `.interactiveHover(.highlight, in: HoverTextButtonShape())` and `#if !os(macOS) .contentShape(.contextMenuPreview, HoverTextButtonShape())`). Verified by nil and whitespace-only tests in `GalleryCopyAccessibilityActionsTests`. | Verified |
| `DETAIL-06` | iPad gallery sheet grows to system page size while a tag search is pushed, stays across nested pushes, shrinks only after Back ends (no timer, no flicker, no empty edge strip), preserves rotation/scroll/close, gated on presenting regular horizontal size class; `HomePaneSheet` unchanged; AX5 grid layout preserved. | `GallerySheetReducer.swift` (`containsSearch`), `GallerySheetView.swift` (`resizesForSearch: Bool = false`, background hidden `GallerySheetSizingBridge`), `TabBarView.swift` (`resizesForSearch: true`), `GallerySheetSizingBridge.swift` (`#if os(iOS)` + `#else EmptyView`, `prefersPageSizing`, presenter `UITraitHorizontalSizeClass` observation, `transitionCoordinator` completion with generation counter, zero `asyncAfter`/`Task.sleep`/`Timer`). Verified by `GalleryCopyAndSheetSearchTests` (2/2 at `ffd7f19bb`) and `22-03` `UITests-iPad` (21/21, including `GallerySheetResizePadUITests`) + simulator D-17 probe. 4 physical-iPad D-17 checks remain in `human_verification`. | Partial (human UAT needed) |

## 3. Verification Checks Executed

### Combined HEAD (`ffd7f19bb`) Checks Run in This Verification

| Check | Command / Scope | Result | Status |
|---|---|---|---|
| Combined `FeatureTests` (compile + targeted tests) | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests` on iPhone simulator (`-derivedDataPath .capture/phase-22/dd-verify`, `-clonedSourcePackagesDirPath .capture/phase-22/dd-ios/SourcePackages`) selecting `AppModelsTests/TagCopyTests`, `GalleryFeatureTests/GalleryCopyAndSheetSearchTests`, `HostedViewTests/GalleryCopyAccessibilityActionsTests` | `** TEST SUCCEEDED **` in 221.954 s; 19/19 passed (`TagCopyTests` 9, `GalleryCopyAndSheetSearchTests` 2, `GalleryCopyAccessibilityActionsTests` 8), 0 failed, 0 skipped, 0 compiler warnings | PASS |
| Localization catalog check | `/opt/homebrew/bin/python3 Scripts/catalog/check_catalogs.py` | `0 problems in 25 catalogs, 1159 keys` | PASS |
| Added catalog key audit | Diff of `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings` (`origin/develop..HEAD`) | 9 added keys (`accessibility.copy_original_name`, `accessibility.copy_search_link`, `accessibility.copy_translation`, `copy.japanese_title`, `copy.menu`, `copy.original_name`, `copy.original_title`, `copy.search_link`, `copy.translation`), 0 removed; all 54 locale entries (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) have `state: "translated"`; 0 em dashes, 0 en dashes, 0 middle dots | PASS |
| Plan prohibition checks | Static checks across `origin/develop..HEAD` | Empty diffs for `MyTags.swift`, `GalleryURLParser.swift`, `HomeFeature/`, `AppComponents/Resources/Localizable.xcstrings`, `ReportFormCentredStateTests.swift`. Bridge has 0 `asyncAfter`/`Task.sleep`/`Timer`, 0 `.delegate =`, 0 `canImport(UIKit)`, 1 `#if os(iOS)` (with `#else EmptyView`). Zero deprecated `.docOnDoc`, `.translate`, `systemName:`, or `systemImage:` in `GalleryFeature` diff. `GalleryView+Subviews.swift` = 959 lines (limit 1000). | PASS |
| Advisory visual report | `Scripts/visual/snapshot_advisory.py --groups gallery-detail,detail-pages --phone <phone-simulator> --pad <pad-simulator> --out .capture/phase-22/verify-visual` (21 scenarios: 8 `gallery-detail` + 13 `detail-pages`) | Exported `base ecd75522b296` and `head ffd7f19bb77c`, then blocked in `Scripts/visual/run-snapshot-local.sh` `wait_for_host()` (`while pgrep -x xcodebuild >/dev/null`) because unrelated `xcodebuild` processes were active on the host. Cancelled after ~3 minutes; no `advisory.json` or `report/index.html` produced. | BLOCKED (not completed) |

### Prior Plan-Level Checks (Not Re-Run at `ffd7f19bb`)

Because `22-02` and `22-03` modify strictly disjoint file sets and `ffd7f19bb` compiled cleanly in the combined `FeatureTests` run above, the following checks recorded in the plan summaries were not re-executed here:

- `Scripts/lint/platform_build_check.py --platform macos` and `--platform visionos`: passed with 0 warnings/errors, 0 platform types in shared public API, and clean `Info.plist` keys in `22-01` (`2b3ace2d3`), `22-02` (`caf064d1c`), and `22-03` (`deccf0f41` -> `a27609ff9`).
- `Scripts/lint/lint_check.py`: exit 0, 0 findings in `22-01`, `22-02`, and `22-03`.
- Full `UITests-iPad` plan on iPad simulator: 21/21 passed, 0 retries in `22-03` (including `GallerySheetResizePadUITests`).
- Full `HostedViewTests` + `GalleryFeatureTests` on iPhone simulator in `22-02`: 336/338 on initial run; `GalleryCopyAccessibilityActionsTests` fixed (`"Details"` matching shipped catalog) and re-run 8/8 passed; see pre-existing failure note below.

## 4. Commit & Diff Hygiene

### Git Log (`origin/develop..HEAD`)

All 11 commits were checked with `git log --format='%H %h %G? %GS %aI %cI %an <%ae> | %s'`:

- GPG signature: **11/11 `G`** (`Chihchy <chihchy@ehpanda.app>`).
- Timestamps: **11/11** carry `+08:00` offset on both author and committer timestamps.
- Commit messages/bodies: **0** co-author trailers, **0** sign-off trailers, **0** em dashes, **0** absolute home paths, **0** disallowed timezone tags, **0** disallowed identifiers.

### Diff Added Lines (`origin/develop..HEAD`)

- **Production code and tests:** 0 em dashes, 0 `TODO`/`FIXME`/`XXX`/`HACK`/`TBD`/`PLACEHOLDER` markers (the two `XXX` substrings are `UICTContentSizeCategoryAccessibilityXXXL`), 0 `swiftlint:disable`, 0 `.serialized`, 0 disabled test attributes (the two `.disabled(...)` calls are SwiftUI menu button modifiers in `GalleryView+HeaderSection.swift` and `GalleryView+Subviews.swift`), 0 absolute home paths, 0 disallowed timezone tags or identifiers.
- **UI test idiom guards:** 2 `XCTSkip` statements in `EhPandaUITests/GallerySheetResizePadUITests.swift` guard `UIDevice.current.userInterfaceIdiom == .pad`, matching `UITests-iPad` conventions.
- **Planning docs (minor hygiene note, non-blocking):** 13 em dashes (`22-01-PLAN.md` x2, `22-02-PLAN.md` x2 including one quoting the prohibition, `22-03-PLAN.md` x9) and 5 en dashes (`22-02-PLAN.md`, `22-03-PLAN.md`, `22-UI-SPEC.md`). Zero in `SUMMARY.md`, `Localizable.xcstrings`, or Swift source/tests.

## 5. Test Quality Audit

| Test File | Linked Req | Active Cases | Skipped | Circular | Assertion Level |
|---|---|---|---|---|---|
| `AppPackage/Tests/AppModelsTests/TagCopyTests.swift` | `DETAIL-01` | 9 (parameterized) | 0 | No (independent expected strings across both hosts, punctuation, UTF-8, `temp`, empty) | Value |
| `AppPackage/Tests/GalleryFeatureTests/GalleryCopyAndSheetSearchTests.swift` | `DETAIL-03`, `DETAIL-06` | 2 | 0 | No (TCA `TestStore` assertions on toast, stubbed clipboard, haptic, nested `path` stack) | Behavioral / value |
| `AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift` | `DETAIL-01` to `DETAIL-05` | 8 | 0 | No (hosts real `TagRow` and `HeaderSection`, reads `UIAccessibilityCustomAction` order and invokes handlers) | Runtime / behavioral |
| `EhPandaUITests/GallerySheetResizePadUITests.swift` | `DETAIL-06` | 2 | 0 (on iPad) | No (measures settled sheet width and AX5 nav bar `minY` across live pushes/scroll/Back) | End-to-end UI |

## 6. Warnings, Pre-Existing Issues, and Notes

1. **Pre-existing unrelated test failure (from `22-02-SUMMARY.md`):** `HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit` failed on both runs in `22-02` (`contentSize.height` 692.67 pt == `visibleHeight` 692.67 pt); the sibling test `theSentMessageStaysCentredWhileItFits` passed. `ReportFormCentredStateTests.swift` has a 0-line diff in `origin/develop..HEAD`.
2. **Advisory visual report not yet completed:** `Scripts/visual/snapshot_advisory.py` does not expose a `--cloned-packages` option, and `Scripts/visual/run-snapshot-local.sh` waits unconditionally while any `xcodebuild` process is running on the host (`wait_for_host`). Re-run once no other `xcodebuild` process is active:
   ```sh
   DEVELOPER_DIR=/Applications/Xcode-27.3.0.app/Contents/Developer \
     /opt/homebrew/bin/python3 Scripts/visual/snapshot_advisory.py \
     --groups gallery-detail,detail-pages \
     --phone '<phone-simulator>' \
     --pad '<pad-simulator>' \
     --out .capture/phase-22/verify-visual
   ```
   Also note that `Scripts/visual/regression-environment.json` pins Xcode 27.2 / iOS 27.2, while this verification environment ran Xcode 27.3.0 / iOS 27.3 (base and head are still compared against each other on the same simulator pair during an advisory run).
3. **Physical iPad UAT:** Per `ROADMAP.md` and `22-03-SUMMARY.md`, the 4 simulator-untestable D-17 items listed in `human_verification` must be checked on a physical iPad before closing Phase 22.
4. **Pre-cherry-pick SHAs in `22-03-SUMMARY.md`:** `22-03-SUMMARY.md` cites `245db9358` and `deccf0f41`; on `develop` those correspond to `586a62ca6` and `a27609ff9` (with the summary commit itself landing as `ffd7f19bb`).
5. **Minor planning-doc em dashes:** 13 em dashes appear inside the committed `22-01/02/03-PLAN.md` files (none in code, tests, summaries, commit messages, or localization catalogs).

## 7. Gaps Summary

No functional defects or implementation gaps were found in `DETAIL-01` through `DETAIL-06` at `ffd7f19bb`. All 3 plans are disjoint, cleanly landed, GPG-signed, and pass targeted combined `FeatureTests` (19/19), `check_catalogs.py` (0 problems), and static prohibition checks. Status is `human_needed` because (a) 4 D-17 physical-iPad checks cannot be automated in the simulator and (b) the advisory visual report (`snapshot_advisory.py --groups gallery-detail,detail-pages`) could not complete while unrelated `xcodebuild` processes occupied the host.

---

_Verified: 2026-12-17T15:57:56Z_
_Verifier: phase verifier (goal-backward; combined checks at `ffd7f19bb`)_

## Addendum: Post-Review-Fix Re-Verification & Visual Snapshot Check (2026-12-17T17:01:00Z)

Following iteration-1 code review (`22-REVIEW.md`), two additional signed commits landed on `develop`:
- `bd6ea529b`: `fix(22): address Phase 22 code review findings` (`HI-01`, `ME-01`, `ME-02`, `LO-01`, `LO-02`, `LO-03`, `LO-04`)
- `3ff264166`: `docs(22-03): update landed commit hashes in summary` (`IN-02`)

### Verification at `3ff264166`
- **Scoped `FeatureTests` (iOS Simulator):** PASS - 29/29 passed (`GallerySheetSizingBridgeTests` 8/8, `GalleryCopyAccessibilityActionsTests` 10/10, `GalleryCopyAndSheetSearchTests` 2/2, `TagCopyTests` 9/9).
- **`GallerySheetResizePadUITests` (iPad Simulator):** PASS - 2/2 passed, 0 retries.
- **`platform_build_check.py --platform macos`:** PASS (exit 0, 0 compiler warnings/errors, public API clean, `Info.plist` keys valid).
- **`platform_build_check.py --platform visionos`:** PASS (exit 0, 0 compiler warnings/errors, public API clean, `Info.plist` keys valid).
- **`lint_check.py`:** PASS (exit 0, all test plans built, SwiftLint clean across all modules, app-storage isolation, public API, and `Info.plist` checks passed).
- **Iteration-2 code review (`22-REVIEW.md`):** `status: clean` (0 critical, 0 high, 0 medium, 0 low, 1 carried-over non-blocking info note).
- **Visual snapshot advisory (`Scripts/visual/snapshot_advisory.py --groups gallery-detail,detail-pages`, base `ecd75522b296` vs head `3ff2641664d5`, pinned visual simulators with `ReduceMotionEnabled=1`, `ApplicationAccessibilityEnabled=1`, and iPad `SBMedusaMultitaskingEnabled=0`):**
  - Warmup passes: `phone-en-large-portrait-light` exit 0, `pad-en-large-portrait-light` exit 0.
  - `base` pass: 3/3 exit 0 (`phone-en-large-portrait-light`: 20 recorded / 1 notApplicable; `pad-en-large-portrait-light`: 21 recorded; `phone-de-accessibility5-portrait-dark`: 20 recorded / 1 notApplicable).
  - `head1` pass: 3/3 exit 0 (`phone-en-large-portrait-light`: 20 recorded / 1 notApplicable; `pad-en-large-portrait-light`: 21 recorded; `phone-de-accessibility5-portrait-dark`: 20 recorded / 1 notApplicable).
  - Digest comparison via `snapshot_variation.pairs(read_side(base), read_side(head1))`: **61/61 recorded pictures match byte-for-byte** (`0` differing pairs, `0` added, `0` removed, `0` unrecorded on both sides).
  - Note: the duplicate noise-floor `head2` pass hit the 1800-second command timeout during `head2/phone-en-large-portrait-light`, so `advisory.json` and `report/index.html` were not emitted by the wrapper script. Because every recorded picture already matched `base` byte-for-byte on `head1`, there are zero diffs to adjudicate against a noise floor.

## Addendum: Physical iPad Verification (2026-12-18T02:25:00Z)

All four D-17 physical iPad checks were completed on a physical iPad mini (6th generation, iPadOS 27.3) against a Debug build of `31b905b24` using bundled offline UI test fixtures (no repository files modified).

1. **Live regular/compact window resize:** PASS. In Windowed Apps mode, dragged from regular landscape (`1133x744` pt, page-size Detail Search, `896` pt rows) down to compact (`375x688` pt, stacked compact sheet, no clipping), back to regular (`1133x744` pt, page size restored), and tapped Back (shrank cleanly back to gallery form size). Tested via Windowed Apps drag and settled screenshots (not Stage Manager or video).
2. **System Reduce Motion toggle:** PASS. Enabled Reduce Motion, pushed Detail Search from a tag, and tapped Back. Both settled cleanly at exact page and form sizes with no empty edge strip or broken layout. Restored Reduce Motion off afterward. Verified via before/after screenshots rather than video.
3. **Live VoiceOver focus retention across sheet grow/shrink:** PASS. Accessibility tree dumps on both form and page sheets confirmed `GallerySheetSizingBridge` is absent (`.accessibilityHidden(true)`). With VoiceOver enabled, double-tapping a tag expanded Detail Search with focus landing on a full-width result row (not on the hidden bridge, dimmed parent, or stale form bounds), and double-tapping Back returned focus cleanly to the More button on the restored form sheet. Restored VoiceOver off afterward. Verified via visual focus cursor and accessibility tree (spoken audio was not heard remotely).
4. **App Switcher privacy mask coverage (form, page, mid-resize):** PASS (form and page verified via cropped App Switcher screenshots showing uniform blur with no uncovered strip at default `privacyMaskIntensity = 10`; mid-resize privacy mask confirmed fine directly by the owner on device after Wi-Fi automation timing settled before capturing a half-width frame). Code inspection also confirms `PrivacyMaskModifier` applies `.blur(radius:)` on the sheet root with `animation: nil` on blur-in.

**Bonus check:** Long-pressing the gallery title surfaced Copy Original Title and Copy Japanese Title; long-pressing a tag surfaced Copy Original Name, Copy Translation (disabled for the fixture), and Copy Search Link.

All toggled iPad settings (Full Screen Apps, Reduce Motion off, VoiceOver off, portrait Home Screen) were restored after testing.
