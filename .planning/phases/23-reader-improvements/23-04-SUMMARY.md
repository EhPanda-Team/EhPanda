---
phase: 23-reader-improvements
plan: "04"
type: execute
status: checkpoint
subsystem: reader-swipe-to-close
tags: [reader, gestures, haptics, swiftui, accessibility, reduce-motion, contrast, liquid-glass, swift-testing, cross-platform]
requires:
  - 23-03
provides:
  - Additive `HapticsClient.generateImpactWithIntensity` and `prepareImpact` closures with defaulted `init` parameters, cached `UIImpactFeedbackGenerator` pool on iOS, and `.noop` on macOS/visionOS
  - Pure `Sendable` `CloseSwipeStateMachine` encoding mode, physical-edge, guard, axis-lock, dead-zone/threshold geometry, repeat-in-one-touch, and five-event haptic rules (`D-06`..`D-11`)
  - Platform-neutral `SwipeCloseBubbleView` and `@MainActor @Observable` `CloseSwipeController` with edge-attached liquid teardrop (`VerticalEdgeBubbleShape`), floating rounded blob (`HorizontalFloatingBubbleShape`), Liquid Glass tracking, tinted accent armed fill, Reduce Motion plain circle, and Increase Contrast / Reduce Transparency opaque fallback (`#669d34` light / `#4f7f22` dark)
  - iOS direct-touch single-finger `UIPanGestureRecognizer` bridge in `ReadingFeature/Platform/CloseSwipeGesture.swift` (`#else` no-op on macOS/visionOS)
  - Transient `ReadingReducer.State.suppressesNextDismissHaptic` and `.willDismissBySwipeClose` deduping the trailing `.light` dismiss haptic after the `.heavy (1.0)` pop haptic
  - `ReadingView` close-swipe wiring, pinch cancellation in `ReadingView+Gestures.swift`, and root `.accessibilityAction(.escape)`
  - Unit tests (`CloseSwipeStateMachineTests`), hosted accessibility & haptic-suppression tests (`SwipeCloseAccessibilityTests`), and updated `ReduceMotionGatingSourceTests` inventory
affects: [23-05]
actuals:
  tasks: 2
  commits: 5
key-files:
  created:
    - AppPackage/Sources/ReadingFeature/Support/CloseSwipeStateMachine.swift
    - AppPackage/Sources/ReadingFeature/Support/SwipeCloseBubbleView.swift
    - AppPackage/Sources/ReadingFeature/Platform/CloseSwipeGesture.swift
    - AppPackage/Tests/ReadingFeatureTests/CloseSwipeStateMachineTests.swift
    - AppPackage/Tests/HostedViewTests/SwipeCloseAccessibilityTests.swift
    - .planning/phases/23-reader-improvements/23-04-SUMMARY.md
  modified:
    - AppPackage/Sources/HapticsClient/HapticsClient.swift
    - AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - .planning/ROADMAP.md
    - .planning/STATE.md
key-decisions:
  - "Grouped `CloseSwipeStateMachine.begin` guard flags (`isZoomed`, `isLiveTextActive`, `isDirectTouch`) into `CloseSwipeGuards` (4 parameters total) to satisfy SwiftLint's `function_parameter_count` rule cleanly without suppressions."
  - "Owner approved using the darker Dark Mode green (`#4F7F22`, `Self.highContrastAccent`) for the Dark Mode armed Liquid Glass bubble tint while keeping Light Mode (`.accentColor`), `AccentColor.colorset`, and the opaque fallback unchanged; live Simulator contrast now passes `>= 3.0:1` across all 4 captures (4.12:1–4.69:1, up from 1.64:1–1.75:1)."
  - "Attached `DirectTouchCloseSwipeRecognizer` to the owning `UIViewController.view` via a hidden, non-hit-testing `CloseSwipeHostView` inside `ReadingFeature/Platform/` with `cancelsTouchesInView = false`, `allowedTouchTypes = [.direct]`, and `maximumNumberOfTouches = 1`, excluding UIKit controls plus top/bottom bar bands while `showsPanel` is true so taps, scrolling, pinch, and `controlPanelDismissGesture` stay unobstructed."
  - "Applied `.environment(\\.layoutDirection, .leftToRight)` on `SwipeCloseBubbleView`'s canvas and used `onGeometryChange` instead of `GeometryReader` so physical left/right edge coordinates never mirror in RTL and `no_geometry_reader` stays satisfied."
  - "Added `ReadingFeature/Support/SwipeCloseBubbleView.swift` to `ReduceMotionGatingSourceTests` (1 environment read, 2 mentions) so the repository-wide D-29 Reduce Motion inventory stays green."
  - "Design contract reference: `../ehpanda-design` snapshot `1796711602-1b7f` (`app/behavior/17-reader.md`)."
