# Phase 21: Platform Foundation - Context

**Gathered:** 2026-12-13
**Status:** Planned (2026-12-13, 29 plans in 16 waves). Five gray areas were put to the owner and all five are decided (D-01 to D-16); D-17 and D-18 were decided afterwards without an owner question; D-19 to D-26 were decided at planning from the research, without an owner question. No owner question is open. Two owner actions remain, both in the last wave: the go-ahead for the push, and the ruleset edit after the PR observation (D-05, D-21).

<domain>
## Phase Boundary

The shared package (`AppPackage`) and the one app target build for macOS and for the visionOS Simulator, checked by a CI gate on every push that a UIKit-only change in a shared module fails, while iPhone and iPad users see no change in behavior or appearance (PLAT-01, PLAT-02, PLAT-03).

The shared modules reach images, colors, haptic styles, the light or dark style, the pasteboard, background processing and app and device values through one platform-neutral vocabulary, so their public APIs name no UIKit type.

**Not here:** a usable Mac app (Phases 26 and 27), Mac distribution and Sparkle (Phase 32), a usable visionOS app, its packaging and its source entry (Phase 33), and any Mac or visionOS look, scene, command or reader presentation (design first, in those phases). Running unit or UI tests on macOS or visionOS belongs to MAC-16 and VISION-07.

</domain>

<decisions>
## Implementation Decisions

### Supported systems and target shape
- **D-01 (owner decision):** The lowest supported systems are macOS 27 and visionOS 27, the same major version as the iOS 27 floor. `AppPackage/Package.swift` `platforms:` becomes `[.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`, and the app target sets `MACOSX_DEPLOYMENT_TARGET = 27.0` and `XROS_DEPLOYMENT_TARGET = 27.0`. No `if #available` branches for 26. Phases 32 and 33 hand these numbers to the website. **Reversibility:** costly. Lowering later means availability guards across the shared modules for every 27-only API; raising after the first Mac or visionOS release would drop installed users.
- **D-02:** One multiplatform app target `EhPanda` (iOS, iPadOS, macOS, visionOS), as the roadmap states. Mac Catalyst and the "Designed for iPad/iPhone" modes are off explicitly (`SUPPORTS_MACCATALYST = NO`, `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO`, `SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO`). `ShareExtension` stays iOS-only and is not embedded on macOS or visionOS. The earlier sentence that removed the test-only `VisualSnapshotSupport` and `CatalogTextSupport` from the package `products` list is withdrawn (D-19): they stay products, and the gate never builds them. iOS test targets, UI test plans and the capture plan stay iOS-only.
- **D-03:** The gate's builds are unsigned. The existing bundle identifier is enough for them; the final Mac and visionOS identifiers are chosen in Phases 26/32 and 33 (VISION-09 already requires visionOS to have its own).

