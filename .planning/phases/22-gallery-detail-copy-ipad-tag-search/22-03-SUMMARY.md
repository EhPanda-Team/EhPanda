---
phase: 22-gallery-detail-copy-ipad-tag-search
plan: "03"
type: execute
subsystem: ipad-gallery-sheet-sizing
tags: [ipad, sheet-sizing, uikit-bridge, ui-tests, dynamic-type, cross-platform]
requires: ["22-01"]
provides:
  - GallerySheetSizingBridge under GalleryFeature/Platform/ (#if os(iOS) + #else EmptyView twin)
  - GallerySheetView resizesForSearch parameter defaulting to false (HomePaneSheet untouched)
  - App-level gallery sheet opt-in (resizesForSearch: true) in TabBarView
  - GallerySheetResizePadUITests registered in UITests-iPad.xctestplan
affects: [phase-22-verification]
actuals:
  tasks: 3
  commits: 3
key-files:
  created:
    - AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift
    - EhPandaUITests/GallerySheetResizePadUITests.swift
  modified:
    - AppPackage/Sources/GalleryFeature/GallerySheetView.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
    - UITests-iPad.xctestplan
key-decisions:
  - "Gated prefersPageSizing on sheet.presentingViewController.traitCollection.horizontalSizeClass == .regular and registered UITraitHorizontalSizeClass change observation on the presenter rather than reading @Environment(\\.horizontalSizeClass) inside the form sheet (D-12)"
  - "Delayed shrink until UINavigationController.transitionCoordinator completes using a generation counter and a single zero-delay DispatchQueue.main.async handoff when SwiftUI updates state before UIKit opens the pop transaction, with zero asyncAfter/Task.sleep/Timer and without touching UINavigationController.delegate (D-11)"
  - "Applied initial prefersPageSizing without animateChanges when hasAppliedInitialState is false so a sheet presented with a search already in its stack opens at page size without a visible grow"
  - "Kept GallerySheetView.resizesForSearch defaulting to false and left HomeFeature untouched so Duo HomePaneSheet sizing is unchanged (D-15)"
requirements-completed: [DETAIL-06]
coverage:
  - id: T1-bridge-and-wiring
    description: "GallerySheetSizingBridge grows the app-level gallery sheet to page size via prefersPageSizing on regular-width hosts, shrinks only after Back transition completion, and uses an EmptyView twin outside iOS (D-10 to D-15)"
    requirement: DETAIL-06
    verification:
      - kind: ui-test
        ref: "EhPandaUITests/GallerySheetResizePadUITests/testGallerySheetGrowsForTagSearchStaysAcrossNestedPushAndShrinksAfterBack (passed)"
        status: pass
      - kind: build
        ref: "platform_build_check.py macos & visionos, lint_check.py (all passed, 0 findings)"
        status: pass
    human_judgment: false
  - id: T2-ipad-ui-tests
    description: "GallerySheetResizePadUITests covers non-search form retention, tag-search grow, nested gallery stay, Back shrink, and AX5 DetailSearch grid layout with pinned navigation bar"
    requirement: DETAIL-06
    verification:
      - kind: ui-test
        ref: "UITests-iPad full plan on iPad Pro 11-inch simulator (21/21 passed, 0 retries)"
        status: pass
    human_judgment: false
  - id: T3-d17-checklist
    description: "D-17 simulator checklist (rotation, RTL, interactive edge-swipe Back cancelled/completed, deep-link sheet, Large 4-column grid, AX5 grid, HomePaneSheet isolation, privacy mask & Reduce Motion)"
    requirement: DETAIL-06
    verification:
      - kind: ui-test
        ref: "GallerySheetResizePadUITests + temporary D17ProbeUITests (deleted after run) with direct screenshot inspection"
        status: pass
    human_judgment: true
completed: 2026-12-17
status: complete
---

# Phase 22 Plan 03: iPad Gallery Sheet Sizing Bridge & Verification

**Wave 2 Plan 03 implements Option A (D-10) for DETAIL-06: the app-level iPad gallery sheet expands to the system page size whenever any Detail Search sits in its navigation stack and shrinks back to form size only after Back finishes.**

## Outcome

- **Task 1 (`586a62ca6`):**
  - Added `AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift` guarded with `#if os(iOS)` (and an `#else` `EmptyView` twin for macOS and visionOS). The bridge hosts a transparent, non-interactive `UIViewController`, walks `parent` to find the owning `UISheetPresentationController`, gates eligibility on `sheet.presentingViewController.traitCollection.horizontalSizeClass == .regular`, and observes `UITraitHorizontalSizeClass` changes on the presenter (unregistered on removal from parent and dismantle).
  - Applies `sheet.prefersPageSizing = targetLarge` directly before the first visible frame when `hasAppliedInitialState` is `false` (so a sheet presented with a search already in its stack opens at page size without a visible grow).
  - Grows immediately with `sheet.animateChanges { sheet.prefersPageSizing = true }` alongside the push transition.
  - On shrink triggered by popping the last `.gallerySearch`, locates the backing `UINavigationController` without touching `.delegate` and waits for `transitionCoordinator.animate(alongsideTransition: nil)` completion (with a single zero-delay `DispatchQueue.main.async` handoff if SwiftUI commits before UIKit starts the pop transaction), guarded by a `shrinkGeneration` counter and `!context.isCancelled && appliedLarge && !wantsLarge && isRegularHost`. When a host drops to compact width, clears `prefersPageSizing = false` directly.
  - Updated `AppPackage/Sources/GalleryFeature/GallerySheetView.swift` to add `resizesForSearch: Bool = false` and attach `GallerySheetSizingBridge(wantsLarge: store.containsSearch)` inside `.background` of the single `NavigationStack`.
  - Updated `AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift` to pass `resizesForSearch: true` to the app-level `GallerySheetView`, keeping `.privacyMask()` wrapping it. `HomeFeature` (`HomeSheetView` and `HomePaneSheet`) was not modified.
- **Task 2 (`a27609ff9`):**
  - Added `EhPandaUITests/GallerySheetResizePadUITests.swift` with `testGallerySheetGrowsForTagSearchStaysAcrossNestedPushAndShrinksAfterBack()` and `testDetailSearchGridAtAccessibilitySizeKeepsPinnedNavBarAndCellLayout()`, and registered both in `UITests-iPad.xctestplan` in alphabetical order with zero retries.
- **Task 3 (this commit):**
  - Executed the full `UITests-iPad` plan, targeted `FeatureTests`, `NoTestRetryTests`, macOS and visionOS `platform_build_check.py`, `lint_check.py` (including `public_api_check.py` and `bundle_keys.py`), and the D-17 iPad simulator verification checklist below.

## Prohibitions Check

- `asyncAfter`, `Task.sleep`, `Timer`, `.delegate =` in `GallerySheetSizingBridge.swift`: 0 matches.
- `#if os(iOS)` at line 1 of `GallerySheetSizingBridge.swift` (not `#if canImport(UIKit)`).
- `GallerySheetView.swift`: single `NavigationStack` with `.background` bridge (no conditional presentation modifier wrapping `NavigationStack`).
- `git diff AppPackage/Sources/HomeFeature/`: empty (0 bytes).
- Option B (D-16): not triggered and not implemented; grow, nested stay, rotation, RTL, and Back shrink all worked smoothly with zero empty strip or flicker.

## Verification

| Check | Scope / Output | Result |
|---|---|---|
| `xcodebuild test` (`GallerySheetResizePadUITests`, iPad simulator) | 2 new tests (`.capture/phase-22/22-03/resize-uitests.xcresult`) | `** TEST SUCCEEDED **` (2/2 passed, 0 retries) |
| `xcodebuild test` (`UITests-iPad`, full plan, iPad simulator) | All 21 iPad UI tests (`.capture/phase-22/22-03/full-ipad-uitests.xcresult`) | `** TEST SUCCEEDED **` (21/21 passed, 0 failed, 0 skipped) |
| `xcodebuild test` (`FeatureTests`, iPad simulator) | `GalleryFeatureTests`, `AppFeatureTests`, `HomeFeatureTests`, `AppModelsTests`, `HostedViewTests` (`.capture/phase-22/22-03/feature-tests.xcresult`) | `** TEST SUCCEEDED **` (842 tests / 1672 invocations passed, 0 failed) |
| `actions-tool/tests/test_workflows.py` (`NoTestRetryTests`) | Retry/duplicate plan guard | `Ran 2 tests in 0.004s - OK` |
| `Scripts/lint/platform_build_check.py --platform macos` | `AppFeature` and `EhPanda` (`.capture/phase-22/22-03/platform-macos`) | Passed: 0 warnings/errors, 0 AppKit types in shared public API, `Info.plist` keys clean |
| `Scripts/lint/platform_build_check.py --platform visionos` | `AppFeature` and `EhPanda` (`.capture/phase-22/22-03/platform-visionos`) | Passed: 0 warnings/errors, 0 UIKit types in shared public API, `Info.plist` keys clean |
| `Scripts/lint/lint_check.py` | All 7 test plans, app-storage isolation, SwiftLint across all modules, iOS public API guard, iOS `Info.plist` check (`.capture/phase-22/22-03/lint-final`) | Exit 0, 0 findings |

## D-17 Simulator Checklist

Executed on the iPad Pro 11-inch simulator (iPadOS 27.3) using `GallerySheetResizePadUITests` and a temporary probe suite (`D17ProbeUITests`, deleted after capturing evidence under `.capture/phase-22/22-03/d17-shots/`):

| Item | Status | Evidence / Notes |
|---|---|---|
| Landscape grow, nested stay, non-search retention, Back shrink | Pass (simulator + screenshots) | `01-initial-form-sheet` -> `02-expanded-search-sheet` -> `03-nested-gallery-sheet` -> `04-shrunk-form-sheet` inspected directly under `.capture/phase-22/22-03/shots-3/`. Gallery Info stayed within 2 pt of form width; tag search grew to page width; nested gallery and Back-to-search stayed within 2 pt of page width; final Back returned within 2 pt of form width with scroll position preserved. |
| Landscape-to-portrait rotation while search is open, then Back in portrait | Pass (simulator + screenshots) | `D17ProbeUITests.testRotationAndEdgeSwipeBack` rotated to portrait while Detail Search was open (`d17-portrait-search-expanded`, full-width portrait page sheet) and performed Back in portrait (`d17-portrait-shrunk`, centered portrait form sheet). |
| Right-to-left launch (`-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES`) | Pass (simulator + screenshots) | `D17ProbeUITests.testRTLGrowAndShrink` confirmed mirrored layout, mirrored Back chevron, clean grow (`d17-rtl-expanded`), and clean shrink back within 2 pt of form width (`d17-rtl-shrunk`) with zero empty strip on either edge. |
| Interactive edge-swipe Back (cancelled and completed) | Pass (simulator) | `D17ProbeUITests.testRotationAndEdgeSwipeBack` verified a cancelled mid-gesture drag in landscape left the sheet at page width (within 2 pt) and a completed edge-swipe Back in portrait shrank the sheet to form width. |
| Deep-link gallery sheet pushing tag search | Pass (simulator) | `testDetailSearchGridAtAccessibilitySizeKeepsPinnedNavBarAndCellLayout` and `D17ProbeUITests` launched via `app.openCold(ehpanda://...)` through the same `TabBarView` `.sheet` with `resizesForSearch: true`; `DeepLinkPadUITests.testPadTabModalReplacedByDeepLink` also passed. |
| `DetailSearch-Grid-iPad` at Large (4 columns) and AX1-AX5 | Pass (simulator + code inspection) | `02-expanded-search-sheet` confirmed 4 crisp grid columns at Large. `05-ax5-detail-search-grid` confirmed 2-column AX5 layout with 2-line titles, no clipping, and pinned navigation bar (`minY` unchanged within 1 pt after scrolling). Code inspection of `GalleryThumbnailCell.swift` confirmed inline category badge below stats at accessibility sizes, `AdaptiveStack` stats, `textColumnSpacing` of 10 pt at accessibility sizes, and `.lineLimit(2)` title box (unchanged). |
| Duo `HomePaneSheet` sizing unchanged | Pass (diff) | `git diff AppPackage/Sources/HomeFeature/` is empty; `HomeSheetView` inherits `resizesForSearch: false`. |
| Regular/compact live window resize (Stage Manager / Split View) | Partial (code verified; live drag deferred to UAT) | `GallerySheetSizingBridge` reads `sheet.presentingViewController.traitCollection.horizontalSizeClass == .regular` and observes `UITraitHorizontalSizeClass` changes to drop/restore `prefersPageSizing` live. Automated XCUITest cannot interactively drag Stage Manager/Split View window handles on the simulator; verify live crossing on a physical iPad. |
| Reduce Motion | Partial (code verified; toggle deferred to UAT) | Bridge adds zero custom app animation or timers and delegates strictly to UIKit's `UISheetPresentationController.animateChanges`. Confirm smoothness with system Reduce Motion enabled on a physical iPad. |
| VoiceOver focus | Partial (audit passed; live focus deferred to UAT) | `AccessibilityAuditUITests.testPadSettingAndGalleryModalsAudit` passed; bridge view is hidden with `.accessibilityHidden(true)` and posts no announcements. Live VoiceOver focus retention across grow/shrink requires manual verification on a physical iPad. |
| Privacy mask coverage at form, page, and mid-resize | Partial (code verified; App Switcher frame deferred to UAT) | `.privacyMask()` (`PrivacyMaskModifier`) wraps `GallerySheetView` in `TabBarView.swift` and applies `.blur(radius:)` directly to the sheet root rather than a fixed-frame overlay, so it scales with the sheet bounds across all states. Confirm live App Switcher snapshot on a physical iPad. |

## Deviations

1. **Ran `FeatureTests` on the iPad Pro 11-inch simulator instead of the iPhone simulator.** The iPhone simulator was reserved for the concurrent `22-02` run, so `FeatureTests` executed on the isolated iPad simulator with separate derived data (`.capture/phase-22/dd-22-03`) and shared read-only cloned packages (`.capture/phase-22/dd-ios/SourcePackages`).
2. **Used dedicated derived-data directories for macOS and visionOS checks.** Passed `--derived-data .capture/phase-22/dd-22-03-macos` and `--derived-data .capture/phase-22/dd-22-03-visionos` with `--cloned-packages` (using the absolute path to `.capture/phase-22/dd-ios/SourcePackages`) so builds stayed isolated from the concurrent `22-02` checkout and `lint_check.py` resolved the SwiftLint binary from each module's working directory.
3. **Used a temporary `D17ProbeUITests.swift` for rotation, edge-swipe, and RTL verification.** Kept `GallerySheetResizePadUITests.swift` and `UITests-iPad.xctestplan` scoped to the two plan-specified tests, ran the extra D-17 checks against the built target, exported and inspected screenshots under `.capture/phase-22/22-03/d17-shots/`, and removed the temporary test file without touching the repository.

## Follow-Ups for Phase 22 Closeout

- **Physical iPad UAT:** Physical iPad device verification of the D-17 checklist (especially live Stage Manager / Split View regular-compact window resizing, Reduce Motion toggle, VoiceOver focus retention, and privacy mask in the App Switcher mid-resize) remains a required checkpoint for Phase 22 closeout per ROADMAP.
- **Advisory visual report:** Once both Wave 2 plans (`22-02` and `22-03`) are complete, phase verification runs one advisory visual report (`Scripts/visual/snapshot_advisory.py --groups gallery-detail,detail-pages ...`) over the combined Phase 22 tree and links it in `22-VERIFICATION.md` per `AGENTS.md`.