requirements-completed: [READER-05, READER-06, READER-07, READER-08, READER-09, READER-11]
requirements-pending: [READER-10]
---

# Plan 23-04 Summary — Swipe-to-Close Liquid Bubble, Haptics & Accessibility

**Status:** Paused at **Task 3 checkpoint** (automated Tasks 1 and 2 plus the approved Dark Mode armed bubble contrast fix are complete, verified, and committed; only **physical test iPhone verification** remains pending before closing `23-04` and starting Wave 5).

## Commits

- `35fda4e92` — `feat(23-04): add HapticsClient intensity API and CloseSwipeStateMachine`
- `903a5a5d9` — `feat(23-04): add swipe-to-close liquid bubble, direct-touch gesture, and escape action`
- `dd311a116` — `docs(23-04): record summary, contrast failure, and checkpoint state`
- `737de7a69` — `fix(23-04): use darker accent green tint for dark-mode armed close bubble`
- *(this docs commit)* — `docs(23-04): record approved dark-mode armed bubble contrast results`

## What Was Built

- **Task 1 (`HapticsClient` + `CloseSwipeStateMachine`):**
  - Added `generateImpactWithIntensity` and `prepareImpact` to `AppPackage/Sources/HapticsClient/HapticsClient.swift` with defaulted `init` parameters so existing call sites stay compatible, zero UIKit/AppKit types leak into the public module interface, and macOS/visionOS remain `.noop`.
  - Added `@MainActor private enum ImpactGeneratorPool` in `AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift` caching `UIImpactFeedbackGenerator(style:)` instances, clamping intensity to `0...1`, and preparing generators on demand.
  - Added pure `Sendable` `CloseSwipeStateMachine` (`AppPackage/Sources/ReadingFeature/Support/CloseSwipeStateMachine.swift`) implementing `28 pt` physical left/right edge trigger strips in vertical mode (non-mirrored in RTL), full-surface downward drag in horizontal/dual-page modes, `8 pt` dead zone, early scroll-axis failure, `96 pt` geometric threshold, `20...56 pt` diameter clamping, unlimited repeat cycles within one continuous touch, cancel-without-pop on second touch/pinch/interruption, and the five D-11 haptic events (`.soft` 0.4 appears, `.light` 0.25–0.55 on `14 pt` buckets growing/shrinking, `.medium` 0.85 threshold, `.heavy` 1.0 pop, `.soft` 0.3 disappears).
  - Added 7 unit tests in `AppPackage/Tests/ReadingFeatureTests/CloseSwipeStateMachineTests.swift`.
- **Task 2 (Gesture Bridge, Bubble Overlay, Reducer Dedup, Wiring & Accessibility):**
  - Added transient `suppressesNextDismissHaptic` and `.willDismissBySwipeClose` in `ReadingReducer.swift` / `ReadingReducer+Body.swift` so popping via swipe-to-close suppresses the trailing `.light` haptic in `.onPerformDismiss` while keeping `flushReadingProgress` and analytics unchanged.
  - Added `CloseSwipeGesture.swift` under `ReadingFeature/Platform/` with `#if os(iOS)` `DirectTouchCloseSwipeRecognizer` (strictly `.direct`, single finger, immediate multi-touch cancel, `cancelsTouchesInView = false`, control + active panel bar exclusion, pinch cancel) and `#else` no-op modifier for macOS/visionOS.
  - Added `SwipeCloseBubbleView.swift` with `CloseSwipeController`, `VerticalEdgeBubbleShape`, `HorizontalFloatingBubbleShape`, `.platformGlassEffect(.regular, in: ...)` tracking, `.platformGlassEffect(.regular.tint(armedGlassTint), in: ...)` armed (`.accentColor` in Light Mode, `Self.highContrastAccent` `#4F7F22` in Dark Mode), opaque `Color(system: .secondaryBackground)` + hairline border / solid high-contrast accent (`#669d34` light, `#4f7f22` dark) under Increase Contrast or Reduce Transparency, plain linearly-scaled circle + crossfade under Reduce Motion, geometric `xmark` scaling (`18 pt` at `56 pt` clamped, fading in over the first 20% of progress), `.allowsHitTesting(false)`, and `.accessibilityHidden(true)`.
  - Wired `closeSwipeController`, `.closeSwipeGesture(...)`, `SwipeCloseBubbleView` overlay, and root `.accessibilityAction(.escape)` in `ReadingView.swift`, and cancelled active close swipes inside `magnificationGesture.onChanged` in `ReadingView+Gestures.swift`. Preserved `ControlPanel`'s Close button and `controlPanelDismissGesture`.
  - Added 3 hosted tests in `AppPackage/Tests/HostedViewTests/SwipeCloseAccessibilityTests.swift` and updated `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`.