### The platform gate in CI
- **D-04 (owner decision):** The macOS and visionOS builds run on every push to every branch, plus manual dispatch, in the same pattern as `test.yml` and `lint.yml` (`on: push: branches: ['**']`), on the `xcode-27` hosted runner with Xcode 27.2 selected through `DEVELOPER_DIR`. A PR's head commit is a push, so the result shows on every PR from a branch of this repository.
- **D-05 (owner decision):** The gate is a required status check on `develop` and `main`. The owner edits the rulesets; no plan changes them. The plan names the exact check name(s), as GitHub lists them for the ruleset's "Require status checks" picker (the job `name:` values), and the phase's summary hands them to the owner. Once handed over, the names do not change: renaming a job leaves the required check waiting forever. The workflow carries no `paths` filter, for the same reason.
- **D-06:** The gate builds both the package and the app: `generic/platform=macOS` and `generic/platform=visionOS Simulator`, reaching every production module, `GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature` and `AppFeature` included (the research never compiled these). Before building, the job checks that the runner image has the visionOS SDK (`xcodebuild -showsdks` lists `xrsimulator`) and fails with a clear message if not (SC2). A build needs only the SDK, not the visionOS Simulator runtime.
- **D-07 (owner decision):** Passing means the build succeeds with zero compiler warnings in repository code, the same bar `Scripts/lint/lint_check.py` holds for iOS (a warning inside a fetched third-party package is allowed). Build only: no unit or UI tests run on macOS or visionOS in this phase.
- **D-17 (decided):** The gate also runs on `pull_request` for PRs whose head repository is a fork, because a push in a fork runs in the fork and its result never reaches this repository's PR, so the required check could not report there. Branch PRs from this repository stay covered by the push run and are not built twice. The one exception is the dependency-update PR, which the workflow token opens with no push run: the job condition also accepts its head branch `update-dependencies`, so that PR's approved `pull_request` run really builds (D-20). The plan picks the exact trigger shape (event types, the fork condition) and keeps the check name(s) identical across both triggers, so one required check name covers both (D-05).
- **D-18 (decided):** The gate does not honor `[skip test]` or any other commit-message skip. A required check must not be skippable by a message: a job skipped by its `if:` reports as passing, so the gate's jobs carry no message-based condition.
- **D-19 (decided at planning):** The package `products` list stays as it is. `VisualSnapshotSupport` and `CatalogTextSupport` stay products because the iOS test targets link them as products (`project.pbxproj:1037`, `:1042`); the gate schemes (`AppFeature`, `EhPanda`) never build these two modules, so their visionOS compile does not matter here. This withdraws D-02's removal sentence.
- **D-20 (decided at planning):** Dependency-update PRs, which `dependencies.yml` opens with the workflow token and so with no push run, get the gate through option A of the research: each job's condition is `github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name != github.repository || github.event.pull_request.head.ref == 'update-dependencies'`. A maintainer still approves that run before it starts. This refines D-17.
- **D-21 (decided at planning):** Before the owner adds `Build macOS` and `Build visionOS` to the `develop` and `main` rulesets, one real PR from a branch of this repository is observed, to see how the push run and the skipped `pull_request` run of the same name combine (whether the skipped one can satisfy the requirement while the push run is still building or has failed). The observation is a step of the last plan, after the owner's go-ahead for the push. The phase summary hands over the exact check names only after it, with what was seen; if the skipped run can satisfy the requirement on its own, the plan stops and reports option C of the research (drop the same-repository skip) to the owner instead of handing the names over.
- **D-26 (decided at planning):** The gate is one workflow, `.github/workflows/platforms.yml` (`name: Platforms`), with two parallel jobs whose `name:` values are the check names: `Build macOS` and `Build visionOS`. Each job runs `Scripts/lint/platform_build_check.py`, which checks the SDK first, then builds `AppFeature` and `EhPanda` (Debug, unsigned, continue after errors), judges warnings with the helpers of `Scripts/lint/lint_check.py`, and prints the root errors before the cascade. The same script, with a `--scheme` option, is the module proof of every plan of this phase. The workflow and its shape test land in the last wave, only after both builds are green locally.

