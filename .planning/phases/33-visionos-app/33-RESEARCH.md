# Phase 33: visionOS App - Technical Research

**Researched:** 2027-01-01
**Branch:** `feat/phase-33-visionos`
**Scope:** Native visionOS 27 app (`VISION-01` through `VISION-09`) built from the single multiplatform `EhPanda` target, matching the approved Vision Pro v3 design (`33-UI-SPEC.md`, `.pen` Updated `2027-01-01`).
**Baseline Check:** `fast_check.sh --no-tests` passes on this worktree; `Build visionOS` in `.github/workflows/platforms.yml` compiles `AppFeature` and `EhPanda` for `generic/platform=visionOS Simulator` cleanly under Xcode 27.3.

---

## 1. Current Baseline vs. Full Native visionOS App

Phase 21 (`PLAT-01`..`PLAT-03`) opened `AppPackage/Package.swift` (`.visionOS(.v27)`) and `EhPanda.xcodeproj` (`SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx xros xrsimulator"`, `TARGETED_DEVICE_FAMILY = "1,2,7"`, `XROS_DEPLOYMENT_TARGET = 27.0`) so that the app compiles on visionOS without UIKit leaks. However, almost every runtime UI branch currently treats visionOS as `#else` (the iOS/iPadOS code path) rather than `#if os(visionOS)` or `#if os(macOS) || os(visionOS)`, leaving major behavioral, layout, and distribution gaps.

### 1.1 Codebase Gap Audit Summary

