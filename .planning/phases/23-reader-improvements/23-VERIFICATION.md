---
phase: 23-reader-improvements
verified: 2026-12-18T11:15:45Z
status: human_needed
score: 7/9 must-haves verified
covered_files:
  - .planning/phases/23-reader-improvements/23-01-PLAN.md
  - .planning/phases/23-reader-improvements/23-01-SUMMARY.md
  - .planning/phases/23-reader-improvements/23-02-PLAN.md
  - .planning/phases/23-reader-improvements/23-02-SUMMARY.md
  - .planning/phases/23-reader-improvements/23-03-PLAN.md
  - .planning/phases/23-reader-improvements/23-03-SUMMARY.md
  - .planning/phases/23-reader-improvements/23-04-PLAN.md
  - .planning/phases/23-reader-improvements/23-04-SUMMARY.md
  - .planning/phases/23-reader-improvements/23-05-PLAN.md
  - .planning/phases/23-reader-improvements/23-05-SUMMARY.md
  - AppPackage/Package.swift
  - AppPackage/Sources/AppModels/Persistent/Setting.swift
  - AppPackage/Sources/HapticsClient/HapticsClient.swift
  - AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift
  - AppPackage/Sources/ReadingFeature/Platform/CloseSwipeGesture.swift
  - AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift
  - AppPackage/Sources/ReadingFeature/ReadingReducer+Session.swift
  - AppPackage/Sources/ReadingFeature/ReadingReducer+VolumeButtons.swift
  - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
  - AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift
  - AppPackage/Sources/ReadingFeature/ReadingView.swift
  - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
  - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
  - AppPackage/Sources/ReadingFeature/Support/CloseSwipeStateMachine.swift
  - AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift
  - AppPackage/Sources/ReadingFeature/Support/StripAnimationVisibility.swift
  - AppPackage/Sources/ReadingFeature/Support/SwipeCloseBubbleView.swift
  - AppPackage/Sources/ReadingSettingFeature/ReadingSettingReducer.swift
  - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
  - AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/VolumeButtonClient/.swiftlint.yml
  - AppPackage/Sources/VolumeButtonClient/Platform/VolumeButtonClient+Live.swift
  - AppPackage/Sources/VolumeButtonClient/VolumeButtonClient.swift
  - AppPackage/Tests/AppModelsTests/Persistent/LandscapePageWidthPersistenceTests.swift
  - AppPackage/Tests/AppModelsTests/Persistent/VolumeButtonPagingPersistenceTests.swift
  - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsReducerReadingDismissTests.swift
  - AppPackage/Tests/FeatureTests.xctestplan
  - AppPackage/Tests/GalleryFeatureTests/GalleryReadingHistoryTests.swift
  - AppPackage/Tests/HostedViewTests/ReadingSettingLandscapeWidthTests.swift
  - AppPackage/Tests/HostedViewTests/ReadingSettingVolumeButtonTests.swift
  - AppPackage/Tests/HostedViewTests/SwipeCloseAccessibilityTests.swift
  - AppPackage/Tests/ReadingFeatureTests/CloseSwipeStateMachineTests.swift
  - AppPackage/Tests/ReadingFeatureTests/GestureHandlerTests.swift
  - AppPackage/Tests/ReadingFeatureTests/LandscapePageWidthTests.swift
  - AppPackage/Tests/ReadingFeatureTests/ReadingHistoryOpenTests.swift
  - AppPackage/Tests/ReadingFeatureTests/StripAnimationVisibilityTests.swift
  - AppPackage/Tests/ReadingFeatureTests/VolumeButtonPagingTests.swift
  - AppPackage/Tests/VolumeButtonClientTests/.swiftlint.yml
  - AppPackage/Tests/VolumeButtonClientTests/VolumeButtonClientTests.swift
