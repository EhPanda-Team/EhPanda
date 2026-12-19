---
phase: 23-reader-improvements
plan: "05"
type: execute
status: checkpoint
subsystem: reader-volume-button-paging
tags: [reader, volume-buttons, settings, localization, tca, swiftui, accessibility, swift-testing, cross-platform]
requires:
  - 23-04
provides:
  - Isolated `VolumeButtonClient` module (`AppPackage/Sources/VolumeButtonClient/`) with `.swiftlint.yml`, strictly platform-neutral public API (`VolumeButtonEvent.volumeUp`/`.volumeDown`, `VolumeButtonClient`, `VolumeButtonClientKey`, `.noop`, `.unimplemented`), and `#else .noop` for macOS/visionOS
  - iOS runtime-resolved private hardware-button hook in `VolumeButtonClient/Platform/VolumeButtonClient+Live.swift` using only Task 1 verified selectors (`_UIPhysicalButtonInteraction`, `_UIPhysicalButtonConfiguration`, `_UIPhysicalButtonAction`, `UIApplication.setSystemVolumeHUDEnabled:`) with `NSClassFromString`, `NSSelectorFromString`, `responds(to:)` / `instancesRespond(to:)`, ARC-balanced typed `@convention(c)` IMP dispatch, `_stagePhase == 0` (`began`) filtering, debounced ~400 ms hidden `MPVolumeView` slider volume restore, iOS 27 audio session lifecycle notifications, and idempotent teardown
  - Persisted optional `Setting.volumeButtonPagingPreference` (`Bool?`) with `turnsPagesWithVolumeButtons` defaulting to `false` and `schemaVersion` kept at `2`
  - Verbatim six-locale copy (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) for `turn_pages_with_volume_buttons` and `turn_pages_with_volume_buttons_description` in `ReadingSettingFeature/Resources/Localizable.xcstrings`
  - Conditional headerless `Section` below `Appearance` in `ReadingSettingView` gated on `ReadingSettingReducer.State.showsVolumeButtonPaging` (backed by `volumeButtonClient.isAvailable()`, hidden on macOS/visionOS and whenever unavailable per `D-14`)
  - `ReadingReducer` lifecycle gating (`shouldObserveVolumeButtons`), `ReadingReducer+VolumeButtons.swift` event dispatch through `PageHandler` + `.turn(toPage:)` (volume down `+1`, volume up `-1`, boundary silent no-op, `showsPanel` unchanged), and `ReadingView` wiring forwarding `scenePhase`, setting changes, and `manualTurnCount` to stop `AutoPlayHandler`
  - Unit and hosted tests (`VolumeButtonClientTests`, `VolumeButtonPagingPersistenceTests`, `ReadingSettingVolumeButtonTests`, `VolumeButtonPagingTests`)
affects: []
actuals:
  tasks: 4
  commits: 6
key-files:
  created:
    - AppPackage/Sources/VolumeButtonClient/.swiftlint.yml
    - AppPackage/Sources/VolumeButtonClient/VolumeButtonClient.swift
    - AppPackage/Sources/VolumeButtonClient/Platform/VolumeButtonClient+Live.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+VolumeButtons.swift
    - AppPackage/Tests/VolumeButtonClientTests/.swiftlint.yml
    - AppPackage/Tests/VolumeButtonClientTests/VolumeButtonClientTests.swift
    - AppPackage/Tests/AppModelsTests/Persistent/VolumeButtonPagingPersistenceTests.swift
    - AppPackage/Tests/HostedViewTests/ReadingSettingVolumeButtonTests.swift
    - AppPackage/Tests/ReadingFeatureTests/VolumeButtonPagingTests.swift
    - .planning/phases/23-reader-improvements/23-05-SUMMARY.md
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/AppModels/Persistent/Setting.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingReducer.swift
    - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
    - AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings
    - AppPackage/Tests/FeatureTests.xctestplan
    - .planning/ROADMAP.md
    - .planning/STATE.md