| Area | Current Behavior on visionOS (`#else` / `#if canImport(UIKit)`) | Required Native visionOS Behavior (`VISION-01`..`09` + Design) | Primary Files |
| --- | --- | --- | --- |
| **Window Scene & Sizing** | Plain `WindowGroup { RootView(...) }` with no default size | `1280 x 720` default window (`VisionWindow`); onboarding locked/sized cleanly | `App/EhPandaApp.swift` |
| **First Launch Onboarding** | Single-column iOS `FirstLaunchPage` (`#else`) | Two-column Setup Assistant layout on visionOS glass (`320 pt` rail, `960 pt` content, `84 pt` bottom bar) + optically centered `AgeRestrictedView` with visionOS footnote | `AppFeature/FirstLaunch/FirstLaunchGateView.swift`, `AgeWallView.swift`, `AnalyticsChoiceView.swift`, `AgeRestrictedView.swift`, `MacFirstLaunchSidebar.swift` |
| **Declared Age Range** | `AgeAssuranceClient+Live.swift` skips on `os(visionOS)` (`isVisionOS: true`) | Verify visionOS 27 `DeclaredAgeRange` availability vs intentional bypass; ensure `AgeRestrictedView` uses visionOS closing copy if restricted | `AgeAssuranceClient/Platform/AgeAssuranceClient+Live.swift`, `AppFeature/FirstLaunch/AgeRestrictedView.swift` |
| **Gallery Detail Routing** | `WindowSizeClasses.presentsModally` returns `true` for regular x regular, opening modal `GallerySheetView` | Push `GalleryDetail` onto active tab's `NavigationStack` (same push routing as macOS, never a modal sheet) | `AppFeature/DataFlow/WindowSizeClasses.swift`, `AppFeature/DataFlow/AppReducer.swift`, `AppFeature/DataFlow/PresentationReducer.swift`, `AppFeature/View/TabBar/TabBarView.swift` |
| **Settings Presentation & Split View** | `TabBarReducer` + `AppReducer.opensSettingAsSheet` opens Settings as a modal sheet; `SettingView` renders `iosBody` (big icon cards) | Settings stays inline as the 4th tab in the leading `TabBar` ornament and renders `NavigationSplitView` (`320 pt` sidebar + grouped `Form` detail column) | `AppFeature/DataFlow/AppReducer.swift`, `AppFeature/View/TabBar/TabBarView.swift`, `SettingFeature/SettingView.swift` |
| **Library Split View** | `WindowDeviceObservation` reports `.other` (because idiom is `.vision`, not `.pad`), flipping `LibraryReducer.usesSidebar` to `false` (collapses to iPhone `LibraryTitleMenu`) | `LibraryReducer.usesSidebar` must stay `true` on visionOS (`NavigationSplitView` with `320 pt` sidebar) | `AppFeature/View/Library/LibraryReducer.swift`, `AppComponents/WindowDevice.swift`, `AppComponents/Platform/WindowDeviceObservation.swift` |
| **Gallery Detail Layout & Inspector** | Uses iOS stacked `HeaderSection` + `DescriptionSection` + `ActionSection` + `CommentsSection`; `defaultUsesTrailingInspector` is `false`; `.inspector(isPresented:)` is `#if os(macOS)` only | Direction A (`Ambient Hero Header` + 5-button glass pill rail + 2-column inset `TagsSection` + 6-column `PreviewsSection` + trailing 4-tab `GalleryInspectorView` via `.inspector(isPresented:)`, `Option-Command-I`, `ShareLink` + `sidebar.trailing` toolbar), strictly scoped to Gallery Detail | `GalleryFeature/GalleryView.swift`, `GalleryView+MacHeroHeader.swift`, `GalleryView+Navigation.swift`, `GalleryView+PreviewsSection.swift`, `GalleryView+Subviews.swift`, `GalleryInspector.swift`, `GalleryReducer.swift` |
| **Archives Symbols & Glass** | `ArchivesView` uses `iosArchiveBody` and `.gCircleFill` / `.cCircleFill` (`g.circle.fill` / `c.circle.fill`) | Use non-fill outline `g.circle` / `c.circle` symbols (`.gCircle` / `.cCircle`) and visionOS glass platter / inspector-tab layout | `GalleryFeature/Archives/ArchivesView.swift` |
| **Browse / List Grids** | `GalleryList` and `DownloadsView` honor `displayMode` (default `.row`); `GalleryLayoutPicker` is visible; cell minimum is `180 pt` (`12 pt` spacing) | Force `.grid` on all browse, list, and sidebar pages (`#if os(macOS) || os(visionOS)`), hide `GalleryLayoutPicker`, use `192 pt` `GalleryThumbnailCell` sizing (`16 x 24` grid spacing; 6 cols full / 4 cols beside sidebar), no inspector toggle, no `Select` multi-select | `GalleryListComponents/GalleryList.swift`, `GalleryLayoutPicker.swift`, `GalleryGridLayout.swift`, `DownloadsFeature/DownloadsView.swift`, `GalleryFeature/GallerySearch/GallerySearchView.swift` |
| **Reader Presentation & Chrome** | Uses `iosReaderBody`: `ControlPanel` overlay, `CloseSwipeGesture`, `SwipeCloseBubbleView`, Live Text `translate` button, overflow menu (`AutoPlay`/`Reload`/`Retry`) | Replace `ControlPanel` with bottom `.ornament(...)` (`VisionReaderOrnament`); omit `CloseSwipeGesture` + `SwipeCloseBubbleView`; hide Live Text `translate` (`VISION-06`); top bar shows `Close`, centered title/page range, `Dual-Page Mode`, and `Reading Settings` | `ReadingFeature/ReadingView.swift`, `ReadingView+Gestures.swift`, `Support/ReadingToolbar.swift`, `Support/ControlPanel.swift` |
| **Reader Hardware Keyboard** | `ReadingView+MacKeyboard.swift` is `#if os(macOS)` only | Support arrow keys (RTL-aware), `Up`/`Down`/`PageUp`/`PageDown`, `Space`/`Shift-Space`, `Tab`, `Escape` on visionOS | `ReadingFeature/ReadingView.swift`, `ReadingView+MacKeyboard.swift` |
| **Settings Exclusions (`VISION-06`)** | `AppearanceSettingView` shows `Theme`, `App Icon`, `Privacy Mask`; `DownloadSettingView` shows `Allow Cellular Downloads`; `ReadingSettingView` shows `Automatic Layout`; `LaboratorySettingView` checks `isiOSAppOnVision` (false on native visionOS!) | Hide `Theme`, `App Icon`, `Privacy Mask`, `Allow Cellular Downloads`, and `Automatic Layout` on `#if os(visionOS)`; fix `LaboratoryOptionRow.isVision` to `#if os(visionOS)`; add foreground-only downloads footer; keep `About` `Version` subtitle cleanly | `SettingFeature/AppearanceSetting/AppearanceSettingView.swift`, `Components/DownloadSettingView.swift`, `Components/LaboratorySettingView.swift`, `Components/AboutView.swift`, `ReadingSettingFeature/ReadingSettingView.swift`, `SettingFeature/AppActivityLogs/AppActivityLogsView.swift` |
| **AppTools Glass & Toolbar** | `View+PlatformGlass.swift` uses `.background(.regularMaterial, in: ...)` and `.bordered`; `LibraryNavigationTitle` omits `.navigationSubtitle` on visionOS | Keep `.glassBackgroundEffect()` for ornaments/floating trays; audit `.navigationSubtitle` availability on visionOS 27; audit `ShareLink` vs `ActivityView` (`UIActivityViewController` on visionOS) | `AppTools/View+PlatformGlass.swift`, `AppTools/View+PlatformToolbar.swift`, `AppComponents/LibraryNavigationTitle.swift`, `GalleryFeature/GalleryView.swift`, `ReadingFeature/ReadingView.swift` |
| **CI, Test Plans & Release (`VISION-07`..`09`)** | `platforms.yml` only builds visionOS (runs no tests); `deploy.yml` only archives `iOS`; `altstore-add-version.jq` hardcodes `.apps[0]`; `thin-payload.sh` hardcodes `-sdk iphoneos` | Add `FeatureTests-visionOS.xctestplan` + `UITests-visionOS.xctestplan` + `EhPanda-visionOS.xcscheme`; run unit tests in `platforms.yml`; archive unsigned visionOS `.ipa` in `deploy.yml` with distinct bundle ID (`app.ehpanda.visionos`), thin with `-sdk xros`, package & add second entry in `AltStore.json` (and `SideStore.json` if applicable) | `.github/workflows/platforms.yml`, `.github/workflows/deploy.yml`, `actions-tool/altstore-add-version.jq`, `actions-tool/thin-payload.sh`, `actions-tool/package-channel.sh`, `AltStore.json`, `SideStore.json`, `Config/`, `EhPanda.xcodeproj` |

---

## 2. visionOS 27 SDK & Xcode Target / Scheme Architecture

### 2.1 Multiplatform Target & Info.plist Audit
- `EhPanda.xcodeproj/project.pbxproj` already configures the `EhPanda` app target as multiplatform:
  - `SDKROOT = auto`
  - `SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx xros xrsimulator"`
  - `TARGETED_DEVICE_FAMILY = "1,2,7"` (`1` = iPhone, `2` = iPad, `7` = Apple Vision)
  - `XROS_DEPLOYMENT_TARGET = 27.0`