covered_digest: "v4:sha256:39bbe0a0fe929ea9a4b5b9134c484efa9302096606fb05f0fe19c6f62081147d"
behavior_unverified: 2
overrides_applied: 0
behavior_unverified_items:
  - truth: "User feels all five distinct swipe-to-close Taptic Engine haptics without a stray trailing tap, and live touch swipe-to-close gesture feel works across modes, edges, guards, and Reduce Motion / VoiceOver (READER-10, live READER-05..READER-09/11)"
    test: "Deploy to the physical test iPhone and exercise horizontal swipe-down (LTR, RTL, dual-page), vertical physical left/right edge inward swipes (including RTL override), all five haptic events (.soft 0.4, .light 0.25-0.55, .medium 0.85, .heavy 1.0, .soft 0.3) with no stray trailing .light tap after pop, repeat-in-one-touch cycles, zoomed/Live Text/pointer/overlay guards, second-finger/pinch cancel, existing Close-button downward drag, Reduce Motion, Increase Contrast / Reduce Transparency, and VoiceOver escape."
    expected: "All five haptic events are tactilely distinct with no stray trailing tap after pop; gesture direction, origin, repeat cycles, guards, cancellation, and accessibility behaviors match D-06..D-11 without stealing scroll or horizontal page turns."
    why_human: "Taptic Engine haptic perception, live multi-touch gesture feel, and physical VoiceOver/Reduce Motion interaction cannot be verified from static analysis or simulator-only tests."
  - truth: "Volume-button paging preserves normal volume behavior and stability across physical-only hardware and interruption conditions (READER-13)"
    test: "On the physical test iPhone, run remaining 23-05 Task 5 items: (4) hardware silent switch ON/OFF, (5) wired and Bluetooth headphone volume buttons, (6b) simultaneous slider-hold scrub + volume press and Share sheet open, (7b) lock screen and incoming call/timer interruption, (9) VoiceOver on, and (10) ~10-15 minute sustained read with periodic volume turns and idle pauses."
    expected: "Paging and volume restoration remain consistent under silent switch and headphones without breaking media playback; system volume is active while scrubbing the slider, during Share sheet, on lock screen, and during interruptions, resuming paging cleanly afterward; VoiceOver stays functional; no runaway CPU, stuck audio session, or abnormal battery drain."
    why_human: "Hardware silent switch, Bluetooth/wired headset routing, simultaneous touch-plus-hardware-button timing, OS audio interruptions, live VoiceOver, and sustained battery/CPU behavior require hands-on physical device testing."
---

# Phase 23: Reader Improvements Verification Report

**Phase Goal:** Reading is more forgiving: opening from a thumbnail counts as reading, short animated pages at the edges play, vertical reading in landscape can be narrowed, a swipe closes the reader, and the volume buttons can turn pages.
**Verified:** 2026-12-18T11:15:45Z
**Status:** human_needed
**Re-verification:** No — initial verification
**Branch / HEAD:** `develop` at `902ccb821` (`e6a657601..902ccb821`, 25 Phase 23 commits; `origin/develop` at `2bf336a09`, `0` behind / `16` ahead)

## Summary Verdict

- **Production code, tests, localization, and cross-platform isolation:** All 13 requirements (`READER-01`..`READER-13`) are implemented and wired in `AppPackage/`, with zero code gaps, zero added `swiftlint:disable` / `@unchecked Sendable` / `@preconcurrency` annotations, all `UIKit` imports isolated to `Platform/` behind `#if os(iOS)`, all private volume-button APIs isolated to `AppPackage/Sources/VolumeButtonClient/Platform/VolumeButtonClient+Live.swift`, and `check_catalogs.py` passing (`0 problems in 25 catalogs, 1164 keys`).
- **Documentation & repository hygiene:** All tracked Phase 23 planning documents, commit messages, production source files, and tests satisfy repository documentation and privacy standards (zero blocking findings).
- **Pending physical-only human verification (`behavior_unverified: 2`):** `23-04` Task 3 (`READER-10` Taptic Engine haptics and live touch gesture feel) and `23-05` Task 5 physical-only items 4, 5, 6b, 7b, 9, and 10 (`READER-13`) remain unrun. `READER-01` was verified via offline simulator reducer traces and unit/integration tests rather than a physical-device trace.
- **No heavy rebuilds or device/simulator actions were run** during this verification pass; all full `xcodebuild`, `lint_check.py`, and `platform_build_check.py` runs cited below were executed at `573d9a7be` (the immediately preceding commit; `902ccb821` modified only `.planning/ROADMAP.md`, `.planning/STATE.md`, and `23-05-SUMMARY.md`).

## Verification Status Breakdown

### 1. Automated / Device MCP Verified
- **Unit, integration, hosted, and snapshot tests** (recorded in `23-01`..`23-05` summaries; test files verified on disk to exist with substantive `@Test` suites):
  - `23-01` (`READER-01`): `ReadingHistoryOpenTests` (4 `@Test`), `GalleryReadingHistoryTests` (3 `@Test`), `DownloadsReducerReadingDismissTests` (updated with stale downloaded gallery open).
  - `23-02` (`READER-02`): `StripAnimationVisibilityTests` (10 `@Test`), `VisualSnapshotTests/ReaderListPositionTests` (19 passed, untouched).
  - `23-03` (`READER-03`, `READER-04`): `LandscapePageWidthPersistenceTests` (12 passed), `WebtoonReadingPersistenceTests` (10 passed), `ReadingSettingLandscapeWidthTests` (7 passed), `GestureHandlerTests` (16 passed), `LandscapePageWidthTests` (3 passed), `WebtoonReadingTests` (41 passed), plus AX5 simulator screenshot inspection in `en` and `de`.
  - `23-04` (`READER-05`..`READER-09`, `READER-11`): `CloseSwipeStateMachineTests` (7 passed), `SwipeCloseAccessibilityTests` (3 passed), `ReduceMotionGatingSourceTests` (5 passed), live simulator dark-mode armed bubble contrast fixed in `737de7a69` (`4.12:1`–`4.69:1` across 4 captures).
  - `23-05` (`READER-12`, partial `READER-13`): `VolumeButtonClientTests` (4/4), `VolumeButtonPagingPersistenceTests` (4/4), `ReadingSettingVolumeButtonTests` (4/4), `ReadingSettingLandscapeWidthTests` (7/7), `SettingPresentationTests` (6 passed, 1 pre-existing expected failure), `VolumeButtonPagingTests` (9/9 parameterized executions), `VisualSnapshotTests/ReaderListPositionTests` (19/19).