## Simulator Live Dark-Mode Liquid Glass Contrast Check — RESOLVED (PASS)

Captured on `EhPanda iPhone Air` (iOS 27.3, `393 × 852 pt`, `@3x`, Dark Mode `overrideUserInterfaceStyle = .dark` and `.environment(\.colorScheme, .dark)`). Initial capture using `.accentColor` (`#96D35F`) failed `< 3.0:1` (`1.64:1`–`1.75:1`). Following owner approval to adopt the darker Dark Mode green (`#4F7F22`, `Self.highContrastAccent`) for the Dark Mode armed glass bubble tint while leaving Light Mode (`.accentColor`), `AccentColor.colorset`, and the opaque fallback unchanged (`737de7a69`), all four live Simulator captures pass `>= 3.0:1` (saved under `.capture/phase-23/23-04/dark-armed-contrast-approved/`):

| Capture | Shape | Page Background | Measured `xmark` | Initial Fill / Ratio (`#96D35F`) | Approved Fill / Ratio (`#4F7F22`) | Gate (`>= 3.0:1`) |
| --- | --- | --- | --- | --- | --- | --- |
| `bright-page.png` | Horizontal floating (armed) | `#ffffff` | `#ffffff` | `#afd683` (**1.64:1**) | `#628837` (**4.12:1**) | **PASS** |
| `dark-page.png` | Horizontal floating (armed) | `#0d0d0f` | `#ffffff` | `#a4d26f` (**1.75:1**) | `#5a7e31` (**4.69:1**) | **PASS** |
| `bright-page-vertical.png` | Vertical left-edge (armed) | `#ffffff` | `#ffffff` | `#add57f` (**1.67:1**) | `#608636` (**4.24:1**) | **PASS** |
| `dark-page-vertical.png` | Vertical left-edge (armed) | `#0d0d0f` | `#ffffff` | `#a4d26f` (**1.75:1**) | `#5a7e31` (**4.69:1**) | **PASS** |

## Automated Verification

- **RED phases confirmed:**
  - Task 1: `ReadingFeatureTests/CloseSwipeStateMachineTests` failed compilation before adding `CloseSwipeStateMachine.swift` (exit 65).
  - Task 2: `HostedViewTests/SwipeCloseAccessibilityTests` failed compilation before adding `SwipeCloseBubbleView`, `CloseSwipeController`, and `.willDismissBySwipeClose` (exit 65).
- **Task 1 GREEN:** `ReadingFeatureTests/CloseSwipeStateMachineTests` on `EhPanda iPhone Air` (iOS 27.3) -> **7 passed, 0 failed**; `HapticsClient` `platform_build_check.py` on macOS and visionOS -> **exit 0** (0 warnings/errors, 0 public API leaks).
- **Task 2 GREEN (iOS `EhPanda iPhone Air`, iOS 27.3):**
  - `FeatureTests` targeted run (`ReadingFeatureTests` 401 incl. `CloseSwipeStateMachineTests` 7, `HostedViewTests/SwipeCloseAccessibilityTests` 3, `AppToolsTests/ReduceMotionGatingSourceTests` 5) -> **409 passed, 0 failed**.
  - `VisualSnapshotTests/ReaderListPositionTests` (under `-testPlan FeatureTests`) -> **19 passed, 0 failed** (untouched).
  - Targeted re-run of `HostedViewTests/SwipeCloseAccessibilityTests` after fixing 3 compiler warnings -> **3 passed, 0 failed**.
