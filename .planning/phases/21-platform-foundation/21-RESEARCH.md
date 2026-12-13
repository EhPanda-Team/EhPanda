# Phase 21: Platform Foundation - Research

**Researched:** 2026-12-13
**Domain:** Making a SwiftUI + TCA package and one app target build for macOS 27 and visionOS 27 (Simulator), behind a CI gate and a neutral platform vocabulary, with iPhone and iPad unchanged.
**Confidence:** HIGH for target settings, commands, SDK facts and the SwiftLint rule (all built or run this session); MEDIUM for the CI trigger semantics (GitHub behavior read from its documentation, one point unverified); MEDIUM for the macOS and visionOS module-by-module compile verdict above the bottom layers (estimated from the milestone research plus this session's sweep, see "Compile baseline").

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Supported systems and target shape
- **D-01 (owner decision):** The lowest supported systems are macOS 27 and visionOS 27, the same major version as the iOS 27 floor. `AppPackage/Package.swift` `platforms:` becomes `[.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`, and the app target sets `MACOSX_DEPLOYMENT_TARGET = 27.0` and `XROS_DEPLOYMENT_TARGET = 27.0`. No `if #available` branches for 26. Phases 32 and 33 hand these numbers to the website. **Reversibility:** costly. Lowering later means availability guards across the shared modules for every 27-only API; raising after the first Mac or visionOS release would drop installed users.
- **D-02:** One multiplatform app target `EhPanda` (iOS, iPadOS, macOS, visionOS), as the roadmap states. Mac Catalyst and the "Designed for iPad/iPhone" modes are off explicitly (`SUPPORTS_MACCATALYST = NO`, `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO`, `SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO`). `ShareExtension` stays iOS-only and is not embedded on macOS or visionOS. The test-only `VisualSnapshotSupport` and `CatalogTextSupport` leave the package `products` list (swift-snapshot-testing does not compile for visionOS); iOS test targets, UI test plans and the capture plan stay iOS-only.
- **D-03:** The gate's builds are unsigned. The existing bundle identifier is enough for them; the final Mac and visionOS identifiers are chosen in Phases 26/32 and 33 (VISION-09 already requires visionOS to have its own).

#### The platform gate in CI
- **D-04 (owner decision):** The macOS and visionOS builds run on every push to every branch, plus manual dispatch, in the same pattern as `test.yml` and `lint.yml` (`on: push: branches: ['**']`), on the `xcode-27` hosted runner with Xcode 27.2 selected through `DEVELOPER_DIR`. A PR's head commit is a push, so the result shows on every PR from a branch of this repository.
- **D-05 (owner decision):** The gate is a required status check on `develop` and `main`. The owner edits the rulesets; no plan changes them. The plan names the exact check name(s), as GitHub lists them for the ruleset's "Require status checks" picker (the job `name:` values), and the phase's summary hands them to the owner. Once handed over, the names do not change: renaming a job leaves the required check waiting forever. The workflow carries no `paths` filter, for the same reason.
- **D-06:** The gate builds both the package and the app: `generic/platform=macOS` and `generic/platform=visionOS Simulator`, reaching every production module, `GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature` and `AppFeature` included (the research never compiled these). Before building, the job checks that the runner image has the visionOS SDK (`xcodebuild -showsdks` lists `xrsimulator`) and fails with a clear message if not (SC2). A build needs only the SDK, not the visionOS Simulator runtime.
- **D-07 (owner decision):** Passing means the build succeeds with zero compiler warnings in repository code, the same bar `Scripts/lint/lint_check.py` holds for iOS (a warning inside a fetched third-party package is allowed). Build only: no unit or UI tests run on macOS or visionOS in this phase.
- **D-17 (decided):** The gate also runs on `pull_request` for PRs whose head repository is a fork, because a push in a fork runs in the fork and its result never reaches this repository's PR, so the required check could not report there. Branch PRs from this repository stay covered by the push run and are not built twice. The plan picks the exact trigger shape (event types, the fork condition) and keeps the check name(s) identical across both triggers, so one required check name covers both (D-05).
- **D-18 (decided):** The gate does not honor `[skip test]` or any other commit-message skip. A required check must not be skippable by a message: a job skipped by its `if:` reports as passing, so the gate's jobs carry no message-based condition.

#### Enforcing "no new UIKit in shared modules"
- **D-08 (owner decision):** Three layers. (1) The CI gate of D-04 to D-07. (2) A new AGENTS.md rule: shared modules reach the platform differences through the neutral vocabulary; a new direct UIKit use in a shared module goes through the vocabulary or into an allow-listed iOS-only file. (3) A SwiftLint custom rule at `severity: error` that bans `import UIKit` and the UIKit types the vocabulary replaces outside a path allow-list of iOS-only files and modules, modelled on `analytics_sdk_import_boundary` in `.swiftlint.yml` (path `excluded`, `excluded_match_kinds` comment, doccomment and string). It fails in the local iOS build, before CI.
- **D-09:** The allow-list is short, path-based and commented with the reason per entry (for example the iPad pane sheet, the foldable window probe, the continued-processing live value; the volume-button client of Phase 23 joins it later). A regex rule cannot see `#if os(iOS)`, so iOS-only code that must stay in a shared file moves into its own allow-listed file. Existing violations are resolved at their root; no `// swiftlint:disable` (AGENTS.md).

#### The neutral vocabulary
- **D-10:** The vocabulary covers exactly the PLAT-03 list: image, color, haptic style, interface (light or dark) style, pasteboard, background processing, and app and device values. After this phase, no public API of a shared module names a UIKit type.
- **D-11 (owner decision):** Where the platform has a direct equivalent, the macOS and visionOS values do the real thing now: pasteboard (`NSPasteboard` on macOS; visionOS has UIKit's pasteboard), image conversion, opening a URL, and the light or dark style.
- **D-12 (owner decision):** Where the platform has nothing, the value is an explicit no-op, documented in code with the reason: haptics (macOS and visionOS), continued background processing (both report the existing "unavailable" path, so downloads use their foreground path), and alternate app icons.
- **D-13 (owner decision):** Window and scene behavior is left to Phases 26 and 33: interface orientation, ending text editing on Mac, revealing files in Finder, keeping the Mac awake, the Files-app hand-off and the Settings URL. In this phase these compile with a neutral value whose comment names the phase that fills it. Nothing that silently does nothing is left undocumented.

#### iPhone and iPad parity
- **D-14 (owner decision):** iPhone and iPad are unchanged in behavior and appearance. The existing gates pass unchanged: FeatureTests (`test.yml`), Lint (`lint.yml`), the deterministic PR checks and the nightly UI tests (`ui-tests.yml`). `Setting`'s `userInterfaceStyle` is computed, not persisted, so the neutral style type needs no schema change.
- **D-15:** Because the modifier changes reach nearly every page (69 `scrollEdgeEffectStyle` sites, 31 glass lines in 8 modules), the verification includes one advisory report run (`Scripts/visual/snapshot_advisory.py`) over every screen group touched, which is about every scenario at the default slice, and links the report (AGENTS.md "Visual review of UI changes"). The expected result is no changed picture.
- **D-16:** No Mac or visionOS look is designed or chosen here. Off iOS, wrapped modifiers fall back to a neutral form (no-op or plain system style) until Phases 26, 27 and 33 build the designed looks.

### Planner's Discretion
- The shape and home of the neutral types (an image type, a color type, haptic style enums, an interface style enum) and whether the additive haptic closures Phase 23 needs (intensity, selection tick) come now.
- Wrapper modifiers in `AppComponents` versus `#if os(...)` at call sites for `scrollEdgeEffectStyle`, glass, toolbar placements, the `keyboardType` family, `fullScreenCover`, `inspector`, `navigationSubtitle` and the other symbols missing on one platform. If the scroll-edge call becomes a wrapper, the AGENTS.md "Scroll-edge policy" text and `SCROLL-EDGE-INVENTORY.md` are updated in the same plan to name it.
- One gate job that builds both platforms in sequence or two parallel jobs (each push already takes 2 of the 5 concurrent hosted macOS slots); the job names, fixed per D-05.
- The exact trigger shape for fork PRs, within D-17.
- The SwiftLint rule's name, its exact type list and whether it also covers AppKit imports in shared modules.
- Per-SDK target settings (`SUPPORTED_PLATFORMS`, `TARGETED_DEVICE_FAMILY = "1,2,7"`, a macOS `Info.plist`, entitlements, the `ShareExtension` embed filter, the `UIRequiredDeviceCapabilities` leftover).
- Moving `ContinuedProcessingSession.subunitsPerUnit` out of `BackgroundProcessingClient` so `DownloadClient` no longer depends on the iOS-only type.
- Plan order (bottom of the module graph up), the branch strategy, and how each plan shows iOS parity.

### Deferred Ideas (OUT OF SCOPE)
- Unit tests on macOS and the visionOS Simulator: MAC-16 (Phases 26/27) and VISION-07 (Phase 33).
- Final Mac and visionOS bundle identifiers: Phases 26/32 and 33.
- Mac and visionOS looks for glass, scroll edges, toolbars, scenes, commands and the reader: Phases 26, 27 and 33, design first.
- Window and scene values (orientation, Finder, keep-awake, Settings URL): Phases 26 and 33 (D-13).
- `WebView(WebPage)` spike: Phase 26. Sparkle and `UpdaterClient`: Phase 32.
- Analytics platform values and distribution channel values for Mac and visionOS: the phases that ship those apps.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| PLAT-01 | iOS and iPadOS users see no change in behavior or appearance after the package is made to build for macOS and visionOS. | "Build settings" proves the multiplatform target settings leave the iOS Simulator build and the unsigned iOS release archive unchanged (shell-only target, same embedded `ShareExtension`, `UIDeviceFamily` 1 and 2). "Neutral vocabulary" keeps every iOS value equal to today's UIKit call (aliases, not wrappers, on iOS). "Validation Architecture" lists the parity runs. |
| PLAT-02 | Every pull request is checked by CI builds of the package and the app for macOS and for the visionOS Simulator. | "Build settings" gives the exact commands and destinations; "CI gate" gives the workflow, trigger shape, job names, the SDK check and the zero-warning script. |
| PLAT-03 | The shared modules reach the platform differences (image, color, haptic style, interface style, pasteboard, background processing, app and device values) through one neutral vocabulary instead of direct UIKit types. | "Neutral vocabulary" fixes each type's shape and home; "UIKit inventory" lists every site per module; "SwiftLint boundary rule" is the regex and allow-list, run against the tree. |
</phase_requirements>

## Summary

The milestone research already settled the target structure, the module groups and the per-module root errors (`.planning/research/PLATFORMS.md` sections 0, 1, 2, 6, 7, 8). This research adds what a planner could not take from it: it built the package and the app for macOS and the visionOS Simulator on a scratch copy of the tree (never the repository) with the Phase 21 settings applied, confirmed the exact settings, commands and destinations, ran the proposed SwiftLint rule against the whole tree with the project's own SwiftLint binary, read the CI documentation and the live check names, and inventoried every UIKit site per file.

The package and project settings are small and proven: three `platforms:` entries, seven new build-setting lines and one changed on the app target, and a `platformFilter = ios` on the `ShareExtension` embed and target dependency. With them the shell-only app target builds with no compiler warning for macOS and the visionOS Simulator (unsigned), still builds for the iOS Simulator with the share extension embedded, and still produces the same unsigned iOS release archive (device family 1 and 2). The package manifest accepts the three platforms, and both new builds fail only at the known roots (13 modules cannot import UIKit on macOS; haptics, background processing, Live Text translation and one scroll-edge call on visionOS). The SwiftLint rule `uikit_boundary` below finds 249 hits in 71 production files of 21 modules today and behaves correctly for a `Platform` directory allow-list when run from a module directory, which is how the build plug-in runs it.

**Primary recommendation:** Build bottom-up, one module layer per plan, proving each layer with `xcodebuild build -scheme <Module>` for both new platforms; put the neutral vocabulary in `AppTools` (aliases for image and color, enums for the interface style, haptics in `HapticsClient`), keep every UIKit/AppKit twin inside a `Platform` directory that the SwiftLint rule allows, and land the SwiftLint rule, the AGENTS.md rule and the workflow last, when the tree is clean, so no intermediate push is red.

### Headline findings (read first)

1. **Contradiction with D-02 (products list).** The Xcode project's own test targets link `VisualSnapshotSupport` and `CatalogTextSupport` as package *products*: `EhPanda.xcodeproj/project.pbxproj:1042` `productName = VisualSnapshotSupport;` and `:1037` `productName = CatalogTextSupport;` (used by the `VisualSnapshotTests` and `HostedViewTests` targets). Removing them from `products` (D-02, and PLATFORMS.md 0.2 and 1.2) would break the iOS test builds. It is also unnecessary: the gate builds the `AppFeature` and `EhPanda` schemes, which never reach those two modules (zero mentions of `SnapshotTesting` or `VisualSnapshotSupport` in any of this session's macOS and visionOS build logs). Recommendation: leave the `products` filter alone. Needs the owner's confirmation because D-02 says otherwise.
2. **Premise of the `subunitsPerUnit` move is weaker than assumed.** Only `ContinuedTaskScheduling.swift` imports `BackgroundTasks` (`ContinuedTaskScheduling.swift:1` `import BackgroundTasks`; no other file in the module does). `ContinuedProcessingSession` and its `subunitsPerUnit` already compile on every platform, so no move is needed for the gate. The move is optional tidying.
3. **Required check and bot PRs.** `dependencies.yml` opens its weekly pull request with `peter-evans/create-pull-request@v8` and `token: ${{ github.token }}`. `[VERIFIED: fetched docs.github.com, "Use GITHUB_TOKEN for authentication in workflows"]` Events caused by that token start no `push` run, and the resulting `pull_request` event (opened, synchronize, reopened) creates runs only in an approval-required state until a user with write access selects "Approve workflows to run". So `Build macOS` never reports on that PR by itself, and once approved the `pull_request` job of a same-repository PR is exactly what D-17's condition skips, which reports success without any build. See "CI gate", point 8b, for options.
4. **Same-name duplicate check runs are unverified.** On a same-repository PR the push run reports `Build macOS` and the `pull_request` run reports a skipped `Build macOS` on the same commit. GitHub's documentation says a job skipped by `if:` reports success but does not say how two check runs of one name combine for a required check. This needs one observed PR before the owner adds the required names (checkpoint in the plan).
5. **Gaps in the D-10 vocabulary.** Public API in shared modules also names `UIFont` (`TitleWidowGuard`), `UIViewRepresentable` and friends (web views, activity sheet, pane sheet, window probe, scroll anchor), and `AppDelegate: UIResponder, UIApplicationDelegate`. They are not on the PLAT-03 list but SC4 says no public API names a UIKit type. Section "Neutral vocabulary" gives each a home.
6. **The `#if DEBUG` automation code is compiled by the gate.** `AppFeature/UITestSupport` (four files with 17 UIKit sites) sits in a production module under `#if DEBUG`, and the gate builds Debug (the scheme default, verified). It needs the same `Platform` treatment.
7. **Translation is a visionOS gap outside the vocabulary.** `LiveTextTranslation` fails on visionOS (`LanguageAvailability`, `TranslationSession`, `translationTask` unavailable); it is a `#if os(visionOS)` seam, not a UIKit one.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Neutral image, color, interface style, system colors, view-modifier shims | `AppTools` (bottom of the module graph, `AppTools/Platform` for UIKit/AppKit code) | `AnimatedImageFeature` gains an `AppTools` dependency | Every module reaches `AppTools`; `AnimatedImageFeature` has no local dependency today and ranks below the clients that need the image alias. |
| Haptic styles and the platform live value | `HapticsClient` | none | 44 call sites in 10 modules already import it; the enums keep the leading-dot call sites source-compatible. |
| Pasteboard, open URL, interface style override, end editing, alternate icons | `ClipboardClient`, `ApplicationClient` (each with a `Platform` directory) | `DeviceClient` for idiom and orientation | The clients are the existing seams (`liveValue` per platform, D-11 to D-13). |
| Continued background processing | `BackgroundProcessingClient` (`ContinuedTaskScheduling` live value) | `DownloadClient` consumes the neutral outcome | The store is already platform-neutral; only the scheduler adapter touches `BackgroundTasks`. |
| Platform differences in SwiftUI (scroll edge, glass, toolbar placements, keyboard types, covers, inspector) | `AppTools` view-modifier shims | feature modules call the shims | `ReadingSettingFeature` and `DateSeekFeature` do not depend on `AppComponents`, `AppTools` is reached by all (dependency closure computed this session). |
| Platform web views, activity sheet, pane sheet, window probe, scroll anchor | the owning module's `Platform` directory with a non-UIKit twin | none | UIKit representables cannot compile on macOS; D-13 says each stand-in names the phase that fills it. |
| App shell delegate | `AppFeature` `Platform` files (UIKit and AppKit delegate) | `App/EhPandaApp.swift` picks the adaptor | `@UIApplicationDelegateAdaptor` is the one UIKit name the app shell must keep. |
| Build gate | GitHub Actions workflow plus one script reusing `Scripts/lint/lint_check.py` helpers | `.github/workflows` shape test | Same zero-warning logic as the iOS lint gate, one implementation. |
| Boundary lint | root `.swiftlint.yml` custom rule | AGENTS.md rule text | Runs in every build through the SwiftLint plug-in, before CI. |

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Xcode | 27.2 (27B52) | Builds, SDKs `macosx27.2`, `xrsimulator27.2` | `[VERIFIED: xcodebuild -version and -showsdks, this machine]`; the workflows pin `DEVELOPER_DIR: /Applications/Xcode_27.2.app/Contents/Developer` |
| swift-tools-version | 6.4, language mode 6 | Manifest and sources | `[VERIFIED: AppPackage/Package.swift:1]` `// swift-tools-version: 6.4` |
| SwiftLint (SwiftLintPlugins) | 0.65.1 | `uikit_boundary` rule, build-tool plug-in | `[VERIFIED: swiftlint version, from the build's artifact bundle]` |

### Supporting
No new package. All third-party packages already build for macOS and visionOS (`.planning/research/PLATFORMS.md` 2.2, and this session's builds resolved and compiled them without a package error). Sparkle and `UpdaterClient` are Phase 32.

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `typealias PlatformImage` / `PlatformColor` | A wrapper `struct` around the platform image | The wrapper loses SDWebImage and Kingfisher interop (both return the platform image, with animated frames and `sd_isAnimated`), and rewrites about 35 production `UIImage` sites. The alias keeps iOS code identical (parity) and puts the platform choice in one file. |
| View-modifier shims in `AppTools` | Shims in `AppComponents` | `ReadingSettingFeature` (1 scroll-edge site) and `DateSeekFeature` (1 site) do not depend on `AppComponents`; `AppTools` already holds `InteractiveHover.swift`, the existing home of a platform-varying modifier. |
| `#if os(...)` at each call site | shims | 69 scroll-edge sites, 30 `topBar*` sites and 29 glass lines would each carry a conditional; the shim is one conditional. |
| One gate job, both platforms in sequence | Two parallel jobs | Two jobs name each platform in the check list and halve wall time but use 4 of the 5 hosted slots per push (with `Test` and `Lint`); one job uses 3. |

**Installation:** none.

## Package Legitimacy Audit

No external package is installed or changed by this phase, so the audit does not apply (the legitimacy check was not run). Packages removed: none. Packages flagged: none.

## Build settings (verified by building a scratch copy)

Method: `git archive HEAD` of the repository into a scratch directory under `/tmp`, the edits below applied there only, builds with `-derivedDataPath` under `/tmp` and `-clonedSourcePackagesDirPath` under `/tmp`. The repository was never written (status clean throughout). On Xcode 27.2, this machine has the macOS 27.2 and visionOS Simulator 27.2 SDKs and **no** visionOS Simulator runtime (`xcrun simctl list runtimes` lists only iOS 26.5 and 27.2), so every visionOS result below also proves that a build needs only the SDK.

### Package manifest

`AppPackage/Package.swift:1316` today: `    platforms: [.iOS(.v27)],`. Change to `platforms: [.iOS(.v27), .macOS(.v27), .visionOS(.v27)],`. `[VERIFIED: build]` The manifest resolves and compiles with it (the first compile errors are source errors, no manifest error). Leave the `products` filter (`Package.swift:1317-1323`, which excludes `testingSupport`, `testNetworkGuard`, `legacyCFReadStream` and test targets) as it is, see headline 1.

### App target (`ABC3C7642593696E00E0C11B` Debug, `ABC3C7652593696E00E0C11B` Release)

Today (original file): `SDKROOT = iphoneos;` is set at project level (`project.pbxproj:825` and `:892`), the app target has no `SDKROOT`, and `TARGETED_DEVICE_FAMILY = "1,2";` (`:924`, `:952`). Add to both app-target configurations and change the family:

```
MACOSX_DEPLOYMENT_TARGET = 27.0;
XROS_DEPLOYMENT_TARGET = 27.0;
SDKROOT = auto;
SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx xros xrsimulator";
SUPPORTS_MACCATALYST = NO;
SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;
SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
TARGETED_DEVICE_FAMILY = "1,2,7";
```

`IPHONEOS_DEPLOYMENT_TARGET = 27.0;` stays. Project-level `SDKROOT = iphoneos` stays: the test targets (`VisualSnapshotTests`, `HostedViewTests`, `EhPandaUITests`) and `ShareExtension` inherit it and remain iOS-only. `[VERIFIED: xcodebuild -showBuildSettings]` with those edits, for scheme `EhPanda`: macOS destination gives `SDK_NAME = macosx27.2`, `DEPLOYMENT_TARGET_SETTING_NAME = MACOSX_DEPLOYMENT_TARGET`, `TARGETED_DEVICE_FAMILY = 1,2,7`, `CONFIGURATION = Debug`; visionOS Simulator gives `SDK_NAME = xrsimulator27.2`, `DEPLOYMENT_TARGET_SETTING_NAME = XROS_DEPLOYMENT_TARGET`; iOS Simulator gives `SDK_NAME = iphonesimulator27.2` and unchanged iOS target.

### ShareExtension is iOS-only (two pbxproj lines)

The embed `PBXBuildFile` (`project.pbxproj:14`): `AB5BE68026B95FDD007D4A55 /* ShareExtension.appex in Embed Foundation Extensions */ = {isa = PBXBuildFile; fileRef = AB5BE67626B95FDD007D4A55 /* ShareExtension.appex */; settings = {ATTRIBUTES = (RemoveHeadersOnCopy, ); }; };` gets `platformFilter = ios;` before `settings`; the `PBXTargetDependency` `AB5BE67F26B95FDD007D4A55` (`:562`) gets `platformFilter = ios;` after `isa`. `[VERIFIED: build]` macOS and visionOS builds of the `EhPanda` scheme never mention `ShareExtension`, the produced visionOS bundle has no `PlugIns` folder, and the iOS Simulator build and the iOS archive still contain `PlugIns/ShareExtension.appex`.

### Shell-only proof (target settings, Info.plist, assets, icon)

The full app cannot link until the package compiles, so the target settings were proven on a copy whose `App/EhPandaApp.swift` was reduced to `WindowGroup { Text("probe") }` and whose `AppFeature` product dependency was removed (scratch only):

| Build | Result | Notes |
|---|---|---|
| `generic/platform=macOS`, `CODE_SIGNING_ALLOWED=NO ARCHS=arm64` | BUILD SUCCEEDED | no compiler warning; the only `warning:` line is `appintentsmetadataprocessor ... warning: Metadata extraction skipped, no AppIntents.framework dependency found` (target without SwiftUI/AppIntents link, see Pitfall 6) |
| `generic/platform=visionOS Simulator`, same flags | BUILD SUCCEEDED | `UIDeviceFamily` = 7, `MinimumOSVersion = 27.0`, no `PlugIns` |
| `generic/platform=iOS Simulator` | BUILD SUCCEEDED | `PlugIns/ShareExtension.appex` present, `UIDeviceFamily` = 1, 2 |
| `xcodebuild archive ... -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO` (the `deploy.yml` shape) | ARCHIVE SUCCEEDED | `UIDeviceFamily` = 1, 2, `DTPlatformName` iphoneos, `MinimumOSVersion` 27.0, share extension embedded, `arm64` |
| macOS without `CODE_SIGNING_ALLOWED=NO` | BUILD FAILED | `Signing for "EhPanda" requires a development team.` The flag is required on macOS; it is harmless on visionOS and iOS Simulator, and `deploy.yml` already passes it. |

The existing shared `App/Info.plist` is accepted on macOS: Xcode drops `LSRequiresIPhoneOS` and sets `LSMinimumSystemVersion = 27.0`; the iOS-only keys (`UIBackgroundModes`, `BGTaskSchedulerPermittedIdentifiers`, `UIRequiredDeviceCapabilities` = `armv7`) stay in the macOS bundle harmlessly. The visionOS bundle keeps `UIRequiredDeviceCapabilities` = `armv7` (printed from the built plist) and the build accepts it, and `App/EhPanda.entitlements` (an empty dict) is accepted on all three SDKs. So a separate macOS `Info.plist`, entitlements and the `UIRequiredDeviceCapabilities` cleanup are **not needed for the gate**; they are Phase 26 and Phase 33 work (PLATFORMS.md 1.1). `[ASSUMED]` that `LD_RUNPATH_SEARCH_PATHS = @executable_path/Frameworks` (iOS layout) is wrong for a macOS app bundle (`@executable_path/../Frameworks`); it matters only when the app runs or embeds dynamic frameworks, so it is a Phase 26 item, not verifiable here (the Mac app is not launched).

### Commands and destinations

Package scheme (reaches all 50 production modules, computed from `swift package describe`: every non-test target except `CatalogTextSupport`, `TestNetworkGuard`, `TestingSupport` and `VisualSnapshotSupport` is in `AppFeature`'s dependency closure) and app scheme, per platform. `[VERIFIED: ran]` (red today, as expected):

```sh
xcodebuild build -project EhPanda.xcodeproj -scheme AppFeature -configuration Debug \
  -destination 'generic/platform=macOS' \
  -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile \
  -derivedDataPath "$out/derived-data" ARCHS="$(uname -m)" CODE_SIGNING_ALLOWED=NO
xcodebuild build ... -scheme EhPanda ...                 # the same, app scheme
xcodebuild build ... -destination 'generic/platform=visionOS Simulator' ...   # both schemes again
```

- Schemes: `xcodebuild -list` shows one scheme per package module (`AppFeature`, `HapticsClient`, ...) plus `EhPanda` and `ShareExtension`; the shared project scheme is `EhPanda` only. A module scheme builds that module and its dependencies, which is how a plan proves one layer at a time.
- `-configuration Debug` is the scheme default for both (`CONFIGURATION = Debug` verified); say it explicitly. Debug matters: `AppFeature/UITestSupport` and other `#if DEBUG` code compile only there.
- `ARCHS`: a generic destination builds `arm64 x86_64` for visionOS Simulator; `lint_check.py` already pins the host architecture for generic destinations (`command.append(f'ARCHS={platform.machine()}')`), copy that.
- Add `-IDEBuildingContinueBuildingAfterErrors=YES` in the gate so one run lists every root error (used in all builds here).
- Add `-clonedSourcePackagesDirPath` only for local reuse; CI lets the derived data hold the packages (as `lint_check.py` does).
- A failing build prints mostly cascade lines: the macOS `AppFeature` build ended with `221 failures`, almost all `Unable to resolve module dependency: '<Module>'` after one root. The gate's summary should surface the root (lines that are not `Unable to resolve module dependency` of a *local* module) first.

### Compile baseline (this session, current tree plus the manifest edit)

| Build | Result | Root errors |
|---|---|---|
| macOS, scheme `AppFeature` | FAILED, 221 failures | `Unable to resolve module dependency: 'UIKit'` in 13 modules (`AnimatedImageFeature`, `AppComponents`, `AppFeature`, `AppModels`, `AppTools`, `DateSeekFeature`, `DeviceClient`, `DownloadsFeature`, `GalleryFeature`, `HomeFeature`, `LiveTextTranslation`, `SearchFeature`, `SettingFeature`); `HapticsClient` `cannot find 'UIImpactFeedbackGenerator'` (5, it imports no UIKit but relied on the re-export) |
| visionOS Simulator, scheme `AppFeature` | FAILED, 229 failures | `BackgroundProcessingClient` (4: `BGContinuedProcessingTaskRequest`, `BGContinuedProcessingTask` unavailable), `HapticsClient` (5), `LiveTextTranslation` (7: `LanguageAvailability`, `TranslationSession`, `translationTask`), `ReadingSettingFeature` (1: `scrollEdgeEffectStyle(_:for:)`) |
| macOS, scheme `EhPanda` | FAILED, 226 failures | the same package roots |
| visionOS Simulator, scheme `EhPanda` | FAILED, 120 failures | the same package roots |

These match PLATFORMS.md 2.3, so the earlier research stands; the upper modules (`GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature`, `AppFeature`) are still never reached, so their missing symbols stay unknown until the layers below compile (see "Wave order", rule of iteration). The per-module sweep (macOS then visionOS) follows.

### Per-module compile sweep (this session, each `-scheme <Module>`, current tree plus the manifest edit)

49 module schemes, built one after another into one derived data folder per platform (`ARCHS=arm64`, unsigned), run twice because the first pass was invalidated by a probe SwiftLint rule that the sweep itself picked up from the scratch root config (the logs it produced are discarded; the table below is the clean second pass).

| Platform | Modules that already compile | Modules that fail on their own source (root errors) | Modules that fail only because a dependency fails |
|---|---|---|---|
| macOS | 6: `AutomationIdentifiers`, `ImageColors`, `MarkdownExt`, `PreviewSupport`, `Resources`, `SFSafeSymbolsExt` | `AppTools` and `AnimatedImageFeature` (`Unable to resolve module dependency: 'UIKit'`), `HapticsClient` (`cannot find 'UIImpactFeedbackGenerator'`, `'UINotificationFeedbackGenerator'`) | the other 40 |
| visionOS Simulator | 29: `AnalyticsClient`, `AnimatedImageFeature`, `AppLaunchAutomationClient`, `AppModels`, `AppTools`, `ApplicationClient`, `AutomationIdentifiers`, `ClipboardClient`, `CookieClient`, `CrashReporting`, `DFClient`, `DeviceClient`, `EhSettingClient`, `FileClient`, `GalleryClient`, `ImageClient`, `ImageColors`, `LibraryClient`, `LogsClient`, `MarkdownExt`, `MyTagsClient`, `NetworkingFeature`, `OSLogExt`, `ParserFeature`, `PreviewSupport`, `Resources`, `SFSafeSymbolsExt`, `TagTranslationFeature`, `UserDefaultsClient` | `HapticsClient` (9: `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator` unavailable), `BackgroundProcessingClient` (4: `BGContinuedProcessingTask`, `BGContinuedProcessingTaskRequest` unavailable), `LiveTextTranslation` (5: `LanguageAvailability`, `TranslationSession`, `translationTask`), `ReadingSettingFeature` (1: `scrollEdgeEffectStyle(_:for:)`) | `AppComponents`, `AppFeature`, `DateSeekFeature`, `DownloadClient`, `DownloadsFeature`, `FavoritesFeature`, `FiltersFeature`, `GalleryFeature`, `GalleryListComponents`, `HomeFeature`, `MyTagEditor`, `QuickSearchFeature`, `ReadingFeature`, `SearchFeature`, `SettingFeature`, `SystemNotification` (their own sources are not reached; the milestone research found `scrollEdgeEffectStyle`, glass, `navigationSubtitle` and more in them) |

Consequences for the plan: on visionOS only four modules need work below the UI layer (`HapticsClient`, `BackgroundProcessingClient`, `LiveTextTranslation`, `ReadingSettingFeature`), and the vocabulary types for image, color, pasteboard and app values can stay UIKit-backed there. On macOS the whole graph waits on `AppTools`, `AnimatedImageFeature` and `HapticsClient`, which is why wave 2 and wave 3 of "Wave order" come first. Of the 50 production modules, `LegacyCFReadStream` was not swept (no scheme).


## CI gate

### Facts that shape it

- `[VERIFIED: gh api, read-only]` Required checks are named by job. The latest `develop` commit's check runs are named `Test` and `Lint` (app `github-actions`), because those jobs set no `name:`; the `develop` ruleset's rules are `deletion`, `non_fast_forward`, `required_signatures`, `pull_request` (the `main` ruleset lists the same four types), no `required_status_checks`. The `Release Notes` workflow already runs on `pull_request` (pull requests to `main`), so the repository has a precedent for that trigger.
- `[VERIFIED: fetched docs.github.com "Troubleshooting required status checks"]` "A job is skipped by a conditional: The job reports Success"; "A workflow is skipped by path filtering, branch filtering, or a commit message: Associated checks stay in a Pending state and block merging"; "Successful check statuses are success, skipped, and neutral"; checks from workflow jobs are evaluated for a PR only for the events `push`, `pull_request`, `pull_request_review`, `pull_request_target`, `deployment`, `deployment_status` (so a `workflow_dispatch` run never satisfies a required check; D-04's manual dispatch is for diagnosis only). The "commit message" row is GitHub's own `[skip ci]` family: it cannot be turned off, but it leaves the check Pending, which blocks and so fails safe, consistent with D-18.
- `[VERIFIED: .github/workflows/test.yml, lint.yml]` Their trigger and runner pattern: `on: push: branches: ['**']`, `workflow_dispatch`, `runs-on: xcode-27`, `DEVELOPER_DIR: /Applications/Xcode_27.2.app/Contents/Developer`, and the skip line the gate must not copy: `    if: ${{ !contains(github.event.head_commit.message, '[skip test]') }}`.
- `[VERIFIED: actions-tool/tests/test_workflows.py:60-61]` `ALLOWED_ACTIONS` pins the third-party actions (`actions/checkout@v7`, `actions/upload-artifact@v7`, `nick-fields/retry@v4`, ...). The gate workflow needs only `actions/checkout@v7` and `actions/upload-artifact@v7`; any other action is a deliberate change to that list.
- `[VERIFIED: .github/actionlint.yaml]` the repository lints workflows with `xcode-27` as a known label (`actionlint` is not installed on this machine).

### Recommended workflow shape (new file `.github/workflows/platforms.yml`)

```yaml
name: Platforms
# header comment: the two jobs, the D-17 fork condition, no [skip test] (D-18), no paths filter (D-05)
on:
  push:
    branches: ['**']
  pull_request:          # default types opened, synchronize, reopened: exactly what a fork needs
  workflow_dispatch:
permissions:
  contents: read
env:
  DEVELOPER_DIR: /Applications/Xcode_27.2.app/Contents/Developer
jobs:
  macOS:
    name: Build macOS
    # A push covers every branch of this repository; a fork's push never reaches this repository, so only a
    # fork's pull request needs the run. No commit-message condition here (D-18).
    if: ${{ github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name != github.repository }}
    runs-on: xcode-27
    timeout-minutes: 90
    steps:
      - uses: actions/checkout@v7
      - name: Show Xcode version
        run: xcodebuild -version
      - name: Build the package and the app for macOS
        run: python3 Scripts/lint/platform_build_check.py --platform macos --output "$RUNNER_TEMP/platform-macos"
      - name: Upload logs
        if: always()
        uses: actions/upload-artifact@v7
        with: { name: platform-macos-logs, path: "${{ runner.temp }}/platform-macos/*.log", if-no-files-found: ignore }
  visionOS:
    name: Build visionOS
    # the same condition and steps with --platform visionos
```

Job `name:` values are the check names to hand the owner: **`Build macOS`** and **`Build visionOS`** (unique among all workflows' job names: `Test`, `Lint`, `Deploy`, `Announce`, `AltStorePAL`, `Check`, `Probe`, `Release Notes`' job, the live check and the UI test matrix names). Fix them in a workflow-shape test (below). `[ASSUMED]` `timeout-minutes: 90` (runner-probe uses 90, test 210); no timing exists for a full build on the hosted runner, the gate's first run is the measurement.

1. **No `paths`, no `types` filter that excludes a head update, no message condition.** `pull_request` defaults to `opened`, `synchronize`, `reopened`; a `ready_for_review` run is not needed because a draft PR runs too.
2. **Fork condition.** `github.event.pull_request.head.repo.full_name != github.repository` `[ASSUMED]` (standard payload field; if a fork was deleted the field is null, the comparison is true, the job runs and checkout fails visibly). A pull request from a fork runs with a read-only token and no secrets, and the job needs none: this is `pull_request`, never `pull_request_target`.
3. **Two jobs or one.** Recommended two, for attributable failures and wall time. A single job `Build platforms` is equally valid; the cost is the slot count (4 of 5 hosted slots per push with `Test` and `Lint`, versus 3). Either way the names are fixed once handed over.
4. **SDK presence check (SC2, D-06)** is the script's first action, before any build: `xcodebuild -showsdks` must contain `-sdk macosx` followed by a digit (macOS job) or `-sdk xrsimulator` followed by a digit (visionOS job). On this machine the visionOS line is `Simulator - visionOS 27.2          	-sdk xrsimulator27.2`. Failure message: "The runner image has no visionOS Simulator SDK (xrsimulator): select an image with Xcode 27.2's visionOS platform, or add `xcodebuild -downloadPlatform visionOS` as `lint.yml` does for iOS." Do **not** add the download step: the build needs only the SDK (proven here with no runtime installed), and the published image readme lists the SDK (`[CITED: 21-CONTEXT.md environment facts]`). SC2's "after a check that the runner has the platform" is met by this step running first in the first run; if the owner wants the check before any build is pushed, a one-off probe push in the style of `runner-probe.yml` needs the owner's go-ahead (AGENTS.local.md: every push).
5. **Script `Scripts/lint/platform_build_check.py`** (new), importing `findings`, `judged`, `ordered`, `build_environment`, `annotate`, `summary`, `Finding` from `lint_check.py` (same directory, so `import lint_check` works when run as a script) so the zero-warning bar and the third-party-warning allowance are one implementation (`Scripts/lint/lint_check.py` docstring: "A warning is allowed where the file it points at belongs to a package the build fetched"). It runs the two schemes in order (`AppFeature`, then `EhPanda`, sharing one derived data folder so the second only adds the app), with the commands above, writes `<output>/build-<scheme>.log`, and fails on any finding or a non-zero status. Its tests (`Scripts/lint/test_platform_build_check.py`) are found by `lint.yml`'s "Test the scripts" step with no workflow change (it discovers every `test_*.py` directory).
6. **Workflow-shape test** (new, in `actions-tool/tests/`, same style as `test_workflows.py`): pins `name: Build macOS` and `name: Build visionOS`, asserts no `[skip test]`, no `paths`, no `head_commit.message` anywhere in the file, `push.branches == ['**']`, the `pull_request` trigger and the fork condition, `permissions: contents: read`, and only allowed actions. This is the guard for D-05 ("nothing renames them afterwards") and D-18.
7. **Landing order.** The gate runs on every push of every branch, so it must land only when both builds are green locally, otherwise every intermediate push of the phase branch is red. Plan it as the last or second to last wave. The owner adds the two names to the `develop` and `main` rulesets only after the first run exists (the picker lists checks seen in the repository recently) and after point 8 is observed.
8. **Two things to settle with one real PR (checkpoint, needs the owner's push go-ahead):**
   a. *Duplicate names on a same-repository PR.* The push run reports `Build macOS`; the `pull_request` run reports a *skipped* `Build macOS` on the same commit. Success-for-skipped is documented; how two same-named check runs combine for a required check is not (`[ASSUMED]` unknown). If it turns out that the skipped one can satisfy the requirement while the push run is still building or has failed, use option C below.
   b. *Bot pull requests.* `dependencies.yml` creates its PR with `peter-evans/create-pull-request@v8` and `token: ${{ github.token }}`. `[VERIFIED: fetched docs.github.com]` the token's events start no `push` run, and the PR's own `pull_request` event creates runs that wait for a maintainer's "Approve workflows to run". On approval the gate's `pull_request` job runs, finds a same-repository head and is skipped (reports success) with no build. Options: (A) add `|| github.event.pull_request.head.ref == 'update-dependencies'` to the job condition so the approved run really builds (the one PR kind most likely to break a platform compile, since it bumps package pins); (B) accept that such a PR is built by a manual push to its branch; (C) drop the same-repository skip and let branch PRs build twice (breaks "not built twice" in D-17, costs two more slots per PR, unambiguous). Recommendation: A, plus the observation in 8a. This is a planner and owner decision because it touches D-17's wording.
9. **First-time contributors.** `[ASSUMED]` a fork PR from a first-time contributor waits for a maintainer to approve the workflow run, so the required check shows "Expected" until then. The repository's setting could not be read: `gh api repos/<owner>/<repo>/actions/permissions/fork-pr-contributor-approval` returned HTTP 403 `Resource not accessible by integration` with the line `hint: GitHub access to ` followed by the repository slug, reported as printed; nothing was worked around.
10. **Concurrency and cancel.** `test.yml` and `lint.yml` declare none. Do not add `cancel-in-progress` to this workflow: a cancelled run on `develop` or `main` leaves the superseded commit without its required check.

## SwiftLint boundary rule (`uikit_boundary`)

Verified by running the project's own SwiftLint 0.65.1 (the build plug-in's binary) over the tree, from the root and from a module directory with its `parent_config` chain (how `lint_check.py` and the plug-in run it), on a scratch copy of the root config with the rule appended after `unchecked_subscript_index_access`.

```yaml
  # Bans UIKit and AppKit in a shared module (Phase 21 D-08, D-09): the platform differences are reached through the
  # neutral vocabulary, and the code that names a platform type sits in a `Platform` directory or on this list.
  uikit_boundary:
    name: "UIKit Boundary"
    regex: '\bimport\s+(?:UIKit|AppKit|BackgroundTasks)\b|\bUI(?!Test|Bindable\b|Binding\b)[A-Z]\w*|\bNS(?:Image|Color|Pasteboard|Font|Application|Window|View|Screen|Workspace)\b|\b(?:Color|Image)\(\s*(?:ui|ns)(?:Color|Image)\s*:|\bBG(?:Task|ContinuedProcessing)\w*'
    message: "UIKit and AppKit stay out of shared modules. Use the neutral vocabulary (PlatformImage, Color(system:), InterfaceStyle, HapticsClient, ClipboardClient, ApplicationClient), or move the platform code into a Platform directory or an allow-listed iOS-only file (D-08)."
    # `excluded` matches file paths, not source text.
    excluded:
      # Both twins of one vocabulary value or live client (UIKit and AppKit), and iOS-only code with its non-iOS twin
      # beside it: a regex cannot see `#if`, so such code lives in its own file in a `Platform` directory.
      - ".*/Sources/[^/]+/(?:[^/]+/)*Platform/.*"
      # The app shell must name the platform delegate adaptor.
      - ".*/App/EhPandaApp\\.swift$"
      # iOS-only targets and test code (tests run on iOS only until MAC-16 and VISION-07).
      - ".*/ShareExtension/.*"
      - ".*/AppPackage/Tests/.*"
      - ".*/EhPandaUITests/.*"
      # Test-only, iOS-only modules (UIKit render-server capture and measurement).
      - ".*/Sources/(?:VisualSnapshotSupport|CatalogTextSupport|TestingSupport)/.*"
    excluded_match_kinds:
      - comment
      - doccomment
      - string
    severity: error
```

- **Why a broad `UI[A-Z]` token and not a type list.** Any new UIKit-family symbol is caught without anyone extending a list (SC3); `UIKit`, `UIViewRepresentable`, `UIApplicationDelegateAdaptor` and `UIHostingController` are all `UI` plus a capital. The three legitimate exceptions in the tree are `UITest...` (the repository's own `UITestAutomation`, `UITestStubURLProtocol`), `UIBindable` and `UIBinding` (SwiftNavigation's names, used by `HomeFeature`, cross-platform). Python `re` check of the pattern: 13 must-match strings match, 11 must-not-match strings do not; the only false positive found is the identifier `UIKitNavigation` (no use in the tree).
- **AppKit and BackgroundTasks.** D-discretion answered: ban `import AppKit` and the AppKit types the vocabulary replaces (an explicit list, never `NS[A-Z]`, because `NSLock`, `NSCache`, `NSAttributedString` and friends are Foundation), and `import BackgroundTasks` with `BGTask*` and `BGContinuedProcessing*`, which makes D-09's "continued-processing live value" an allow-list (`Platform`) member. SwiftUI's own `Color(uiColor:)` and `Image(uiImage:)` initializers are banned by the fourth alternative (31 sites).
- **Today's tree:** `[VERIFIED: ran]` 449 hits under `AppPackage/Sources` including 180 in `VisualSnapshotSupport` and 20 in `CatalogTextSupport` (allow-listed above), so **249 hits in 71 production files of 21 modules** (the `BackgroundTasks` and `BG` alternatives add the 9 hits of `ContinuedTaskScheduling.swift`), plus 1 in `App/EhPandaApp.swift` (`@UIApplicationDelegateAdaptor`) and 2 in `ShareExtension` (all allow-listed), 604 in `AppPackage/Tests` and 59 in `EhPandaUITests` (allow-listed). The inventory below is this list by file.
- **Path matching verified from a module directory:** a probe `AppTools/Platform/Probe.swift` with `import UIKit` produced no violation; `AppTools/ProbeOutside.swift`, `AppTools/PlatformX.swift` (a file whose name merely contains "Platform") and `AppFeature/UITestSupport/NotPlatform/Probe.swift` each produced one; `AppFeature/UITestSupport/Platform/Probe.swift` (nested) produced none. The `excluded` regex therefore works with the absolute paths the plug-in passes, like `analytics_sdk_import_boundary`.
- **Full allow-list run:** with exactly the `excluded` list above, `App`, `ShareExtension`, `AppPackage/Tests`, `EhPandaUITests`, the three test-only modules, `Scripts/visual` and `AppPackage/Package.swift` each report 0, and `AppPackage/Sources` reports 249.
- **Order matters.** The rule at `severity: error` runs in every module's build through the plug-in, so landing it before the migration breaks the build with 249 errors. `[VERIFIED: incidental]` while the probe rule sat in the scratch root config, module-scheme builds that compile otherwise (for example `OSLogExt` on the visionOS Simulator) failed with `UIKit Boundary Violation` errors from `AppTools`, a dependency, which also shows the rule fails a local build on any platform before CI. It lands in the last wave.
- **No `swiftlint:disable`** anywhere (AGENTS.md). `swiftlint_disable_requires_reason` shows the repository does keep a few reasoned disables (for example `DeviceType.swift:7`), but this phase adds none.
- **A test for the rule.** The repository has no unit test for any custom rule. Add `Scripts/lint/test_uikit_boundary.py`: read the `uikit_boundary` block of `.swiftlint.yml` (regex and `excluded` lines with a small parser, no YAML library is assumed), assert the must-match and must-not-match samples above with Python `re` (ICU and Python agree on this pattern's constructs), and assert that every non-glob `excluded` path exists in the tree, so a renamed file cannot leave a dead allow-list entry. It runs in `lint.yml`'s script-test step with no workflow change.
- **AGENTS.md (D-08 layer 2), proposed text** for "Programming Instructions": "**Platform boundary**: Shared modules reach the differences between iOS, macOS and visionOS through the neutral vocabulary in `AppTools` (`PlatformImage`, `PlatformColor`, `Color(system:)`, `InterfaceStyle`), the haptic enums of `HapticsClient` and the clients (`ApplicationClient`, `ClipboardClient`, `DeviceClient`, `BackgroundProcessingClient`). Do not import UIKit or AppKit and do not name a UIKit or AppKit type in a shared file: extend the vocabulary, or put the platform code, with its non-iOS twin, in a `Platform` directory of the module (or add the file to the `uikit_boundary` allow-list in `.swiftlint.yml` with its reason). The `Build macOS` and `Build visionOS` checks fail a change that does not compile on those platforms."

## Neutral vocabulary: shapes and homes

Everything under `Platform/` is on the allow-list; types and extensions that need no platform import sit beside it.

| Item | Home (new files) | Shape | iOS and visionOS | macOS |
|---|---|---|---|---|
| Image | `AppTools/Platform/PlatformImage.swift` | `public typealias PlatformImage = UIImage` under `#if canImport(UIKit)`, `= NSImage` under `#elseif canImport(AppKit)`. Neutral surface on top: `init?(imageData: Data)`, `cgImageValue: CGImage?` (not `cgImage`: on the alias that name is UIKit's own property and an extension member of the same name would clash), `pixelSize: CGSize`, `Image(platformImage:)`, `cropping(size:offset:)`, `withRoundedCorners(radius:)` (moved from `AppTools/Extensions.swift:109-147`), `init(named:)` for the two `UIImage(named:in:with:)` bundle lookups | UIKit calls exactly as today (parity) | `NSImage(data:)`, `cgImage(forProposedRect:context:hints:)`, `Image(nsImage:)`, drawing through `NSImage(size:flipped:drawingHandler:)` (D-11 "image conversion" real) |
| Color | `AppTools/Platform/PlatformColor.swift` | `public typealias PlatformColor = UIColor / NSColor`; `Color(platformColor:)`; `Color(system: SystemColor)` with `SystemColor` cases `gray, gray2, gray3, gray4, gray5, gray6, secondaryBackground, groupedBackground, secondaryFill, darkGray, lightGray, teal, indigo` (the named colors of the 28 `uiColor:` sites); `Color(light: Color, dark: Color)` for the five `UIColor { traits in ... }` sites (`BlockedCommentCard` x2, `ReportFormView`, `FirstLaunchContinueButton`, `UserRatingTint`) | maps to the same `UIColor` constants as the sites use today (pixel parity, D-15 expects no changed picture) | `NSColor` equivalents; the numbered grays and `secondaryBackground`/`groupedBackground` have no AppKit constant, so give them fixed dynamic sRGB values equal to the iOS values (a neutral choice, not a Mac look, D-16) `[ASSUMED]` the iOS values are the commonly documented ones, so verify by a hosted test that resolves each `UIColor` in light and dark and compares |
| Interface style | `AppTools/InterfaceStyle.swift` | `public enum InterfaceStyle: Sendable, Equatable, CaseIterable { case unspecified, light, dark }`; `PreferredColorScheme.interfaceStyle` replaces `userInterfaceStyle` (`AppModels/Persistent/Setting.swift:333`, drops `public import UIKit` at `:4`); `ApplicationClient.setUserInterfaceStyle` takes `InterfaceStyle` | window override as `ApplicationClient.swift:90-102` does today | `NSApplication.shared.appearance` set to `nil`, `.aqua` or `.darkAqua` (D-11 real now) |
| Haptic style | `HapticsClient/HapticImpact.swift`, `HapticNotification.swift` | `public enum HapticImpact: Sendable, CaseIterable { light, medium, heavy, soft, rigid }`, `public enum HapticNotification: Sendable, CaseIterable { success, warning, error }`; the two closure types and `Reducer.haptics(style:)` (`Reducer+Haptics.swift:9`) use them | `HapticsClient/Platform/HapticsClient+UIKit.swift`, `#if os(iOS)`: today's `UIImpactFeedbackGenerator` and `UINotificationFeedbackGenerator` mapping | `live = noop` with the D-12 reason in code (macOS and visionOS) |
| Pasteboard | no new type; `ClipboardClient/Platform/Pasteboard+UIKit.swift` and `+AppKit.swift`; `saveImage` takes `PlatformImage` | public API unchanged apart from the image type | `UIPasteboard.general` as `ClipboardClient.swift:29-65` | `NSPasteboard.general`: `changeCount`, `clearContents` then `setString(_:forType:.string)`, `readObjects(forClasses:[NSURL.self])` for the URL, `writeObjects([image])`, `setData(_:forType:)` for animated data `[ASSUMED]` API shapes, to be checked at compile |
| Background processing | `BackgroundProcessingClient/Platform/ContinuedTaskScheduling+BackgroundTasks.swift` | the protocol, the `ContinuedTaskScheduling` struct and the session store stay shared and untouched; only `live` and `SystemContinuedTask` (lines 60-168, everything that names `BGTaskScheduler` or `BGContinuedProcessingTask`) move | `#if os(iOS)` today's `live` | `live` whose `register` returns `false` (the refused-registration arm that already ends the session with `.unavailable`, `ContinuedProcessingSession.swift:194,217,280`), so downloads take the foreground path (D-12); both macOS and visionOS |
| App and device values | `ApplicationClient/Platform/`, `DeviceClient/Platform/` | public closures unchanged; `DeviceType.init(idiom: UIUserInterfaceIdiom)` (public, `DeviceType.swift:11`) and `InterfaceOrientation.init?(_: UIInterfaceOrientation)` become `Platform` internals | `openURL`, `hideKeyboard`, orientation as today; alternate icons: no-op on visionOS (D-12) | `openURL` = `NSWorkspace.shared.open` (real, D-11); `hideKeyboard`, `openSettings`, `openFileApp`, `interfaceOrientation` neutral with a comment naming Phase 26 (D-13); alternate icons no-op (D-12) |

Notes:
- **visionOS needs almost no twin of its own.** UIKit exists there, so the UIKit branch (`#if canImport(UIKit)`) serves iOS and visionOS; the only visionOS exceptions found are haptics, continued processing, `UIHingeInteraction` (needs visionOS 27.1 while the floor is 27.0), `UISheetPresentationController.Placement.leading/.trailing`, and `Translation`. This halves the AppKit work to macOS only. Use `canImport(UIKit)` consistently: `ColorCodable.swift:2,6` uses `os(iOS)` and `os(macOS)`, which leaves visionOS in neither branch.
- **Haptic additions for Phase 23 (intensity, selection tick):** recommended **not now**. Each is one closure in `live`, `noop` and `unimplemented` of a struct whose platform values already exist, and Phase 23 owns the semantics. Adding them now ships untested dead API.
- **Fonts (outside the D-10 list):** `TitleWidowGuard.guarded(_:width:font:)` and `boldFont(_:at:)` are public and name `UIFont` (`TitleWidowGuard.swift:32,40`), used by two callers (`BlockedUsersView.swift:103`, `FirstLaunchGateView.swift:138`). Recommended: public API in neutral terms (`textStyle: Font.TextStyle`, `bold: Bool`, `at: DynamicTypeSize`), the `UIFont`/`NSFont` measurement private in `AppComponents/Platform/`. `FirstLineCapAlignment` and `LiveTextTextLayout` use `UIFont` internally and move the same way. A public `PlatformFont` alias is the alternative; the owner did not list fonts, so keep it internal.
- **Representables and stand-ins (each in its module's `Platform/` with a non-UIKit twin whose comment names the phase, D-13):** `ActivityView` (3 call sites: macOS twin presents `ShareLink`-style sharing or an explicit no-op naming Phase 26), `SessionWebView` (2 sites), `ChallengeWebView` and `WebView` (the `WebView(WebPage)` spike is Phase 26, deferred), `WindowDeviceObservation` (3 call sites; the twin reports `.mac` or `.vision` once), `HomePaneSheet` (2 call sites; the twin is a plain SwiftUI sheet), `LeadingGalleryAnchor` (the twin does nothing, comment names Phase 26).
- **`AppDelegate`.** `AppDelegateReducer.swift:47` is `public class AppDelegate: UIResponder, UIApplicationDelegate`; `RootView(appDelegate:)` and `App/EhPandaApp.swift:4` (`@UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate`) use it. Extract the shared part (store creation, launch work) into a neutral helper; `AppFeature/Platform/AppDelegate+UIKit.swift` keeps the UIKit class, `AppDelegate+AppKit.swift` is a minimal `NSObject, NSApplicationDelegate` twin exposing the same `store`; the shell chooses the adaptor with `#if os(macOS)`. `handleEventsForBackgroundURLSession` stays iOS (`[ASSUMED]` available on visionOS; confirm at compile).
- **`UITestSupport` (DEBUG):** `CaptureDiagnostics.swift` (UIViewRepresentable/UIView probe, 747 lines), `UITestStubURLProtocol.swift` (UIColor drawing), `CaptureScenePreparation.swift` and `UITestAutomation.swift` (one idiom read each) call UIKit. Shared callers: `AppReducer.swift:155,429` (`shouldDetectClipboardURL`), `AppDelegateReducer.swift:52,57`, `RootView.swift:58,60`. Recommended: move the UIKit-using code into `UITestSupport/Platform/` guarded `#if DEBUG && os(iOS)`, keep the call-site API with a non-iOS stub, and read the idiom through `DeviceClient`.
- **Moving `subunitsPerUnit`:** see headline 2; not required.

## Wrapper modifiers (SwiftUI symbols missing on one platform)

Counts are `grep` totals over `AppPackage/Sources` (excluding test-support modules) this session; platform availability from PLATFORMS.md 2.4 `[CITED: .planning/research/PLATFORMS.md]` (type-checked there against the 27.2 SDKs).

| Symbol family | Sites | Missing on | Shim (home `AppTools`, `#if` inside, neutral form per D-16) | Modules |
|---|---|---|---|---|
| `scrollEdgeEffectStyle`, `scrollEdgeEffectHidden` | 69 | visionOS | one modifier that applies the AGENTS.md policy value on iOS and macOS and is a no-op on visionOS; the Scroll-edge policy text and `SCROLL-EDGE-INVENTORY.md` name it in the same plan | SettingFeature 20, GalleryFeature 17, ReadingFeature 5, HomeFeature 5, AppFeature 5, DownloadsFeature 3, SearchFeature 2, QuickSearchFeature 2, GalleryListComponents 2, AppComponents 2, and 1 each in ReadingSettingFeature, MyTagEditor, FiltersFeature, FavoritesFeature, DateSeekFeature |
| `glassEffect`, `.buttonStyle(.glass...)`, `GlassEffectContainer` | 29 | visionOS | shim: glass on iOS and macOS, plain material on visionOS | GalleryFeature 10, AppComponents 6, ReadingFeature 4, SettingFeature 3, HomeFeature 3, SystemNotification 1, DownloadsFeature 1, DateSeekFeature 1 |
| `topBarLeading`, `topBarTrailing`, `.bottomBar` | 30 + 8 | macOS | placement helpers (`.navigation`, `.primaryAction`, `.automatic`) | HomeFeature 10, SettingFeature 8, SearchFeature 5, ReadingFeature 5, GalleryFeature 3, QuickSearchFeature 2, FavoritesFeature 2, DownloadsFeature, AppFeature, AppComponents |
| `navigationBarBackButtonHidden`, `toolbarBackground(for:)`, `toolbarVisibility(for:)` (`.statusBar` also missing on visionOS) | 4 | macOS, visionOS (`.statusBar`) | `#if` in a shim | ReadingFeature 3, SettingFeature 1 |
| `fullScreenCover` | 5 | macOS | presentation shim: cover on iOS and visionOS, a sheet on macOS until the Phase 27 reader window | GalleryFeature 3, ReadingFeature 1, DownloadsFeature 1 |
| `keyboardType`, `textInputAutocapitalization`, `listStyle(.insetGrouped)` | 15 + 2 | macOS | tiny shims | SettingFeature 6, MyTagEditor 4, AppComponents 3, GalleryFeature 2, QuickSearchFeature, DownloadsFeature |
| `hoverEffect` family | 11 (7 in `InteractiveHover.swift`) | macOS | already one home; give it a macOS branch that draws nothing (the file header says "The package is iOS-only, so there is no macOS branch", update it) | AppTools, GalleryListComponents 2, GalleryFeature 2 |
| `.inspector` | 2 | visionOS | sheet or inline pane on visionOS | DownloadsFeature |
| `navigationSubtitle`, `toolbarRole`, `ToolbarSpacer`, `toolbarMinimizationBehavior`, `visibilityPriority`, `sharedBackgroundVisibility`, `toolbarVerticalCompressionBehavior`, `axisBehavior`, `largeSubtitle` | 12 | visionOS | `#if !os(visionOS)` at the call site (single sites) | ReadingFeature 4, AppComponents 4, SettingFeature 2, GalleryFeature 1, AppFeature 1 |
| `EditMode` | 6 | macOS (`EditMode` is iOS and visionOS only, PLATFORMS.md section 5) | `#if` at the sites | QuickSearchFeature 5, SettingFeature 1 |
| Translation framework | 3 files + `LiveTextView` | visionOS | `#if os(visionOS)` inside `LiveTextTranslation`, feature off, behind the existing client seam | LiveTextTranslation, ReadingFeature |

Expected after the layers below compile: the milestone research estimated another dozen symbols in the upper modules; they appear one layer at a time (see the rule of iteration under "Wave order").

## UIKit inventory per module (what must move)

From the rule run: 249 hits in 71 production files. Lines are `file: tokens`. "Move" means into the module's `Platform/` (or onto the vocabulary).

- **AppTools (23):** `ColorCodable.swift` (NSColor/UIColor typealias, both imports: becomes the `PlatformColor` home), `DataCache.swift` (`UIApplication.didReceiveMemoryWarningNotification` and `didEnterBackgroundNotification` observers: a `Platform` helper; macOS has no memory warning, observe `NSApplication.didResignActiveNotification` or nothing, with a comment), `DeviceType.swift` (`init(idiom:)`), `Extensions.swift` (`UIApplication.endEditing`, `UIImage.cropping/withRoundedCorners`, `UIGraphicsBeginImageContextWithOptions`, `UIBezierPath`).
- **AppModels (14):** `Gallery/UserRatingTint.swift` (`UIColor { traits in ... }`, `UIColor(hex:)`: becomes `Color(light:dark:)`), `Persistent/Setting.swift` (`UIUserInterfaceStyle`, `public import UIKit`).
- **AnimatedImageFeature (4):** `AnimatedImage+.swift` (`UIImage` extension `hasAnimatedFrames`, `animatedSourceData`, `decodedImage`, `public import UIKit`); adds the `AppTools` dependency in `Package.swift` for the alias.
- **HapticsClient (5):** `HapticsClient.swift`, `Reducer+Haptics.swift`.
- **ApplicationClient (11):** `ApplicationClient.swift` (`UIApplication.shared` x7, `UIUserInterfaceStyle`, `UIWindow`, `UIWindowScene` x2).
- **ClipboardClient (12):** `ClipboardClient.swift` (`UIPasteboard.general` x10, `UIImage` x2).
- **DeviceClient (7):** `DeviceClient.swift` (`UIDevice`, `UIApplication`, `UIWindowScene`, import), `InterfaceOrientation.swift` (`UIInterfaceOrientation`).
- **ImageClient (1), LibraryClient (6):** `ImageClient.swift:11` (`ImageAsset.image`), `LibraryClient.swift` (`cachedImage`, `analyzeImageColors`, the Kingfisher and SDWebImage cache helpers).
- **BackgroundProcessingClient:** `ContinuedTaskScheduling.swift` (`import BackgroundTasks`, `BGTaskScheduler`, `BGContinuedProcessingTask*`: no UI-prefixed token, so the base rule found none; the added `BG` alternative flags it).
- **AppComponents (54):** `ActivityView.swift`, `FirstLaunchContinueButton.swift`, `FirstLineCapAlignment.swift` (13), `GalleryCover.swift`, `LibraryTitleMenuIndicator.swift`, `NewDawnView.swift` (4), `Placeholder.swift`, `PreviewImageView.swift` (7: `UIImage` cache and thumbnail), `SessionWebView.swift`, `SettingTextField.swift`, `TitleWidowGuard.swift` (8), `ViewModifiers.swift` (`public import UIKit`; Kingfisher processors use the image extensions), `WindowDeviceObservation.swift` (6).
- **AppFeature (25):** `DataFlow/AppDelegateReducer.swift` (6), `FirstLaunch/AgeWallView.swift` (`UIImage(named:)`, `Image(uiImage:)`), `UITestSupport/*` (17, DEBUG).
- **GalleryFeature (18):** seven reducers that only `import UIKit` (`ArchivesReducer`, `CommentsReducer`, `GalleryInfoReducer`, `GalleryReducer+Actions`, `+Download`, `+Fetch`, `TorrentsReducer`: remove the import, they do not name a UIKit type; `[ASSUMED]` verified per file at compile), `Components/PreviewThumbnail.swift`, `GalleryView+Subviews.swift` (3), `Components/TagDetailView.swift` (`UIApplication.shared.open`: use `ApplicationClient`), `Moderation/BlockedCommentCard.swift`, `ReportFormView.swift`.
- **GalleryListComponents (5):** `GalleryDetailCell.swift`, `GalleryThumbnailCell.swift`.
- **HomeFeature (10):** `HomePane.swift` (`UISheetPresentationController.Placement`), `HomePaneSheet.swift`, `ToplistsReducer.swift` (import only), `GalleryCardCell.swift` (`ColorfulPreset ... Color(uiColor:)`), `HomeGalleryInformation.swift`.
- **LiveTextTranslation (14):** `LiveTextTextLayout.swift` (`UIFont`), `LiveTextTranslationPreviews.swift` (DEBUG, `UIGraphicsImageRenderer`, `UIColor`: drawing helper, move or `#if canImport(UIKit)`).
- **ReadingFeature (6):** `ReadingReducer.swift:37` (`case image(UIImage)`), `ReadingView.swift` (2 `Color(uiColor:)`), `ReadingViewComponents.swift` (`UIImage`, `Image(uiImage:)`).
- **SearchFeature (8):** `LeadingGalleryAnchor.swift`.
- **SettingFeature (15):** `ChallengeWebView.swift`, `WebView.swift`, `AccountSettingReducer.swift` and `LaboratorySettingReducer.swift` (import only), `AppearanceSettingView.swift` (`UIImage(named:)`), `BlockedUsersView.swift`, `AppActivityLogsView.swift`, `SettingView.swift`, `LoginView.swift` (3).
- **DateSeekFeature (1), DownloadsFeature (1):** import-only reducers.
- **No UIKit-family site, but affected:** `DownloadClient` (reads `ContinuedProcessingSession.subunitsPerUnit`, fine on every platform), `FavoritesFeature`, `SearchFeature` other files, `QuickSearchFeature`, `FiltersFeature`, `MyTagEditor`, `SystemNotification`, `ReadingSettingFeature` (SwiftUI symbols only).
- **Outside the package:** `App/EhPandaApp.swift` (`@UIApplicationDelegateAdaptor`), `ShareExtension/ShareViewController.swift` (iOS-only target, untouched).
- **Tests that name UIKit types:** 13 files outside `VisualSnapshotTests` (AppModelsTests, DownloadsFeatureTests x4, GalleryFeatureTests x2, HomeFeatureTests, HostedViewTests x2, ImageClientTests, ImageColorsTests, LiveCheckTests); the aliases keep them compiling on iOS, so they are not a prerequisite.

## Wave order

Order from the module dependency graph computed from `swift package describe` (levels, bottom first): L0 `AnimatedImageFeature`, `AppTools`, `AutomationIdentifiers`, `HapticsClient`, `ImageColors`, `LegacyCFReadStream`, `MarkdownExt`, `PreviewSupport`, `Resources`, `SFSafeSymbolsExt`; L1 `ApplicationClient`, `ClipboardClient`, `DeviceClient`, `OSLogExt`, `UserDefaultsClient`; L2 `AppModels`, `BackgroundProcessingClient`; L3 `AppLaunchAutomationClient`, `CookieClient`, `CrashReporting`, `DateSeekFeature`, `FileClient`, `ImageClient`, `LibraryClient`, `LiveTextTranslation`, `LogsClient`, `ParserFeature`, `ReadingSettingFeature`, `TagTranslationFeature`; L4 `AnalyticsClient`, `AppComponents`, `NetworkingFeature`; L5 `DFClient`, `DownloadClient`, `EhSettingClient`, `FiltersFeature`, `GalleryClient`, `GalleryListComponents`, `MyTagsClient`, `QuickSearchFeature`, `SystemNotification`; L6 `MyTagEditor`, `ReadingFeature`; L7 `GalleryFeature`; L8 `DownloadsFeature`, `FavoritesFeature`, `HomeFeature`, `SearchFeature`, `SettingFeature`; L9 `AppFeature`.

Rule of iteration: a module scheme only compiles when its dependencies do, so each plan ends with `xcodebuild build -scheme <Module>` green on macOS and the visionOS Simulator for every module it touched, plus the iOS parity commands. A new plan can reveal symbols the layer above hides; keep a short "discovered" list in each summary.

| Wave | Plans (suggested) | Proof at the end |
|---|---|---|
| 1 | **21-01** package platforms and app target settings, `ShareExtension` filter, iOS parity baseline run (`FeatureTests`, `lint_check.py`) recorded before any code change. **21-02** `platform_build_check.py` and its tests, the macOS and visionOS red baseline recorded (parallel with 21-01, no source touched) | settings table above; scheme builds for iOS unchanged |
| 2 | **21-03** `AppTools`: `PlatformImage`, `PlatformColor`, `Color(system:)`, `Color(light:dark:)`, `InterfaceStyle`, `DeviceType` internals, `DataCache` lifecycle helper, `endEditing`, the view-modifier shims (scroll edge, glass, toolbar, keyboard, cover, inspector, hover branch) | `-scheme AppTools` green on both platforms |
| 3 | **21-04** `HapticsClient` (enums, `Platform` live, `Reducer.haptics`); **21-05** `AnimatedImageFeature` (add `AppTools` dependency); **21-06** `ApplicationClient`, `ClipboardClient`, `DeviceClient`. These are independent after wave 2 | each module scheme green |
| 4 | **21-07** `AppModels` (`UserRatingTint`, `Setting`/`PreferredColorScheme`, `SettingFeature` call sites of `userInterfaceStyle`) and `BackgroundProcessingClient` (`Platform` live); **21-08** `ImageClient`, `LibraryClient`, `LiveTextTranslation` (Translation seam, fonts), `DateSeekFeature`, `ReadingSettingFeature` | green; `FeatureTests` for the touched modules on iOS |
| 5 | **21-09** `AppComponents` (the largest: web view, activity sheet, window probe, fonts, images, colors, shims adoption) and `SystemNotification`, `GalleryListComponents` | green |
| 6 | **21-10** L5 and L6 modules (`QuickSearchFeature`, `FiltersFeature`, `MyTagEditor`, `ReadingFeature`, `DownloadClient` check), **21-11** `GalleryFeature` (L7) | green |
| 7 | **21-12** `HomeFeature` (pane sheet), `SearchFeature`, `FavoritesFeature`, `DownloadsFeature`, `SettingFeature` (web views, colors) | green |
| 8 | **21-13** `AppFeature` (delegate split, `UITestSupport`) and `App/EhPandaApp.swift`; both full gates green locally (`AppFeature` and `EhPanda` schemes, both platforms, zero warnings) | the full gate command above, twice |
| 9 | **21-14** the `uikit_boundary` rule (clean tree), AGENTS.md rules (platform boundary, scroll-edge policy text if the shim is named), `SCROLL-EDGE-INVENTORY.md`, `Scripts/visual/README.md` ("CI workflows" table and "PR checks" sentence that names only `test.yml` and `lint.yml`); **21-15** `platforms.yml`, its shape test, then the owner-approved push, the first run, the PR checkpoint of "CI gate" point 8, and the check names handed to the owner; **21-16** the D-15 advisory report over every scenario at the default slice (`python3 Scripts/visual/snapshot_advisory.py --all --phone 'EhPanda iPhone Air' --pad 'EhPanda iPad Pro 11-inch (M5)' --out .capture/advisory/phase-21`), linked in the verification record | rule: zero violations and the rule sees a planted violation; gate green on the pushed branch; report with no changed picture |

Plans 21-04 to 21-06 and the parts of 21-07 to 21-12 that touch different modules can run as parallel plans within a wave. Reducer-owned modules keep the `Reducer` suffix rule; no new module is added, so no new `.swiftlint.yml` is needed (AGENTS.md "SwiftLint coverage for new modules" does not trigger).

## Architecture Patterns

### System architecture (build and boundary)

```
 push / fork pull_request / dispatch
              |
              v
   .github/workflows/platforms.yml  (jobs: Build macOS, Build visionOS)
              |
              v
   SDK check (xcodebuild -showsdks: macosx / xrsimulator)  --fail--> clear message
              |
              v
   Scripts/lint/platform_build_check.py
      xcodebuild build -scheme AppFeature  (all 50 production modules)
      xcodebuild build -scheme EhPanda     (app target, no ShareExtension)
              |
        compiler output --> lint_check.findings/judged --> zero warnings in repository code
              |
              v
   green or a root-error summary + annotations

 Each module build also runs the SwiftLint plug-in:  root .swiftlint.yml --> uikit_boundary (error)
 Shared code --> AppTools vocabulary / clients --> Platform/ twins (UIKit | AppKit | no-op)
```

### Recommended structure
```
AppPackage/Sources/
  AppTools/            InterfaceStyle.swift, View+PlatformShims.swift ...
  AppTools/Platform/   PlatformImage.swift, PlatformColor.swift, DataCache+Lifecycle.swift, EndEditing.swift
  HapticsClient/       HapticImpact.swift, HapticNotification.swift, HapticsClient.swift
  HapticsClient/Platform/  HapticsClient+UIKit.swift   (#if os(iOS), non-iOS live = noop)
  ClipboardClient/Platform/ Pasteboard+UIKit.swift, Pasteboard+AppKit.swift
  ApplicationClient/Platform/, DeviceClient/Platform/, BackgroundProcessingClient/Platform/
  AppComponents/Platform/  WindowDeviceObservation.swift, ActivityView.swift, SessionWebView.swift, TitleWidowGuard+Font.swift
  HomeFeature/Platform/    HomePaneSheet.swift
  AppFeature/Platform/     AppDelegate+UIKit.swift, AppDelegate+AppKit.swift
Scripts/lint/platform_build_check.py, test_platform_build_check.py, test_uikit_boundary.py
.github/workflows/platforms.yml ; actions-tool/tests/test_platforms_workflow.py
```

### Pattern: both twins in one `Platform` file
**What:** a file in a `Platform` directory holds `#if canImport(UIKit) ... #elseif canImport(AppKit) ... #else ... #endif` for one value. **When:** any UIKit or AppKit name. **Example:**
```swift
// AppTools/Platform/PlatformColor.swift
#if canImport(UIKit)
public import UIKit
public typealias PlatformColor = UIColor
#elseif canImport(AppKit)
public import AppKit
public typealias PlatformColor = NSColor
#endif
```
(Today's `ColorCodable.swift:1-14` is the same idea with `os(iOS)`/`os(macOS)`; switch it to `canImport`.)

### Anti-Patterns to Avoid
- **`#if os(iOS)` inside a shared file that the lint rule scans:** the regex cannot see it; the file would be flagged. Move it to `Platform/`.
- **A wrapper struct around the image or color:** loses library interop and changes iOS code (parity risk).
- **A shim that changes the iOS call:** every shim must expand to exactly today's modifier on iOS (D-14, D-15).
- **Landing the workflow or the rule before the tree is clean.**
- **Renaming a job after the owner has required it (D-05).**

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Zero-warning logic for the gate | a second warning parser | `lint_check.findings`, `judged`, `annotate`, `summary` | One implementation of "a warning inside a fetched package is allowed"; its tests exist (`Scripts/lint/test_lint_check.py`) |
| Image interop | a custom image type | `PlatformImage` alias with SDWebImage's `sd_isAnimated` and `sd_imageData()` and Kingfisher's cache types | Both libraries already return the platform image `[ASSUMED]` for macOS (SDWebImage maps `UIImage` to `NSImage` on macOS); confirm at compile |
| Sharing | a custom activity view on the other platforms | SwiftUI `ShareLink` | Research PLATFORMS.md 5; deferred to Phase 26 for the look |
| Web content | new AppKit web representables | leave a documented stand-in; `WebView(WebPage)` spike in Phase 26 | Deferred by CONTEXT |

## Runtime State Inventory

Not a rename or migration phase; skipped as the template directs. (The one persisted-data question, `Setting.userInterfaceStyle`, is computed and not stored, D-14: no migration.)

## Common Pitfalls

### Pitfall 1: Public import access warnings turn the zero-warning gate red
**What goes wrong:** the package enables `InternalImportsByDefault` and `MemberImportVisibility` (`Package.swift` `sharedSwiftSettings`). The macOS log already shows `HapticsClient.swift:2:8: warning: public import of 'SwiftUI' was not used in public declarations or inlinable code [#UnusedImportAccess]`. After a public API stops naming a UIKit type, its `public import UIKit/SwiftUI` becomes unused-public (a warning on every platform), and a file that used a member through SwiftUI's UIKit re-export now needs a direct import (an error). **How to avoid:** re-check every touched file's imports; build iOS (`lint_check.py`) as well as the two new platforms before a plan closes. **Warning signs:** `UnusedImportAccess` in any of the three logs.

### Pitfall 2: `UIKit` is reachable without `import UIKit`
**What goes wrong:** on iOS, SwiftUI and TCA re-export UIKit, so `ReadingReducer.swift:37` (`case image(UIImage)`), `HapticsClient.swift` and `LibraryClient.swift` use UIKit names without importing it; a grep for `import UIKit` undercounts (32 production files import it, 71 contain a hit). **How to avoid:** use the rule's hit list, not the import list.

### Pitfall 3: Debug-only code is part of the gate
`AppFeature/UITestSupport` and `LiveTextTranslationPreviews.swift` are `#if DEBUG`; the gate builds Debug, so they must compile on macOS and visionOS. A Release-only gate would hide them (and would diverge from `lint_check.py`).

### Pitfall 4: Cascade noise hides the root
One missing module produced 221 failures. The gate summary and local iteration should read the first error of each module and ignore `Unable to resolve module dependency` lines of local modules.

### Pitfall 5: macOS needs `CODE_SIGNING_ALLOWED=NO`
Without it the `EhPanda` scheme fails with "Signing ... requires a development team" even for a Debug build (verified). Pass it on every gate build.

### Pitfall 6: A target without SwiftUI prints an AppIntents notice
The shell-only copy printed `appintentsmetadataprocessor ... warning: Metadata extraction skipped, no AppIntents.framework dependency found`. `lint_check.py`'s `UNLOCATED` pattern would count such a line as a fileless warning that fails the gate. The real app links SwiftUI through `AppFeature`, so it probably does not appear; if it does, handle it in the gate script, not by suppressing a lint rule. `[ASSUMED]` not reproduced with the full app, which cannot link yet.

### Pitfall 7: An automation-created PR passes the required check without a build
See "CI gate" 8b.

### Pitfall 8: The fixed-name promise
The check names are `Build macOS` and `Build visionOS` forever once handed over (D-05); the shape test is the guard.

### Pitfall 9: iOS parity of the shims
A shim on the iOS branch must produce the same modifier chain as today (same order, same arguments); the advisory report (D-15) is the visual proof, `FeatureTests` the behavioral one.

### Pitfall 10: Names on a type alias collide with the platform type's members
`PlatformImage` is `UIImage` on iOS, so a neutral member must not reuse a UIKit name (`cgImage`, `size`, `scale`, `init(data:)`); shared code that still calls `image.cgImage` (`ReadingView.swift:503,522`, `LibraryClient.swift:128`) does not compile on macOS (`NSImage` has no such property) and must move to the neutral member.

### Pitfall 11: Xcode project `platformFilter` syntax
Hand edits to `project.pbxproj` need the exact `platformFilter = ios;` form (verified to be read correctly by Xcode 27.2 here). Edit it with the same two-line change, then confirm `xcodebuild -list` and an iOS Simulator build still work before anything else.

## Code Examples

### The gate's build command, as the script runs it (verified shape)
```sh
xcodebuild build -project EhPanda.xcodeproj -scheme EhPanda -configuration Debug \
  -destination 'generic/platform=visionOS Simulator' \
  -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile \
  -IDEBuildingContinueBuildingAfterErrors=YES \
  -derivedDataPath "$RUNNER_TEMP/platform-visionos/derived-data" ARCHS=arm64 CODE_SIGNING_ALLOWED=NO
```

### The SDK check
```sh
xcodebuild -showsdks | grep -Eq -- '-sdk xrsimulator[0-9]' \
  || { echo "::error::The runner image has no visionOS Simulator SDK (xrsimulator)."; exit 1; }
```

## State of the Art

| Old Approach | Current Approach | Impact |
|---|---|---|
| Separate app targets per platform | One multiplatform target with `SUPPORTED_PLATFORMS` and `platformFilter` | verified to build all three SDKs from one target |
| Removing test-only libraries from `products` | Leave them; the gate schemes do not reach them | headline 1 |
| Build-tool-only lint | A path-allow-listed custom rule plus a compile gate | two independent failures for the same change |

**Deprecated/outdated:** the comment "The package is iOS-only, so there is no macOS branch" in `AppTools/InteractiveHover.swift` becomes false and must be updated with the macOS branch.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The numbered iOS gray and background values the macOS twin copies are the commonly documented ones | Neutral vocabulary (color) | A different gray on macOS only; iOS unaffected (it keeps the UIKit constants); the hosted resolve-and-compare test catches it |
| A2 | `NSPasteboard` call shapes listed | Neutral vocabulary (pasteboard) | Compile error on macOS found in wave 3 |
| A3 | `timeout-minutes: 90` is enough for a full build per platform | CI gate | Gate times out and fails; raise it |
| A4 | `github.event.pull_request.head.repo.full_name` is the right fork test | CI gate 2 | Fork PRs skipped or double-built |
| A5 | How a skipped check run of the same name combines with the push run for a required check | CI gate 8a | A PR could merge without a build; observe one PR before requiring |
| A6 | A first-time fork contributor's workflow waits for approval | CI gate 9 | Check shows Expected until approved |
| A7 | `LD_RUNPATH_SEARCH_PATHS` needs a macOS value | Build settings | Only matters when the Mac app runs (Phase 26) |
| A8 | SDWebImage categories apply to `NSImage` on macOS | Don't hand-roll | `hasAnimatedFrames` and `animatedSourceData` need an AppKit branch |
| A9 | `handleEventsForBackgroundURLSession` and `UIWindow.overrideUserInterfaceStyle` exist on visionOS | Neutral vocabulary | Move that code behind `#if os(iOS)` |
| A10 | The 12 import-only reducers (GalleryFeature 7, SettingFeature 2, `ToplistsReducer`, `DateSeekReducer`, `DownloadsReducer`) use no UIKit type | UIKit inventory | One extra seam |
| A11 | The AppIntents notice does not occur in the full app | Pitfall 6 | The gate needs one filter line |
| A12 | macOS 15.4 and later pasteboard privacy prompts may appear on programmatic reads | Security | Clipboard URL detection behaves differently on Mac; Phase 26 |

## Open Questions

1. **D-02 products removal (needs the owner).**
   - Known: the project's test targets link the two modules as products (`project.pbxproj:1037`, `:1042`); the gate never builds them.
   - Unclear: whether the owner wants them off the product list anyway.
   - Recommendation: do not remove; amend D-02's sentence.
2. **Required-check behavior on duplicate names and bot PRs (needs the owner, one observation).**
   - Known: skipped reports success; `dependencies.yml` PRs start no push run and their `pull_request` runs wait for approval, then skip under D-17.
   - Unclear: how duplicate same-named check runs combine; whether the owner approves those runs.
   - Recommendation: option A of CI gate 8b, observed on one PR before the rulesets change.
3. **Fonts and representables beyond the D-10 list.** Recommendation in "Neutral vocabulary": internal `Platform` code with neutral public APIs; no owner question unless the owner wants a public font type.
4. **`UITestSupport` treatment.** Recommended `Platform` plus non-iOS stubs; alternative is to leave the DEBUG automation host iOS-only by `#if os(iOS)` over whole files, which the rule's `Platform` convention already accommodates.
5. **Fork-approval setting unreadable (hint reported, nothing worked around).** `gh api .../actions/permissions/fork-pr-contributor-approval` returned 403 with `hint: GitHub access to ` and the repository slug.
6. **Build duration on the hosted runner is unknown.** The first run measures it; set the timeout from that.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Xcode, macOS SDK | macOS gate | yes | 27.2 (27B52), `macosx27.2` | none needed |
| visionOS Simulator SDK | visionOS gate | yes (SDK) | `xrsimulator27.2` | none needed |
| visionOS Simulator runtime | tests only | no | not installed | not needed (D-07, build only) |
| SwiftLint binary | rule check | yes, via the build's artifact bundle | 0.65.1 | none |
| Python 3 | gate script, script tests | yes | 3.10 | none |
| Ruby | `actions-tool/tests` (`test_workflows.py` skips without it) | yes | 2.6 (system) | none |
| actionlint | workflow lint | no | not installed | run it in a branch check or review by hand; the repository ships its config |
| `gh` (read-only token) | check names, rulesets | yes | read-only | none |
| Hosted runner image `xcode-27` with the visionOS SDK | gate | per the published readme `[CITED: 21-CONTEXT.md]`; proven only by the first run | Xcode 27.2 | the SDK-check step fails with a clear message |

**Missing with no fallback:** none for planning. **Missing with fallback:** actionlint locally.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | Swift Testing and XCTest (package test targets, plan `FeatureTests`); Python `unittest` for scripts (`Scripts/lint`, `actions-tool/tests`) |
| Config file | `AppPackage/Tests/FeatureTests.xctestplan`, scheme `EhPanda`; `.swiftlint.yml` |
| Quick run command | `xcodebuild build -project EhPanda.xcodeproj -scheme <Module> -destination 'generic/platform=macOS' ARCHS=arm64 CODE_SIGNING_ALLOWED=NO -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile` (and the visionOS Simulator destination) |
| Full suite command | `xcodebuild test -scheme EhPanda -testPlan FeatureTests -destination 'platform=iOS Simulator,name=iPhone Air,OS=27.2' -parallel-testing-enabled NO` (as `test.yml`), `python3 Scripts/lint/lint_check.py --output <dir>`, `python3 -m unittest discover -s actions-tool/tests`, and the gate script for both platforms |

### Phase Requirements to Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| PLAT-01 | iOS tests, lint and release archive unchanged | integration | `FeatureTests` command above; `lint_check.py`; `xcodebuild archive ... generic/platform=iOS CODE_SIGNING_ALLOWED=NO` | yes |
| PLAT-01 | iOS pictures unchanged | advisory | `snapshot_advisory.py --all ...` (D-15) | yes (script) |
| PLAT-01 | vocabulary maps to today's UIKit values | unit (iOS) | new `AppToolsTests`: `Color(system:)` resolved components equal the `UIColor` constants in light and dark; `InterfaceStyle` mapping; `HapticImpact` and `HapticNotification` cover the UIKit cases | no, Wave 0 |
| PLAT-02 | both builds green with zero warnings | build | `python3 Scripts/lint/platform_build_check.py --platform macos --output <dir>`, then the same with `--platform visionos` | no, Wave 0 |
| PLAT-02 | gate script logic (warning allowance, SDK check, summary) | unit | `python3 -m unittest discover -s Scripts/lint` | no, Wave 0 (`test_platform_build_check.py`) |
| PLAT-02 | workflow shape (names, triggers, no skip) | unit | `python3 -m unittest discover -s actions-tool/tests` | no, Wave 0 |
| PLAT-03 | no UIKit outside the allow-list; rule catches a new use | lint | `swiftlint lint` through the build plug-in, `lint_check.py`; `test_uikit_boundary.py`; plant a violation in a throwaway file and see it fail | no, Wave 0 |
| PLAT-03 | no public API names a UIKit type | lint and review | `grep -rn "public .*UI[A-Z]" AppPackage/Sources` returns only `Platform/` files | yes (grep) |

### Sampling Rate
- **Per task commit:** the module's two scheme builds plus its package tests on iOS where they exist.
- **Per wave merge:** all touched modules on both platforms, `FeatureTests`, `lint_check.py`.
- **Phase gate:** both gate jobs green on the pushed branch, `FeatureTests`, Lint, the nightly UI plan not regressed, the advisory report linked, before verification.

### Wave 0 Gaps
- [ ] `Scripts/lint/platform_build_check.py` and `Scripts/lint/test_platform_build_check.py` (PLAT-02)
- [ ] `Scripts/lint/test_uikit_boundary.py` (PLAT-03)
- [ ] `actions-tool/tests/test_platforms_workflow.py` (D-05, D-18)
- [ ] `AppPackage/Tests/AppToolsTests` cases for the vocabulary (PLAT-01); HapticsClient has no test target today (the enums are covered in `AppToolsTests` or a small new target, planner's choice)
- [ ] a hosted check that resolves each `SystemColor` on iOS in both appearances (assumption A1)

## Security Domain

### Applicable ASVS Categories (level 1)

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | none touched |
| V3 Session Management | no | web-view cookie code is moved behind a seam only; behavior unchanged |
| V4 Access Control | yes (CI) | workflow `permissions: contents: read`; fork PRs on `pull_request`, never `pull_request_target`, no secrets in the gate |
| V5 Input Validation | no | no new input path |
| V6 Cryptography | no | none |
| V14 Config and supply chain | yes | only allow-listed actions (`actions/checkout@v7`, `actions/upload-artifact@v7`), enforced by `test_workflows.py`'s list; no new package |

### Known Threat Patterns

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Fork PR runs untrusted code on a hosted Mac | Elevation of privilege | `pull_request` (read-only token, no secrets). A fork PR can change the workflow and the script it runs, so the exposure is runner time only; `[ASSUMED]` a first-time contributor's run waits for a maintainer's approval |
| A required check silently bypassed by a skipped duplicate | Tampering / Repudiation | observe one PR; option A or C in CI gate 8 |
| Log leakage of cookies by moved web-view code | Information disclosure | `Scripts/check-cookie-logging.sh` runs in `lint.yml`; keep moved code's log calls private-marked |
| macOS pasteboard read without user action | Information disclosure | `[ASSUMED]` macOS may prompt on programmatic reads; Phase 26 decides the access behavior |

## Sources

### Primary (HIGH confidence)
- Repository files read this session: `AGENTS.md`, `AGENTS.local.md` (privacy rules applied), `.swiftlint.yml`, `AppPackage/Package.swift`, `EhPanda.xcodeproj/project.pbxproj`, `App/*`, `.github/workflows/{test,lint,runner-probe,dependencies,deploy,release-notes}.yml`, `.github/actionlint.yaml`, `Scripts/lint/lint_check.py`, `actions-tool/tests/test_workflows.py`, `Scripts/visual/README.md`, and the module sources named above.
- Builds and runs on this machine (Xcode 27.2): scheme builds for `AppFeature` and `EhPanda` on `generic/platform=macOS` and `generic/platform=visionOS Simulator`, shell-only app builds on macOS, visionOS Simulator and iOS Simulator, an unsigned iOS archive, `xcodebuild -list`, `-showBuildSettings`, `-showsdks`, `swift package describe`, SwiftLint 0.65.1 runs; per-module sweep.
- GitHub documentation fetched: "Troubleshooting required status checks", "About status checks", "Use GITHUB_TOKEN for authentication in workflows".
- `gh api` read-only: rulesets and check-run names.

### Secondary (MEDIUM confidence)
- `.planning/research/PLATFORMS.md`, `SUMMARY.md`, `STACK.md` (milestone research, built earlier, not redone).

### Tertiary (LOW confidence)
- Items tagged `[ASSUMED]` above.

## Metadata

**Confidence breakdown:**
- Standard stack and build settings: HIGH, built.
- Architecture and vocabulary shapes: MEDIUM, designed against the verified sites; macOS call shapes assumed.
- CI semantics: MEDIUM, documentation read, duplicate-name behavior unobserved.
- Pitfalls: HIGH where marked verified.

**Research date:** 2026-12-13
**Valid until:** 2026-12-27 (Xcode, runner image and GitHub behavior move quickly; the tree itself changes with each phase merge)