- **String catalogs (re-run live in this pass):** `Scripts/catalog/check_catalogs.py` exited `0` (`0 problems in 25 catalogs, 1164 keys`); all 5 new `ReadingSettingFeature` keys verified across all 6 locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) with zero em dashes.
- **Cross-platform builds and lint gate (at `573d9a7be`):** `platform_build_check.py` exit `0` on macOS and visionOS (`AppFeature` + `EhPanda`); `lint_check.py` exit `0`.
- **Device MCP automated checks on physical test iPhone (iOS 27.3, `23-05` Task 5):** items `1` (toggle off by default, opt-in), `2` (Vertical/RTL/LTR paging, single turn per press, bounds no-op, panel visibility unchanged, Auto-Play cancel; dual-page landscape covered by `VolumeButtonPagingTests`), `3` (zero system HUD overlay, zero volume restore drift), `6a` (Reading Settings sheet suppresses hook), `7a` (Home Screen switch suspends and resumes), and `8` (reader close restores system HUD).

### 2. Pending Human / Physical-Only Verification
- **`23-04` Task 3:** Physical test iPhone Taptic Engine haptics (`READER-10`) and live touch gesture feel (`READER-05`..`READER-09`, `READER-11`).
- **`23-05` Task 5 physical-only items (`READER-13`):**
  - `4` — hardware silent switch ON/OFF
  - `5` — wired and Bluetooth headphones
  - `6b` — simultaneous slider-hold scrub + volume press / Share sheet
  - `7b` — lock screen + incoming call / timer interruption
  - `9` — VoiceOver on
  - `10` — sustained read / battery (~10–15 min)
- **`READER-01` physical-device caveat:** Pre-fix and post-fix traces in `23-01` ran on the `EhPanda iPhone Air` (iOS 27.3) simulator via offline reducer tests rather than on a physical device. Confirming a live thumbnail open on hardware alongside the checks above closes the `*Device check.*` note.