- `ShareExtension` remains iOS-only (`SDKROOT = iphoneos`, `IPHONEOS_DEPLOYMENT_TARGET = 27.0`) and is not embedded in visionOS builds (`VISION-01` / Phase 21).
- `App/Info.plist` is shared by iOS and visionOS, and `Scripts/lint/bundle_keys.py` verifies that the built visionOS app contains `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `UIBackgroundModes`, and `NSPhotoLibraryAddUsageDescription` matching `App/Info.plist`, and no `Info-macOS.plist`.
  - **Bundle ID for `VISION-09`:** `Config/Signing.xcconfig` constructs `PRODUCT_BUNDLE_IDENTIFIER = "app.ehpanda$(BUNDLE_ID_SUFFIX)"`. In `deploy.yml`, the visionOS archive needs its own bundle identifier (e.g., `app.ehpanda.visionos` or `PRODUCT_BUNDLE_IDENTIFIER=app.ehpanda.visionos` / `Config/Vision.xcconfig`) because an AltStore/SideStore source holds at most one app per `bundleIdentifier`.
  - Note: Check `DistributionChannel.swift` if a dedicated visionOS channel stamp (or existing `github` / `altstore` / `sidestore` plus platform/channel policy) is desired; `package-channel.sh` enforces the closed list in `DistributionChannel`. Also check `NSPhotoLibraryAddUsageDescription` on visionOS (used when saving images from `ReadingView`'s page context menu `Save` / `Save Original` via `ImageSaver+UIKit.swift` / `PHPhotoLibrary`).

### 2.2 Window Scene & Sizing (`App/EhPandaApp.swift`)
- Currently, `#else` (iOS + visionOS) mounts:
  ```swift
  WindowGroup {
      RootView(launch: appDelegate.launch)
  }
  ```
- On visionOS, add `#if os(visionOS)`:
  - Apply `.defaultSize(width: 1280, height: 720)` to `WindowGroup` so the initial spatial window opens at the designed `1280 x 720` `VisionWindow` dimensions (`02-home.md#home-vision`, `kit-mapping.md#visionos`).
  - Handle external URLs (`ehpanda://` and supported gallery URLs) in the existing window via `.handlesExternalEvents(matching: ["*"])` (already handled by `RootView` / `TabBarView` `.onOpenURL`).
  - During First Launch (`FirstLaunchGateView`), closing the window quits or resets cleanly; `FirstLaunchGateView` renders with no tab bar ornament and no navigation bar.

### 2.3 Schemes & Test Plans (`VISION-07`)
- Current schemes in `EhPanda.xcodeproj/xcshareddata/xcschemes/`: `EhPanda.xcscheme` (iOS/multiplatform) and `EhPanda-macOS.xcscheme` (macOS unit + UI test plans).
- Add:
  1. `AppPackage/Tests/FeatureTests-visionOS.xctestplan` (mirroring `FeatureTests-macOS.xctestplan`, keeping `parallelizable: true` on every target as required by `Scripts/lint/check_repo.py`, with `EHPANDA_UITEST_STUB_NETWORK = 1`; exclude `LiveCheckTests` and `VisualSnapshotTests` / `HostedViewTests` if iOS-only). Note: verify `VolumeButtonClientTests`, `LiveTextTranslationTests`, and `AgeAssuranceClientTests` run cleanly on visionOS Simulator.
  2. `UITests-visionOS.xctestplan` + `EhPandaVisionUITests` target (or shared UI test target configured with `SDKROOT = auto` / `xros xrsimulator`, `"parallelizable": true` in test plan) covering: First Launch gate, Tab Bar ornament navigation, Search / Browse grid, Gallery Detail push + 4-tab `VisionGalleryInspector`, and Reader presentation + `VisionReaderOrnament` + `Close` / `Escape`.
  3. `EhPanda-visionOS.xcscheme` referencing `FeatureTests-visionOS.xctestplan` (default) and `UITests-visionOS.xctestplan`, keeping `EhPanda.xcscheme` untouched so iOS/iPadOS gates (`PLAT-01`) remain unchanged.

---

## 3. AppTools Platform Boundary & visionOS 27 SwiftUI APIs

### 3.1 `AppTools` Wrappers Audit
- **`InteractiveHover.swift`:** Already compiles `#if !os(macOS)` using `.contentShape(.hoverEffect, shape).hoverEffect(effect.hoverEffect).hoverEffectDisabled(!isEnabled)` and `cellRowHover` / `interactiveIconHover` / `SwitchTrackHoverShape` / `SliderHoverShape`. Therefore visionOS automatically receives live eye-gaze and indirect-pointer highlights and lifts on every control that uses these helpers. Audit `GalleryDetail` Direction A buttons, `TagsSection` chips, `ArchivesView` rows, `GalleryInspectorView` tabs, and `FirstLaunch` cards to ensure every interactive element carries `interactiveHover` or `cellRowHover`.
- **`View+PlatformGlass.swift`:** Currently `#if os(visionOS)` maps `platformGlassEffect` to `.background(.regularMaterial, in: shape)` and `platformGlassButtonStyle` / `platformGlassProminentButtonStyle` to `.bordered` / `.borderedProminent`. Inside a `VisionWindow` (which itself is glass), `.regularMaterial` or `.thinMaterial` cards (`bg-grouped-secondary` / `system-gray5`) and native `.bordered` / `.borderedProminent` capsule buttons match visionOS 27 conventions, while floating ornaments (like `VisionReaderOrnament`) should use `.glassBackgroundEffect()` (or native `.ornament(...)` which supplies system glass automatically). Note: `MacGalleryAmbientWash` uses `.backgroundExtensionEffect(isEnabled:)`: verify availability on visionOS 27 SDK or gate `#if os(macOS)` vs `os(visionOS)` glass wash carefully.
- **`View+PlatformToolbar.swift`:**
  - `.platformTopBarLeading` -> `.topBarLeading`, `.platformTopBarTrailing` -> `.topBarTrailing`, `.platformBottomBar` -> `.bottomBar`.
  - `.platformHighVisibilityPriority()` and `.platformSharedBackgroundHidden()` are no-ops on `#if os(visionOS)`.
  - `.platformDrawer` / `.platformDrawerAlwaysVisible` map to `.navigationBarDrawer` / `.navigationBarDrawer(displayMode: .always)`.
