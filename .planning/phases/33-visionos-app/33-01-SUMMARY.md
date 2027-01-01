---
phase: 33-visionos-app
plan: "01"
subsystem: app-shell
tags: [visionos, routing, windowing, navigation-split-view, settings, library]
requires: []
provides:
  - "visionOS 1280x720 WindowGroup sizing and external URL matching"
  - "Push-only gallery detail routing and active-tab deep-link routing on visionOS"
  - "Inline Settings tab with 320 pt NavigationSplitView and modal LoginView VisionSheet"
  - "Persistent Library NavigationSplitView sidebar on visionOS"
  - "visionOS 27.3 SDK verification of DeclaredAgeRange and WebKit sign-in views"
affects:
  - "33-02"
  - "33-03"
  - "33-04"
  - "33-05"
  - "33-09"
tech-stack:
  added: []
  patterns:
    - "Injected pushesGalleryDeepLinks flag on PresentationReducer.State separating gallery push routing from Mac-window error/greeting routing"
    - "Injected usesSplitViewSettings and presentsLoginAsSheet flags on SettingReducer.State separating visionOS split-view sheet login from macOS login window"
    - "Active-tab stack deep-link push routing for Home, Library (Favorites/Downloads), Search, and Settings"
key-files:
  created:
    - "AppPackage/Tests/AppFeatureTests/VisionRoutingTests.swift"
    - "AppPackage/Tests/SettingFeatureTests/VisionSettingSplitViewTests.swift"
  modified:
    - "App/EhPandaApp.swift"
    - "AppPackage/Sources/AppFeature/DataFlow/WindowSizeClasses.swift"
    - "AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift"
    - "AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift"
    - "AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift"
    - "AppPackage/Sources/AppFeature/View/Library/LibraryReducer.swift"
    - "AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift"
    - "AppPackage/Sources/SettingFeature/SettingView.swift"
    - "AppPackage/Sources/SettingFeature/SettingReducer.swift"
    - "AppPackage/Sources/SettingFeature/SettingReducer+Body.swift"
    - "AppPackage/Tests/AppFeatureTests/TabBarSettingPresentationTests.swift"
decisions:
  - "Kept AgeAssuranceClient+Live.swift isVisionOS: true bypass unchanged after confirming DeclaredAgeRange.framework is absent from XROS27.3.sdk."
  - "Preserved backward compatibility for existing tests passing usesMacWindowRouting: false by deriving pushesGalleryDeepLinks, usesSplitViewSettings, and presentsLoginAsSheet from usesMacWindowRouting when explicitly supplied."
  - "Scoped TabBarSettingPresentationTests to #if os(iOS) because visionOS keeps Settings inline like macOS; visionOS inline Settings routing is tested in VisionRoutingTests."
metrics:
  completed: "2027-01-01"
---

# Phase 33 Plan 01: visionOS App Shell Summary

## One-Liner

Configured the visionOS `1280 x 720` `WindowGroup`, push-only gallery detail and active-tab deep-link routing, permanent `Library` sidebar, and `320 pt` `NavigationSplitView` Settings root with modal `LoginView` sheet.

## Changes Made