### 3. Deferred to Phase 23 Close
- **AltStore PAL notarization check** on the volume-button build (`D-15`).
- **`Scripts/visual/snapshot_advisory.py`:** **Not run** during this verification pass (deferred to Phase 23 close; exports and rebuilds base/head snapshots across iPhone and iPad simulators).
- **Closeout & sync:** Update `REQUIREMENTS.md` (`READER-01`..`READER-13` checkboxes/traceability) and close via the GSD phase-complete workflow once the physical checks are resolved; push `develop` after approval (`origin/develop` is at `2bf336a09`, `0` behind / `16` ahead — no upstream drift).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Opening the reader from a page thumbnail or direct entry records/bumps the gallery in reading history while preserving progress (`READER-01`) | ✓ VERIFIED | All 5 reader presentation sites (`DownloadsReducer`, `GalleryReadingReducer`, `GalleryReducer+Actions`, `GalleryReducer+Download`, `PreviewsReducer`) send `.onPresented`, which calls `ReadingReducer.recordGalleryOpen(_:at:)` guarded by `isValidGID` with a single `openDate`. Covered by 9 unit/integration tests. *(Simulator trace caveat noted under Human Verification.)* |
| 2 | Short animated pages at the top or bottom of the vertical reader play when visible enough without changing current-page semantics (`READER-02`) | ✓ VERIFIED | `StripAnimationVisibility` computes `animatablePages` (50% threshold, 4 pt edge tolerance, max 3 concurrent). `AdvancedList` wires ScrollView-level `onScrollTargetVisibilityChange` and `onScrollGeometryChange(for: ScrollEdges.self)` with defaulted parameters. `ReadingView` stores view-local `verticalAnimatablePages` (reset on `placement.generation`) and keeps horizontal modes strictly `index == activeStackIndex`. `ReaderPosition.swift` and `ReaderListPositionTests.swift` are untouched. |
| 3 | User can set landscape vertical page width (40%–100%, step 5%, default 100%) in Reading settings, hidden for horizontal directions with an explanatory footer; pages narrow and center with side-band hit testing and clamped zoom/pan (`READER-03`, `READER-04`) | ✓ VERIFIED | `Setting.landscapePageWidthPreference` (`Int?`, `schemaVersion` 2) clamps/snaps 40...100 step 5, defaulting to 100. `ReadingSettingView` gates `LandscapePageWidthRow` and the `Appearance` footer on `readingDirection == .vertical \|\| locksDirection`. `ReadingView.effectiveStripWidthFraction` passes the fraction to `AdvancedList` (`NarrowedStripRow` + `.contentShape(.rect)` + live `position.scrollTo` on change) and `GestureHandler` (`contentWidthFraction`-clamped `edgeWidth` and `correctScaleAnchor`). `RelativeWidthLayout(fraction: 0.5)` clamps `UnloadedPage` progress bar. 6-locale copy verified. |
| 4 | Swipe-to-close geometry, guards, bubble rendering, additive haptics API, haptic dedupe, and accessibility/Reduce Motion are implemented and wired (`READER-05`..`READER-09`, `READER-11`) | ✓ VERIFIED | `CloseSwipeStateMachine` implements horizontal swipe-down and vertical physical-edge inward geometry, dead zone (`8 pt`), threshold (`96 pt`), `20`–`56 pt` scaling, repeat-in-one-touch, and all 5 haptic descriptors. `ReadingFeature/Platform/CloseSwipeGesture.swift` restricts to single direct touch (`#else` no-op), excludes UIKit controls and visible top/bottom panel bands, and cancels on pinch/zoom/Live Text/destination. `SwipeCloseBubbleView` enforces `.leftToRight`, `.allowsHitTesting(false)`, `.accessibilityHidden(true)`, Reduce Motion plain circle, opaque fallback, and `#4f7f22` dark-mode armed tint. `ReadingReducer` suppresses trailing `.light` dismiss haptic via `.willDismissBySwipeClose`. `ReadingView` exposes `.accessibilityAction(.escape)`. |
| 5 | All five swipe-to-close Taptic Engine haptics and live touch gesture feel behave cleanly on a physical iPhone (`READER-10`) | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | `HapticsClient` intensity/prepare API with cached `UIImpactFeedbackGenerator` pool and all 5 descriptors are present, wired, and state-machine tested, but physical Taptic Engine perception and live touch feel have not been tested on hardware (`23-04` Task 3 pending). |
| 6 | Opt-in "Turn Pages with Volume Buttons" toggle (off by default, 6 locales, hidden when unavailable) turns pages via `PageHandler` (down `+1`, up `-1`) in the reader only and stops Auto-Play (`READER-12`) | ✓ VERIFIED | `Setting.volumeButtonPagingPreference` (`Bool?`, default `false`, `schemaVersion` 2). `ReadingSettingReducer.State.showsVolumeButtonPaging` reads `volumeButtonClient.isAvailable()`. `ReadingSettingView` renders a conditional headerless section below `Appearance` with verified 6-locale copy. `ReadingReducer+VolumeButtons` handles `.onVolumeButtonPressed` through `PageHandler` + `.turn(toPage:)` with silent boundary no-op and increments `manualTurnCount` to turn `autoPlayHandler.policy = .off`. Automated tests and physical iPhone Device MCP items 1–2 passed. |
| 7 | Volume-button hook preserves normal volume behavior, suppresses HUD, restores volume, and fails silently across all physical-only conditions (`READER-13`) | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | Isolated `VolumeButtonClient+Live.swift` uses `NSClassFromString`/`NSSelectorFromString`/`responds(to:)`/`instancesRespond(to:)`, typed `@convention(c)` IMP dispatch, `_stagePhase == 0` filtering, 400 ms debounced hidden `MPVolumeView` restore, and iOS 27 `AVAudioSession` lifecycle notifications; `ReadingReducer.shouldObserveVolumeButtons` gates on `isReaderPresented && setting.turnsPagesWithVolumeButtons && isSceneActive && destination == nil && sliderScrub == nil` (where `Destination` covers `.readingSetting` and `.share`). Device MCP items 3, 6a, 7a, 8 passed, but physical-only items 4, 5, 6b, 7b, 9, and 10 remain unrun. |
| 8 | Cross-platform isolation, lint hygiene, string catalogs, and commit signing/timestamps meet repository standards (`e6a657601..902ccb821`) | ✓ VERIFIED | All 25 commits are GPG-signed (`G`), use `+08:00` author and committer offsets, use `Chihchy <chihchy@ehpanda.app>`, and carry zero `Co-authored-by` trailers. Zero `swiftlint:disable`, `@unchecked Sendable`, `@preconcurrency`, or `no_serialized_test` added. All 3 `UIKit` imports in changed sources sit inside `Platform/` behind `#if os(iOS)` with `#else` non-iOS behavior. `VolumeButtonClient` and `VolumeButtonClientTests` both have `.swiftlint.yml` referencing `../../../.swiftlint.yml`; `VolumeButtonClientTests` is `parallelizable: true` in `FeatureTests.xctestplan`. |
| 9 | All tracked Phase 23 planning documents and unpushed commits meet repository documentation and privacy standards | ✓ VERIFIED | All tracked Phase 23 planning documents (including `23-03-PLAN.md`..`23-05-PLAN.md` referencing decision IDs `D-01`..`D-16` and design snapshot `1796711602-1b7f`), commit messages, production source files, and tests are clean across `e6a657601..902ccb821`. |