key-decisions:
  - "Resolved every private Objective-C class and selector strictly from the Task 1 physical-device probe (D-15) with `NSClassFromString`, `NSSelectorFromString`, `responds(to:)` / `instancesRespond(to:)`, and typed `@convention(c)` IMP dispatch; absent selectors (`-delegate`, `-configurations`, `-isEnabled`, `-setEnabled:`, `-button`, `-stage`, `-isSystemVolumeHUDEnabled`, `-_setSystemVolumeHUDEnabled:`) are never referenced."
  - "Emit `VolumeButtonEvent` only when `_stagePhase == 0` (`began`) to prevent double page turns, because each hardware press on iOS 27.3 delivers two callbacks ~6–23 ms apart (`began` and `ended`), both with `_stage == 1`."
  - "Renamed `VolumeButtonEvent` cases symmetrically to `volumeUp` and `volumeDown` (instead of `up` / `down`) to satisfy SwiftLint's `identifier_name` minimum length of 3 without adding a suppression."
  - "Defaulted `VolumeButtonClientKey.testValue.isAvailable` to `{ false }` while keeping `events` unimplemented (and keeping `VolumeButtonClient.unimplemented` public) so unrelated unit and snapshot tests constructing `ReadingSettingReducer.State()` stay green without editing out-of-scope test targets."
  - "Observed `AVAudioSession.didBecomeInactiveNotification` and `AVAudioSession.resumptionRecommendationNotification` instead of deprecated `AVAudioSession.interruptionNotification` / `InterruptionType` (deprecated in iOS 27.0) so `lint_check.py` remains warning-free."
  - "Every build ships the same features from the same code (no compile-out flavor split); the AltStore PAL notarization check is not part of Phase 23 (`D-15`)."
  - "Proceeding to Phase 23 verification per owner instruction with the 6 remaining physical-only Task 5 items tracked as pending owner hands-on verification."
requirements-completed: [READER-12]
requirements-pending: [READER-13]
---

# Plan 23-05 Summary — Volume-Button Paging & Isolated `VolumeButtonClient`

**Status:** Paused at **Task 5 checkpoint** (Tasks 1–4 and all automated Task 5 Device MCP checks — items 1, 2, 3, 6a, 7a, and 8 — are complete and passing on the physical test iPhone running iOS 27.3; **6 physical-only Task 5 checks** remain pending owner hands-on verification, and the phase proceeds to verification per owner instruction). `READER-12` passed automated and Device MCP checks (dual-page landscape verified in unit tests); `READER-13` remains pending until the 6 physical-only checks are completed.

## Commits

- `eb21b2f04` — `feat(23-05): add isolated VolumeButtonClient module with safe iOS runtime hook`
- `0e4e9c365` — `fix(23-05): default VolumeButtonClient testValue isAvailable to false`
- `641992084` — `feat(23-05): add turnsPagesWithVolumeButtons setting, 6-locale copy, and conditional toggle`
- `31fb6709f` — `fix(23-05): use iOS 27 audio session lifecycle notifications in VolumeButtonClient`
- `573d9a7be` — `feat(23-05): wire VolumeButtonClient lifecycle and page turning into ReadingFeature`
- *(this docs commit)* — `docs(23-05): record summary, Device MCP results, and pending physical checks`

## What Was Built

- **Task 1 (Pre-implementation selector verification on physical test iPhone, iOS 27.3, `D-15`):**
  - Verified live via Device MCP (`device-mcp-cli`) using a temporary probe app (uninstalled afterward): `_UIPhysicalButtonInteraction` (`-initWithConfigurations:delegate:`), `_UIPhysicalButtonConfiguration` (`+_volumeConfigurations`), `_UIPhysicalButtonInteractionDelegate` (`-_physicalButtonInteraction:handleAction:withActiveActions:`), `_UIPhysicalButtonAction` (`-_button`, `-_stage`, `-_stagePhase`), and `UIApplication` (`-setSystemVolumeHUDEnabled:`).
  - Confirmed absent selectors (`-delegate`, `-configurations`, `-isEnabled`, `-setEnabled:`, `-button`, `-stage`, `-isSystemVolumeHUDEnabled`, `-_setSystemVolumeHUDEnabled:`), confirmed bogus class/selector probes return `nil`/`false`, confirmed duplicate callbacks per press (`_stagePhase == 0` began, `2` ended, both `_stage == 1`), and verified volume restoration back to baseline (`delta = 0.0000`) via hidden `MPVolumeView` slider nudge with zero HUD overlay.