### Task 1: Scene, Routing, Library Sidebar, and Subtitles
- **`App/EhPandaApp.swift`**: Added `#elseif os(visionOS)` `WindowGroup` with `.defaultSize(width: 1280, height: 720)` and `.handlesExternalEvents(matching: ["*"])`.
- **`AppPackage/Sources/AppFeature/DataFlow/WindowSizeClasses.swift`**: Updated `presentsModally` to return `false` on `#if os(macOS) || os(visionOS)`.
- **`AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift`**: Added injectable `pushesGalleryDeepLinks` (default `true` on `#if os(macOS) || os(visionOS)`, `false` on iOS/iPadOS; inherits `usesMacWindowRouting` if explicitly provided). Used `pushesGalleryDeepLinks` for `presentGalleryDetail` and `handleGalleryLink` while keeping `usesMacWindowRouting` `false` on visionOS so `errorInfo` and `newDawn` remain `.sheet` modals.
- **`AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift`**:
  - Updated `opensSettingAsSheet` to return `false` on `#if os(macOS) || os(visionOS)`.
  - Updated `pushDeepLinkGallery` so when `pushesGalleryDeepLinks && !usesMacWindowRouting`, deep-linked galleries push onto the active tab's stack (`homeState.path`, `favoritesState.path` / `downloadsState.path` from `libraryState.selection`, `searchRootState.path`, or `settingState.path`) while preserving existing macOS `macSidebarItem` routing unchanged.
  - Updated `openAccountOrLoginEffect` on `#if os(visionOS)` to dispatch `.setting(.selectMacScreen(.account))` instead of `.setting(.settingRowTapped(.account))` so Account is not pushed on top of itself.
- **`AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift`**: Updated `openGalleryDetail` to push directly on `#if os(macOS) || os(visionOS)`.
- **`AppPackage/Sources/AppFeature/View/Library/LibraryReducer.swift`**: Updated `State.usesSidebar` to always return `true` under `#if os(visionOS)`.
- **`AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift`**: Removed the `#if !os(visionOS)` guard around `.navigationSubtitle(...)` after verifying `navigationSubtitle` availability in `XROS27.3.sdk`.

### Task 2: visionOS Settings Split View, Modal Login, and SDK Audits
- **`AppPackage/Sources/SettingFeature/SettingView.swift`**:
  - Added `#elseif os(visionOS)` `visionBody` with `NavigationSplitView` (`320 pt` sidebar column, `.cellRowHover(.sidebarSelection)`, `.navigationTitle(.RLocalizable.setting)`), `.formStyle(.grouped)` detail `NavigationStack`, and `.sheet(item: $store.scope(\.standaloneLogin, action: \.standaloneLogin))` presenting `LoginView` inside a `NavigationStack` with a leading `Button(role: .close)` and `640 x 640` ideal size.
  - Extracted shared `#if os(macOS) || os(visionOS)` `splitRootDestination(for:)` keeping `.navigationSubtitle(Text(verbatim: ""))` on `#if os(macOS)` only, and scoped iOS-only `SettingRow` / `iosBody` helpers to `#if os(iOS)`.
- **`AppPackage/Sources/SettingFeature/SettingReducer.swift`**: Added injectable `usesSplitViewSettings` (`true` on macOS/visionOS) and `presentsLoginAsSheet` (`true` on visionOS) alongside `usesMacWindowRouting`.
- **`AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`**:
  - Updated `handlePushLogin` to present `standaloneLogin` without emitting `.delegate(.openLoginWindow)` or incrementing `macLoginWindowRequestID` when `presentsLoginAsSheet` is `true`.
  - Guarded `.delegate(.dismissLoginWindow)` on `.standaloneLogin(.dismiss)` with `state.usesMacWindowRouting`.
  - Made `syncAppIconType` return `.none` under `#if os(visionOS)`.
  - Switched `loadUserSettingsDone` split-screen initialization to `state.usesSplitViewSettings`.

### Task 3: Unit Tests
- **`AppPackage/Tests/AppFeatureTests/VisionRoutingTests.swift`**: Added parallel `@Suite(.isolatedAppStorage)` tests covering `PresentationReducer` modal vs deep-link push behavior, `AppReducer` deep-link routing across `.home`, `.library` (`.favorites`, `.downloads`, `nil`), `.search`, and `.setting`, plus `#if os(visionOS)` assertions for `WindowSizeClasses.presentsModally`, inline Settings, `openAccountOrLoginEffect`, and `LibraryReducer.State.usesSidebar`.
- **`AppPackage/Tests/AppFeatureTests/TabBarSettingPresentationTests.swift`**: Scoped the iPadOS modal-Settings test suite to `#if os(iOS)`.
- **`AppPackage/Tests/AppFeatureTests/PresentationReducerTests.swift`**: Verified all 12 existing cases preserve modal expectations via `usesMacWindowRouting: false` (no changes needed).
- **`AppPackage/Tests/SettingFeatureTests/VisionSettingSplitViewTests.swift`**: Added parallel `@Suite(.isolatedAppStorage)` tests covering `standaloneLogin` modal presentation/dismissal/sign-in cascade, `selectMacScreen` initialization and path clearing, `loadUserSettingsDone` split-screen initialization, and `#if os(visionOS)` defaults + `syncAppIconType` no-op.