**Score:** 7/9 truths verified (2 present, behavior-unverified; 0 failed)

### Required Artifacts

| Artifact | Expected | Status | Details |
| --- | --- | --- | --- |
| `AppPackage/Sources/ReadingFeature/ReadingReducer+Session.swift` | `recordGalleryOpen(_:at:)` guarded by `isValidGID` | ✓ VERIFIED | Implemented and called from `.onPresented` in `ReadingReducer+Body.swift`. |
| `AppPackage/Sources/ReadingFeature/Support/StripAnimationVisibility.swift` | Pure visibility & edge animation rule | ✓ VERIFIED | `visibleFraction`, `edges`, and both `animatablePages` overloads; zero UIKit/AppKit imports. |
| `AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift` | Edge-animation hooks + `NarrowedStripRow` | ✓ VERIFIED | Defaulted parameters, ScrollView-level hooks, `.contentShape(.rect)`, live `scrollTo` on width change; `.scrollPosition(.center)` intact. |
| `AppPackage/Sources/AppModels/Persistent/Setting.swift` | `landscapePageWidth` + `turnsPagesWithVolumeButtons` | ✓ VERIFIED | Optional backing storage (`Int?`, `Bool?`), `schemaVersion = 2`, 40...100 step 5 snapping, defaults `100` and `false`. |
| `AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift` & `Resources/Localizable.xcstrings` | Conditional slider/footer, conditional volume toggle, 6-locale copy | ✓ VERIFIED | Retains `.platformScrollEdgeEffect(.soft, for: .top)`; all 5 keys localized in all 6 locales with zero em dashes. |
| `AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift` | `contentWidthFraction`-aware pan/zoom clamping | ✓ VERIFIED | `edgeWidth` and `correctScaleAnchor` respect clamped `0.4...1.0` fraction; preserves original formula at `>= 1`. |
| `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift` | `RelativeWidthLayout` clamping `UnloadedPage` progress bar | ✓ VERIFIED | Uses `RelativeWidthLayout(fraction: 0.5)`. |
| `AppPackage/Sources/HapticsClient/HapticsClient.swift` & `Platform/HapticsClient+Live.swift` | Intensity/prepare API + cached iOS pool + `.noop` | ✓ VERIFIED | Additive defaulted `init` parameters; `ImpactGeneratorPool` behind `#if os(iOS)`. |
| `AppPackage/Sources/ReadingFeature/Support/CloseSwipeStateMachine.swift` | Pure `Sendable` state machine for swipe-to-close | ✓ VERIFIED | 255 lines; covers both modes, physical edges, guards, axis lock, repeat-in-one-touch, 5 haptics. |
| `AppPackage/Sources/ReadingFeature/Platform/CloseSwipeGesture.swift` | iOS direct-touch single-finger recognizer bridge | ✓ VERIFIED | `UIKit` strictly behind `#if os(iOS)`; `#else` pass-through modifier. |
| `AppPackage/Sources/ReadingFeature/Support/SwipeCloseBubbleView.swift` | Bubble overlay + `CloseSwipeController` | ✓ VERIFIED | `.leftToRight`, `.allowsHitTesting(false)`, `.accessibilityHidden(true)`, Reduce Motion plain circle, dark-mode `#4f7f22` armed tint. |
| `AppPackage/Sources/VolumeButtonClient/` | Isolated module, `.swiftlint.yml`, platform-neutral API, iOS runtime hook | ✓ VERIFIED | All `_UIPhysicalButton*`, `setSystemVolumeHUDEnabled:`, and `MPVolumeView` references exist solely in `Platform/VolumeButtonClient+Live.swift`; `#else .noop`. |
| `AppPackage/Sources/ReadingFeature/ReadingReducer+VolumeButtons.swift` | Volume event dispatch + observation effect | ✓ VERIFIED | Uses `PageHandler`, `.turn(toPage:)`, `manualTurnCount &+= 1`, and `.cancellable(id: .observeVolumeButtons, cancelInFlight: true)`. |
| `AppPackage/Tests/FeatureTests.xctestplan` | Includes `VolumeButtonClientTests` (`parallelizable: true`) | ✓ VERIFIED | Added cleanly alongside existing test targets. |
| `.planning/phases/23-reader-improvements/23-04-PLAN.md` & `23-05-PLAN.md` | Clean planning records | ✓ VERIFIED | Reference decision IDs (`D-06`..`D-16`), owner/product rulings, and design snapshot `1796711602-1b7f` (commit `39ce0a814`). |