- **Task 2 (Isolated `VolumeButtonClient` module — `eb21b2f04`, `0e4e9c365`, `31fb6709f`):**
  - Registered `VolumeButtonClient` and `VolumeButtonClientTests` in `AppPackage/Package.swift` (linked into `ReadingFeature`, `ReadingSettingFeature`, and `ReadingFeatureTests`) and added `VolumeButtonClientTests` to `AppPackage/Tests/FeatureTests.xctestplan` (`parallelizable: true`).
  - Added `.swiftlint.yml` (`parent_config: ../../../.swiftlint.yml`) to both `AppPackage/Sources/VolumeButtonClient/` and `AppPackage/Tests/VolumeButtonClientTests/`.
  - Added platform-neutral public API in `AppPackage/Sources/VolumeButtonClient/VolumeButtonClient.swift` (`VolumeButtonEvent.volumeUp`/`.volumeDown`, `VolumeButtonClient`, `VolumeButtonClientKey`, `.noop`, `.unimplemented`) with zero UIKit/AppKit/AVFoundation/MediaPlayer imports.
  - Added `AppPackage/Sources/VolumeButtonClient/Platform/VolumeButtonClient+Live.swift` implementing the `#if os(iOS)` runtime-guarded hook (ARC-balanced `Unmanaged` `alloc` + `init`, `_stagePhase == 0` filtering, ~400 ms debounced volume restore via hidden non-accessible `MPVolumeView` slider nudge, `AVAudioSession.didBecomeInactiveNotification` / `resumptionRecommendationNotification` handling, idempotent teardown in `continuation.onTermination`, silent failure on missing symbols) and `#else public static let live: Self = .noop` for macOS and visionOS.
  - Added 4 unit tests in `AppPackage/Tests/VolumeButtonClientTests/VolumeButtonClientTests.swift`.
- **Task 3 (`Setting` persistence, 6-locale copy, and conditional toggle — `641992084`):**
  - Added optional `volumeButtonPagingPreference: Bool?` and `turnsPagesWithVolumeButtons: Bool` (default `false`, `schemaVersion` unchanged at `2`) to `AppPackage/Sources/AppModels/Persistent/Setting.swift`.
  - Merged `turn_pages_with_volume_buttons` and `turn_pages_with_volume_buttons_description` verbatim across all 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) into `AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings` (`D-16`).
  - Added `showsVolumeButtonPaging: Bool` to `ReadingSettingReducer.State` (resolved from `volumeButtonClient.isAvailable()` when `nil`) and added the headerless `Section` below `Appearance` in `ReadingSettingView.swift` (hidden whenever `showsVolumeButtonPaging` is `false`, `D-14`).
  - Added `VolumeButtonPagingPersistenceTests` (4 tests) and `ReadingSettingVolumeButtonTests` (4 hosted tests covering default-off visibility below `Appearance`, unavailable hiding, explicit override hiding, and AX5 393 pt non-zero layout).
- **Task 4 (`ReadingReducer` lifecycle gating & `ReadingView` wiring — `573d9a7be`):**
  - Added `isReaderPresented`, `isSceneActive`, `manualTurnCount`, computed `shouldObserveVolumeButtons`, actions (`onScenePhaseChanged`, `onVolumeButtonPressed`, `refreshVolumeButtonObservation`), and `@Dependency(\.volumeButtonClient)` to `ReadingReducer.swift`.
  - Added `ReadingCancelID.observeVolumeButtons`, composed `volumeButtonsReducer`, observed `\.shouldObserveVolumeButtons` across both `BindingReducer` and `mainReducer` in `ReadingReducer+Body.swift`, set `isReaderPresented` in `.onPresented` / `.onPerformDismiss`, and synchronously merged `.cancel(id: .observeVolumeButtons)` in `.onPerformDismiss`.
  - Added `ReadingReducer+VolumeButtons.swift` mapping `.volumeDown` -> `+1` and `.volumeUp` -> `-1` through `PageHandler().page(...)` + `.send(.turn(toPage:))` (silent no-op past boundaries, `showsPanel` unchanged, incrementing `manualTurnCount` to stop Auto-Play).
  - Updated `ReadingView.swift` to forward `scenePhase` via `.onChange(of: scenePhase, initial: true)` (avoiding the banned `.onAppear` modifier), forward `store.setting.turnsPagesWithVolumeButtons`, and set `autoPlayHandler.policy = .off` on `store.manualTurnCount` changes.
  - Added `AppPackage/Tests/ReadingFeatureTests/VolumeButtonPagingTests.swift` (`@Suite(.isolatedAppStorage)`).

## Automated Verification (iOS Simulator, Cross-Platform, Catalog & Lint)

All `xcodebuild` and lint runs were serialized via the local build lock using Xcode 27.3.0 and destination `EhPanda iPhone Air` (iOS 27.3).