- **`View+PlatformScrollEdge.swift`:** `platformScrollEdgeEffect` and `platformScrollEdgeEffectHidden` are no-ops on `#if os(visionOS)`.
- **`AppComponents/LibraryNavigationTitle.swift`:** Currently wraps `.navigationSubtitle(...)` in `#if !os(visionOS)`. Since `ToplistsView` and `SearchView` show period/search subtitles on visionOS (`06-toplists.md`, `11-search.md`), verify `.navigationSubtitle` availability in Xcode 27.3 visionOS SDK (the grep in `HomeFeature`/`SearchFeature` showed `ToplistsView` and `SearchView` already compiled with `.navigationSubtitle` on `os(macOS)` while `#else` used `toplistsTitle` on iOS; `SettingView.swift` and `PreviewsView.swift` also call `.navigationSubtitle` (note: `PreviewsView.swift:105` calls `.navigationSubtitle` without `#if !os(visionOS)` and passed `Build visionOS`! So `.navigationSubtitle` IS available on visionOS 27!).

### 3.2 `AppTools` / `Client` Seams Already Ready on visionOS
- **`HapticsClient` (`HapticsClient/Platform/HapticsClient+Live.swift`):** Uses `.noop` on visionOS (`VISION-06`).
- **`BackgroundProcessingClient` (`ContinuedTaskScheduling+BackgroundTasks.swift`):** `register` returns `false` on visionOS, so downloads take the foreground-only path with no `BGContinuedProcessingTask` card (`VISION-05`).
- **`VolumeButtonClient`:** `.noop` / `isAvailable: { false }` on visionOS (`VISION-06`).
- **`LiveTextTranslation`:** Entirely compiled out on `#if os(visionOS)` (`VISION-06`).
- **`DeviceClient`:** Reports `.vision` for `deviceType`, `nil` for `interfaceOrientation`.
- **`AirFeedback/DiagnosticDetails.swift`:** Already detects `#elseif os(visionOS) return "visionOS"` and `hw.machine` (`Apple Vision Pro`).
- **`SettingFeature/Platform/WebView.swift` & `ChallengeWebView.swift`:** Both compile under `#if canImport(UIKit)` on visionOS with `WKWebView` (`WKWebsiteDataStore.nonPersistent()` for `ChallengeWebView` and `SessionWebView`), enabling `VISION-04` sign-in and Cloudflare verification. (Audit `webview.scrollView.topEdgeEffect.style = .soft` or guard if needed on runtime; it compiled in `Build visionOS`.)

---

## 4. Screen-by-Screen Architectural Implementation Notes

### 4.1 First Launch Setup Assistant (`FirstLaunchGateView`, `AgeWallView`, `AnalyticsChoiceView`, `AgeRestrictedView`)
- **Current gap:** `FirstLaunchGateView`, `AgeWallView`, and `AnalyticsChoiceView` gate their two-column Setup Assistant layout strictly behind `#if os(macOS)`. On visionOS (`#else`), they render the narrow centered iPhone `FirstLaunchPage`.
- **Implementation:**
  - Extract a shared Setup Assistant layout (or generalize `MacSetupStepLayout` / `FirstLaunchSidebar` for `#if os(macOS) || os(visionOS)`) with platform-adapted styling:
    - On visionOS: `320 pt` leading sidebar rail (`$bg-grouped-secondary` / `.regularMaterial` with `1 px` trailing separator), `64 x 64 pt` app icon, `"EhPanda"`, `"First Launch"`, 2-step checklist (`1. Age Confirmation`, `2. Analytics`), `"Step 1 of 2"` / `"Step 2 of 2"` footer; `960 pt` trailing content pane with left-aligned `.largeTitle.bold()` title and grouped inset glass card; `84 pt` bottom action bar with leading footnote / `"Privacy Policy"` link (`arrow.up.right`) and trailing `44 pt` prominent `"Continue"` capsule button.
    - Keyboard support: `Tab` across checkbox/radio rows/Privacy Policy/`Continue`, `Up`/`Down` arrows between `Minimal`/`Basic`/`Full`, `Space` to toggle/select, `Return` to trigger `Continue`.
    - Reduce Motion: `0.15 s` opacity crossfade in trailing pane; immediate selection updates.
  - `AgeRestrictedView`: When rendered on visionOS, keep optically centered inside `1280 x 720` `VisionWindow` with no sidebar/bar, and add `ageRangeRestrictedFootnoteVisionOS` (or platform-appropriate closing footnote `"If you chose not to share your age range, you can allow sharing in Settings and return to EhPanda."`). Also verify `AgeAssuranceClient+Live.swift` behavior on visionOS 27 (`DeclaredAgeRange` availability vs `isVisionOS: true`).

### 4.2 Root Navigation: `TabBar` Ornament, Push-Only Gallery Detail, Split Views
- **`TabView` Ornament (`TabBarView.swift`):** Keeping `TabView(selection:)` on visionOS automatically places `Home`, `Library`, `Search`, and `Settings` in the system leading Tab Bar ornament.
- **Push-Only Gallery Detail (`WindowSizeClasses.swift` & `AppReducer.swift`):**
  - Change `WindowSizeClasses.presentsModally` to `#if os(macOS) || os(visionOS) false #else ... #endif` so tapping any gallery from `Home`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Favorites`, `Downloads`, `Search`, or `Detail Search`, or opening a deep link / clipboard URL, **pushes** `GalleryView` onto the active tab's `NavigationStack` instead of opening `GallerySheetView`.
  - Also update `AppReducer.opensSettingAsSheet(_:)` to return `false` on `#if os(visionOS)` (Settings is an inline tab in the leading ornament, not a modal sheet).
  - Verify `PresentationReducer.usesMacWindowRouting`: keep `false` for `presentErrorInfo` and `presentNewDawn` (which present as `.sheet` `VisionSheet` modals on visionOS per `20-app-wide.md#firstlaunch-vision`), while `presentGalleryDetail` and `handleGalleryLink` push onto the active tab stack (`Home`, `Library` Favorites/Downloads, `Search`, or `Settings`)! Note: `AppReducer.pushDeepLinkGallery` currently routes by `macSidebarItem` (`TabBarReducer` already keeps `macSidebarItem` synced with `tabBarItemType` in `setTabBarItemType`, except when `Home` has pushed `FrontPage`..`History`! On visionOS, `Home` pushes `FrontPage`..`History` onto `homeState.path`, so `tabBarItemType == .home` -> `homeState.path` handles all Home-tab pushes cleanly!).
- **Library Split View (`LibraryReducer.swift` & `LibraryView.swift`):**
  - Fix `LibraryReducer.State.usesSidebar`: on `#if os(visionOS)` always return `true` (so `.deviceChanged(.other)` never collapses `LibrarySidebarView` into iPhone `LibraryTitleMenu`).
  - Keep `LibraryCategoriesList` in the `320 pt` sidebar (`Favorites` expandable `All` + `0...9`, `Downloads` folders + `sectionActions`) and detail grid in the detail column.
- **Settings Split View (`SettingView.swift`):**
  - Use `NavigationSplitView` (`320 pt` sidebar listing `Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About`, plus `.formStyle(.grouped)` detail column with its own `NavigationStack` for pushed subpages `App Activity Logs`, `Blocked Users`, `Filter Rules`, `My Tags`, `Site Settings`, `E-Hentai Settings`) on `#if os(visionOS)` without `MacSettingsWindowConfigurator()`.
  - Note: On `SettingView`, when signed out and `openAccountOrLoginEffect` triggers `openLogin`, on visionOS `SettingView` is a split-view tab whose `selectedMacScreen` (rename or generalize to `selectedSplitScreen`) switches to `.account` and presents `LoginView` as a modal `VisionSheet` (`640 x 640`) rather than pushing `LoginView` or opening a Mac window! Check `SettingReducer` `pushLogin` / `standaloneLogin` so `LoginView` presents cleanly as a `VisionSheet` on visionOS (`18-settings.md#settings-vision`).

### 4.3 Clean Full-Width Grids & Feature Exclusions
- **`GalleryList.swift`, `DownloadsView.swift`, `GallerySearchView.swift`:**
  - Change `effectiveDisplayMode` to `#if os(macOS) || os(visionOS) .grid #else ... #endif`.
  - Hide `GalleryLayoutPicker` (`#if os(macOS) || os(visionOS) EmptyView()`).
  - Configure `GridList` and `DownloadsView` grid columns on visionOS to target `192 pt` `GalleryThumbnailCell` width with `16 pt` column spacing and `24 pt` row spacing (yielding 6 columns in a `1280 pt` full window and 4 columns beside a `320 pt` sidebar).
  - Verify **no `.inspector(...)` modifier** and **no `sidebar.trailing` toolbar item** appear on any browse, list, or sidebar page (`Home`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Favorites`, `Downloads`, `Search`, `Detail Search`).
  - Multi-select `Select` is already `#if os(iOS)` in `FavoritesView`, `DownloadsView`, and `GalleryListSelection`, satisfying `G-17` (no `Select` mode in visionOS v1).
- **Search / Quick Search / Filters / DateSeek (`11-search.md`, `12-quick-search.md`):**
  - `QuickSearchView`, `FiltersView`, and `DateSeekPickerView` present as `.sheet` (`VisionSheet`) modals.
  - On `FiltersView`, ensure `CategoryView` renders a 5-column x 2-row grid (`CategoryView/FiveColumns`) with no clipping at `720 x 640` sheet size (`12-quick-search.md#search-vision`).

### 4.4 Direction A Gallery Detail & Trailing 4-Tab `VisionGalleryInspector`
- **Enable Direction A on `#if os(macOS) || os(visionOS)`:**
  - `GalleryReducer.defaultUsesTrailingInspector`: return `true` for `#if os(macOS) || os(visionOS)`.
  - `GalleryView.swift`, `GalleryView+Navigation.swift`, `GalleryView+MacHeroHeader.swift`, `GalleryView+PreviewsSection.swift`, `GalleryView+Subviews.swift`: generalize the Direction A layout (rename or alias `MacGalleryAmbientWash` / `MacGalleryHeroHeader` to shared Direction A hero components) for `#if os(macOS) || os(visionOS)`.
  - Keep `GalleryInspectorView` mounted via `.inspector(isPresented: $store.isInspectorPresented)` on `GalleryView` only (`339/340 pt` column width, 4 fixed tabs: `Comments`, `Archives`, `Torrents`, `Metadata`).
  - Top bar on visionOS: leading Back button (native `NavigationStack`), scroll-reveal title (hidden at top while hero title is visible, revealed on scroll), trailing `ShareLink` + `Inspector Toggle` (`sidebar.trailing`), plus `⌥⌘I` `.keyboardShortcut("i", modifiers: [.option, .command])` on the inspector toggle button. Remove the iOS `ellipsis` overflow menu on visionOS.
  - **Archives non-fill outline symbols (`ArchivesView.swift`):** Replace `.gCircleFill` / `.cCircleFill` with `.gCircle` / `.cCircle` (`g.circle` / `c.circle`), and adapt the `GalleryInspectorView` Archives / Torrents / Metadata / Comments views to `#if os(macOS) || os(visionOS)` using visionOS glass platter fills (`14-gallery-pages.md`, `15-comments.md`).
  - **Sheets from Detail/Inspector:** `FolderManagerView`, `TagDetailView`, `ReportFormView`, `MyTagEditorView`, `FavoriteCategoryPickerSheet` (for VoiceOver Actions rotor), `ErrorInfoView`, and `NewDawnView` present as `.sheet` (`VisionSheet`) modals.
  - **ShareLink vs ActivityView:** On visionOS, `ShareLink` in the Detail toolbar works natively; for `ReadingView` / `TorrentsView` share actions (`store.destination.share`), keep `ActivityView` (`UIActivityViewController` works on visionOS) or `ShareLink` where appropriate and verify on visionOS Simulator.

### 4.5 `ReadingView` Spatial Window & `VisionReaderOrnament`
- **Presentation (`VISION-01`, `VISION-03`):** `GalleryView` and list readers present `ReadingView` via `.platformFullScreenCover`, which on visionOS covers the `1280 x 720` `VisionWindow` cleanly without the leading Tab Bar ornament (`17-reader.md#comments-vision`).
- **New `visionReaderBody` branch (`#if os(visionOS)`):**
  - **No `ControlPanel` overlay** -> instead attach `.ornament(visibility: store.showsPanel ? .visible : .hidden, attachmentAnchor: .scene(.bottom), contentAlignment: .center)` hosting `VisionReaderOrnament` (leading/trailing page numbers, RTL-aware scrubber slider, thumbnail preview tray above/integrated cleanly, keeping controls legible over bright manga pages).
  - **No touch swipe-to-close (`VISION-03`):** Omit `.closeSwipeGesture(...)`, `SwipeCloseBubbleView`, and `CloseSwipeController` wiring on visionOS.
  - **No Live Text translation (`VISION-06`):** Omit the `translate` toolbar button (`ReadingToolbar`) and `liveTextHandler` analysis triggers on visionOS.
  - **Top Bar (`ReadingToolbar` on visionOS):** Keep `Close` (`xmark`) leading, gallery title + page range centered, and **only** `Dual-Page Mode` (`rectangle.split.2x1`, disabled when forced vertical) and `Reading Settings` (`gearshape`) trailing (omit `AutoPlay` / `Reload` / `Retry` overflow menu per `17-reader.md#comments-vision`; page reload remains available in the page context menu and `UnloadedPage`, and `ReadingSettings` opens in a `.sheet` `VisionSheet`).
  - **Interactions:** Look-and-tap (`PageTapGesture`: outer 20% left/right zones turn pages in single/dual-page modes RTL-aware; center 60% toggles `showsPanel`; vertical mode toggles `showsPanel` on tap anywhere), `MagnifyGesture` two-hand pinch zoom + double-pinch zoom + zoomed pan (`DragGesture`), page context menu (`Reload`, `Copy`, `Save`, `Save Original`, `Share`), and hardware keyboard commands (`Left`/`Right` arrows RTL-aware, `Up`/`Down`/`PageUp`/`PageDown`, `Space`/`Shift-Space`, `Escape`).

### 4.6 Settings, Logs & Platform Exclusions (`VISION-05`, `VISION-06`)
- **`AppearanceSettingView.swift`:** Guard `Theme`, `App Icon`, and `Privacy Mask` with `#if os(iOS)` (hiding them on both macOS and visionOS, leaving only `List` and `Gallery`). Ensure `SettingReducer` skips `syncAppIconType` on visionOS or treats it safely as a no-op.
- **`DownloadSettingView.swift`:** Guard `Allow Cellular Downloads` / `Network` section with `#if os(iOS)`, and on `#if os(visionOS)` show the foreground-only downloads footer (`VISION-05`).
- **`ReadingSettingView.swift`:** Guard `Automatic Layout` (`Match Screen Orientation`, `Landscape Direction`, `Portrait Direction`) with `#if os(iOS)`. Volume-button paging is already hidden when `volumeButtonClient.isAvailable()` is `false`.
- **`LaboratorySettingView.swift`:** Change `LaboratoryOptionRow.isVision` from `ProcessInfo.processInfo.isiOSAppOnVision` to `#if os(visionOS) true #else ProcessInfo.processInfo.isiOSAppOnVision #endif` so the solid system-purple tile with white glyph and white hairline divider appear on native visionOS.
- **`AboutView.swift`:** Show version subtitle cleanly under `"EhPanda"` on visionOS (`Version X.Y.Z (N)`), keep `Send Feedback` + `FeedbackView` sheet (`640 pt`), and verify external-link arrows (`arrow.up.right`) on all link rows.
- **`GeneralSettingView.swift` & `AppActivityLogsView.swift`:** Use `.withExternalLinkArrow()` on the `Language` row (`GeneralSettingView`); keep `Runs` picker and `Open in Files` in `AppActivityLogsView` while omitting or adapting the search field placement if it crowds the `960 pt` detail bar (`19-settings-pages.md`).

---

## 5. CI, Distribution & Lint Constraints (`VISION-07`, `VISION-08`, `VISION-09`)

### 5.1 Lint & Repository Guards (`Scripts/lint/`)
- `Scripts/lint/check_repo.py`:
  - Every new or existing test plan (`*.xctestplan`, `AppPackage/Tests/*.xctestplan`) MUST set `"parallelizable": true` on every target and must not set plan-wide `parallelizable: false`.
  - Every module under `AppPackage/Sources/*` and `AppPackage/Tests/*` must carry `.swiftlint.yml` with `parent_config: ../../../.swiftlint.yml`.
  - `EhPanda.xcodeproj` must not add third-party remote SPM dependencies (only `SwiftLintPlugins`).
- `Scripts/lint/platform_build_check.py` & `public_api_check.py`:
  - `Build visionOS` compiles `AppFeature` and `EhPanda` in `Debug` for `generic/platform=visionOS Simulator` with zero warnings in repository code, verifies zero UIKit/AppKit types in public APIs of shared modules, and verifies `bundle_keys.py` (`KEYS` matching `App/Info.plist`).
- `.swiftlint.yml`:
  - `reducer_naming` requires `*Reducer` suffix.
  - `uikit_boundary` forbids UIKit/AppKit imports outside `Platform/` directories or the explicit allow-list.
  - `no_raw_scroll_edge_effect` forbids raw `.scrollEdgeEffectStyle` outside `AppTools`.
  - `no_serialized_test` forbids `@Suite(.serialized)`.
- `Scripts/catalog/check_catalogs.py`:
  - Every new `Localizable.xcstrings` key must be translated across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`), with `%#@variable@` labeled plural substitutions for numeric arguments and all locales populated for `shouldTranslate: false` keys.

### 5.2 CI Testing (`platforms.yml`)
- `.github/workflows/platforms.yml` already installs `xcodebuild -downloadPlatform visionOS -buildVersion 27.3` in `BuildVisionOS` (`Build visionOS` required check name - **never rename the job name**).
- Add a step after `platform_build_check.py --platform visionos` to run `FeatureTests-visionOS` (and optionally `UITests-visionOS` if simulator runtime startup is fast and stable within the 90-minute timeout) on `destination "platform=visionOS Simulator,name=Apple Vision Pro"`.

### 5.3 Release Packaging & Second Source Entry (`VISION-08`, `VISION-09`)
- **`deploy.yml`:**
  - Archive visionOS alongside iOS from the same commit, marketing version, and build number:
    ```sh
    xcodebuild archive -skipMacroValidation -skipPackagePluginValidation \
      -scheme EhPanda -destination 'generic/platform=visionOS' \
      -archivePath "$VISION_ARCHIVE_PATH" \
      PRODUCT_BUNDLE_IDENTIFIER="app.ehpanda.visionos" \
      CODE_SIGN_IDENTITY= CODE_SIGN_ENTITLEMENTS= \
      CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
      GCC_OPTIMIZATION_LEVEL=s SWIFT_OPTIMIZATION_LEVEL=-O ...
    ```
  - Note: Check `App/Info.plist` / `CFBundleURLTypes` (`$(PRODUCT_BUNDLE_IDENTIFIER)`), `SentryDSN`, `TelemetryDeck*`, and `AirFeedbackAppKey` (injected cleanly just like iOS, plus `upload-dsyms.sh` for visionOS dSYMs!).
  - **`actions-tool/thin-payload.sh`:** Parameterize the SDK (`iphoneos` vs `xros`, e.g., optional second arg `${2:-iphoneos}`) so `xcrun -sdk xros lipo` and `xcrun -sdk xros bitcode_strip` thin the visionOS binary cleanly (note: verify whether `lipo -thin arm64` applies when visionOS builds `arm64` only).
  - **`actions-tool/package-channel.sh` & `DistributionChannel.swift`:** Either reuse `github` / `altstore` / `sidestore` (if desired) or add visionOS-specific channels (e.g. `visionGithub` / `visionAltstore` or `visionSource`); check `DistributionChannel` and `package-channel.sh` parity tests in `actions-tool/tests/`. Produce `EhPanda-visionOS.ipa` (or per-channel copies) and attach to the same GitHub Release (`softprops/action-gh-release`).
  - **`AltStore.json` (and `SideStore.json` if applicable) + `actions-tool/altstore-add-version.jq`:**
    - `altstore-add-version.jq` currently hardcodes `.apps[0]`. Refactor it to locate the matching app entry by `bundleIdentifier` (`(.apps | map(.bundleIdentifier == $bundleIdentifier) | index(true))` or updating the matching element in `.apps`) while preserving all existing `.apps[0]` behavior and golden tests!
    - Add the second app entry (`bundleIdentifier: "app.ehpanda.visionos"`, `name` and `localizedSubtitle`/`localizedDescription` in all 6 locales making unmistakable on iPhone that it is for Apple Vision Pro only, leaving the iOS entry `app.ehpanda` completely unchanged).
    - `actions-tool/check-build-number.sh` already inspects `[.apps[].versions[]?.buildVersion]` across all entries in the source files.

---

## 6. Recommended Wave Structure for Planning

| Wave | Focus | Key Deliverables & Verification |
| --- | --- | --- |
| **Wave 1** | **Core Routing, Scene & Platform Guards** | `EhPandaApp.swift` (`1280 x 720` default window, URL events), `WindowSizeClasses.presentsModally` (`false` on visionOS), `AppReducer.opensSettingAsSheet` (`false` on visionOS), `LibraryReducer.usesSidebar` (`true` on visionOS), `SettingView` `NavigationSplitView` on visionOS, `LaboratorySettingView` `#if os(visionOS)` tile/divider, `AppearanceSettingView` / `DownloadSettingView` / `ReadingSettingView` `VISION-06` exclusions, `AppTools` / `LibraryNavigationTitle` polish. Unit tests for `WindowSizeClasses`, `LibraryReducer`, `AppReducer` routing, and `ReadingSettingReducer`. |
| **Wave 2** | **Onboarding Setup Assistant & Clean Full-Width Grids** | Two-column Setup Assistant (`AgeWallView`, `AnalyticsChoiceView`, `FirstLaunchGateView`) on visionOS glass + optically centered `AgeRestrictedView` with visionOS copy; `GalleryList`, `DownloadsView`, `GallerySearchView`, `GalleryLayoutPicker` forced `.grid` (`192 pt` cells, `16 x 24` spacing, no layout picker, no inspector toggle, no multi-select). Unit tests for `FirstLaunch` and `GalleryGridLayout` visionOS columns. |
| **Wave 3** | **Direction A Gallery Detail, Scoped 4-Tab `VisionGalleryInspector` & Archives** | Enable Direction A (`MacGalleryHeroHeader` -> shared Direction A hero + `MacGalleryAmbientWash` + 2-col inset `TagsSection` + 6-col `PreviewsSection`) + `.inspector(isPresented:)` (`GalleryInspectorView`) on visionOS; `GalleryView+Navigation` (`ShareLink`, `sidebar.trailing`, `⌥⌘I`); `ArchivesView` non-fill `g.circle` / `c.circle` outline symbols + glass platters; `CommentsView` pinned text-only `CommentComposer`. Unit tests for `GalleryReducer` inspector state & `ArchivesView` balances. |
| **Wave 4** | **Spatial `ReadingView` & `VisionReaderOrnament`** | Dedicated `visionReaderBody`: `.ornament` `VisionReaderOrnament` replacing `ControlPanel`; remove `CloseSwipeGesture` / `SwipeCloseBubbleView`; hide Live Text `translate` (`VISION-06`); minimal top bar (`Close`, centered title/page range, `Dual-Page Mode`, `Reading Settings`); RTL-aware look-and-tap zones, pinch zoom, zoomed pan, page context menu, hardware keyboard navigation (`Left`/`Right` RTL, `Up`/`Down`/`PageUp`/`PageDown`, `Space`/`Shift-Space`, `Tab`, `Escape`). Unit tests for `ReadingView` keyboard & layout helpers. |
| **Wave 5** | **Test Plans, CI Gate & Release / Source Packaging (`VISION-07`..`09`)** | `FeatureTests-visionOS.xctestplan`, `UITests-visionOS.xctestplan`, `EhPandaVisionUITests` (smoke + screenshot artifacts), `EhPanda-visionOS.xcscheme`, `platforms.yml` `FeatureTests-visionOS` step, `actions-tool/thin-payload.sh` (`-sdk xros`), `actions-tool/altstore-add-version.jq` multi-app `bundleIdentifier` selection + tests, `AltStore.json` second Vision Pro entry (6-locale copy), `deploy.yml` visionOS archive + `EhPanda-visionOS.ipa` release upload. |

---

## 7. Open Questions / Decisions to Confirm Before Wave 5

1. **`DeclaredAgeRange` on visionOS (`AgeAssuranceClient+Live.swift`):** Confirm during Wave 1 whether `DeclaredAgeRange` compiles and is supported on visionOS 27.3 SDK or remains intentionally skipped (`isVisionOS: true`) on visionOS.
2. **Vision Pro Source Entry Placement (`VISION-09`):** `AltStore.json` definitely gets the second entry (`app.ehpanda.visionos`); confirm during Wave 5 planning whether `SideStore.json` (and `AltStoreBeta.json` in `deploy-beta.yml`) should also carry the Vision Pro entry or `AltStore.json` alone.
3. **Vision Pro `DistributionChannel` Stamp:** Confirm whether `EhPanda-visionOS.ipa` uses existing channel values (`github` / `altstore` / `sidestore`) or adds a visionOS-specific channel in `DistributionChannel.swift` and `package-channel.sh`.
