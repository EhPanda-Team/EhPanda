# Platform Research: native macOS 27 and visionOS 27

**Domain:** Taking an iOS/iPadOS 27 SwiftUI + TCA client (thin `App/` shell, local `AppPackage/`) to two native platforms.
**Researched:** 2026-12-13, Xcode 27.2 (macOS 27.2 SDK, visionOS 27.2 SDK), against the current `develop` tree.
**Confidence:** HIGH for what compiles and what does not on visionOS (built, see section 2) and for SwiftUI/API availability (type-checked per platform, see 2.4). MEDIUM for the macOS inventory: the build stops at the bottom of the module graph, so the upper layers are estimated from source counts. LOW/unverified items are marked.

Scope: the two new platforms only. Decisions taken as given: a native macOS app (Developer ID, notarized, DMG/zip on GitHub and the website, Sparkle 2.10.x), a native visionOS app (its own unsigned `.ipa`, its own AltStore-format source), visionOS Simulator for tests, no Apple records created. The distribution background is in the earlier distribution research and is not repeated.

---

## 0. Recommendations at a glance

1. **One multiplatform app target** `EhPanda` (iOS, iPadOS, macOS, visionOS), with per-SDK build settings for `Info.plist`, entitlements and embedded items. The `ShareExtension` stays iOS-only. `App/` is one 12-line file, so a second target would only duplicate project plumbing, release scripts and the version/build checks that `deploy.yml` greps from the project file.
2. **`AppPackage/Package.swift`:** `platforms: [.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`. Verified: the manifest resolves and builds with it. Exclude the two test-only libraries (`VisualSnapshotSupport`, `CatalogTextSupport`) from `products`, as `TestingSupport` already is: `swift-snapshot-testing` does not compile for visionOS and they are the only things that need it.
3. **Make the package compile on both platforms first, behind a CI gate, before the platform UIs.** The UIKit leaks are few and sit at the bottom of the graph (`AppTools`, `AppModels`, six small clients). Five of the fifteen milestone features (haptics in #479, volume paging, photo picker, multi-select, the iPad sheet) are platform-shaped, and each new UIKit use adds to the bill.
4. **macOS first, visionOS second.** visionOS is cheaper (its remaining API gaps are about fifteen distinct symbols) but its sideloading audience is tiny; Mac has the larger audience and the larger work (scenes, sidebar, commands, reader window, Sparkle, notarization).
5. **macOS: App Sandbox on, hardened runtime on, Developer ID, no Share Extension.** Reason: the app writes logs and downloads under `.documentsDirectory` and uses `.applicationSupportDirectory` and `.cachesDirectory` directly; unsandboxed, those resolve to the user's real `~/Documents`, `~/Library/Application Support` and `~/Library/Caches`, shared and unnamespaced. The container makes them per-app with no code change. Fallback if the Sparkle sandbox spike fails: unsandboxed plus one path seam.
6. **Replace the three `WKWebView` representables with SwiftUI's `WebView(WebPage)`** (both platforms, 26+) after a spike, instead of writing `NSViewRepresentable` twins.
7. **A platform-neutral vocabulary for the five UIKit types that cross module APIs:** image (`UIImage`), colour (`UIColor`), haptic style, interface style (`UIUserInterfaceStyle`), pasteboard. Without it every client signature forks.

---

## 1. Target structure

### 1.1 Targets (decision)

| Option | Verdict | Why |
|---|---|---|
| Separate app targets per platform | No | Triplicates build settings, flavors (`Config/*.xcconfig`), SwiftLint plugin wiring, entitlements and the scripts that read `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` from every target (`.github/workflows/deploy.yml`, "Check build number" and "Check the release tag" steps). |
| **One multiplatform target** | **Yes** | The shell is `App/EhPandaApp.swift` plus resources. SwiftUI scenes differ per platform with `#if os(...)`; everything else is per-SDK build settings: `INFOPLIST_FILE[sdk=macosx*]`, `CODE_SIGN_ENTITLEMENTS[sdk=macosx*]`, `ENABLE_HARDENED_RUNTIME[sdk=macosx*]`, `LD_RUNPATH_SEARCH_PATHS`. |
| Mac Catalyst / "Designed for iPad" | Out (decided) | Set `SUPPORTS_MACCATALYST = NO`, `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO`, `SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO` explicitly; Xcode 27.2 defaults the last two to YES (earlier research). |

Settings to add to the app target: `SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx xros xrsimulator"`, `TARGETED_DEVICE_FAMILY = "1,2,7"` (iOS, iPad, Vision), `MACOSX_DEPLOYMENT_TARGET = 27.0`, `XROS_DEPLOYMENT_TARGET = 27.0`. Apple's "Bringing your existing apps to visionOS" says to add the Apple Vision destination under Supported Destinations; Xcode makes the one-time build-setting changes.

Per-platform pieces of the target:

| Piece | iOS/iPadOS | macOS | visionOS |
|---|---|---|---|
| `App/Info.plist` keys | today's | a separate `App/Info-macOS.plist` (no `LSRequiresIPhoneOS`, `UIBackgroundModes`, the permitted-identifiers key of the background scheduler, `UIRequiredDeviceCapabilities`, `UISupportedInterfaceOrientations`, `CFBundleAlternateIcons`; adds `LSMinimumSystemVersion`, `LSApplicationCategoryType`, `SUFeedURL`, `SUPublicEDKey`, `SUEnableInstallerLauncherService`, `CFBundleURLTypes`) | shares the iOS plist; drop the permitted-identifiers key of the background scheduler/`UIBackgroundModes` (no API); `UIRequiredDeviceCapabilities` is `armv7` today, an iOS leftover to revisit |
| Entitlements | empty dict | sandbox set (3.4) | empty dict |
| `ShareExtension` embed | yes | no (platform filter on the embed) | no (extension point exists on visionOS but the hand-off uses a private LaunchServices call, see 4.9) |
| Sparkle | n/a | yes | n/a |
| Flavors (`Beta`, `Marketplace`) | yes | no (Developer ID channel only) | no |

### 1.2 `AppPackage/Package.swift`

- `platforms:` today is `[.iOS(.v27)]` (`AppPackage/Package.swift:1316`). The probe built with `[.iOS(.v27), .macOS(.v27), .visionOS(.v27)]` and package resolution accepted it.
- Sparkle must be a platform-conditional dependency: its `Package.swift` declares only `.macOS(.v12)` and a single binary target, so linking it into a visionOS or iOS build fails. Declare it in `AppPackage/Package.swift` (the project rule: no dependencies in the Xcode project) on a new module, with `condition: .when(platforms: [.macOS])`.
- New module `UpdaterClient` (live Sparkle on macOS, a no-op value elsewhere), with its own `.swiftlint.yml` (`parent_config: ../../../.swiftlint.yml`) per the repository rule.
- Remove `VisualSnapshotSupport` and `CatalogTextSupport` from the `products` filter (as `testingSupport`, `testNetworkGuard` and `legacyCFReadStream` already are).

### 1.3 Which modules compile as they are, which need seams, which are iOS-only

Evidence: the visionOS build in section 2 (compiler output), and for macOS a source scan of `AppPackage/Sources` (UIKit-family tokens and SwiftUI symbols that 2.4 shows are missing on macOS). Production code only; `UITestSupport`, `VisualSnapshotSupport`, `CatalogTextSupport`, `TestingSupport` excluded.

**A. No UIKit tokens and no platform-unavailable SwiftUI symbols (compile unchanged):** `AppLaunchAutomationClient`, `AutomationIdentifiers`, `CookieClient`, `CrashReporting`, `DFClient`, `DownloadClient` (only a doc-comment mention of the continued session; one constant is read from `BackgroundProcessingClient`, see B), `EhSettingClient`, `FileClient`, `GalleryClient`, `LegacyCFReadStream`, `LogsClient`, `MarkdownExt`, `MyTagsClient`, `NetworkingFeature`, `OSLogExt`, `ParserFeature`, `Resources`, `SFSafeSymbolsExt`, `TagTranslationFeature`, `UserDefaultsClient`. On visionOS these built (the first ones to be reached by the compiler). On macOS they are blocked behind `AppTools`/`AppModels` in the graph, so they are "expected clean", not proven.

**B. Small platform seams (a type or a client, no UI):**

| Module | The seam | Evidence |
|---|---|---|
| `AppTools` | `UIImage` extensions (`Extensions.swift:110-129`), `UIApplication.endEditing` (`:19`), `DataCache` memory-warning and background notifications (`DataCache.swift:414,423`), hover (`InteractiveHover.swift`, the one home of every hover), `ColorCodable`, `DeviceType` | macOS probe errors; the `ColorCodable`/`DeviceType` branches already have `#if canImport(UIKit)` |
| `AppModels` | `Setting.userInterfaceStyle: UIUserInterfaceStyle` (`Persistent/Setting.swift:333`) and `UserRatingTint` (`UIColor`, `Gallery/UserRatingTint.swift`): UIKit types in the model layer | macOS probe errors |
| `ApplicationClient` | `UIApplication.open`, `endEditing`, `alternateIconName`, `setAlternateIconName`, `openSettingsURLString`, `UIWindow.overrideUserInterfaceStyle`; the public type takes `UIUserInterfaceStyle` | 13 macOS errors |
| `DeviceClient` | `interfaceOrientation` reads `UIWindowScene.effectiveGeometry`; `InterfaceOrientation` maps `UIInterfaceOrientation` | 5 macOS errors; the `deviceType` closure already branches on `os(macOS)` and `os(visionOS)` |
| `HapticsClient` | the public API is `UIImpactFeedbackGenerator.FeedbackStyle` and `UINotificationFeedbackGenerator.FeedbackType` (44 call sites in 10 modules) | visionOS: `API_UNAVAILABLE(visionos)`, 5 errors |
| `BackgroundProcessingClient` | `BGContinuedProcessingTask(Request)` | visionOS: 4 errors; unavailable on macOS too (continued processing is iOS-only); `DownloadClient` reads `ContinuedProcessingSession.subunitsPerUnit` (move that constant out) |
| `ClipboardClient` | `UIPasteboard` (url, string, image, data) | 12 tokens |
| `ImageClient` | `UIImage` in the type, `Photos` save | `ImageClient.swift:6,11,59` |
| `LibraryClient` | `UIImage` in `cachedImage` and `analyzeImageColors` | `LibraryClient.swift:16-32,160,199` |
| `AnimatedImageFeature` | `UIImage` | 3 macOS errors |
| `AnalyticsClient` | `platform` parameter string (`SystemVersionParameters.swift:49-53`) needs `macOS` and `visionOS` values | the install-channel list needs entries too (`AppModels/Utilities/DistributionChannel.swift`) |

**C. UI modules that need `#if os(...)` seams or wrapper modifiers:** `AppComponents`, `GalleryListComponents`, `SystemNotification`, `HomeFeature`, `ReadingFeature`, `ReadingSettingFeature`, `SettingFeature`, `GalleryFeature`, `SearchFeature`, `DownloadsFeature`, `FavoritesFeature`, `FiltersFeature`, `QuickSearchFeature`, `DateSeekFeature`, `MyTagEditor`, `AppFeature`, `LiveTextTranslation`. The recurring causes, with how many sites:

| Cause | Sites | Platform | Fix |
|---|---|---|---|
| `scrollEdgeEffectStyle` / `scrollEdgeEffectHidden` | 69 | missing on visionOS | one wrapper modifier in `AppComponents` that is a no-op on visionOS |
| `glassEffect`, `.buttonStyle(.glass...)`, `GlassEffectContainer` | 31 lines in 8 modules | missing on visionOS (visionOS has `glassBackgroundEffect`) | wrapper modifiers: Liquid Glass on iOS/macOS, `glassBackgroundEffect` or plain material on visionOS |
| `.topBarLeading/Trailing` (30), `.bottomBar` (2), `navigationBarBackButtonHidden`, `toolbarBackground(for: .navigationBar)`, `toolbarVisibility(for: .navigationBar/.statusBar)` | ~35 | missing on macOS (`.statusBar` also missing on visionOS) | placement helpers (`.primaryAction`, `.navigation`, `.automatic`) or `#if` |
| `fullScreenCover` | 5 (`View+GalleryReading.swift`, `GalleryView.swift:280`, `PreviewsView.swift:61`, `DownloadsView.swift:65`, previews) | missing on macOS; exists on visionOS | reader presentation helper: cover on iOS/visionOS, a window on macOS (3.5) |
| `hoverEffect`, `HoverEffect` | 2 sites in `InteractiveHover.swift` plus `onHover` 9 | missing on macOS | the helper already centralizes it; macOS gets `pointerStyle` or nothing |
| `keyboardType` (6), `textInputAutocapitalization` (9), `listStyle(.insetGrouped)` (2) | 17 | missing on macOS | tiny wrapper modifiers |
| `.inspector` | 8 | missing on visionOS | sheet or inline pane on visionOS |
| `navigationSubtitle`, `toolbarRole`, `ToolbarItem(placement: .title/.largeSubtitle)`, `ToolbarSpacer`, `toolbarMinimizationBehavior(.never/.automatic)`, `visibilityPriority(.high)`, `sharedBackgroundVisibility`, `toolbarVerticalCompressionBehavior`, `axisBehavior` | ~12 | missing on visionOS | `#if !os(visionOS)` at the call site |
| `UIViewRepresentable`/`UIViewControllerRepresentable` | 8 files | iOS/visionOS only (UIKit) | see 3.11 and the table below |
| `UIHingeInteraction` (`WindowDeviceObservation.swift:37`) | 1 | visionOS needs 27.1; macOS none | guard; foldable logic is iOS-only |
| `UISheetPresentationController.Placement` (`HomePane.swift`, `HomePaneSheet.swift`) | 2 | `.leading/.trailing` missing on visionOS; the class is absent on macOS | the iPad pane is iOS-only (3.1 for Mac, 4.5 for Vision) |
| Translation framework (`LanguageAvailability`, `TranslationSession`, `translationPresentation`) | `LiveTextTranslation` (3 files) and `LiveTextView.swift:131` | missing on visionOS; present on macOS | feature off on visionOS, behind the existing client seam |

The `UIViewRepresentable` files: `AppComponents/ActivityView.swift` (`UIActivityViewController`; replace by `ShareLink`, available on all three), `AppComponents/SessionWebView.swift`, `SettingFeature/Components/ChallengeWebView.swift` and `WebView.swift` (replace, 3.11), `AppComponents/WindowDeviceObservation.swift` (iPad/foldable probe; iOS-only), `HomeFeature/HomePaneSheet.swift` (iPad pane; iOS-only), `SearchFeature/LeadingGalleryAnchor.swift` (walks to a `UIScrollView` at `:55-58`; needs a macOS answer or use `ScrollPosition`).

**D. iOS-only by nature (compile-gate, with a clean no-op elsewhere):**

- `ShareExtension` target (`ShareViewController` calls `LSApplicationWorkspace` through `NSClassFromString`; unverified off iOS).
- `BackgroundProcessingClient` live value and `UIBackgroundModes`/the permitted-identifiers key of the background scheduler.
- Haptics live value (iOS; trackpad haptics on Mac are optional, none on visionOS).
- The private volume-button hook of #467 (new code, iOS only).
- `WindowDeviceObservation`/`UIHingeInteraction` (foldable), `HomePaneSheet` (iPad form sheet), `UIFileSharingEnabled` and the `shareddocuments://` hand-off in `ApplicationClient.openFileApp`.
- Alternate app icons (`ApplicationClient.setAlternateIconName`, `AppIconReducer`): Mac has no persistent alternate-icon API; visionOS runtime support is unverified. Hide the row on both.
- Test-only: `VisualSnapshotSupport` (UIKit render-server capture, `UIScreen`) and `CatalogTextSupport` (UIKit), compiled on iOS only.

---

## 2. Dependencies, verified by building

### 2.1 Method

`/tmp/ap-probe` is a copy of `AppPackage` with two edits to `Package.swift`: the three-platform `platforms:` list and the SwiftLint plugin removed (build-tool plugins are not part of this question). Built with `xcodebuild -scheme AppPackage-Package -destination '<dest>' -derivedDataPath /tmp/ap-probe/dd-<dest> -skipPackagePluginValidation -skipMacroValidation -IDEBuildingContinueBuildingAfterErrors=YES build`, one build at a time, for `generic/platform=visionOS Simulator` and `generic/platform=macOS`. The derived data was deleted afterwards. Each module that cannot import a failed upstream module reports "Unable to resolve module dependency"; those are cascade, and the tables list only root errors. To see past each layer I patched the probe copy only (never the repository) with stubs and `#if`, rebuilt, and listed the next layer: four rounds on visionOS, three on macOS.

The visionOS Simulator **runtime** is not installed on this machine (only the iOS 26.5 and 27.2 runtimes; the visionOS 27.2 SDK is present). Building for `generic/platform=visionOS Simulator` needs only the SDK; running tests needs `xcodebuild -downloadPlatform visionOS`.

### 2.2 Third-party packages: all build on both platforms

| Package @ pin | visionOS Simulator | macOS | Notes |
|---|---|---|---|
| SDWebImageSwiftUI 3.1.4 | built (arm64) | built | resolved from SPM; the README caveat about SPM and visionOS is stale for this pin |
| SDWebImage 5.21.7 + SDWebImageWebPCoder 0.15.0 + libwebp-Xcode 1.6.0 | built (arm64 and x86_64 slices) | built | no replacement needed |
| Kanna 6.1.0 | built | built | uses the system libxml2; no `platforms` clause |
| Kingfisher 8.17.1, ColorfulX 6.2.1, SFSafeSymbols 7.0.0, TelemetryDeck 2.14.2, swift-markdown 0.9.0 | built | built | |
| swift-composable-architecture 1.26.2 (with the two 2.0-deprecation traits), swift-sharing, dependencies, navigation, perception and the other Point-Free libraries | built | built | they declare no visionOS platform; the compiler does not mind |
| sentry-cocoa 9.35.0 (via `CrashReporting`) | built | built | |
| swift-snapshot-testing 1.19.6 | **fails**: `AssertSnapshot.swift:646: cannot find 'Image' in scope` | built | no visionOS image strategy; only `VisualSnapshotSupport` needs it. Not an app dependency |

No third-party replacement is needed. The one dependency change is conditional: **Sparkle 2.10.1** (stable, 2.11.0 is still beta) is a binary target declared for macOS 12 and later only, so it needs `.when(platforms: [.macOS])` (1.2). Whether Xcode embeds and re-signs a *transitive* binary framework (Sparkle through a package module into the app) correctly is unverified; spike it in the Mac phase.

### 2.3 Our own code: root errors by module

**visionOS, first build (unpatched):** `HapticsClient` (5: `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator`, `Reducer+Haptics.swift:9`), `BackgroundProcessingClient` (4: `BGContinuedProcessingTask`, `BGContinuedProcessingTaskRequest`), `LiveTextTranslation` (7: `LanguageAvailability`, `TranslationSession`, `translationTask`), `ReadingSettingFeature` (1: `scrollEdgeEffectStyle`), `VisualSnapshotSupport` (test-only: 11, `UIScreen.screen`, `Snapshotting<UIImage...>.image`), then everything above these fails by cascade.

**visionOS, after stubbing those (rounds 2 to 4):** `AppComponents` (`scrollEdgeEffectStyle`, `glassEffect`, `.glass`, `.glassProminent`, `navigationSubtitle`, `ToolbarItemPlacement.title`, `toolbarMinimizationBehavior(.never)`, `axisBehavior`, `UIHingeInteraction` needs visionOS 27.1), `DateSeekFeature`, `FiltersFeature`, `GalleryListComponents` (2), `MyTagEditor`, `QuickSearchFeature` (2), `SystemNotification` (`glassEffect` in `View+Toast.swift:76`), `AppFeature` (`toolbarVerticalCompressionBehavior`, 27.1 only; `UITestSupport` `UIScreen.screen`), `HomeFeature` (`UISheetPresentationController.Placement.leading/.trailing`, `GlassEffectContainer`), `ReadingFeature` (`visibilityPriority(.high)`, `sharedBackgroundVisibility`, `translationPresentation`, `LiveTextView`; and a "unable to type-check in reasonable time" on `ReadingView.body`, which is the unavailable `.statusBar`/`.navigationBar` toolbar placements stacked in one expression), `SettingFeature` (`ToolbarItemPlacement.largeSubtitle`, `ToolbarSpacer`).

**Not reached on visionOS:** `GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature` and the rest of `AppFeature` sit above `ReadingFeature`/`HomeFeature`, which still failed in the last round, so the compiler never got to them. By source scan they carry about 31 more `glassEffect`/`.glass` lines (GalleryFeature 5 files), `scrollEdgeEffect` calls and `.inspector`. Expect another dozen symbols there. Unverified until those two modules compile.

**macOS (UIKit import replaced by AppKit in the probe):** round 1 (unmodified): 46 modules report "Unable to resolve module dependency: UIKit" (the import itself). After swapping the import: `AppTools` (`UIImage` 4, `UIApplication` 3, `HoverEffect`/`hoverEffect`/`hoverEffectDisabled` 4), `AnimatedImageFeature` (`UIImage` 3); after patching those: `AppModels` (`UIColor` 10, `UIUserInterfaceStyle`), `ApplicationClient` (13), `DeviceClient` (5), `AnimatedImageFeature` (access level of a public `UIImage` typealias). Everything above is blocked behind these. The scan in 1.3 estimates the rest: about 95 UIKit-family tokens in 15 production files of the feature modules and about 120 macOS-missing SwiftUI symbols.

### 2.4 SwiftUI/API availability, type-checked per SDK

Small files type-checked against the 27.2 SDKs (`swiftc -typecheck -target arm64-apple-macos27.0 / arm64-apple-xros27.0-simulator / arm64-apple-ios27.0-simulator`). Results ("ok" means it compiles):

| API | macOS | visionOS | iOS |
|---|---|---|---|
| `fullScreenCover`, `hoverEffect`, `navigationBarTitleDisplayMode`, `listStyle(.insetGrouped)`, `keyboardType`, `textInputAutocapitalization`, `ToolbarItem(.topBarTrailing)`, `.bottomBar`, `toolbarBackground(for: .navigationBar)`, `toolbarVisibility(for: .navigationBar)` | **no** | ok | ok |
| `toolbarTitleDisplayMode`, `presentationDetents`, `sensoryFeedback`, `persistentSystemOverlays`, `onHover`, `onKeyPress`, `keyboardShortcut`, `contextMenu`, `swipeActions`, `refreshable`, `searchable`, `TabView` with `.sidebarAdaptable`, `NavigationSplitView`, `autocorrectionDisabled`, `formStyle(.grouped)`, `menuIndicator` | ok | ok | ok |
| `scrollEdgeEffectStyle`, `glassEffect`, `.buttonStyle(.glass)`, `inspector` | ok | **no** | ok |
| `toolbarVisibility(for: .statusBar)`, `toolbarMinimizationBehavior(for: .navigationBar)` | no | no | ok |
| `pointerStyle` | ok | no | no |
| `ornament`, `glassBackgroundEffect` | no | ok | no |
| `PhotosPicker`, `WebView(WebPage)`, `ShareLink`, `fileImporter` | ok | ok | ok |

Docs (Apple documentation data): `Settings` is macOS 11 only; `Window` is macOS 13 and visionOS 26; `MenuBarExtra` macOS only; `ImmersiveSpace`, `ornament`, `glassBackgroundEffect` visionOS only; `WebPage` iOS/macOS/visionOS 26; `ToolbarPlacement.statusBar` is iOS 27 only; `EditMode`-style selection and `UIHostingConfiguration` are not used.

---

## 3. A native Mac app

The design repository's app surface already carries macOS proposal boards (`app/STATUS.md` Sync table, `app/behavior/*.md`, sections "-Mac"). Per the project's UI rule, those boards and behavior files lead; this section records what the code needs to meet them and flags where the code and the proposal differ. They are proposals, not accepted designs.

### 3.1 Windows, scenes and navigation

- **Main window: `Window("EhPanda", id: "main")`, a single instance, not `WindowGroup`.** The app has one global store (`AppDelegate.store`, created in `AppDelegateReducer.swift`) and all navigation state in it; a second `WindowGroup` window would mirror the same tab and path and fight itself. `Window` is macOS 13+.
- **Sidebar:** the proposal uses `TabView` with `.tabViewStyle(.sidebarAdaptable)` (macOS 15, confirmed to compile), which macOS draws as a sidebar. `TabBarView.swift` is already a `TabView` with `Tab` values, so this is the least change. `toolbarVerticalCompressionBehavior` (iOS 27.1 guard, `TabBarView.swift:30`) is iOS-only.
- **Gallery detail:** the proposal pushes it in the content column. Today it is presented two ways: a modal `GallerySheetView` hosted by `TabBarView` and `HomeSheetView`, and a pushed path in Search and Favorites (`FavoritesReducer` already "decides between a modal and `pushGalleryDetail`"). On Mac the modal route must become the push everywhere; this is the largest navigation change and touches `HomeReducer`, `PresentationReducer` (deep link and clipboard gallery) and `AppReducer`.
- **Reader: its own window** (the proposal: `WindowGroup(for:)` opened with `openWindow`), so galleries can be read beside the library. `fullScreenCover` does not exist on macOS, so the reader presentation needs a seam. Two stages: (1) a sheet/overlay in the main window with `presentationSizing`, (2) the real window, which needs a store scoped per gallery window. `ReadingReducer` is a child of the gallery state inside the one app store; a separate scene needs either a shared store handed to the window by a value (gallery ID) with a scoped child store, or the reader's state lifted out. Spike before committing; the sheet stage ships first.
- **Settings:** `Settings { ... }` scene (⌘,). Reuse `SettingView` content inside it and remove the Settings tab from the sidebar on Mac; the proposal draws Settings pages as a window (`Settings-*-Mac`).
- **Size:** `defaultSize`, `windowResizability(.contentMinSize)`; the reader window is freely resizable and supports full screen (`windowToolbarFullScreenVisibility`, macOS 15).
- **Deep links:** `CFBundleURLTypes` with the same `ehpanda` scheme (`Flavor.xcconfig`), `.onOpenURL` already in `TabBarView`. Use `handlesExternalEvents` so a link reuses the single window.
- **App delegate:** `EhPandaApp.swift` uses `@UIApplicationDelegateAdaptor(AppDelegate.self)`; `AppDelegate` is a `UIResponder`/`UIApplicationDelegate` that owns the store and starts crash reporting. Add a macOS `NSApplicationDelegateAdaptor` twin that shares the store creation; `handleEventsForBackgroundURLSession` has no macOS counterpart (background `URLSession` completion arrives without it).

### 3.2 Menus, commands, shortcuts, pointer

- The app has 3 `keyboardShortcut` uses and no `onKeyPress`, so the reader has no keyboard support at all today. The reader proposal needs: ← → turn pages (reversed for right-to-left reading), Space forward, Esc and ⌘W close, ⌃⌘F full screen.
- `Commands` plan (all macOS 11+ and compile on visionOS too): app menu "Check for Updates..." (Sparkle) and Settings; File: Open Gallery From Clipboard, Open URL; View: tab shortcuts ⌘1 to ⌘4, Reload ⌘R (in the proposal), toggle sidebar; Gallery: Download, Favorite, Open in Browser, Copy Link; Reader: page keys, Dual-Page, Live Text, Reading Settings. Commands reach the store with `focusedSceneValue` (macOS 12+) carrying the app store.
- Pointer and hover: `InteractiveHover.swift` is the one home of hover; on macOS it becomes cursor styling (`pointerStyle`, macOS 15) or nothing, since the system draws no lift effect. The project rule: judge hover from live input, not device type.
- Context menus (12 uses) and `swipeActions` (9) exist on macOS; swipe actions need a context-menu or button equivalent for mouse users. Secondary click is the context menu.
- Drag and drop (none today): dropping a gallery URL or an image onto the window is cheap and replaces the missing Share Extension (3.9); image search (#254) can also accept a dropped file.

### 3.3 Downloads without `BGContinuedProcessingTask`

- A Mac app is not suspended in the background, so the long-running work needs no system card. `BackgroundProcessingClient.start` already has a "refused" result and an `.unavailable` event whose comment covers "running where background processing is unsupported"; the macOS live value returns that, and `DownloadClient` degrades to its foreground path. `BackgroundProcessingClient` uses `@DependencyClient`, so the seam is one `#if os(iOS)` around `.live`.
- Keep the Mac awake and the app alive while the queue runs: `ProcessInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason:)` (macOS 10.9) for App Nap, `disableAutomaticTermination`/`disableSuddenTermination`, and a quit confirmation when downloads are active (`applicationShouldTerminate`). The existing background `URLSession` (`DownloadClient+BackgroundDownloads.swift`) keeps working.
- The 21 files of the continued-session machinery stay compiled but idle on Mac; no deletion needed.

### 3.4 Sandbox, entitlements, hardened runtime, file locations

- **Sandbox on.** Entitlements: `com.apple.security.app-sandbox`, `com.apple.security.network.client` (the app, WKWebView and Sparkle's downloader all need it), `com.apple.security.files.user-selected.read-write` (`fileImporter` in `GeneralSettingView.swift:115`, save panels, image search file picker). Sparkle in a sandbox: `SUEnableInstallerLauncherService = YES` plus the `mach-lookup` temporary exception for `$(PRODUCT_BUNDLE_IDENTIFIER)-spks` and `-spki` (Sparkle sandboxing guide); temporary exceptions are acceptable for Developer ID and notarization. Saving images: use a save panel (`fileExporter`, `NSSavePanel`) rather than a Photos entitlement; `ImageClient` currently calls `PHPhotoLibrary.performChanges` (iOS) and `NSPhotoLibraryAddUsageDescription` is an iOS key.
- **Hardened runtime on** (`ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES`). The app needs none of the runtime exceptions (no JIT, no unsigned memory, no DYLD variables); `disable-library-validation` should not be needed because Xcode's `developer-id` export re-signs Sparkle with the team identity (unverified; check in the spike).
- **File locations.** Verified in code: logs and downloads are under `.documentsDirectory` (`AppTools/FileUtil.swift:5,8`), tag translations under `.applicationSupportDirectory` and `.cachesDirectory` (`FileClient.swift:120-121`, `:172`), the data cache under `.cachesDirectory` (`DataCache.swift:37`). In the sandbox container these are private to the app. Unsandboxed they are the user's real folders: downloads would land in `~/Documents` (a TCC prompt) beside everything else. A visible, user-chosen download folder (security-scoped bookmark, `fileImporter` for a directory) is a good later feature, not a requirement of this milestone. `UIFileSharingEnabled` and `shareddocuments://` (`ApplicationClient.openFileApp`) do not exist; use `NSWorkspace.activateFileViewerSelecting` (macOS 10.6) for "Show Logs in Finder" and "Show Downloads in Finder".
- **Fallback (unsandboxed):** same hardened runtime, no sandbox entitlements, plus one `FileUtil`/`DataCache` seam that namespaces under the bundle identifier. Choose it only if the sandboxed Sparkle update cannot be made to pass.
- Signing needs no provisioning profile and no App ID record when the app uses no restricted entitlement: a Developer ID Application certificate is enough. That fits the rule that no Apple records are created.

### 3.5 Reader on a large resizable window

Layout code already measures its own container (the package has no `GeometryReader`; `onGeometryChange` and `containerRelativeFrame`), and the reader is pure SwiftUI gestures (`MagnifyGesture`, `DragGesture`, `SpatialTapGesture`; no `UIGestureRecognizer`), so resizing and a trackpad pinch are inherited. Mac work: replace `toolbarVisibility(.hidden, for: .navigationBar/.statusBar)` and `persistentSystemOverlays` (`ReadingView.swift:79-85`) with window-toolbar behaviour; the control panel shows on pointer movement and hides after a pause (the proposal); `WindowDeviceObservation` (iPad probe) is replaced by the window's own size; `UIHingeInteraction` is skipped. Live Text on Mac: `Vision` text recognition and `Translation` are both available on macOS (`LiveTextHandler.swift:17` imports `Vision`); `LiveTextView` and the overlay need an AppKit-side check.

### 3.6 Login web view

`SessionWebView`, `ChallengeWebView` and `WebView` are `UIViewController/UIViewRepresentable` wrappers around `WKWebView` (`SessionWebView.swift` keeps a non-persistent `WKWebsiteDataStore` and seeds cookies before the first load; `ChallengeWebView` handles the Cloudflare challenge). Two options: three `NSViewRepresentable` twins, or SwiftUI `WebView(WebPage)` (type-checked OK on macOS 27 and visionOS 27; `WebPage.Configuration` carries a `websiteDataStore`). Recommend the second with a spike that proves cookie seeding, the challenge flow and the report form on both, since it removes the duplication on two platforms at once. Unverified until the spike.

### 3.7 Sparkle 2.10.x integration

- Dependency: `UpdaterClient` module (1.2), `Sparkle` 2.10.1, `.when(platforms: [.macOS])`. Sparkle is a binary target (`Sparkle-for-Swift-Package-Manager.zip`, checksum pinned in its manifest), so the project's supply-chain habit of exact pins applies: pin `exact: "2.10.1"` like Sentry.
- UI: `SPUStandardUpdaterController` created in the app shell; a `CheckForUpdatesView` menu item in `CommandGroup(after: .appInfo)` (the programmatic-setup example); an "Automatically check for updates" toggle in the Mac Settings (`SPUUpdater.automaticallyChecksForUpdates`).
- Info.plist keys: `SUFeedURL`, `SUPublicEDKey`, `SUEnableInstallerLauncherService` (sandbox), and `SUVerifyUpdateBeforeExtraction` if using `.aar` (not recommended).
- Keys: `generate_keys` makes an EdDSA pair (the private half in the login keychain); the private key goes to CI as a secret, and `sign_update --ed-key-file` signs the archive. The public key is committed in Info.plist. Never created by research.
- Appcast: one `<item>` per release with `sparkle:version` (= `CFBundleVersion`, the build number; the repository keeps one build number across channels), `sparkle:shortVersionString`, `pubDate`, the enclosure URL (the GitHub release asset), `sparkle:edSignature`, `length`; release notes as embedded HTML or a link. Generated by `generate_appcast` or by a small script in the style of `actions-tool/altstore-add-version.jq`.
- Publishing the feed: commit `Appcast.xml` to `main` from the deploy workflow the same way `AltStore.json` and `SideStore.json` are committed (the deploy key push, `deploy.yml` "Commit update AltStore.json and SideStore.json"), served from the raw URL, or from the website. Either URL goes into `SUFeedURL`; pick one and never move it, since shipped builds hold it.
- Sparkle's `Downloader` XPC service is only for sandboxed apps without the network entitlement; EhPanda has the entitlement, so leave the downloader service off.

### 3.8 Distribution package

Developer ID Application certificate (created later by the Account Holder), notarized and stapled `.dmg` for the website and GitHub, with the same app archived as a `.zip` or the DMG itself as the Sparkle enclosure (Sparkle accepts `.dmg`, `.zip`, `.tar.*`, `.aar`). Apple's guidance: notarize the disk image container, which tickets the app inside it too. Build and CI in section 6.

### 3.9 Share Extension equivalent: none in this milestone

macOS has a share-services extension point, but the iOS extension hands off through a private `LSApplicationWorkspace` call that the code notes was required because the public routes failed on iOS (`ShareExtension/ShareViewController.swift:62-97`). On Mac the app already offers three public ways in: the `ehpanda://` scheme, clipboard URL detection (`PresentationReducer.detectClipboardURL`, behind a `NSPasteboard` implementation of `ClipboardClient`), and a drop target. Skip the extension; revisit on request.

### 3.10 Other Mac specifics

- Pasteboard: `ClipboardClient` is a `UIPasteboard` wrapper; on macOS `NSPasteboard` (change count is the polling signal). `UIPasteboard.hasURLs` has no cheap twin; compare string prefixes.
- Haptics: none required; optional `NSHapticFeedbackManager` trackpad feedback for the same events.
- App icon: one `AppIcon` asset for macOS (`App/EhPanda.icon` is an Icon Composer file; verify it exports a Mac size set). No alternate icons.
- Localization: `.xcstrings` catalogs travel with the package; Mac has no Dynamic Type (the proposal drops the text-size boards), so the text-size UI tests are iOS-only.
- Analytics and crash reporting: add `macOS` to `SystemVersionParameters`, a Mac channel value to `DistributionChannel` (the closed list is stamped at build time for signed builds, as the marketplace flavor does), and upload dSYMs for the Mac archive with `actions-tool/upload-dsyms.sh`.

---

## 4. A native visionOS app

Design proposals exist (`GalleryDetail-Vision`, `Home-Vision`, the reader as a full-screen cover inside the window, tab bar ornament on the leading edge, 1280 by 720 default window). The same status applies: proposals.

### 4.1 Windows and scenes
A `WindowGroup` (the existing scene) is the visionOS window. Keep `UIApplicationSupportsMultipleScenes = false` in this milestone for the same single-store reason as on Mac. `.defaultSize(width: 1280, height: 720)`, `windowResizability`. The `Window` scene exists on visionOS 26 but is not needed.

### 4.2 Navigation, ornaments, glass
`TabView` becomes the leading tab ornament automatically. Page-level controls move into ornaments where it helps (the reader's control panel is a candidate; `ornament` is visionOS only). Windows get the system glass background; the Liquid Glass modifiers (`glassEffect`, `.glass`) are missing, so wrap them (1.3 C). Apple's own list of visionOS differences and the "Bringing your existing apps to visionOS" article advise moving unavailable-framework code to platform-specific files or conditionals.

### 4.3 Hover and input
Eye-and-pinch input drives the standard hover highlight on controls with a proper `contentShape(.hoverEffect, ...)`. `hoverEffect` compiles on visionOS and `InteractiveHover.swift` already supplies the shapes; reuse it with `hoverEffectGroup` where a card holds several controls. Tap targets: keep the 44 pt minimum. `SpatialTapGesture` and drags map to indirect pinch input.

### 4.4 Reader
Keep the reader as the full-screen cover in the window (the proposal), with the window's size set by the user. No volume buttons, no haptics, no `persistentSystemOverlays` (visionOS has it, harmless), no status bar. An immersive space is not needed; optional `preferredSurroundingsEffect(.dark)` to dim the room is a one-line later feature.

### 4.5 iPad sheet and other UIKit-only pieces
`HomePaneSheet` (UIKit form sheet with `preferredPlacement`) does not build on visionOS (`.leading/.trailing` missing); show the gallery as a normal sheet or push there. `ActivityView` becomes `ShareLink`. `LeadingGalleryAnchor` (UIScrollView walker) needs the same answer as Mac.

### 4.6 No haptics, no volume buttons, no background processing
`HapticsClient` live is a no-op (`sensoryFeedback` plays audio on visionOS 26 and is available there, but keep it off by default). Volume paging (#467) is iOS-only code. `BackgroundProcessingClient` is a no-op: visionOS suspends an app whose windows are closed; downloads continue in the foreground and through the existing background `URLSession`. Say so in the Downloads settings text on visionOS.

### 4.7 Features that drop out
Live Text translation (Translation framework unavailable; keep Live Text recognition if `Vision` text works, unverified), alternate app icons, foldable/Duo logic, the Share Extension, `inspector`, `scrollEdgeEffect*`.

### 4.8 Packaging the `.ipa`
Archive with `-destination 'generic/platform=visionOS'` and the same unsigned flags as the iOS release (`CODE_SIGNING_ALLOWED=NO`, `CODE_SIGN_IDENTITY=`, empty entitlements). The archive still has `Products/Applications/EhPanda.app`, so `actions-tool/package-channel.sh` and the `Payload/` zip logic are reused; `actions-tool/thin-payload.sh` calls `xcrun -sdk iphoneos lipo ... -thin arm64` and `bitcode_strip`, which should take the SDK from an argument. Add a channel value (for example `visionSource`) to the closed list in `package-channel.sh` and `DistributionChannel.swift`. Asset name: `EhPanda-visionOS.ipa` attached to the same GitHub release.

### 4.9 The separate source
The AltStore source format has no platform field, so publish a separate file, for example `AltStoreVision.json`, built from a new template next to `actions-tool/altstore-beta.template.json` and the same `altstore-add-version.jq`, with its own `identifier` and a visionOS-only description; `bundleIdentifier` can stay `app.ehpanda`, since sources are separate. `minOSVersion` is `27.0`. The deploy workflow's "Update AltStore.json and SideStore.json" step gains a third `add_version` call, and `check-build-number.sh` must read the new file in its list. `appPermissions` come from `ipa-entitlements.sh` of the vision build. The Share Extension is absent from the visionOS bundle, so no extension entry. Apparition and the patched SideStore read standard sources; compatibility of the exact JSON is unverified (no headset).

---

## 5. Features of this milestone that differ per platform

| Feature | iPhone/iPad | macOS | visionOS |
|---|---|---|---|
| #467 volume paging (private button hook, private HUD hide) | yes | no; keyboard arrows and Space instead | no |
| Haptics (#479 bubble, taps, `HapticsClient`, 44 call sites) | yes | optional trackpad haptics | none; `HapticsClient` is a no-op |
| #479 swipe to leave the reader, fluid bubble | yes (gesture, bubble, haptics) | no gesture; Esc, ⌘W, window close | window close and a visible close button; no edge-swipe |
| #434 tag search sheet that grows on iPad | yes (`HomePaneSheet`, `UISheetPresentationController`) | not applicable: tag search pushes in the content column | normal sheet or push |
| R-4 multi-select (Favorites move/remove, Downloads delete/pause/resume) | explicit Select mode | native list selection (⌘-click, shift-click, ⌘A, Delete key), toolbar and context menu | explicit Select mode, large hit targets |
| #254 image search: photo picker | `PhotosPicker` | `fileImporter` for images plus drag and drop; `PhotosPicker` also compiles | `PhotosPicker` compiles; test on a headset |
| #305 favorites context menus | yes | yes (secondary click) | yes |
| Share-sheet items (`ActivityView`) | `UIActivityViewController` | `ShareLink` | `ShareLink` |
| R-2 image limit row, #350, #321, #338 landscape width, MORE-LANGUAGES | yes | yes (#338 landscape width is a window-width setting) | yes |

Keep selection state in reducers, not in SwiftUI `EditMode` (iOS/visionOS only). The right-to-left checks for ar, he and ur repeat on Mac and visionOS; the reader's page keys must follow reading direction.

---

## 6. CI and build

- **Destinations:** `generic/platform=iOS`, `generic/platform=macOS`, `generic/platform=visionOS`; simulators `generic/platform=visionOS Simulator`.
- **First, a build gate.** Add two jobs (macOS and visionOS Simulator build of the package and the app scheme, with the probe's flags) next to `test.yml`, required on pull requests, before any Mac or Vision UI work. Add `xcodebuild -downloadPlatform visionOS` to the runner steps where the iOS equivalent is, with the same retry action (`deploy.yml` "Install iOS 27 Platform"). Whether the `xcode-27` runner image already has the visionOS platform is unverified; `runner-probe.yml` can answer it.
- **Unit tests:** run the platform-neutral package test bundles on `platform=macOS` (fast, no simulator), using a new test plan. Tests for UI modules and the hosted-view tests stay on iOS. visionOS: run the same unit plan on `platform=visionOS Simulator,name=Apple Vision Pro` once the runtime is on the runner; until then the build gate is the check.
- **UI tests:** the existing `UITests` and `UITests-iPad` plans stay iOS. Add a macOS UI test plan (window, sidebar, reader keyboard) and a small visionOS plan; the project pairs `Scripts/ui-tests` reruns with iOS only.
- **Snapshot baselines:** swift-snapshot-testing has no visionOS image strategy (compile error above) and `VisualSnapshotSupport` is UIKit render-server code, so the pixel baseline in the snapshot repository stays iOS/iPadOS. Mac gets its own device entry in `Scripts/visual/regression-environment.json` and an AppKit capture path (a separate decision); visionOS has no pixel baseline in this milestone, only functional UI tests with screenshots kept as artifacts, because passthrough and glass are not deterministic.
- **Mac release job** (a new job beside `AltStorePAL` in `deploy.yml`, `needs: Deploy`, in its own protected GitHub environment with a required reviewer, like `app-marketplace`):
  1. temporary keychain with the Developer ID certificate: reuse the shape of `actions-tool/marketplace-signing.sh` (`setup`, `teardown`, the base64 `.p12`, `security set-key-partition-list`, restore of the keychain list); generalise it or copy it to `mac-signing.sh`;
  2. `xcodebuild archive -scheme EhPanda -destination 'generic/platform=macOS'` with manual signing, identity `Developer ID Application`, hardened runtime, `--timestamp` in `OTHER_CODE_SIGN_FLAGS`, the team ID from a secret, and the channel stamp as a build setting (a signed build is never stamped afterwards, as in `Config/Marketplace.xcconfig`); a new `Config/Mac.xcconfig`;
  3. `xcodebuild -exportArchive` with an export-options template (`method` `developer-id`, signing style manual), modelled on `actions-tool/ExportOptions-marketplace.plist`;
  4. `ditto` or `create-dmg` to make the DMG; sign the DMG;
  5. `xcrun notarytool submit --wait` on the DMG, then `xcrun stapler staple` and `spctl --assess`. `notarytool` (1.1.4 here) accepts a **file** `.p8` App Store Connect key, with `--issuer` only for team keys and not for individual keys: the individual key and the `api-key` step of `marketplace-signing.sh` (writes the `.p8`, never into `GITHUB_ENV`) can be reused as they are. Whether the existing individual key has the access the notary service needs is unverified;
  6. EdDSA-sign the DMG and add the appcast item; attach the DMG to the release (`softprops/action-gh-release` as in `deploy.yml`, with `fail_on_unmatched_files`); commit `Appcast.xml`; upload Sentry dSYMs.
- **What of the PAL pipeline is reused, and what is not:** reused are the signing-script pattern, the API-key file handling, the protected environment and review gate, the "same commit, same version and build number" rule (D-26), the `needs: Deploy` job layout and the release-attach and source-commit steps. Not reusable are `asc.py`, the Build Upload API, the notarization-version steps and `pal_publish.py`: PAL notarization is an App Store Connect review of an iOS build, while Developer ID notarization is the `notarytool` service on a macOS archive. Two different services; sharing the credentials and scripts but not the flow.
- **visionOS release job:** a second archive in the same `Deploy` job or a sibling job: `generic/platform=visionOS`, unsigned, thin, packaged with `package-channel.sh`, attached to the release, added to the vision source. No secrets beyond the analytics and Sentry values already passed.
- **Build numbers and versions:** one `MARKETING_VERSION` and one `CURRENT_PROJECT_VERSION` across all three platforms (the existing checks read the project file); `check-build-number.sh` takes the new source and the appcast version into account.

---

## 7. Suggested phases and order

| # | Phase | Size | Notes |
|---|---|---|---|
| P1 | **Platform seams and compile gates:** `Package.swift` platforms, products filter, `PlatformImage`/colour/haptic-style/interface-style types, the six clients (App, Device, Haptics, BackgroundProcessing, Clipboard, Image), `AppModels` UIKit removal, `AppTools` seams, modifier wrappers (`scrollEdgeEffect`, glass, toolbar placements, `keyboardType` family), macOS and visionOS build jobs in CI | **L** (about 35 files in 14 modules, many small plans; mechanical, high regression surface on iOS, so parity checks) | Do first, and run the gate on every later phase |
| P2 | **Mac app shell:** target settings, `Window` scene, `NSApplicationDelegateAdaptor` twin, sidebar `TabView`, gallery detail as pushed destination, Settings scene, `ApplicationClient`/`DeviceClient` Mac values, `WebView(WebPage)` spike and adoption, file locations and sandbox entitlements, download keep-awake | **XL** (navigation change touches Home, Presentation, App reducers) | Needs the design proposals reviewed and a designer pass where the code and the boards differ (sheet versus push) |
| P3 | **Mac reader, commands and polish:** reader window (sheet first, then `WindowGroup(for:)`), keyboard and menu commands, pointer, context menus and swipe-action alternatives, drag and drop, Live Text on AppKit, selection idioms for R-4, Mac UI test plan | **L** | Features of the milestone adopt their Mac column here |
| P4 | **Mac distribution:** `UpdaterClient` and Sparkle, EdDSA keys as secrets, `Config/Mac.xcconfig`, signing/notarization/DMG/appcast job, release-notes text for Sparkle, first real update test (N to N+1) | **M**; end-to-end blocked until the Account Holder creates the Developer ID certificate. Prepare everything with ad-hoc signing and a dry run flag |
| P5 | **visionOS app:** add `xros` platforms, wrappers filled in, `HomePaneSheet` and reader variants, ornaments where useful, hover and input pass, translation and alternate icons off, simulator UI test plan, `.ipa` packaging, `AltStoreVision.json`, deploy job | **M** (about 15 distinct symbols found so far, plus the modules the compiler did not reach) | Cheapest after P1; test on the visionOS Simulator; device check only if a headset turns up |

Order: P1, then P2 to P4, then P5. P5 could swap ahead of P3 without harm if the headset audience matters more than expected; P1 is a hard prerequisite for both. The 15 iOS features can proceed in parallel with P1 only if each new UIKit or private-API use goes through the P1 seams, which the CI gate enforces.

---

## 8. Risks and unverified points

- The macOS compile verdict for the upper modules is estimated, not built; the visionOS verdict for `GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature` and `AppFeature` is the same.
- Sparkle through a transitive package binary framework, in a sandbox, signed by Xcode's Developer ID export, with a real update: spike in P4 (needs the certificate).
- `WebView(WebPage)` for cookie seeding, non-persistent store and the Cloudflare challenge: spike.
- Reader in a separate window with one app store: design spike; the sheet fallback is safe.
- Whether the existing individual App Store Connect key can call the notary service.
- Whether the `xcode-27` runner has the visionOS platform; `runner-probe.yml`.
- Alternate icons, Live Text recognition and the private `LSApplicationWorkspace` hand-off on visionOS and macOS were not tested at runtime.
- Apple can still revoke a Developer ID ticket at its discretion (distribution research); no content-based rejection is documented.
- The design boards for macOS and visionOS are proposals. Where this document says "per the proposal" nothing is accepted yet.
- Nothing was run on a Mac or a headset: all results are compiler output, not runtime behaviour. The leftover `/tmp/ap-probe` holds patched sources and logs; its derived data was removed.

---

## Sources

Code (repository-relative): `App/EhPandaApp.swift`, `App/Info.plist`, `App/EhPanda.entitlements`, `AppPackage/Package.swift`, `AppPackage/Sources/{AppTools,AppModels,ApplicationClient,DeviceClient,HapticsClient,BackgroundProcessingClient,ClipboardClient,ImageClient,LibraryClient,FileClient,DownloadClient,AppComponents,HomeFeature,ReadingFeature,SettingFeature,AppFeature,GalleryFeature,LiveTextTranslation}`, `ShareExtension/ShareViewController.swift`, `.github/workflows/{deploy,marketplace-upload,publish-pal,test}.yml`, `actions-tool/{marketplace-signing.sh,package-channel.sh,thin-payload.sh,ExportOptions-marketplace.plist,sidestore.template.json,altstore-add-version.jq}`, `Config/{Flavor,Signing,Marketplace}.xcconfig`, `AltStore.json`. The design repository's `app/STATUS.md` and `app/behavior/{02-home,03-front-page,13-gallery-detail,17-reader}.md`.

Measured: `xcodebuild` and `swiftc -typecheck` output on Xcode 27.2 as described in section 2; `xcrun notarytool submit --help` (1.1.4).

Apple documentation (data endpoints of developer.apple.com, accessed 2026-12-13): SwiftUI `Settings`, `Window`, `WindowGroup`, `MenuBarExtra`, `ImmersiveSpace`, `ornament(visibility:attachmentAnchor:contentAlignment:ornament:)`, `glassBackgroundEffect`, `TabViewStyle.sidebarAdaptable`, `presentationSizing`, `windowResizability`, `windowToolbarFullScreenVisibility`, `focusedSceneValue`, `PhotosPicker`, `ShareLink`, `fileImporter`, `fileExporter`, `scrollEdgeEffectStyle`, `ToolbarPlacement.statusBar`; WebKit `WebPage`; Foundation `ProcessInfo.beginActivity(options:reason:)`; AppKit `NSWorkspace.activateFileViewerSelecting`, `NSHapticFeedbackManager`.
- Bringing your existing apps to visionOS: https://developer.apple.com/documentation/visionos/bringing-your-app-to-visionos
- Notarizing macOS software before distribution: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution
- Customizing the notarization workflow: https://developer.apple.com/documentation/security/customizing-the-notarization-workflow
- Configuring the hardened runtime: https://developer.apple.com/documentation/xcode/configuring-the-hardened-runtime
- App Sandbox: https://developer.apple.com/documentation/security/app-sandbox ; Configuring the macOS App Sandbox: https://developer.apple.com/documentation/xcode/configuring-the-macos-app-sandbox
- Building and customizing the menu bar with SwiftUI: https://developer.apple.com/documentation/swiftui/building-and-customizing-the-menu-bar-with-swiftui
- Bringing multiple windows to your SwiftUI app: https://developer.apple.com/documentation/swiftui/bringing-multiple-windows-to-your-swiftui-app

Sparkle: https://sparkle-project.org/documentation/ (basic setup, Swift Package Manager, Library Validation note), https://sparkle-project.org/documentation/sandboxing/, https://sparkle-project.org/documentation/programmatic-setup/ (SwiftUI updater), https://sparkle-project.org/documentation/publishing/ (archives, `sign_update`, appcast item, `sparkle:version`), the 2.10.1 `Package.swift` (binary target, `.macOS(.v12)`), and the GitHub releases list (2.10.1 stable 2026-10-25, 2.11.0-beta.2 2026-12-08).

Earlier research reused without repeating: the distribution report (Developer ID and notarization rules, Gatekeeper, Apparition and patched SideStore, source format without a platform field, visionOS API blockers).