### Key Link Verification

| From | To | Via | Status | Details |
| --- | --- | --- | --- | --- |
| 5 reader entry reducers | `ReadingReducer.recordGalleryOpen` | `.onPresented` -> `ReadingReducer+Body.swift` | ✓ WIRED | Verified all 5 senders (`DownloadsReducer`, `GalleryReadingReducer`, `GalleryReducer+Actions`, `GalleryReducer+Download`, `PreviewsReducer`). |
| `AdvancedList` | `ReadingView.imageStack(isActive:)` | `animatablePagesChangeAction` -> `verticalAnimatablePages` | ✓ WIRED | Reset on `store.position.placement.generation`; horizontal modes unaffected. |
| `ReadingView.effectiveStripWidthFraction` | `AdvancedList` & `GestureHandler` | `pageWidthFraction:` & `.onChange(..., initial: true)` | ✓ WIRED | Updates both layout width and zoom/pan bounds live. |
| `CloseSwipeGesture` | `CloseSwipeController` -> `ReadingReducer` | `.willDismissBySwipeClose` + `.onPerformDismiss` | ✓ WIRED | Also cancels on `MagnifyGesture.onChanged` and `gestureHandler.scale != 1`. |
| `ReadingView` | `ReadingReducer+VolumeButtons` | `scenePhase`, `turnsPagesWithVolumeButtons`, `manualTurnCount` | ✓ WIRED | `.onChange(of: \.shouldObserveVolumeButtons)` manages stream lifecycle; `.onPerformDismiss` explicitly cancels `observeVolumeButtons`. |
| `ReadingSettingReducer.State` | `VolumeButtonClient.isAvailable` | `Dependency(\.volumeButtonClient).wrappedValue.isAvailable()` | ✓ WIRED | `testValue` defaults `isAvailable` to `{ false }` while keeping `events` unimplemented. |

### Behavioral Spot-Checks (Run Live in This Pass)