- **Cross-platform builds (`Scripts/lint/platform_build_check.py`) on `737de7a69`:**
  - `AppFeature` + `EhPanda` macOS: **exit 0** (0 warnings/errors, 0 AppKit public API leaks, Info.plist keys valid).
  - `AppFeature` + `EhPanda` visionOS: **exit 0** (0 warnings/errors, 0 UIKit public API leaks, Info.plist keys valid).
- **Full lint gate (`Scripts/lint/lint_check.py`) on `737de7a69`:** **exit 0** (app-storage isolation clean, all 7 test plans built with 0 warnings/errors, SwiftLint clean across every module, 0 UIKit public API leaks, built `Info.plist` keys valid; temporary derived data removed).
- **Hosted accessibility re-run on dark-green edit:** `HostedViewTests/SwipeCloseAccessibilityTests` -> **3 passed, 0 failed**.
- **String catalogs:** No `.xcstrings` files touched; `check_catalogs.py` not required.
- **Line counts & suppressions:** Every new file is under 500 lines (`CloseSwipeStateMachine.swift`: 255, `SwipeCloseBubbleView.swift`: 471, `CloseSwipeGesture.swift`: 293, `CloseSwipeStateMachineTests.swift`: 305, `SwipeCloseAccessibilityTests.swift`: 237); `ReadingView.swift` is 762 lines (below `.swiftlint.yml`'s 1000 limit); zero `swiftlint:disable` added.

## Remaining Checkpoint Items (Task 3 — Not Verified on Simulator)

1. **Physical test iPhone verification (`READER-10` & gesture feel):** Deploy to the physical test iPhone and verify:
   - Horizontal paging modes (LTR, RTL, dual-page spread): swipe down on uncovered page area; bubble grows from touch origin without moving page; pops (~160 ms) and closes while flushing progress; horizontal swipes are not stolen.
   - Vertical mode & forced-vertical webtoon: swipe inward from both physical left and right edges (including with an RTL layout override); teardrop emerges at touch y-coordinate; vertical scrolling is not stolen.
   - All five distinct Taptic Engine haptics (`READER-10`) with no stray trailing `.light` tap after pop: appears (`.soft` 0.4), reshapes (`.light` 0.25–0.55 on `14 pt` buckets), threshold (`.medium` 0.85), pop (`.heavy` 1.0), disappears (`.soft` 0.3).
   - Repeat-in-one-touch (`READER-09`): appear -> threshold -> drag back below `8 pt` -> repeat multiple cycles -> release at threshold.
   - Guards & existing Close drag (`READER-07`): rejected when zoomed (`scale > 1`), when Live Text is enabled, on indirect pointer drags, and on toolbar/Close/Move-Controls/slider starts; cancelled immediately by a second finger or pinch; existing downward drag on `ControlPanel`'s Close button still closes; uncovered page area between bars still works.
   - Accessibility & Reduce Motion (`READER-11`): Reduce Motion plain circle + crossfade with haptics still active; Increase Contrast / Reduce Transparency opaque + high-contrast accent fallback; VoiceOver two-finger Z scrub (`.escape`) closes the reader and Close button remains accessible.
2. **Not run:** `Scripts/visual/snapshot_advisory.py` (deferred to phase verification).

## Deviations

1. **Grouped `begin` guard flags (`CloseSwipeGuards`):** `CloseSwipeStateMachine.begin` originally had 6 parameters, triggering SwiftLint's `function_parameter_count` warning (max 5). Grouped the 3 booleans into `CloseSwipeGuards` (4 parameters total).
2. **`LiveTextHandler.enablesLiveText`:** Used `liveTextHandler.enablesLiveText` (the actual property name in `LiveTextHandler.swift`) instead of the plan's placeholder `liveTextHandler.isActive`.
3. **`ReduceMotionGatingSourceTests` inventory update:** Added `ReadingFeature/Support/SwipeCloseBubbleView.swift` (1 environment read, 2 mentions) because the existing repository-wide test enforces an exact inventory of every `accessibilityReduceMotion` read under `AppPackage/Sources`.
4. **Test plan name for `ReaderListPositionTests`:** `EhPanda` has no `VisualSnapshotTests` scheme test plan; ran `-only-testing:VisualSnapshotTests/ReaderListPositionTests` under `-testPlan FeatureTests` (matching `23-03`).
5. **Reused warm caches & Python 3.10:** Reused existing local derived data and cloned package checkouts, and invoked Python 3.10 from the local toolchain shim for `Scripts/lint/*.py`.