### Enforcing "no new UIKit in shared modules"
- **D-08 (owner decision):** Three layers. (1) The CI gate of D-04 to D-07. (2) A new AGENTS.md rule: shared modules reach the platform differences through the neutral vocabulary; a new direct UIKit use in a shared module goes through the vocabulary or into an allow-listed iOS-only file. (3) A SwiftLint custom rule at `severity: error` that bans `import UIKit` and the UIKit types the vocabulary replaces outside a path allow-list of iOS-only files and modules, modelled on `analytics_sdk_import_boundary` in `.swiftlint.yml` (path `excluded`, `excluded_match_kinds` comment, doccomment and string). It fails in the local iOS build, before CI.
- **D-09:** The allow-list is short, path-based and commented with the reason per entry (for example the iPad pane sheet, the foldable window probe, the continued-processing live value; the volume-button client of Phase 23 joins it later). A regex rule cannot see `#if os(iOS)`, so iOS-only code that must stay in a shared file moves into its own allow-listed file. Existing violations are resolved at their root; no `// swiftlint:disable` (AGENTS.md).
- **D-24 (decided at planning):** `AppFeature/UITestSupport` (Debug only) follows the `Platform` convention: the code that names UIKit (the capture diagnostics probe, the stub protocol's drawing, the scene preparation) moves into `AppFeature/UITestSupport/Platform/` under `#if DEBUG && os(iOS)`; the call-site API that `AppReducer`, `AppDelegateReducer` and `RootView` use stays, with a non-iOS stub that does nothing and says why; the device idiom is read through `DeviceClient`, not `UIDevice`. The gate builds Debug, so this code compiles on all three platforms.
- **D-25 (decided at planning):** Symbols missing on one platform go through wrapper modifiers in `AppTools`, named with a `platform` prefix (for example `platformScrollEdgeEffect(_:for:)`, `platformGlassEffect`, toolbar placements, `fullScreenCover` as a sheet on macOS, the keyboard and capitalization family, the search field drawer placement and the large toolbar title modes). On iOS each wrapper produces the same modifier chain as today (same order, same arguments); off iOS it falls back to the neutral form of D-16. A symbol with a single site uses `#if !os(visionOS)` or `#if os(macOS)` at that site; `EditMode` uses `#if` at its sites. The research's two `.inspector` sites in DownloadsFeature are the destination's enum case and its `.sheet(item:)` case path, not the SwiftUI inspector modifier (no `inspector(isPresented:` call exists in the tree), so no inspector wrapper is needed. The plan that adds the scroll-edge wrapper updates the AGENTS.md "Scroll-edge policy" text and `SCROLL-EDGE-INVENTORY.md` to name it. The `uikit_boundary` rule also bans `import AppKit`, the AppKit types the vocabulary replaces, `import BackgroundTasks` and the `BG` task types outside the allow-list.

### The neutral vocabulary
- **D-10:** The vocabulary covers exactly the PLAT-03 list: image, color, haptic style, interface (light or dark) style, pasteboard, background processing, and app and device values. After this phase, no public API of a shared module names a UIKit type.
- **D-11 (owner decision):** Where the platform has a direct equivalent, the macOS and visionOS values do the real thing now: pasteboard (`NSPasteboard` on macOS; visionOS has UIKit's pasteboard), image conversion, opening a URL, and the light or dark style.
- **D-12 (owner decision):** Where the platform has nothing, the value is an explicit no-op, documented in code with the reason: haptics (macOS and visionOS), continued background processing (both report the existing "unavailable" path, so downloads use their foreground path), and alternate app icons.
- **D-13 (owner decision):** Window and scene behavior is left to Phases 26 and 33: interface orientation, ending text editing on Mac, revealing files in Finder, keeping the Mac awake, the Files-app hand-off and the Settings URL. In this phase these compile with a neutral value whose comment names the phase that fills it. Nothing that silently does nothing is left undocumented.
- **D-22 (decided at planning):** Homes for the platform code outside the D-10 list, as the research proposes. Fonts: `TitleWidowGuard`'s public API becomes neutral (`textStyle: Font.TextStyle`, `bold: Bool`, `DynamicTypeSize`), and the `UIFont`/`NSFont` measurement is internal code in `AppComponents/Platform/`; `FirstLineCapAlignment` and `LiveTextTextLayout` move their font code the same way. UIKit representables (`ActivityView`, `SessionWebView`, `WindowDeviceObservation`, `HomePaneSheet`, `LeadingGalleryAnchor`, `ChallengeWebView`, `WebView`) live in their module's `Platform/` with a non-UIKit twin whose comment names the phase that fills it. `AppDelegate`: the shared launch work becomes a neutral helper, `AppFeature/Platform/AppDelegate+UIKit.swift` keeps the UIKit delegate and `AppDelegate+AppKit.swift` is a minimal AppKit twin exposing the same store; `App/EhPandaApp.swift` picks the adaptor with `#if os(macOS)`. Translation on visionOS: a `#if os(visionOS)` seam inside `LiveTextTranslation` turns the feature off behind the existing client, and `ReadingFeature`'s Live Text view follows it.
- **D-23 (decided at planning):** `Color(system:)` includes the macOS twin values for the system colors AppKit lacks (the numbered grays, the grouped and secondary backgrounds and the fills), as fixed light and dark sRGB values equal to the iOS ones. A Wave 0 test resolves every `SystemColor` case against its UIKit constant in light and dark on iOS, so the iOS branch is proven to be the same constant and the copied values are checked against the source they copy.

### iPhone and iPad parity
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

</decisions>

<canonical_refs>
## Canonical References

**Read these before planning or implementing.**

### Phase scope and requirements
- `.planning/ROADMAP.md` (Phase 21) - goal, success criteria 1 to 4, notes on the unreached feature modules and on later phases using the vocabulary.
- `.planning/REQUIREMENTS.md` (PLAT-01, PLAT-02, PLAT-03; Out of Scope; Future Requirements) - parity, the PR builds, the vocabulary list; Mac Catalyst out; Mac and visionOS pixel baselines deferred.

### Platform research
- `.planning/research/PLATFORMS.md` sections 0, 1 (target structure, module inventory A to D), 2 (dependencies verified by building, per-module root errors, API availability per SDK), 6 (CI and build), 7 (P1) and 8 (risks).
- `.planning/research/SUMMARY.md` (Phase 21 "Platform seams and compile gates") - what the phase delivers.
- `.planning/research/STACK.md` (`HapticsClient`, glass availability on visionOS) - the haptic additions Phase 23 builds on.

### Project rules
- `AGENTS.md` - SwiftLint rules and no suppression, `.swiftlint.yml` per new module, test parallelism, scroll-edge policy, visual review of UI changes, project structure (dependencies only in `AppPackage/Package.swift`).
- `.swiftlint.yml` - custom rules, in particular `analytics_sdk_import_boundary` as the model for D-08.
- `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` - the page inventory the scroll-edge policy points to.

### CI and verification
- `.github/workflows/test.yml`, `.github/workflows/lint.yml` - the push trigger pattern, runner label and Xcode selection the gate follows (not their `[skip test]` condition, D-18).
- `.github/workflows/runner-probe.yml` - the existing runner probe (runs only on a push to `ci/runner-probe`, which needs the owner's go-ahead).
- `Scripts/lint/lint_check.py` - the zero-warning bar D-07 adopts.
- `Scripts/visual/README.md` ("Advisory report") - the advisory run of D-15.
- `.planning/milestones/*-phases/19-visual-regression-marketing-export/19-CONTEXT.md` (D-15 runner facts and its amendment on concurrent macOS jobs; D-29 to D-36 on what the visual checks are now).

### Code the phase changes
- `AppPackage/Package.swift` - `platforms:` and the `products` filter.
- `EhPanda.xcodeproj/project.pbxproj` - app target build settings (today `SDKROOT = iphoneos`, `TARGETED_DEVICE_FAMILY = "1,2"`).
- `App/EhPandaApp.swift`, `App/Info.plist`, `App/EhPanda.entitlements` - the app shell.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `DeviceClient/DeviceClient.swift`: its `deviceType` closure already branches on `os(macOS)` and `os(visionOS)`.
- `AppTools/ColorCodable.swift` and `AppTools/DeviceType.swift`: existing `os(macOS)` and `canImport(UIKit)` branches to extend.
- `BackgroundProcessingClient`: already has an "unavailable" outcome and a refused-start path that downloads handle, which the macOS and visionOS no-op values report (D-12).
- `HapticsClient`: has `noop` and `unimplemented` values; its live value becomes the iOS-only part.
- `AppTools/InteractiveHover.swift`: the one home of every hover effect.
- The import-boundary lint rules in `.swiftlint.yml`: the pattern for D-08.

### Established Patterns
- Clients are `@DependencyClient`/`DependencyKey` values with live, preview and test values; platform values slot into `liveValue`.
- Third-party dependencies are declared only in `AppPackage/Package.swift`; every module has its own `.swiftlint.yml` with `parent_config`.
- Workflows select Xcode 27.2 explicitly; the image default is 27.1.
- Lint fails on any compiler warning in repository code and builds every test plan read from the scheme.

### Integration Points
- 31 production files import UIKit directly (most in `GalleryFeature`, `AppFeature`, `HomeFeature`), and SwiftUI re-exports UIKit on iOS, so the real surface is larger: the research counts about 95 UIKit-family tokens in feature modules and about 120 SwiftUI symbols missing on macOS. Only 9 platform branches exist today.
- Bottom of the graph first: `AppTools`, `AppModels` (`UserRatingTint` uses `UIColor`; the color-scheme enum returns `UIUserInterfaceStyle`), `ApplicationClient`, `DeviceClient`, `HapticsClient` (public API takes `UIImpactFeedbackGenerator.FeedbackStyle`, 44 call sites in 10 modules), `BackgroundProcessingClient`, `ClipboardClient`, `ImageClient`, `LibraryClient`, `AnimatedImageFeature`.
- The UI modules that need platform seams are listed in PLATFORMS.md 1.3 C, with site counts per cause.

### Environment facts (checked 2026-12-13)
- Local Xcode 27.2 has the macOS 27.2, visionOS 27.2 and visionOS Simulator 27.2 SDKs; no visionOS Simulator runtime is installed (running visionOS tests would need `xcodebuild -downloadPlatform visionOS`; this phase does not).
- The `xcode-27` hosted image's published readme lists the macOS 27.2 SDK, the visionOS and visionOS Simulator 27.2 SDKs for Xcode 27.2 and a visionOS 27.2 simulator runtime. No workflow has built for macOS or visionOS yet, so the gate's first run is the proof.
- The `develop` and `main` rulesets require a PR with an approving code-owner review and signed commits, and have no required status checks today.

</code_context>

<specifics>
## Specific Ideas

- The owner edits the rulesets; the plan and the phase summary give the exact check name(s) to add, and nothing renames them afterwards (D-05).

</specifics>

<deferred>
## Deferred Ideas

- Unit tests on macOS and the visionOS Simulator: MAC-16 (Phases 26/27) and VISION-07 (Phase 33).
- Final Mac and visionOS bundle identifiers: Phases 26/32 and 33.
- Mac and visionOS looks for glass, scroll edges, toolbars, scenes, commands and the reader: Phases 26, 27 and 33, design first.
- Window and scene values (orientation, Finder, keep-awake, Settings URL): Phases 26 and 33 (D-13).
- `WebView(WebPage)` spike: Phase 26. Sparkle and `UpdaterClient`: Phase 32.
- Analytics platform values and distribution channel values for Mac and visionOS: the phases that ship those apps.

</deferred>

---

*Phase: 21-platform-foundation*
*Context gathered: 2026-12-13*
