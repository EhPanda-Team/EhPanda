---
phase: "21"
slug: "platform-foundation"
status: draft
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-14"
---

# Phase 21: Security

> Per-phase security contract: threat register, accepted risks, and audit trail. The register is the one the plans
> authored at plan time (`<threat_model>` in each `21-NN-PLAN.md`: 21-01 to 21-29, then the gap closure 21-30 to
> 21-41), plus T-21-54 to T-21-56, found in the implementation by the first run and taken up by the gap closure.
> First run (2026-12-14): the gsd-security-auditor's verification at ASVS level 1, block on high, against the phase
> code `4be470bb7..fab30f830` without `.planning/` (pull request #487). Second run (2026-12-15): the threat models of
> 21-30 to 21-41 and the code delta `git diff d9d2121de HEAD -- . ':!.planning'` read at `ead546f8f` (the review fixes
> up to `54bb9ce43` and plans 21-30 to 21-40, 81 files; nothing after `82b7d1d35` touches code), same level and
> threshold. No threat at or above high is open. Two items stay open below the threshold, so the status stays `draft`:
> T-21-69 waits for the parity record of plan 21-41, which was still running, and the gap closure's own plan-time
> acceptance of T-21-SC has no Accepted Risks Log entry. Paths are repository-relative, `.capture/` is the git-ignored
> evidence folder of the checkout that ran a plan, and record names are in this folder.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| project file → release archive (21-01, 21-26) | a wrong setting changes what ships to iPhone and iPad | build settings, the embedded share extension |
| build log → gate verdict (21-02) | a misread log could pass a broken build | compiler diagnostics |
| shared code → platform twin (21-03, 21-04, 21-10, 21-11, 21-13 to 21-16, 21-20, 21-21, 21-23, 21-24) | the iOS twin and the iOS branch of each wrapper must stay the code path iPhone and iPad users run today; these plans add no new data boundary | view modifiers, colors, view state |
| download scheduler (21-05) | a wrong twin could start or drop background work on iOS | continued-processing requests |
| system pasteboard → app (21-06) | clipboard text and URLs are untrusted input the app already reads on iOS | URLs, text |
| app → system URL handler (21-07, 21-18) | `openURL` hands a URL to the system on every platform; tag links come from parsed pages | links from comments and tag translations |
| network image bytes → decoder (21-08, 21-17) | remote image data is untrusted; decoding is unchanged | image bytes |
| page text → system translation (21-09) | recognized page text goes to the system translation on iOS | page text |
| session cookies → web view (21-12) | the session sheet writes the site cookies into a web view store | site session cookies, sensitive |
| site login page → app (21-19) | the login and challenge web views receive cookies from the site | session and clearance cookies, sensitive |
| launch environment → app (21-22) | Debug capture reads launch environment keys | test configuration |
| user → sign-in form (21-25) | the user types the site user name and password | credentials, sensitive |
| contributor change → shared modules (21-27) | a new UIKit call would break the macOS and visionOS builds | source code |
| local capture output (21-28) | synthetic fixture pictures that stay local | fixture screenshots |
| fork pull request → hosted runner (21-29) | untrusted code builds on the repository's runner | source code, a read-only token |
| workflow token → dependency pull request (21-29) | the token-opened pull request has no push run | package updates |
| build products and SDK → public API guard (21-30, 21-34) | the guard reads the symbol graphs of what a gate built and the SDK's own graphs | symbol graphs |
| shared modules → app target and test targets (21-31 to 21-33) | what a module exports is its public surface; `package` declarations stay inside the package | declarations, the image handed to the share sheet and the pasteboard |
| operating system → app delegate (21-32) | launch and background download events now reach the app shell's delegates | completion handlers |
| page content → system URL opener (21-35) | comment `href` values and tag translation Markdown links reach `openExternalLink` | links from pages, untrusted |
| app bundle → operating system (21-36) | the Info.plist keys and privacy purpose strings the system reads, per platform | bundle keys |
| workflow token → other workflows (21-37) | the dependency workflow's token dispatches Platforms on the pull request's branch | an `actions: write` token |
| checkout → build (21-37) | package plugins and macros run inside the checked-out tree | the read-only token, no longer kept in the checkout |
| source comments and rule text → shipped code and contributors (21-38 to 21-40) | a comment or AGENTS.md edit must leave every declaration and value as it is | comments, rule text |
| gap closure → shipped iOS app (21-41) | shared modules, the app shell, the project file and the gates changed after the 21-26 baseline | the iOS build and archives |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-21-01 | Tampering | `project.pbxproj` hand edit | medium | mitigate | the only project changes are `platformFilter = ios;` on the share extension's embed build file and on its target dependency, and the app target's platform settings (`SDKROOT = auto`, `SUPPORTED_PLATFORMS` with `macosx`, `xros` and `xrsimulator`, the three `SUPPORTS_*` settings set to `NO`, `TARGETED_DEVICE_FAMILY = "1,2,7"`, deployment targets 27.0); the unsigned iOS archives keep `UIDeviceFamily` `[1,2]` and `PlugIns/ShareExtension.appex` (`21-01-SUMMARY.md`, T-21-42). The gap closure adds only the macOS Info.plist setting and its folder exception (T-21-55) | closed |
| T-21-02 | Denial of service | iOS release path | medium | mitigate | the deploy, beta and unsigned marketplace archives built with the workflows' own lines report `UIDeviceFamily` `[1,2]`, the ids `app.ehpanda`, `app.ehpanda.beta` and `app.ehpanda.store`, and embed `ShareExtension.appex`; the deploy archive equals the archive of the unedited project in both Info.plists and its file list ("Archive record (T-21-02)", `21-01-SUMMARY.md`; `.capture/phase-21/21-01/`); the signed marketplace path ran on the hosted runner (T-21-53) | closed |
| T-21-03 | Tampering | warning judgment | medium | mitigate | `Scripts/lint/platform_build_check.py` judges the log with `lint_check.findings` and `lint_check.judged`, and a non-zero build status is a failure on its own; `Scripts/lint/test_platform_build_check.py`: `test_a_repository_warning_fails`, `test_a_warning_without_a_file_fails`, `test_a_failed_build_fails_even_when_its_log_shows_nothing` (the `Scripts/lint` suite, OK at both audits) | closed |
| T-21-04 | Repudiation | SDK check | low | mitigate | the SDK check runs before any build and prints an `::error::` that names the missing SDK; `test_a_missing_sdk_ends_the_run_with_a_named_error_before_any_build` | closed |
| T-21-05 | Tampering | color and image parity on iOS | medium | mitigate | the UIKit twins keep the old behavior: `AppPackage/Sources/AppTools/Platform/PlatformColor.swift` changed only to `package` access (21-31), and `PlatformImage.swift` is now a value that holds the `UIImage` (`package let native`, 21-33) and runs the old member bodies on it; `AppPackage/Tests/AppToolsTests/PlatformColorTests.swift` resolves each `SystemColor` against its UIKit constant in light and dark (D-23), and `PlatformImageTests.swift` keeps every expectation and adds the bridge case (21-33); both ran in the 21-26 FeatureTests that match the 21-01 baseline (T-21-43) and run again in the 21-41 parity pass (T-21-69) | closed |
| T-21-06 | Denial of service | cache purge on macOS | low | accept (plan time) | `AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift:16-21`: macOS has no memory-warning trigger and purges when the app resigns active; the comment hands the policy to Phase 26. Logged as AR-21-01 | closed (accepted) |
| T-21-07 | Tampering | iOS branch of a wrapper | medium | mitigate | each iOS branch calls the modifier it replaces with the same arguments (for example `AppPackage/Sources/AppTools/View+PlatformToolbar.swift`, `View+PlatformPresentation.swift`); the 21-28 advisory (`.capture/advisory/phase-21/advisory.json`, base `4be470bb7`, head `bccdc46c6`) has 0 changed, 0 beyond tolerance, 3 within tolerance explained as noise, 9 not applicable and 36 unrecorded on base and head alike; after `bccdc46c6` no app code changed until the review fixes and the gap closure (T-21-64, T-21-69) | closed |
| T-21-08 | Repudiation | silent no-op off iOS | low | mitigate | the fallbacks name the reason and the phase that designs them: the header of `View+PlatformToolbar.swift` (D-16, Phases 26, 27 and 33) and its visionOS items, `AppPackage/Sources/AppTools/InteractiveHover.swift` (D-16, Phase 26) | closed |
| T-21-09 | Denial of service | continued downloads on iOS | medium | mitigate | `AppPackage/Sources/BackgroundProcessingClient/Platform/ContinuedTaskScheduling+BackgroundTasks.swift:1-113` is the old iOS code under `#if os(iOS)`; the move changes only an import and comment punctuation; DownloadsFeatureTests are in the 21-26 baseline match | closed |
| T-21-10 | Repudiation | silent no-op haptics and processing | low | mitigate | the non-iOS values name D-12: `ContinuedTaskScheduling+BackgroundTasks.swift:116`, `AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift:34` | closed |
| T-21-11 | Information disclosure | macOS pasteboard read | low | accept (plan time) | `AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift:6-7` hands the read policy to Phase 26 and adds no read of its own; the macOS app does not run in this phase. Logged as AR-21-02 | closed (accepted) |
| T-21-12 | Tampering | URL read from the pasteboard | low | mitigate | the AppKit twin returns `URL?` like the UIKit one and adds no parsing; the only caller acts only on a URL `GalleryURLParser.parse` accepts (`AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift:144`) | closed |
| T-21-13 | Elevation of privilege | AppKit `openURL` | low | mitigate | `AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift:11-13` hands the URL to `NSWorkspace.shared.open` unchanged, and the UIKit twin is unchanged; since 21-35 the stored `openURL` is internal (`ApplicationClient.swift:6`), so features reach it only through `openExternalLink` (the allow-list, T-21-54), `openSettings()` (no URL on macOS) and `openFileApp()` (a fixed `shareddocuments://` URL) | closed |
| T-21-14 | Tampering | style override on iOS | low | mitigate | `Setting.userInterfaceStyle` is now `InterfaceStyle` (`AppPackage/Sources/AppTools/InterfaceStyle.swift`, three cases); both twins map it with an exhaustive `switch` (`ApplicationClient+UIKit.swift`, `ApplicationClient+AppKit.swift:32-41`); SettingFeatureTests are in the 21-26 baseline match | closed |
| T-21-15 | Tampering | image decoding path | low | mitigate | `PlatformImage(imageData:)` wraps the platform `init(data:)` in both twins (`AppTools/Platform/PlatformImage.swift`, unchanged by the move to a value type); the SDWebImage and Kingfisher paths and `Data.decodedImage` decode as before and only wrap the result (21-33); ImageClientTests are in the 21-26 baseline match | closed |
| T-21-16 | Denial of service | Live Text on iOS | medium | mitigate | on iOS, `LiveTextTranslationAvailability` is a typealias of `LanguageAvailability.Status` and the Translation code stays as it was under `#if !os(visionOS)` (`AppPackage/Sources/LiveTextTranslation/`); LiveTextTranslationTests and ReadingFeatureTests are in the 21-26 baseline match | closed |
| T-21-17 | Repudiation | translation silently off on visionOS | low | mitigate | the visionOS branches name D-22 and Phase 33: `LiveTextTranslationClient.swift:10,43`, `LiveTextTranslations.swift:9`, `LiveTextTranslator.swift:47`, `AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift:134` (the import guards carry no comment of their own; see Notes) | closed |
| T-21-18 | Tampering | iOS look of two pages | low | mitigate | each wrapper sits where the modifier it replaces sat; the date-seek picker is in the 21-28 advisory (T-21-07) | closed |
| T-21-19 | Tampering | iOS colors of shared components | low | mitigate | each site maps to the `SystemColor` case of the same UIKit constant, checked by `PlatformColorTests.swift` (D-23); `UserRatingTint` uses `Color(light:dark:)` with the same sRGB values; the screens are in the 21-28 advisory | closed |
| T-21-20 | Information disclosure | session web view seeding | medium | mitigate | `SessionWebViewSeeding` and `WebKitSessionTarget` stay in the shared `AppPackage/Sources/AppComponents/SessionWebView.swift`; the UIKit controller (`AppComponents/Platform/SessionWebViewController.swift`) keeps its `WKWebsiteDataStore.nonPersistent()` store (`:91`); since 21-31 the public `SessionWebView` is a SwiftUI view over a private representable built from the same values, the controller is internal, and `dismantle` still cancels the seeding; the non-UIKit view is `EmptyView`, loads nothing and writes no cookie (`:112-129`); the seeding tests are unchanged | closed |
| T-21-21 | Repudiation | stubs off iOS | low | mitigate | the non-UIKit branches name Phase 26: `SessionWebViewController.swift:116`, `AppComponents/Platform/ActivityView.swift:29` | closed |
| T-21-22 | Tampering | iOS look of shared states and titles | low | mitigate | position and arguments kept; HostedViewTests in the 21-26 baseline match; the screens are in the 21-28 advisory (T-21-07) | closed |
| T-21-23 | Tampering | iOS look of the gallery lists and toasts | low | mitigate | the same constants and modifier positions; the list screens are in the 21-28 advisory (T-21-07) | closed |
| T-21-24 | Tampering | saved search editing on iOS | low | mitigate | `AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift` keeps `listEditMode: EditMode` on iOS; the review fix WR-03 makes the list animation follow the whole `EditMode` again (`listEditAnimationValue`, `QuickSearchListEditingTests`); QuickSearchFeatureTests are in the 21-26 baseline match | closed |
| T-21-25 | Tampering | tag color entry on iOS | low | mitigate | `AppPackage/Sources/MyTagEditor/HexColorField.swift:81-82` keeps `.asciiCapable` and `.never`, `MyTagEditorView.swift:73` keeps `.never`; the wrappers map each case exhaustively (`AppTools/View+PlatformTextInput.swift`); SettingFeatureTests are in the 21-26 baseline match | closed |
| T-21-26 | Denial of service | reader chrome on iOS | medium | mitigate | `AppPackage/Sources/ReadingFeature/ReadingView.swift:73-85` keeps the chain order, each wrapper in the place of the modifier it replaces; ReadingFeatureTests are in the 21-26 baseline match; the reader screens are in the 21-28 advisory | closed |
| T-21-27 | Tampering | still-image decoding | low | mitigate | `animatedSourceData` moved unchanged and now reads `native` (21-33); ImageClient still picks the decoder from the bytes; only declared types changed (`PlatformImage`, `cgImageValue`) | closed |
| T-21-28 | Elevation of privilege | tag link opening | low | mitigate | `AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift:120` calls `applicationClient.openExternalLink` (21-35; before it `openURL`, which replaced `UIApplication.shared.open`), with the same URL from `MarkdownUtil.parseLinks`; no URL source was added; scheme handling: T-21-54 | closed |
| T-21-29 | Tampering | moderation colors | low | mitigate | the pill pixel tests are unchanged and in the 21-26 baseline match | closed |
| T-21-30 | Spoofing | challenge clearance cookie | medium | mitigate | `AppPackage/Sources/SettingFeature/Platform/ChallengeWebView.swift:1-238` is the old file with only the `#if` lines added (cookie observer, navigation delegate and the `nonPersistent()` store at `:94` included; the gap closure changed one comment line); the non-UIKit view is `EmptyView` and never reports a clearance (`:239-251`) | closed |
| T-21-31 | Repudiation | sign-in silently missing off iOS | low | mitigate | both stubs name Phase 26: `ChallengeWebView.swift:243`, `SettingFeature/Platform/WebView.swift:100` | closed |
| T-21-32 | Tampering | iOS look of the gallery pages | low | mitigate | the same arguments and positions; GalleryFeatureTests and AppToolsTests are in the 21-26 baseline match; the gallery screens are in the 21-28 advisory | closed |
| T-21-33 | Tampering | iPad two-pane sheet placement | medium | mitigate | `HomePane.placement(layoutDirection:)` moved unchanged under `#if os(iOS)` into `AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift`; the duo presentation tests are unchanged; the iPad Home screens are in the 21-28 advisory | closed |
| T-21-34 | Repudiation | Home sheets silently missing off iOS | low | mitigate | the stub's comment names Phase 26, Phase 33, D-13 and D-22 (`HomePaneSheet.swift`) | closed |
| T-21-35 | Repudiation | crash reporting on launch | medium | mitigate | `AppLaunch.finishLaunching()` (`AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift:68-76`) calls `CrashReporter.start()` first (`:72`); since 21-32 both delegates live in the app shell and call it (`App/AppDelegate.swift:16-18` on macOS, `:31-37` on iOS and visionOS); `AppPackage/Sources/CrashReporting/CrashReporter.swift` keeps `sendDefaultPii = false` (`:85`) and the `beforeSend` scrubber (`:145`), and only fences the UIKit-only options with `#if os(iOS) \|\| os(visionOS)` | closed |
| T-21-36 | Elevation of privilege | Debug capture code in Release | low | mitigate | every file of `AppPackage/Sources/AppFeature/UITestSupport/` opens with `#if DEBUG` (the two in `Platform/` with `#if DEBUG && os(iOS)`); `UITestAutomation.swift` keeps `prepare` and the environment readers inside `#if DEBUG`, and its public entry points do nothing in Release; `AppLaunch.init` calls `prepare` only under `#if DEBUG` | closed |
| T-21-37 | Tampering | iOS look of Home and its lists | low | mitigate | the same arguments and positions; HomeFeatureTests are in the 21-26 baseline match; the Home screens are in the 21-28 advisory | closed |
| T-21-38 | Tampering | Recently Viewed scroll position on iOS | low | mitigate | the UIKit branch moved unchanged into `AppPackage/Sources/SearchFeature/Platform/LeadingGalleryAnchor.swift`; SearchFeatureTests are in the 21-26 baseline match; the Search screens are in the 21-28 advisory | closed |
| T-21-39 | Denial of service | the Downloads reader cover | low | mitigate | `platformFullScreenCover` is `fullScreenCover` on iOS (`AppTools/View+PlatformPresentation.swift`), used by `DownloadsFeature/DownloadsView.swift`; DownloadsFeatureTests are in the 21-26 baseline match | closed |
| T-21-40 | Information disclosure | password field autofill hints | medium | mitigate | `AppPackage/Sources/SettingFeature/Login/LoginView.swift:229-233` keeps `.textContentType(isPassword ? .password : .username)`, `.platformKeyboardType(isPassword ? .asciiCapable : .default)` and `.platformTextInputAutocapitalization(nil)`, the same `nil` the old `.none` meant; on iOS the wrappers pass each value through (`View+PlatformTextInput.swift`) | closed |
| T-21-41 | Tampering | My Tags select mode on iOS | low | mitigate | the tab bar and edit mode lines are unchanged on iOS behind `#if`; SettingFeatureTests are in the 21-26 baseline match; the settings screens are in the 21-28 advisory | closed |
| T-21-42 | Tampering | iOS release archive | medium | mitigate | `.capture/phase-21/21-26/archives/` (deploy, beta, marketplace): `UIDeviceFamily` `[1,2]`, the three bundle ids, `ShareExtension.appex` embedded, app and extension Info.plists equal to the 21-01 archives apart from build-machine keys (`21-26-SUMMARY.md`); `21-26/export/EhPanda-GitHub.ipa` and `EhPanda-Beta.ipa` carry the extension; the signed marketplace path is T-21-53. The archives of the gap closure are T-21-69 | closed |
| T-21-43 | Repudiation | a silent iOS regression | medium | mitigate | every row of the 21-26 parity table is the same as the 21-01 baseline or better (`21-26-SUMMARY.md`: FeatureTests 2705 passed, 145 skipped, 0 failed on iPhone and 2710, 140, 0 on iPad; UI tests 132 passed, 21 skipped, 0 failed on iPhone and 19 passed, 0 failed on iPad; lint, script tests, catalogs, cookie logging, archives, pins, feasibility gate, snapshot matrices); on `40d73bb5c` the hosted Platforms push run 49230490728 and pull request run 49230498232, Lint 49230490756, Test 49230490740 and UI tests 49230489507 succeeded (read back at the first audit). The gap closure's parity is T-21-69 | closed |
| T-21-44 | Tampering | the allow-list | medium | mitigate | `.swiftlint.yml` `uikit_boundary`: seven path entries, each with its reason (21-32 added `App/AppDelegate.swift`, the shell's delegate), at `severity: error`; the review fix IN-03 widened the regex to more AppKit names; `Scripts/lint/test_uikit_boundary.py` (`test_there_are_seven_entries`, `test_every_entry_compiles_and_names_a_path_that_exists`, look-alike paths refused) | closed |
| T-21-45 | Denial of service | a rule that breaks every build | medium | mitigate | landed after 21-26; `lint_check.py` and both platform gates exit 0 on the whole tree, and a planted file outside `Platform` gave two `uikit_boundary` errors (`21-27-SUMMARY.md`, `.capture/phase-21/21-27-probe.txt`); the hosted Lint and Platforms runs on `40d73bb5c` succeeded; the widened regex passed both platform gates of the gap closure (21-34, 21-36) | closed |
| T-21-46 | Tampering | an unnoticed iOS look change | medium | mitigate | every scenario compared against `4be470bb7`; each listed key explained (T-21-07) | closed |
| T-21-47 | Information disclosure | capture folder | low | accept (plan time) | `/.capture/` is ignored (`.gitignore:20`) and `Scripts/visual/README.md:123` says to attach or push nothing from a run directory. Logged as AR-21-03 | closed (accepted) |
| T-21-48 | Elevation of privilege | fork pull request runs | high | mitigate | `.github/workflows/platforms.yml:21-27`: triggers `push` (`**`), `workflow_dispatch` and `pull_request`, never `pull_request_target`; `permissions: contents: read`; no `secrets.` reference; the only environment value is `DEVELOPER_DIR`; since 21-37 both checkouts set `persist-credentials: false` (T-21-63); asserted by `actions-tool/tests/test_platforms_workflow.py` (16 tests, OK at audit). The jobs ran in GitHub's own runner group (run 49230498232), and no workflow consumes the uploaded logs (no `workflow_run` trigger). The fork approval setting could not be read (see Notes) | closed |
| T-21-49 | Spoofing | a required check satisfied by a skipped run | medium | mitigate | the D-21 observation is recorded (`21-29-SUMMARY.md`, "D-21 observation"); option C is in effect (`7e6fb54e3`): neither job has an `if:` (`test_no_job_has_a_condition_so_every_pull_request_builds`), so each check of a pull request is a real build; the `develop` (27032783) and `main` (822192) rulesets are active, have no bypass actors and require `Build macOS` and `Build visionOS` from GitHub Actions (integration 15368), read again at this audit | closed |
| T-21-50 | Denial of service | a renamed job leaves the required check waiting | medium | mitigate | `test_the_job_names_are_the_required_check_names`, `test_the_header_says_the_names_must_not_change`; the header says so (`platforms.yml:19-20`) | closed |
| T-21-51 | Tampering | skipping the gate by commit message | medium | mitigate | no job condition and no message read: `test_no_step_reads_a_commit_message`, `test_the_file_has_no_skip_marker_no_commit_message_field_no_filter_and_no_group`; header `platforms.yml:15-17` | closed |
| T-21-52 | Tampering | simulator cleanup | low | mitigate | no simulator was deleted: the cleanup task of 21-29 did not run ("the simulators are not deleted", `21-29-SUMMARY.md`) | closed |
| T-21-53 | Elevation of privilege | the signed marketplace run | medium | mitigate | `.github/workflows/marketplace-upload.yml:84` runs in environment `app-marketplace`, whose protection rule is `required_reviewers`; dispatched run 49176853830 has an approved review for that environment and succeeded with submit off (`21-29-SUMMARY.md`) | closed |
| T-21-SC (21-01 to 21-28) | Tampering | package installs | low | accept (plan time) | true as stated: both `Package.resolved` files are unchanged, and `AppPackage/Package.swift` only adds the macOS and visionOS platforms and three internal dependencies on `AppTools`. Logged as AR-21-04 | closed (accepted) |
| T-21-SC (21-29) | Tampering | new actions | low | mitigate | `platforms.yml` uses only `actions/checkout@v7` and `actions/upload-artifact@v7`, both in `ALLOWED_ACTIONS` (`actions-tool/tests/test_workflows.py:60`; OK at both audits) | closed |
| T-21-54 | Elevation of privilege | links from comments and tag translations (found in the implementation; mitigated by 21-35) | medium | mitigate | `ExternalLink.isAllowed` (`AppPackage/Sources/ApplicationClient/ExternalLink.swift:7-14`) accepts only `http` and `https`, without case, with a non-empty host; `ApplicationClient.openExternalLink` (`ApplicationClient.swift:17-23`) opens a URL only when it passes, and the stored `openURL` is internal (`:6`) with an internal memberwise initializer, so no feature module can call it or build a client around another (only tests reach it, through `@testable import`). One shared method serves the three platforms: the UIKit twin opens for iOS and visionOS, the AppKit twin for macOS. Every opener of page content goes through it: comment text runs, linked text and bare links through `LinkedText`'s `OpenURLAction` (`GalleryFeature/Components/LinkedText.swift:54-60`), linked images and the accessibility "Open link" actions through `linkAction`, all to `.handleCommentLink` (`Comments/CommentsView.swift:153`), which routes gallery links inside the app (`GalleryURLParser` accepts only `https` and the app's own schemes on the site's hosts) and hands the rest to `openExternalLink` (`CommentsReducer.swift:203-205`); tag links through `LinksSection` (`TagDetailView.swift:120`). The parser puts no `.link` attribute on comment text, so the gallery page's comment cards draw no tappable link. No other `UIApplication.shared.open`, `NSWorkspace` call, `@Environment(\.openURL)` or link-bearing `Text` without an override was found in `AppPackage/Sources` or `App`; the `Link(destination:)` rows carry catalog URLs, apart from About's contributor rows (see Notes). `ExternalLinkTests` (35 cases: `file:`, `smb:`, `afp:`, `javascript:`, `mailto:`, a custom app scheme, a settings scheme, hostless and relative URLs refused, `http` and `https` opened once; the comment reducer with `file:` and `https`) passed on iPhone (`21-35-SUMMARY.md`). The one iOS change of the gap closure: a custom-scheme or `mailto` link from page content no longer opens | closed |
| T-21-55 (Info.plist keys; 21-36) | Elevation of privilege | iOS-only keys in the macOS bundle (found in the implementation) | low | mitigate | both EhPanda configurations set `"INFOPLIST_FILE[sdk=macosx*]" = "App/Info-macOS.plist"` (`EhPanda.xcodeproj/project.pbxproj:915,951`) and the file is in the App folder's membership exceptions (`:112`), so it is never copied into a bundle; `App/Info-macOS.plist` is `App/Info.plist` without `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `UIBackgroundModes` and `NSPhotoLibraryAddUsageDescription` (T-21-62); `Scripts/lint/bundle_keys.py` reads the built Info.plist and fails macOS on any of the four keys, iOS and visionOS on a missing or changed one, and every platform on a bundled `Info-macOS.plist` or an unreadable plist; it runs in the platform gate after a good `EhPanda` build (`platform_build_check.py:150-155,286-295`, macOS and visionOS) and in the lint gate for iOS (`lint_check.py:227-236,348-353`); `test_bundle_keys.py` and the gate tests OK at audit; both platform gates exited 0 on the built apps (`21-36-SUMMARY.md`) | closed |
| T-21-55 (sandbox and hardened runtime) | Elevation of privilege | macOS app bundle without App Sandbox or the hardened runtime (found in the implementation) | low | transfer | transferred on 2026-12-14 to MAC-15 (Phase 26) and MACDIST-01 (Phase 32), both in `.planning/REQUIREMENTS.md` (`:51`, `:58`; traceability `:304`, `:306`; pending); see Transferred Risks. Unchanged at audit: `App/EhPanda.entitlements` is an empty dictionary shared by every platform, and the project sets neither `ENABLE_APP_SANDBOX` nor `ENABLE_HARDENED_RUNTIME`; this phase builds macOS Debug unsigned only and distributes nothing | closed (transferred) |
| T-21-56 | Denial of service | dependency update pull requests under the required checks (found in the implementation; mitigated by 21-37) | low | mitigate | `.github/workflows/dependencies.yml:18-20` exports the create-pull-request step's `pull-request-operation` and `pull-request-branch` (both outputs of `peter-evans/create-pull-request@v8`, read from its `action.yml` at audit); the `RequiredChecks` job (`:65-89`) needs it, runs when the operation is `created` or `updated`, and runs `gh workflow run platforms.yml --repo "$GITHUB_REPOSITORY" --ref "$BRANCH"`, the one event the workflow token may start; `platforms.yml` accepts `workflow_dispatch`, and its job names are exactly the contexts both rulesets require (`develop branch` 27032783 and `main branch` 822192: `Build macOS` and `Build visionOS` from integration 15368, read with `gh api` at audit); `RequiredChecksDispatchTests` (`actions-tool/tests/test_workflows.py:2691`, 10 tests, OK at audit) pins the job, the condition, the dispatch and the names, and deleting `workflow_dispatch` from `platforms.yml` fails it (`21-37-SUMMARY.md`). Hosted proof: not yet observed. This branch is not on GitHub, and no dependency run has read the change (the last one, 49183641504 on 2026-12-14, is older); pull request #488 had no run until a user's push to its branch | closed (in code and tests; hosted proof not yet observed) |
| T-21-57 | Tampering | a public UIKit or AppKit name returning to a shared module (21-34) | medium | mitigate | `Scripts/lint/platform_build_check.py:141-147,278-299` runs `public_api_check.run` once every build succeeded (Build macOS, Build visionOS) and a finding fails the run; `Scripts/lint/lint_check.py:215-224,348-353` does the same for iOS; a failed build skips the guard and says so, and an error inside the guard is a finding; `test_platform_build_check.py` (`test_a_guard_finding_fails_the_run_and_is_printed_after_the_build_report_with_its_declaration`, `test_one_failed_build_among_several_skips_the_guard`, `test_an_error_inside_the_guard_is_a_finding_and_not_a_traceback`) and `test_lint_check.py` (`test_a_guard_finding_fails_the_gate_and_is_printed_with_its_declaration`), OK at audit; the finding files were empty for iOS, macOS and visionOS on the final products (`21-34-SUMMARY.md`, and the iOS runs of 21-35 to 21-40) | closed |
| T-21-58 | Spoofing | the guard passing because it read nothing (21-30) | medium | mitigate | `Scripts/lint/public_api_check.py`: a module without a graph, a failed extraction, an unreadable SDK graph and an alias into an unreadable module are findings (`:442-466`), an internal error is a finding (`:494-497`); `EXEMPT_MODULES` is exactly four named modules with their reasons (`:60-65`), pinned by `test_exactly_four_modules_are_exempt_each_with_its_reason`; every other folder of `AppPackage/Sources` is judged (`test_the_judged_modules_are_every_other_folder_of_the_package_sources`); the platform types come from the SDK's own graphs (`sdk_types`, `:429-439`); the red run on the phase head exited 1 with 48 findings and no `Module: <reason>` line (`21-30-SUMMARY.md`) | closed |
| T-21-59 | Elevation of privilege | the `actions: write` token of the dispatch job (21-37) | low | mitigate | `dependencies.yml:70-89`: job-level `permissions: actions: write` only (the workflow's `contents: write` and `pull-requests: write` do not reach the job), no checkout, no `uses:`, one `run` step that dispatches one named workflow; the branch reaches the script through `env` (`BRANCH`, `:82`) and the script contains no `${{ }}`; no secret; pinned by `RequiredChecksDispatchTests` (`test_the_job_holds_only_the_permission_to_dispatch`, `test_the_job_checks_nothing_out_and_runs_no_repository_code`, `test_the_step_dispatches_platforms_on_the_branch_taken_from_env`, `test_the_workflow_names_no_secret`) | closed |
| T-21-60 | Denial of service | a macOS save to Photos without a purpose string (21-36) | low | mitigate | `ImageClient.saveImageDataToPhotoLibrary(_:bundle:)` returns false before PhotoKit when the bundle has no `NSPhotoLibraryAddUsageDescription` (`AppPackage/Sources/ImageClient/ImageClient.swift:62-65`), the package's only PhotoKit write; `PhotoLibraryPurposeTests` (a bundle without the key) passed (`21-36-SUMMARY.md`) | closed |
| T-21-61 | Tampering | the share sheet or pasteboard receiving the wrapper instead of the image (21-33) | medium | mitigate | `ReadingReducer.ShareItem.associatedValue` returns `image.native` (`ReadingReducer.swift:33`); both pasteboard twins write `image.native` (`Pasteboard+UIKit.swift:28,32,43`, `Pasteboard+AppKit.swift:57`), through typed properties the compiler checks; `ShareItemTests` pins the identical platform image, that the value is not a `PlatformImage`, and the data case | closed |
| T-21-62 | Tampering | the macOS plist drifting from the shared plist (21-36) | low | mitigate | `Scripts/lint/test_bundle_keys.py:213` (`test_the_macos_plist_is_the_shared_one_minus_exactly_the_four_keys`) and `:219`, with `ProjectTests` (the setting in exactly the two EhPanda configurations, the file in the folder's exception set); `App/Info.plist` is unchanged in the delta, and a `diff` of the two files at audit shows exactly the four keys and the `UIBackgroundModes` comment | closed |
| T-21-63 | Information disclosure | a token left in the Platforms checkout (21-37) | low | mitigate | `platforms.yml:40-44,64-66`: both `actions/checkout@v7` steps set `persist-credentials: false`; `test_each_checkout_keeps_no_token` (`actions-tool/tests/test_platforms_workflow.py:108`) | closed |
| T-21-64 | Tampering | an iOS change hidden in the representable wrappers (21-31) | low | mitigate | `ActivityView`, `SessionWebView` and `WindowDeviceObservation` are public SwiftUI views whose `body` returns a private representable built from the same stored values; the `make`, `update` and `dismantle` bodies moved unchanged and no modifier was added (read in the diff); no call site changed; AppToolsTests, AppComponentsTests and HomeFeatureTests passed on iPhone (397 cases, `21-31-SUMMARY.md`) | closed |
| T-21-65 | Denial of service | the background download completion handler (21-32) | low | mitigate | the UIKit delegate forwards the identifier and handler unchanged (`App/AppDelegate.swift:39-45`) to `AppLaunch.handleEventsForBackgroundURLSession` (`AppDelegateReducer.swift:80-85`), which calls `DownloadBackgroundSessionEvents.setCompletionHandler(_:for:)` as the old delegate did; `AppLaunchTests` (once for its identifier, never for another or for nil) passed (`21-32-SUMMARY.md`, `21-34-SUMMARY.md`) | closed |
| T-21-66 | Tampering | a comment edit in AppTools or AppComponents that changes code or a value (21-38) | low | mitigate | every changed line of `f17fb7919` and `6ed9eadbe` is a comment line (checked per commit at audit); `ErrorInfoView.swift` keeps the display string of `case .mac` as it was; the iOS FeatureTests build passed with no warning (`21-38-SUMMARY.md`) | closed |
| T-21-67 | Tampering | a comment edit in AppFeature, a client or the gate script that changes code (21-39) | low | mitigate | every changed line of `d66e144eb` (Swift and Python) is a comment line (checked at audit); the iOS FeatureTests build and `test_platform_build_check.py` passed (`21-39-SUMMARY.md`) | closed |
| T-21-68 | Tampering | AGENTS.md rule text beyond the one clause, or a feature comment edit that changes code (21-40) | low | mitigate | `git diff --numstat fab30f830 HEAD -- AGENTS.md` is `1 1`, and the line only loses the finished migration clause; every changed line of `82b7d1d35` is a comment line (checked at audit); the iOS FeatureTests build passed (`21-40-SUMMARY.md`) | closed |
| T-21-69 | Tampering | an unnoticed iOS change from the gap closure (21-41) | medium | mitigate | not verified at this audit: plan 21-41 (FeatureTests on iPhone and iPad, `lint_check.py`, both platform gates, every script test directory, and the three release archives with their Info.plists against 21-26) was still running, and `21-41-SUMMARY.md` did not exist. Until then the evidence is per plan: each of 21-31 to 21-40 built the iOS FeatureTests plan and ran its targeted suites, and the one intended iOS change is the link refusal of 21-35 | open (below the high threshold, non-blocking) |
| T-21-SC (21-30, 21-37) | Tampering | new tools, actions and dependencies | low | mitigate | no `Package.resolved` changed in the delta; `AppPackage/Package.swift` adds only the `AppComponentsTests` test target (review fix WR-01) and `ApplicationClient` to `GalleryFeatureTests`, on modules and packages already in the package; the dispatch job uses no action (the hosted image's `gh`), and `ALLOWED_ACTIONS` is unchanged (`test_workflows.py`, 176 tests, OK at audit); the guard and the bundle check use the Xcode `xcrun` tools and the Python standard library | closed |
| T-21-SC (21-31 to 21-36, 21-38 to 21-41) | Tampering | new actions and dependencies | low | accept (plan time) | true as stated: these plans add no package and no action (the evidence of the row above). No Accepted Risks Log entry: awaits the owner's decision | open (below the high threshold, non-blocking) |

*Status: open · closed · open (below the high threshold, non-blocking)*
*Severity: critical > high > medium > low; only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-21-01 | T-21-06 | `21-03-PLAN.md`, threat register row T-21-06 (accept, low): macOS sends no memory warning, and the documented resign-active trigger is enough until Phase 26. Still true at audit: `DataCachePurgeTriggers.swift:16-21` | the owner (approved plan 21-03) | 2026-12-13 (`4be470bb7`, the commit that added the plan) |
| AR-21-02 | T-21-11 | `21-06-PLAN.md`, threat register row T-21-11 (accept, low): the macOS app does not run in this phase, and the comment hands the read policy to Phase 26 (A12). Still true at audit: `Pasteboard+AppKit.swift:6-7`, no new read | the owner (approved plan 21-06) | 2026-12-13 (`4be470bb7`, the commit that added the plan) |
| AR-21-03 | T-21-47 | `21-28-PLAN.md`, threat register row T-21-47 (accept, low): `.capture/` is ignored by git and the README forbids attaching it. Still true at audit: `.gitignore:20`, `Scripts/visual/README.md:123` | the owner (approved plan 21-28) | 2026-12-13 (`4be470bb7`, the commit that added the plan) |
| AR-21-04 | T-21-SC (21-01 to 21-28) | the T-21-SC row (accept, low) of each of `21-01-PLAN.md` to `21-28-PLAN.md`: the plan installs no package (21-01 and 21-06 add that `Package.resolved` is unchanged, 21-06 that it adds only an internal module dependency). Still true for those plans: both `Package.resolved` files unchanged | the owner (approved plans 21-01 to 21-28) | 2026-12-13 (`4be470bb7`, the commit that added the plans) |

*Accepted risks do not resurface in future audit runs.*

**Not accepted.** The gap closure plans 21-31 to 21-36 and 21-38 to 21-41 also set `accept` on T-21-SC ("this plan
adds no package and no action", verified true). The owner's approval of those plans was not part of this run's brief,
so no entry was logged for them on the owner's behalf: the row stays open below the threshold until the owner accepts
it (then it is logged here and closed) or asks for a change.

### Transferred Risks

| Threat Ref | Transferred To | What Moves | Date | Condition |
|------------|----------------|------------|------|-----------|
| T-21-55 (sandbox and hardened runtime) | MAC-15 (Phase 26), MACDIST-01 (Phase 32) | App Sandbox entitlements for the macOS app, with its data in the sandbox container (MAC-15); Developer ID signing with the hardened runtime on, notarized and stapled (MACDIST-01) | 2026-12-14 | ROADMAP Phase 26 notes that MAC-15's unsandboxed fallback depends on the Sparkle sandbox spike of Phase 32 and is an owner decision there: if that fallback is taken, the sandbox half needs a new disposition before any macOS distribution. Until then no macOS build is signed or distributed |

---

## Notes outside the register

Recorded for the owner; none counts toward `threats_open`.

- **The fork approval setting was not read.** `GET /repos/EhPanda-Team/EhPanda/actions/permissions/fork-pr-contributor-approval`
  answered HTTP 403 ("Resource not accessible by integration") at both audits. T-21-48 does not rest on it (read-only
  token, no secret), but which contributors' fork runs wait for a maintainer's approval is not verified here.
- **What a fork run still gets.** A fork pull request's code builds on the hosted runner with `-skipMacroValidation`
  and `-skipPackagePluginValidation`, so its macros and package plugins run without a trust prompt. Since 21-37 the
  Platforms checkouts keep no token (T-21-63), so the build cannot read the read-only token from `.git/config`; the
  workflow token still exists for the job's own steps. Lint and Test run on pushes only, so no fork code reaches them;
  `release-notes.yml` (pull requests to `main`, `contents: read`, Python tests only) keeps the default
  `persist-credentials`, unchanged by this phase.
- **Link openers outside the allow-list (hardening, no present path).** The compiler guarantee of 21-35 covers
  `ApplicationClient.openURL` only. SwiftUI's own openers (`Link`, a `Text` link run without an `OpenURLAction`,
  `@Environment(\.openURL)`) remain open to any feature, and no lint rule or test pins that page content never reaches
  them; `uikit_boundary` already catches `UIApplication` and `NSWorkspace` in shared files. Today two such paths exist,
  neither from page content: About's code contributor rows open `html_url` values from the GitHub contributors API of
  the app's own repository with `Link`, and the tag suggestion rows render tag translation Markdown, whose link runs
  are not hit-testable in the button form (`.allowsHitTesting(false)`) and sit inside a search completion row in the
  menu form (`AppComponents/TagSuggestionView.swift`; the menu form was not checked on a device). A view that later
  renders page content as Markdown or attributed links without `LinkedText` would bypass the allow-list.
- **What the allow-list still lets through.** An `http` or `https` link whose visible text differs from its target
  still opens, in the browser, or in an app that claims the domain as a universal link. That is the behavior the plan
  chose (T-21-54 removes the other schemes, not the deception).
- **Required check names are pinned by a constant.** `RequiredChecksDispatchTests.REQUIRED_CHECKS` holds the two
  contexts and was compared with the rulesets by hand (21-37, and again with `gh api` at this audit); a later ruleset
  change needs that constant updated, since CI cannot read the rulesets.
- **Limits of the public API guard.** An alias of a C typedef, an alias inside an SDK module, and a conformance an
  extension gives to a protocol of another package module are not followed (`21-30-SUMMARY.md`). The source rule
  `uikit_boundary` covers names written in shared files, and the reviewer's iteration 2 (IN-01) lists AppKit names
  its deny-list still misses. Neither gap opens a runtime path; both only weaken the boundary checks. The reviewer's
  WR-01 (the platform gates' step summary starts with the iOS clean sentence above a guard finding) changes no exit
  status, so it does not let a finding pass.
- **Other iOS-only keys in the macOS bundle.** `App/Info-macOS.plist` keeps keys such as
  `BGTaskSchedulerPermittedIdentifiers`, `UIApplicationSceneManifest` and `UIRequiredDeviceCapabilities` (the
  reviewer's IN-05). They grant nothing on macOS; Phases 26 and 32 own the real macOS bundle.
- **Code owners.** `.github/CODEOWNERS` holds only template comments, so the rulesets' code owner review names nobody
  and the one approving review applies. Unchanged by this phase.
- **`openFileApp` on macOS.** `ApplicationClient.openFileApp` builds a `shareddocuments://` URL that only the iOS family
  handles; on macOS it opens nothing useful, as its comment says (Phase 26). No security effect.
- **Logging.** The phase adds no log line, the gap closure included; the one it touches, the disk sweep error
  (`DataCache.swift:427`), moved unchanged with the purge triggers. Crash reporting keeps its scrubber (T-21-35).
- **Share extension.** It is built and embedded for iOS only (`platformFilter = ios`, T-21-01); its sources,
  entitlements and Info.plist are unchanged by the phase.
- **visionOS.** The visionOS build uses the UIKit twins (sign-in, challenge and session web views, each with a
  non-persistent store; the link allow-list through the UIKit `openURL`) and the same empty entitlements; visionOS apps
  always run in a sandbox, and this phase builds for the Simulator only.
- **Comments on the import guards.** The four `#if !os(visionOS)` guards around `import Translation` in
  `LiveTextTranslation` carry no comment of their own; the reason sits on the branches they guard (T-21-17).
- **Not checked in this audit.** No Xcode build and no Swift test ran at either audit; the Swift evidence is the
  plans' records (`21-30-SUMMARY.md` to `21-40-SUMMARY.md`) and the code read in the delta. At the second audit the
  Python suites ran here: `Scripts/lint` 155 of 158 tests OK, without the three compiled-probe tests of
  `test_public_api_check.py` (they compile with `swiftc` and read the SDK graphs; the shared machine's test lock was
  held, and 21-30 records them passing), `actions-tool/tests/test_workflows.py` 176 OK and
  `test_platforms_workflow.py` 16 OK. None of the gap closure has run on GitHub yet (the branch is not pushed). The
  macOS app was not launched; it does not run in this phase.

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-14 | 58 | 51 | 7 below high (T-21-54 medium; T-21-06, T-21-11, T-21-47, T-21-SC (21-01 to 21-28), T-21-55, T-21-56 low), 0 blocking | gsd-security-auditor, run inline: the 29 plans' registers and T-21-54 to T-21-56 found in the code, checked against `fab30f830` (phase code `4be470bb7..fab30f830` without `.planning/`); `Scripts/lint` tests (29), `test_platforms_workflow` (14) and `test_workflows` (166) OK; rulesets, run results, runner group and environment approval read with `gh api` |
| 2026-12-15 | 74 | 72 | 2 below high (T-21-69 medium; T-21-SC (21-31 to 21-36, 21-38 to 21-41) low), 0 blocking | gsd-security-auditor, run inline: the registers of 21-30 to 21-41 and the delta `d9d2121de..ead546f8f` without `.planning/` (review fixes and 21-30 to 21-40); T-21-54 and T-21-56 mitigated, T-21-55 split (Info.plist half mitigated, sandbox and hardened runtime half transferred), the four plan-time acceptances of 21-01 to 21-28 logged as approved; `Scripts/lint` (155 of 158), `test_workflows` (176) and `test_platforms_workflow` (16) OK; rulesets, the dependency runs and the create-pull-request outputs read with `gh api`. Total counts T-21-55 as two rows |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [ ] Accepted risks documented in Accepted Risks Log (the four acceptances the owner approved with plans 21-01 to 21-28 are logged; the gap closure's T-21-SC acceptance is not)
- [x] `threats_open: 0` confirmed
- [ ] `status: verified` set in frontmatter (stays `draft`: T-21-69 waits for the 21-41 parity record, and T-21-SC of the gap closure awaits the owner's decision)

**Approval:** pending; no blocking threat (`threats_open: 0`), two open items below the high threshold

## Security Audit 2026-12-14

| Metric | Count |
|---|---|
| Threats found | 58 |
| Closed | 51 |
| Open | 7 |

## Security Audit 2026-12-15

| Metric | Count |
|---|---|
| Threats found | 74 |
| Closed | 72 |
| Open | 2 |