| Behavior | Command | Result | Status |
| --- | --- | --- | --- |
| String catalog integrity | `/opt/homebrew/bin/python3 Scripts/catalog/check_catalogs.py` | `0 problems in 25 catalogs, 1164 keys` (exit 0) | ✓ PASS |
| 6-locale coverage & zero em dashes for 5 new keys | Python JSON check on `ReadingSettingFeature/Resources/Localizable.xcstrings` | All 5 keys have `['de', 'en', 'ja', 'ko', 'zh-Hans', 'zh-Hant']`, `em_dash=[]` | ✓ PASS |
| Banned source/test annotations (`e6a657601..HEAD`) | `git diff` grep for `swiftlint:disable`, `@unchecked Sendable`, `@preconcurrency`, `no_serialized_test` | `NONE` | ✓ PASS |
| `UIKit` / `AppKit` import isolation | `git grep` on changed source files | Only 3 `Platform/` files, all guarded by `#if os(iOS)` | ✓ PASS |
| Private volume API isolation | `git grep` for `_UIPhysicalButton`, `setSystemVolumeHUDEnabled`, `MPVolumeView` | Only `VolumeButtonClient/Platform/VolumeButtonClient+Live.swift` | ✓ PASS |
| Prohibitions untouched | `git diff --stat e6a657601..HEAD` on `GalleryHistory+Operations.swift`, `PreviewsReducer.swift`, `ReaderPosition.swift`, `ReaderListPositionTests.swift`, `Constant.xcstrings` | Empty diff | ✓ PASS |
| Commit signing, timestamps, trailers | `git log --format='%h %G? %aI %cI %s' e6a657601..HEAD` + `Co-authored-by` grep | 25/25 `G`, `+08:00`, `Chihchy <chihchy@ehpanda.app>`, 0 trailers | ✓ PASS |
| Working tree hygiene | `git status --short` | Only expected untracked `.planning/notes/2026-12-17-*` files | ✓ PASS |
| Privacy scan (messages, sources, docs) | Regex scan across `e6a657601..HEAD` | Commit messages, `AppPackage/`, and Phase 23 planning docs clean | ✓ PASS |
| `Scripts/visual/snapshot_advisory.py` | Deferred (not run in this pass) | Heavy base/head build & render across iPhone/iPad simulators | ? SKIP |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| --- | --- | --- | --- | --- |
| `READER-01` | `23-01` | Thumbnail open records gallery in reading history | ✓ VERIFIED *(sim trace caveat)* | Single seam `.onPresented` -> `recordGalleryOpen(_:at:)`; 9 automated tests passed. Physical-device trace not yet run. |
| `READER-02` | `23-02` | Short animated edge pages play in vertical reader; current page unchanged | ✓ VERIFIED | `StripAnimationVisibility` + `AdvancedList` + view-local `verticalAnimatablePages`; 10 unit + 19 snapshot tests passed. |
| `READER-03` | `23-03` | Landscape vertical page width percentage (100% = no limit), live/saved, centered, side-band taps, narrowed zoom/pan | ✓ VERIFIED | `Setting.landscapePageWidth`, `NarrowedStripRow`, `GestureHandler.contentWidthFraction`, `RelativeWidthLayout`; 12+16+3+19 tests passed. |
| `READER-04` | `23-03` | Hidden for horizontal directions; explanatory note | ✓ VERIFIED | `showsLandscapePageWidth` gates row and `Appearance` footer; 7 hosted tests + AX5 `en`/`de` screenshots + 6-locale catalog check passed. |
| `READER-05` | `23-04` | Swipe down in horizontal paging modes closes reader | ✓ VERIFIED *(live feel pending)* | `CloseSwipeStateMachine` + `CloseSwipeGesture` + `ReadingView`; state-machine tested; physical touch feel pending. |
| `READER-06` | `23-04` | Swipe in from left/right edge in vertical mode closes reader | ✓ VERIFIED *(live feel pending)* | Physical `edgeTriggerWidth = 28` on both edges with `.leftToRight` canvas; state-machine tested; physical feel pending. |
| `READER-07` | `23-04` | Blocked while zoomed; second finger/pinch cancels | ✓ VERIFIED *(live feel pending)* | `CloseSwipeGuards.isZoomed`, `maximumNumberOfTouches = 1`, `touchesBegan` check, `MagnifyGesture.onChanged` cancel, `UIPinchGestureRecognizer` check. |
| `READER-08` | `23-04` | Liquid bubble with xmark grows, stops at threshold, pops and closes | ✓ VERIFIED *(live feel pending)* | `SwipeCloseBubbleView` + `CloseSwipeController` + dark-mode `#4f7f22` armed tint (`4.12:1`–`4.69:1` contrast). |
| `READER-09` | `23-04` | Drag back shrinks/cancels; repeatable in one touch; page stays still; X drag kept | ✓ VERIFIED *(live feel pending)* | `CloseSwipeStateMachine` repeat-in-one-touch transitions; overlay does not translate page; existing Close drag untouched. |
| `READER-10` | `23-04` | Five-event bubble haptics | ⚠️ PENDING HUMAN | `HapticsClient` intensity/prepare API + 5 descriptors + trailing `.light` suppression wired and tested; physical Taptic Engine verification (`23-04` Task 3) pending. |
| `READER-11` | `23-04` | Escape action / X button; Reduce Motion size cue without morph/pop | ✓ VERIFIED | `.accessibilityAction(.escape)` on `ReadingView`, plain scaled circle + crossfade under `accessibilityReduceMotion`, `ReduceMotionGatingSourceTests` updated, 3 hosted tests passed. |
| `READER-12` | `23-05` | Opt-in toggle (off by default); volume down = next, up = previous in reader only | ✓ VERIFIED | `Setting.turnsPagesWithVolumeButtons`, conditional toggle, `ReadingReducer+VolumeButtons` + `AutoPlayHandler` stop; unit/hosted tests + Device MCP items 1–2 passed. |
| `READER-13` | `23-05` | Normal volume preserved, restored after press, isolated module, silent failure; physical edge cases | ⚠️ PENDING HUMAN | Automated & Device MCP items 3, 6a, 7a, 8 passed; physical-only items 4, 5, 6b, 7b, 9, 10 pending (`23-05` Task 5). |

### Anti-Patterns & Doc Hygiene Findings

| File | Line(s) | Pattern | Severity | Impact |
| --- | --- | --- | --- | --- |
| `.planning/phases/23-reader-improvements/23-01-SUMMARY.md` | 82, 83 | Stale pre-rewrite commit hashes (`0973fe186`, `94fefe98d`) | ⚠️ Warning | Not ancestors of `HEAD`; superseded by `9c379b181` and `2cf8d8db5` when the first 9 Phase 23 commits were re-committed at `11:58+08:00` (already on `origin/develop`). |
| `.planning/phases/23-reader-improvements/23-02-SUMMARY.md` | 59, 60 | Stale pre-rewrite commit hashes (`5e144cdc2`, `1185a66db`) | ⚠️ Warning | Not ancestors of `HEAD`; superseded by `25396a0cb` and `ee0e35350` (already on `origin/develop`). |
| `.planning/phases/23-reader-improvements/23-UI-SPEC.md` | 4, 5 | Frontmatter remains `status: blocked` / `design_coverage: incomplete` at snapshot `1796711602-1b7f` | ℹ️ Info | Later plans proceeded using `23-CONTEXT.md` decisions (`D-01`..`D-16`) and updated Pen mirror boards; record remains historical until a new snapshot is cut. |
| `.planning/REQUIREMENTS.md` | 85–107, 320–332 | `READER-01`..`READER-13` remain `[ ]` / `Pending` | ℹ️ Info | Expected prior to phase close; updated by the closeout workflow once Phase 23 completes. |