- **Task 2 (`VolumeButtonClientTests`):** **4 passed, 0 failed**.
- **App storage isolation (`Scripts/lint/app_storage_isolation.py check`):** **0 breaks**.
- **String catalog check (`Scripts/catalog/check_catalogs.py`):** **0 problems** in 25 catalogs, 1164 keys.
- **Task 3 & regression tests:** `VolumeButtonClientTests` (4/4), `AppModelsTests/VolumeButtonPagingPersistenceTests` (4/4), `HostedViewTests/ReadingSettingVolumeButtonTests` (4/4), `HostedViewTests/ReadingSettingLandscapeWidthTests` (7/7), `SettingFeatureTests/SettingPresentationTests` (6 passed, 0 unexpected failures; 1 pre-existing expected failure on `pushingAccountLoadsCookies()`) -> **exit 0**.
- **Task 4 (`ReadingFeatureTests` & `VolumeButtonPagingTests`):**
  - Combined `FeatureTests` run across `VolumeButtonClientTests`, `VolumeButtonPagingPersistenceTests`, `ReadingFeatureTests`, and `ReadingSettingVolumeButtonTests` passed with 0 failures in all existing `ReadingFeatureTests` (213 passed, 6 failed strictly on missing `@Dependency(\.date)` in the new `VolumeButtonPagingTests`).
  - After stubbing `date` and `continuousClock` (and again after un-nesting `VolumeButtonProbe`), re-run passed: `VolumeButtonClientTests` (4/4), `VolumeButtonPagingPersistenceTests` (4/4), `ReadingFeatureTests/VolumeButtonPagingTests` (9/9 parameterized executions across 6 test functions), `HostedViewTests/ReadingSettingVolumeButtonTests` (4/4) -> **exit 0**.
- **Reader list position (`VisualSnapshotTests/ReaderListPositionTests`, `-testPlan VisualTests`):** **19 passed, 0 failed**.
- **Cross-platform builds (`Scripts/lint/platform_build_check.py`):**
  - macOS (`AppFeature` + `EhPanda` + `public_api_check` + `bundle_keys`): **exit 0** (0 warnings/errors, 0 AppKit public API leaks, Info.plist keys valid).
  - visionOS (`AppFeature` + `EhPanda` + `public_api_check` + `bundle_keys`): **exit 0** (0 warnings/errors, 0 UIKit public API leaks, Info.plist keys valid).
  - *(Note: the subsequent `31fb6709f` edit is strictly inside `#if os(iOS)`, and the only post-build change in `573d9a7be` was un-nesting a test helper in `VolumeButtonPagingTests.swift`.)*