## SDK & Runtime Audit Findings

### `DeclaredAgeRange` on visionOS 27 (`AgeAssuranceClient+Live.swift`)
- Inspected the installed Xcode 27.3 visionOS SDK (`xcrun --sdk xros --show-sdk-path` -> `XROS27.3.sdk`).
- `DeclaredAgeRange.framework` is **not present** in `XROS27.3.sdk` (`System/Library/Frameworks/DeclaredAgeRange.framework` does not exist and no `*DeclaredAgeRange*` / `*AgeRange*` framework or `.tbd` exists under `System/Library`), whereas `iPhoneOS27.3.sdk` ships `DeclaredAgeRange.framework`.
- Conclusion: `AgeAssuranceClient+Live.swift`'s `#if os(visionOS)` `isVisionOS: true` skip is required on visionOS 27.3; kept behavior unchanged.

### `WebView.swift`, `ChallengeWebView.swift`, and `VISION-04` Sign-In Follow-ups
- Inspected `UIScrollView.h` and `WebKit` headers in `XROS27.3.sdk`: `UIScrollView.topEdgeEffect` (`API_AVAILABLE(ios(26.0), tvos(26.0), visionos(26.0))`) and `WKWebsiteDataStore.nonPersistentDataStore` are supported on visionOS 27. Left `WebView.swift` and `ChallengeWebView.swift` unchanged.
- **Runtime verification note (`VISION-04`):** Both credential POST + ephemeral Cloudflare `ChallengeWebView` and `WebView` (`webLogin`) require live runtime verification on visionOS Simulator / Apple Vision Pro. Note that in `LoginView.swift` (outside `33-01` file ownership), `.sheet(item: $store.destination.webView, ...)` on `#else` currently renders `WebView` without a `NavigationStack` / toolbar Close button; verify Escape/dismissal ergonomics during `VISION-04` UI verification.

## Verification Results

- **Strict SwiftLint (`0.65.1`)**: Passed with `0 violations, 0 serious` across all 13 touched Swift files (`EhPandaApp.swift`, `WindowSizeClasses.swift`, `TabBarReducer.swift`, `PresentationReducer.swift`, `AppReducer.swift`, `LibraryReducer.swift`, `LibraryNavigationTitle.swift`, `SettingView.swift`, `SettingReducer.swift`, `SettingReducer+Body.swift`, `VisionRoutingTests.swift`, `TabBarSettingPresentationTests.swift`, `VisionSettingSplitViewTests.swift`).
- **`Scripts/lint/fast_check.sh`**: Passed (exit 0) across dependency allowlist, pins, test plans, string catalogs, all Python script test suites (`43`, `202`, `52`, `115`, `483`, `608` tests), cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint.
- **`python3 Scripts/lint/app_storage_isolation.py check`**: Passed (`0 break(s) of the app-storage isolation rule.`).
- **Xcode builds / tests (`platform_build_check.py`, `FeatureTests-visionOS`)**: Not run locally per quiet-Mac policy (`xcodebuild` / `swift build` prohibited on this host); deferred to CI / authorized build host.

## Deviations & Working Tree State

- No git commit or push was performed so changes remain clean in the working tree for coordinator verification and signing alongside sibling plan `33-02`.