*Note on `23-01`..`23-05` commit range:* Full Phase 23 spans `e6a657601..902ccb821` (25 commits: `7944adfc1`..`2bf336a09` are already on `origin/develop`; `39ce0a814`..`902ccb821` are the 16 unpushed commits). `origin/develop...HEAD` left-right count is `0` behind / `16` ahead.

### Human Verification Required

#### 1. Swipe-to-Close Haptics & Live Touch Feel (`23-04` Task 3 — `READER-10`, live `READER-05`..`READER-09`/`READER-11`)
**Test:** Deploy to the physical test iPhone and verify:
- Horizontal paging modes (LTR, RTL, dual-page spread): swipe down on uncovered page area; confirm bubble emerges from touch origin without moving page, pops, and closes while flushing progress, without stealing horizontal swipes.
- Vertical mode & forced-vertical webtoon: swipe inward from both physical left and right edges (including with an RTL layout override); confirm teardrop emerges at touch y-coordinate without stealing vertical scrolling.
- All five Taptic Engine haptics (`D-11`): appears (`.soft` 0.4), reshapes (`.light` 0.25–0.55 on 14 pt buckets), threshold (`.medium` 0.85), pop (`.heavy` 1.0), disappears (`.soft` 0.3), with no stray trailing `.light` tap after pop.
- Repeat-in-one-touch: appear -> threshold -> drag back below `8 pt` -> repeat multiple cycles -> release at threshold.
- Guards & existing Close drag: rejected when zoomed, when Live Text is enabled, on indirect pointer drags, and on toolbar/Close/slider starts; cancelled immediately by a second finger or pinch; existing downward drag on the Close button still works.
- Accessibility: Reduce Motion plain circle + crossfade (haptics still active); Increase Contrast / Reduce Transparency opaque fallback; VoiceOver two-finger Z scrub (`.escape`) closes the reader.

**Expected:** Every haptic is distinct with no trailing tap; all gestures, guards, and accessibility modes behave cleanly.
**Why human:** Taptic Engine tactile feedback and live multi-touch feel cannot be verified in code or on a simulator.

#### 2. Volume-Button Paging Physical-Only Edge Cases (`23-05` Task 5 — `READER-13`)
**Test:** On the physical test iPhone with "Turn Pages with Volume Buttons" ON, verify the 6 remaining physical-only items:
- **Item 4 (Silent switch):** Hardware ringer/silent switch ON and OFF.
- **Item 5 (Headphones):** Wired and Bluetooth headphone volume buttons (and device buttons while connected).
- **Item 6b (Slider scrub & Share sheet):** Simultaneous slider-hold scrub + volume press; volume press while Share sheet is open.
- **Item 7b (Lock screen & interruptions):** Lock screen, plus an incoming call or timer alarm audio interruption.
- **Item 9 (VoiceOver):** VoiceOver enabled while reading and turning pages with volume buttons.
- **Item 10 (Sustained read / battery):** ~10–15 minute reading session with periodic volume turns and idle pauses.

**Expected:** Consistent paging and volume restoration under silent switch and headphones (without breaking media playback); normal system volume during slider scrub, Share sheet, lock screen, and interruptions with clean resume afterward; VoiceOver remains functional; no runaway CPU, stuck audio session, or abnormal battery drain.
**Why human:** Physical hardware switches, external audio routing, simultaneous touch + hardware button timing, OS interruptions, live VoiceOver, and battery/CPU behavior require hands-on hardware verification.

#### 3. Thumbnail-Open History on Physical Device (`23-01` — `READER-01`, optional confirmation)
**Test:** Open a fresh gallery and a stale gallery from a cover thumbnail, an inline preview thumbnail, and the Previews grid on a physical device and check Reading History immediately after.
**Expected:** Both appear at the top of Reading History with updated recency and preserved selected/saved page.
**Why human:** The `23-01` pre-fix and post-fix traces ran on the iOS simulator via offline reducer tests; `REQUIREMENTS.md` notes a device check.

### Gaps Summary

No production code, test, catalog, platform-isolation, or blocking documentation-hygiene defects were found across `READER-01`..`READER-13`. The `human_needed` verdict reflects only the two physical-only human verification blocks (`23-04` Task 3 and `23-05` Task 5 items 4, 5, 6b, 7b, 9, 10, plus the optional `READER-01` device confirmation) and Phase 23 closeout items (AltStore PAL notarization, `Scripts/visual/snapshot_advisory.py`, `REQUIREMENTS.md` / GSD closeout, and pushing `develop`).

---

_Verified: 2026-12-18T11:15:45Z_
_Verifier: gsd-verifier_