- **Full lint gate (`Scripts/lint/lint_check.py`):** **exit 0** (0 compiler warnings/errors, 0 SwiftLint violations across every module, 0 app-storage isolation breaks, 0 UIKit public API leaks, all 7 test plans built, Info.plist keys valid).
- **Line counts & suppressions:** Every new file is under 500 lines (`VolumeButtonClient.swift`: 61, `VolumeButtonClient+Live.swift`: 447, `ReadingReducer+VolumeButtons.swift`: 52, `VolumeButtonClientTests.swift`: 50, `VolumeButtonPagingPersistenceTests.swift`: 40, `ReadingSettingVolumeButtonTests.swift`: 123, `VolumeButtonPagingTests.swift`: 305); `ReadingView.swift` is 772 lines (below `.swiftlint.yml`'s 1000 limit); zero `swiftlint:disable`, `@unchecked Sendable`, or `@preconcurrency` added.
- **Not run:** `Scripts/visual/snapshot_advisory.py` (deferred to phase verification); AltStore PAL notarization check (not part of Phase 23, `D-15`).

## Task 5 — Physical Test iPhone Verification via Device MCP (2026-12-18 UTC)

Automated checks were run on the **physical test iPhone** (iPhone 11, iOS 27.3) using **Device MCP** (`device-mcp-cli`, not `devicectl` / `XCUITest`) on build `573d9a7be`.

### Passed (Automated via Device MCP)

- **1. Default OFF (`READER-12`):** `"Turn Pages with Volume Buttons"` toggle confirmed OFF by default in Reading Settings with its footer text. Pressing volume down in the reader showed the normal system volume HUD and remained on page `1 / 22`.
- **2. Paging & controls (`READER-12`):**
  - Vertical: `volume_down` -> next (`1 -> 2 -> 3`), `volume_up` -> previous (`3 -> 2`).
  - Right to Left: `volume_down` -> next (`5 -> 6`), `volume_up` -> previous (`6 -> 5`).
  - Left to Right: `volume_down` -> next (`5 -> 6`), `volume_up` -> previous (`6 -> 5`).
  - Single page turn per press (no double-turn).
  - Bounds no-op: `volume_up` at `1 / 22` stayed `1 / 22`; `volume_down` at `22 / 22` stayed `22 / 22`.
  - Control panel visibility unchanged on volume presses (remained hidden when hidden; remained visible when visible).
  - Auto-Play (1 s): pressing `volume_down` cancelled Auto-Play immediately with no double advance (`5 / 22` held at `+1.0 s` and `+3.5 s`).
  - *(Note: landscape dual-page spread stepping was verified in `VolumeButtonPagingTests/dualPageLandscapeStepsBySpreadAndRespectsBoundaries()`, not separately exercised in landscape on the physical test iPhone.)*
- **3. HUD suppression & volume restoration (`READER-13`):** Screenshot captured immediately after pressing `volume_down` in the active reader confirmed zero system volume HUD overlay. Volume restore verified with zero drift (`delta = 0.0000` at 0% and 25% baselines); device volume restored to 0% after testing.
- **6a. Sheet suppression (`READER-13`):** With Reading Settings sheet open over the reader and the toggle ON, `volume_down` showed the normal system HUD and did not turn the page (`1 / 22` after dismissing).
- **7a. App switch / Home Screen (`READER-13`):** Switching to Home Screen and pressing volume up/down did not turn pages (`3 / 22` on return); returning to the reader immediately resumed paging (`3 -> 4 / 22`).
- **8. Reader close restoration (`READER-13`):** Closing the reader immediately restored the normal system volume HUD on the gallery detail screen.

### Remaining Checkpoint Items (Pending Owner Hands-On Verification)

The following 6 physical-only items were **not** tested via Device MCP and remain pending owner hands-on verification (proceeding to Phase 23 verification per owner instruction):

- **4. Silent switch (`READER-13`):** Hardware ringer/silent switch ON/OFF; confirm consistent paging and volume restoration.
- **5. Wired and Bluetooth headphones (`READER-13`):** Device volume buttons and headphone volume buttons; confirm paging works cleanly, media playback is unbroken, and volume restores.
- **6b. Simultaneous slider-hold scrub + volume press / Share sheet (`READER-13`):** Confirm volume buttons control normal system volume while holding/scrubbing the page slider (and with the Share sheet open), resuming paging once released/dismissed.
- **7b. Lock screen & incoming call / timer interruption (`READER-13`):** Lock screen and incoming call or timer alarm audio interruption; confirm immediate restoration to system volume and clean resume afterward.
- **9. VoiceOver on (`READER-13`):** Confirm VoiceOver speech/navigation stays functional and volume buttons turn pages without breaking VoiceOver.
- **10. Sustained read / battery (`READER-13`):** ~10–15 minute reading session with periodic volume turns and idle pauses; confirm no runaway CPU loop, stuck audio session, or abnormal battery drain.

## Deviations

1. **`VolumeButtonEvent` case names (`volumeUp` / `volumeDown`):** Renamed from `up` / `down` to satisfy SwiftLint's `identifier_name` rule (minimum 3 characters) without adding `// swiftlint:disable`.
2. **`VolumeButtonClientKey.testValue`:** Defaulted `isAvailable` to `{ false }` while keeping `events` unimplemented so unrelated tests constructing `ReadingSettingReducer.State()` pass without editing out-of-scope test targets.
3. **iOS 27 `AVAudioSession` notifications:** Replaced deprecated `AVAudioSession.interruptionNotification` / `InterruptionType` with `AVAudioSession.didBecomeInactiveNotification` and `AVAudioSession.resumptionRecommendationNotification` to satisfy `lint_check.py`.
4. **Additional `.swiftlint.yml` in `AppPackage/Tests/VolumeButtonClientTests/`:** Required by `lint_check.py` for every directory under `AppPackage/Tests/`.
5. **Full-app `platform_build_check.py` run:** Running `--scheme VolumeButtonClient` or `--scheme ReadingSettingFeature` alone on an unpopulated derived data directory compiled with 0 warnings/errors, but `public_api_check.py` checks all 51 shared modules in derived data; ran the full default `platform_build_check.py` (`AppFeature` + `EhPanda`) for both macOS and visionOS so every shared module and `bundle_keys` passed with exit 0.
6. **Tool invocation details:** Invoked Python 3.15 from Homebrew for `check_catalogs.py` because `/usr/bin/python3` is 3.9 and lacks `Counter <= Counter` (Python 3.10+); ran `VisualSnapshotTests/ReaderListPositionTests` under `-testPlan VisualTests` (the plan named the target instead of `VisualTests.xctestplan`); used `.onChange(of: scenePhase, initial: true)` in `ReadingView` instead of `.onAppear` to comply with `lifecycle_modifiers`.
