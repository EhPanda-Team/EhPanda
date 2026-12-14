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

> Per-phase security contract: threat register, accepted risks, and audit trail. The register is the one the 29 plans
> authored at plan time (`<threat_model>` in each `21-NN-PLAN.md`), plus T-21-54 to T-21-56, found in the
> implementation. The evidence is the gsd-security-auditor's verification of 2026-12-14 at ASVS level 1, block on high,
> against the phase code `4be470bb7..fab30f830` without `.planning/` (pull request #487). No threat at or above high is
> open. Seven items stay open below the threshold: four plan-time acceptances that no Accepted Risks Log entry covers,
> and the three new threats; they await the owner's decision, so the status stays `draft`. Paths are
> repository-relative, `.capture/` is the git-ignored evidence folder of the main checkout, and record names are in this
> folder.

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

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-21-01 | Tampering | `project.pbxproj` hand edit | medium | mitigate | the only project changes are `platformFilter = ios;` on the share extension's embed build file and on its target dependency, and the app target's platform settings (`SDKROOT = auto`, `SUPPORTED_PLATFORMS` with `macosx`, `xros` and `xrsimulator`, the three `SUPPORTS_*` settings set to `NO`, `TARGETED_DEVICE_FAMILY = "1,2,7"`, deployment targets 27.0); the unsigned iOS archives keep `UIDeviceFamily` `[1,2]` and `PlugIns/ShareExtension.appex` (`21-01-SUMMARY.md`, T-21-42) | closed |
| T-21-02 | Denial of service | iOS release path | medium | mitigate | the deploy, beta and unsigned marketplace archives built with the workflows' own lines report `UIDeviceFamily` `[1,2]`, the ids `app.ehpanda`, `app.ehpanda.beta` and `app.ehpanda.store`, and embed `ShareExtension.appex`; the deploy archive equals the archive of the unedited project in both Info.plists and its file list ("Archive record (T-21-02)", `21-01-SUMMARY.md`; `.capture/phase-21/21-01/`); the signed marketplace path ran on the hosted runner (T-21-53) | closed |
| T-21-03 | Tampering | warning judgment | medium | mitigate | `Scripts/lint/platform_build_check.py:118,208` judges the log with `lint_check.findings` and `lint_check.judged`, and a non-zero build status is a failure on its own (`:119`); `Scripts/lint/test_platform_build_check.py`: `test_a_repository_warning_fails`, `test_a_warning_without_a_file_fails`, `test_a_failed_build_fails_even_when_its_log_shows_nothing` (with `test_uikit_boundary.py`, 29 tests, OK at audit) | closed |
| T-21-04 | Repudiation | SDK check | low | mitigate | the SDK check runs before any build and prints an `::error::` that names the missing SDK (`platform_build_check.py:191`); `test_a_missing_sdk_ends_the_run_with_a_named_error_before_any_build` | closed |
| T-21-05 | Tampering | color and image parity on iOS | medium | mitigate | the UIKit twins keep the old code (`AppPackage/Sources/AppTools/Platform/PlatformColor.swift`, `PlatformImage.swift`); `AppPackage/Tests/AppToolsTests/PlatformColorTests.swift` resolves each `SystemColor` against its UIKit constant in light and dark (D-23), and `PlatformImageTests.swift` covers the image twin; both run in the 21-26 FeatureTests that match the 21-01 baseline (T-21-43) | closed |
| T-21-06 | Denial of service | cache purge on macOS | low | accept (plan time) | `AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift:16-21`: macOS has no memory-warning trigger and purges when the app resigns active; the comment hands the policy to Phase 26. No Accepted Risks Log entry: awaits the owner's decision | open (below the high threshold, non-blocking) |
| T-21-07 | Tampering | iOS branch of a wrapper | medium | mitigate | each iOS branch calls the modifier it replaces with the same arguments (for example `AppPackage/Sources/AppTools/View+PlatformToolbar.swift`, `View+PlatformPresentation.swift`); the 21-28 advisory (`.capture/advisory/phase-21/advisory.json`, base `4be470bb7`, head `bccdc46c6`) has 0 changed, 0 beyond tolerance, 3 within tolerance explained as noise, 9 not applicable and 36 unrecorded on base and head alike; after `bccdc46c6` no app code changed | closed |
| T-21-08 | Repudiation | silent no-op off iOS | low | mitigate | the fallbacks name the reason and the phase that designs them: the header of `View+PlatformToolbar.swift` (D-16, Phases 26, 27 and 33) and its visionOS items (`:152`), `AppPackage/Sources/AppTools/InteractiveHover.swift` (D-16, Phase 26) | closed |
| T-21-09 | Denial of service | continued downloads on iOS | medium | mitigate | `AppPackage/Sources/BackgroundProcessingClient/Platform/ContinuedTaskScheduling+BackgroundTasks.swift:1-113` is the old iOS code under `#if os(iOS)`; the move changes only an import and comment punctuation; DownloadsFeatureTests are in the 21-26 baseline match | closed |
| T-21-10 | Repudiation | silent no-op haptics and processing | low | mitigate | the non-iOS values name D-12: `ContinuedTaskScheduling+BackgroundTasks.swift:116`, `AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift:34` | closed |
| T-21-11 | Information disclosure | macOS pasteboard read | low | accept (plan time) | `AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift:6` hands the read policy to Phase 26; the macOS app does not run in this phase. No Accepted Risks Log entry: awaits the owner's decision | open (below the high threshold, non-blocking) |
| T-21-12 | Tampering | URL read from the pasteboard | low | mitigate | the AppKit twin returns `URL?` like the UIKit one and adds no parsing; the only caller acts only on a URL `GalleryURLParser.parse` accepts (`AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift:144`) | closed |
| T-21-13 | Elevation of privilege | AppKit `openURL` | low | mitigate | `AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift:11-13` hands the caller's URL to `NSWorkspace.shared.open` unchanged; the UIKit twin is unchanged and no URL source was added (callers `CommentsReducer.swift:205`, `TagDetailView.swift:120`, `ApplicationClient.swift:19,28`). The callers' check is a routing check (`GalleryURLParser`), not a scheme check: see T-21-54 | closed |
| T-21-14 | Tampering | style override on iOS | low | mitigate | `Setting.userInterfaceStyle` is now `InterfaceStyle` (`AppPackage/Sources/AppTools/InterfaceStyle.swift`, three cases); both twins map it with an exhaustive `switch` (`ApplicationClient+UIKit.swift`, `ApplicationClient+AppKit.swift:32-41`); SettingFeatureTests are in the 21-26 baseline match | closed |
| T-21-15 | Tampering | image decoding path | low | mitigate | `PlatformImage(imageData:)` wraps the platform `init(data:)` (`AppTools/Platform/PlatformImage.swift`); the SDWebImage and Kingfisher paths and `Data.decodedImage` are unchanged; ImageClientTests are in the 21-26 baseline match | closed |
| T-21-16 | Denial of service | Live Text on iOS | medium | mitigate | on iOS, `LiveTextTranslationAvailability` is a typealias of `LanguageAvailability.Status` and the Translation code stays as it was under `#if !os(visionOS)` (`AppPackage/Sources/LiveTextTranslation/`); LiveTextTranslationTests and ReadingFeatureTests are in the 21-26 baseline match | closed |
| T-21-17 | Repudiation | translation silently off on visionOS | low | mitigate | the visionOS branches name D-22 and Phase 33: `LiveTextTranslationClient.swift:10,43`, `LiveTextTranslations.swift:9`, `LiveTextTranslator.swift:47`, `AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift:134` (the import guards carry no comment of their own; see Notes) | closed |
| T-21-18 | Tampering | iOS look of two pages | low | mitigate | each wrapper sits where the modifier it replaces sat; the date-seek picker is in the 21-28 advisory (T-21-07) | closed |
| T-21-19 | Tampering | iOS colors of shared components | low | mitigate | each site maps to the `SystemColor` case of the same UIKit constant, checked by `PlatformColorTests.swift` (D-23); `UserRatingTint` uses `Color(light:dark:)` with the same sRGB values; the screens are in the 21-28 advisory | closed |
| T-21-20 | Information disclosure | session web view seeding | medium | mitigate | `SessionWebViewSeeding` and `WebKitSessionTarget` stay in the shared `AppPackage/Sources/AppComponents/SessionWebView.swift` (the target went from `private` to `internal`, with no change of behavior); the UIKit controller (`AppComponents/Platform/SessionWebViewController.swift:1-103`) is the old code with its `WKWebsiteDataStore.nonPersistent()` store (`:83`); the non-UIKit view is `EmptyView`, loads nothing and writes no cookie (`:104-120`); the seeding tests are unchanged | closed |
| T-21-21 | Repudiation | stubs off iOS | low | mitigate | the non-UIKit branches name Phase 26: `SessionWebViewController.swift:108`, `AppComponents/Platform/ActivityView.swift:20` | closed |
| T-21-22 | Tampering | iOS look of shared states and titles | low | mitigate | position and arguments kept; HostedViewTests in the 21-26 baseline match; the screens are in the 21-28 advisory (T-21-07) | closed |
| T-21-23 | Tampering | iOS look of the gallery lists and toasts | low | mitigate | the same constants and modifier positions; the list screens are in the 21-28 advisory (T-21-07) | closed |
| T-21-24 | Tampering | saved search editing on iOS | low | mitigate | `AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift:43` keeps `listEditMode: EditMode` on iOS; QuickSearchFeatureTests are in the 21-26 baseline match | closed |
| T-21-25 | Tampering | tag color entry on iOS | low | mitigate | `AppPackage/Sources/MyTagEditor/HexColorField.swift:81-82` keeps `.asciiCapable` and `.never`, `MyTagEditorView.swift:73` keeps `.never`; the wrappers map each case exhaustively (`AppTools/View+PlatformTextInput.swift`); SettingFeatureTests are in the 21-26 baseline match | closed |
| T-21-26 | Denial of service | reader chrome on iOS | medium | mitigate | `AppPackage/Sources/ReadingFeature/ReadingView.swift:73-85` keeps the chain order, each wrapper in the place of the modifier it replaces; ReadingFeatureTests are in the 21-26 baseline match; the reader screens are in the 21-28 advisory | closed |
| T-21-27 | Tampering | still-image decoding | low | mitigate | `animatedSourceData` moved unchanged and ImageClient still picks the decoder from the bytes; only declared types changed (`PlatformImage`, `cgImageValue`) | closed |
| T-21-28 | Elevation of privilege | tag link opening | low | mitigate | `AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift:120` calls `applicationClient.openURL` instead of `UIApplication.shared.open`, with the same URL from `MarkdownUtil.parseLinks`; no URL source was added; scheme handling: T-21-54 | closed |
| T-21-29 | Tampering | moderation colors | low | mitigate | the pill pixel tests are unchanged and in the 21-26 baseline match | closed |
| T-21-30 | Spoofing | challenge clearance cookie | medium | mitigate | `AppPackage/Sources/SettingFeature/Platform/ChallengeWebView.swift:1-238` is the old file with only the `#if` lines added (cookie observer, navigation delegate and the `nonPersistent()` store at `:94` included); the non-UIKit view is `EmptyView` and never reports a clearance (`:239-251`) | closed |
| T-21-31 | Repudiation | sign-in silently missing off iOS | low | mitigate | both stubs name Phase 26: `ChallengeWebView.swift:243`, `SettingFeature/Platform/WebView.swift:100` | closed |
| T-21-32 | Tampering | iOS look of the gallery pages | low | mitigate | the same arguments and positions; GalleryFeatureTests and AppToolsTests are in the 21-26 baseline match; the gallery screens are in the 21-28 advisory | closed |
| T-21-33 | Tampering | iPad two-pane sheet placement | medium | mitigate | `HomePane.placement(layoutDirection:)` moved unchanged under `#if os(iOS)` into `AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift`; the duo presentation tests are unchanged; the iPad Home screens are in the 21-28 advisory | closed |
| T-21-34 | Repudiation | Home sheets silently missing off iOS | low | mitigate | the stub's comment names Phase 26, Phase 33, D-13 and D-22 (`HomePaneSheet.swift:143`) | closed |
| T-21-35 | Repudiation | crash reporting on launch | medium | mitigate | `AppLaunch.finishLaunching` (`AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift:65-73`) calls `CrashReporter.start()` first, and both delegates call it (`AppFeature/Platform/AppDelegate+UIKit.swift:18`, `AppDelegate+AppKit.swift:16`); `AppPackage/Sources/CrashReporting/CrashReporter.swift` keeps `sendDefaultPii = false` (`:85`) and the `beforeSend` scrubber (`:145`), and only fences the UIKit-only options with `#if os(iOS) \|\| os(visionOS)` (`:103-107`, `:114-120`, `:136-140`) | closed |
| T-21-36 | Elevation of privilege | Debug capture code in Release | low | mitigate | every file of `AppPackage/Sources/AppFeature/UITestSupport/` opens with `#if DEBUG` (the two in `Platform/` with `#if DEBUG && os(iOS)`); `UITestAutomation.swift` keeps `prepare` and the environment readers inside `#if DEBUG` (`:41-537`), and its public entry points do nothing in Release (`:24-39`) | closed |
| T-21-37 | Tampering | iOS look of Home and its lists | low | mitigate | the same arguments and positions; HomeFeatureTests are in the 21-26 baseline match; the Home screens are in the 21-28 advisory | closed |
| T-21-38 | Tampering | Recently Viewed scroll position on iOS | low | mitigate | the UIKit branch moved unchanged into `AppPackage/Sources/SearchFeature/Platform/LeadingGalleryAnchor.swift`; SearchFeatureTests are in the 21-26 baseline match; the Search screens are in the 21-28 advisory | closed |
| T-21-39 | Denial of service | the Downloads reader cover | low | mitigate | `platformFullScreenCover` is `fullScreenCover` on iOS (`AppTools/View+PlatformPresentation.swift`), used by `DownloadsFeature/DownloadsView.swift`; DownloadsFeatureTests are in the 21-26 baseline match | closed |
| T-21-40 | Information disclosure | password field autofill hints | medium | mitigate | `AppPackage/Sources/SettingFeature/Login/LoginView.swift:229-233` keeps `.textContentType(isPassword ? .password : .username)`, `.platformKeyboardType(isPassword ? .asciiCapable : .default)` and `.platformTextInputAutocapitalization(nil)`, the same `nil` the old `.none` meant; on iOS the wrappers pass each value through (`View+PlatformTextInput.swift`) | closed |
| T-21-41 | Tampering | My Tags select mode on iOS | low | mitigate | the tab bar and edit mode lines are unchanged on iOS behind `#if`; SettingFeatureTests are in the 21-26 baseline match; the settings screens are in the 21-28 advisory | closed |
| T-21-42 | Tampering | iOS release archive | medium | mitigate | `.capture/phase-21/21-26/archives/` (deploy, beta, marketplace): `UIDeviceFamily` `[1,2]`, the three bundle ids, `ShareExtension.appex` embedded, app and extension Info.plists equal to the 21-01 archives apart from build-machine keys (`21-26-SUMMARY.md`); `21-26/export/EhPanda-GitHub.ipa` and `EhPanda-Beta.ipa` carry the extension; the signed marketplace path is T-21-53 | closed |
| T-21-43 | Repudiation | a silent iOS regression | medium | mitigate | every row of the 21-26 parity table is the same as the 21-01 baseline or better (`21-26-SUMMARY.md`: FeatureTests 2705 passed, 145 skipped, 0 failed on iPhone and 2710, 140, 0 on iPad; UI tests 132 passed, 21 skipped, 0 failed on iPhone and 19 passed, 0 failed on iPad; lint, script tests, catalogs, cookie logging, archives, pins, feasibility gate, snapshot matrices); on `40d73bb5c` the hosted Platforms push run 49230490728 and pull request run 49230498232, Lint 49230490756, Test 49230490740 and UI tests 49230489507 succeeded (read back at audit) | closed |
| T-21-44 | Tampering | the allow-list | medium | mitigate | `.swiftlint.yml` `uikit_boundary`: six path entries, each with its reason, at `severity: error`; `Scripts/lint/test_uikit_boundary.py` (`test_there_are_six_entries`, `test_every_entry_compiles_and_names_a_path_that_exists`, look-alike paths refused) | closed |
| T-21-45 | Denial of service | a rule that breaks every build | medium | mitigate | landed after 21-26; `lint_check.py` and both platform gates exit 0 on the whole tree, and a planted file outside `Platform` gave two `uikit_boundary` errors (`21-27-SUMMARY.md`, `.capture/phase-21/21-27-probe.txt`); the hosted Lint and Platforms runs on `40d73bb5c` succeeded | closed |
| T-21-46 | Tampering | an unnoticed iOS look change | medium | mitigate | every scenario compared against `4be470bb7`; each listed key explained (T-21-07) | closed |
| T-21-47 | Information disclosure | capture folder | low | accept (plan time) | `/.capture/` is ignored (`.gitignore:20`) and `Scripts/visual/README.md:123` says to attach or push nothing from a run directory. No Accepted Risks Log entry: awaits the owner's decision | open (below the high threshold, non-blocking) |
| T-21-48 | Elevation of privilege | fork pull request runs | high | mitigate | `.github/workflows/platforms.yml:20-31`: triggers `push` (`**`), `workflow_dispatch` and `pull_request`, never `pull_request_target`; `permissions: contents: read`; no `secrets.` reference; the only environment value is `DEVELOPER_DIR`; asserted by `actions-tool/tests/test_platforms_workflow.py` (14 tests, OK at audit). The jobs ran in GitHub's own runner group (run 49230498232), and no workflow consumes the uploaded logs (no `workflow_run` trigger). The fork approval setting could not be read (see Notes) | closed |
| T-21-49 | Spoofing | a required check satisfied by a skipped run | medium | mitigate | the D-21 observation is recorded (`21-29-SUMMARY.md`, "D-21 observation"); option C is in effect (`7e6fb54e3`): neither job has an `if:` (`test_no_job_has_a_condition_so_every_pull_request_builds`), so each check of a pull request is a real build; the `develop` (27032783) and `main` (822192) rulesets are active, have no bypass actors and require `Build macOS` and `Build visionOS` from GitHub Actions (integration 15368) | closed |
| T-21-50 | Denial of service | a renamed job leaves the required check waiting | medium | mitigate | `test_the_job_names_are_the_required_check_names`, `test_the_header_says_the_names_must_not_change`; the header says so (`platforms.yml:18-19`) | closed |
| T-21-51 | Tampering | skipping the gate by commit message | medium | mitigate | no job condition and no message read: `test_no_step_reads_a_commit_message`, `test_the_file_has_no_skip_marker_no_commit_message_field_no_filter_and_no_group`; header `platforms.yml:14-16` | closed |
| T-21-52 | Tampering | simulator cleanup | low | mitigate | no simulator was deleted: the cleanup task of 21-29 did not run ("the simulators are not deleted", `21-29-SUMMARY.md`) | closed |
| T-21-53 | Elevation of privilege | the signed marketplace run | medium | mitigate | `.github/workflows/marketplace-upload.yml:84` runs in environment `app-marketplace`, whose protection rule is `required_reviewers`; dispatched run 49176853830 has an approved review for that environment and succeeded with submit off (`21-29-SUMMARY.md`) | closed |
| T-21-SC (21-01 to 21-28) | Tampering | package installs | low | accept (plan time) | true as stated: both `Package.resolved` files are unchanged, and `AppPackage/Package.swift` only adds the macOS and visionOS platforms and three internal dependencies on `AppTools`. No Accepted Risks Log entry: awaits the owner's decision | open (below the high threshold, non-blocking) |
| T-21-SC (21-29) | Tampering | new actions | low | mitigate | `platforms.yml` uses only `actions/checkout@v7` and `actions/upload-artifact@v7`, both in `ALLOWED_ACTIONS` (`actions-tool/tests/test_workflows.py:60`; 166 tests, OK at audit) | closed |
| T-21-54 | Elevation of privilege | link opening on macOS (found in the implementation) | medium | mitigate | none yet. Comment links come from a page's `href` through `URL(string:)` (`AppPackage/Sources/ParserFeature/Parser+Comment.swift:202`) and tag links from tag translation Markdown (`AppPackage/Sources/MarkdownExt/MarkdownUtil.swift:26`); a link that is not a gallery link goes to `NSWorkspace.shared.open` whatever its scheme (`CommentsReducer.swift:203-205`, `TagDetailView.swift:120`, `ApplicationClient+AppKit.swift:12`). On macOS one click on a comment link, whose text can differ from its target, can open a local file or app (`file:`), mount a network share (`smb:`) or hand data to another app's scheme. iOS has had the same path since before this phase, with less reach. Change needed before the macOS app ships (Phase 26): an allow-list of schemes (`http`, `https`, perhaps `mailto`) in `ApplicationClient.openURL` or in both callers | open (below the high threshold, non-blocking) |
| T-21-55 | Elevation of privilege | macOS app bundle without sandbox (found in the implementation) | low | mitigate | none yet. `App/EhPanda.entitlements`, shared by every platform, is an empty dictionary, and the project sets neither `ENABLE_APP_SANDBOX` nor `ENABLE_HARDENED_RUNTIME`, so a macOS build runs without App Sandbox or the hardened runtime; the shared `App/Info.plist` also puts iOS-only keys (`UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `UIBackgroundModes`, `NSPhotoLibraryAddUsageDescription`) into the macOS bundle (`21-RESEARCH.md`). This phase only builds macOS Debug unsigned and distributes nothing; requirements MAC-15 (Phase 26) and MACDIST-01 (Phase 32) cover it. Change needed before any macOS distribution: macOS entitlements with App Sandbox and the hardened runtime, and the iOS-only keys kept out of the macOS bundle | open (below the high threshold, non-blocking) |
| T-21-56 | Denial of service | dependency update pull requests under the new required checks (found in the implementation) | low | mitigate | none yet. `.github/workflows/dependencies.yml:54-56` opens its pull request with the workflow token, which starts no workflow run, while both rulesets now require `Build macOS` and `Build visionOS`. Pull request #488 (`update-dependencies`, opened 2026-12-14) had no workflow run and no check run on its head commit at audit, not even one waiting for approval as `21-RESEARCH.md` expected, so it cannot merge until a person starts a run (a push to the branch, or closing and reopening it), and package updates, security fixes included, wait for that step. Change needed, for the owner to choose: a token whose pull requests start runs, a dispatch of `platforms.yml` on the branch from `dependencies.yml`, or a documented manual step | open (below the high threshold, non-blocking) |

*Status: open · closed · open (below the high threshold, non-blocking)*
*Severity: critical > high > medium > low; only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

No accepted risks.

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|

*Accepted risks do not resurface in future audit runs.*

**Plan-time acceptances awaiting the owner's decision.** The plans set `accept` on T-21-06, T-21-11, T-21-47 and
T-21-SC (21-01 to 21-28). None has an entry here, so each stays open below the threshold until the owner accepts it
(then it is logged here and closed) or asks for a change.

---

## Notes outside the register

Recorded for the owner; none counts toward `threats_open`.

- **The fork approval setting was not read.** `GET /repos/EhPanda-Team/EhPanda/actions/permissions/fork-pr-contributor-approval`
  answered HTTP 403 ("Resource not accessible by integration"). T-21-48 does not rest on it (read-only token, no secret),
  but which contributors' fork runs wait for a maintainer's approval is not verified here.
- **What a fork run still gets.** A fork pull request's code builds on the hosted runner with `-skipMacroValidation`
  and `-skipPackagePluginValidation`, as `lint_check.py` builds for iOS, so its macros and package plugins run without
  a trust prompt. `actions/checkout` keeps its default `persist-credentials`, so the read-only token stays in
  `.git/config` for the job; `dependencies.yml`, `deploy.yml`, `live-check.yml`, `marketplace-upload.yml` and
  `publish-pal.yml` set it to `false`, `test.yml` and `lint.yml` do as `platforms.yml` does. The token reads only what
  the public repository already shows, the runner is not reused, and nothing consumes the uploaded logs, so what is
  left is runner time. `persist-credentials: false` on both checkouts would be a one-line hardening.
- **Code owners.** `.github/CODEOWNERS` holds only template comments, so the rulesets' code owner review names nobody
  and the one approving review applies. Unchanged by this phase.
- **`openFileApp` on macOS.** `ApplicationClient.openFileApp` builds a `shareddocuments://` URL that only the iOS family
  handles; on macOS it opens nothing useful, as its comment says (Phase 26). No security effect.
- **Logging.** The phase adds no log line; the one it touches, the disk sweep error (`DataCache.swift:427`), moved
  unchanged with the purge triggers. Crash reporting keeps its scrubber (T-21-35).
- **Share extension.** It is built and embedded for iOS only (`platformFilter = ios`, T-21-01); its sources,
  entitlements and Info.plist are unchanged by the phase.
- **visionOS.** The visionOS build uses the UIKit twins (sign-in, challenge and session web views, each with a
  non-persistent store) and the same empty entitlements; visionOS apps always run in a sandbox, and this phase builds
  for the Simulator only.
- **Comments on the import guards.** The four `#if !os(visionOS)` guards around `import Translation` in
  `LiveTextTranslation` carry no comment of their own; the reason sits on the branches they guard (T-21-17).
- **Not checked in this audit.** No Xcode build and no Swift test ran; the Swift evidence is the phase's records and
  the hosted runs read back with `gh api`. The macOS app was not launched; it does not run in this phase.

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-14 | 58 | 51 | 7 below high (T-21-54 medium; T-21-06, T-21-11, T-21-47, T-21-SC (21-01 to 21-28), T-21-55, T-21-56 low), 0 blocking | gsd-security-auditor, run inline: the 29 plans' registers and T-21-54 to T-21-56 found in the code, checked against `fab30f830` (phase code `4be470bb7..fab30f830` without `.planning/`); `Scripts/lint` tests (29), `test_platforms_workflow` (14) and `test_workflows` (166) OK; rulesets, run results, runner group and environment approval read with `gh api` |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [ ] Accepted risks documented in Accepted Risks Log (four plan-time acceptances await the owner's decision)
- [x] `threats_open: 0` confirmed
- [ ] `status: verified` set in frontmatter (stays `draft` until the owner decides the seven open items)

**Approval:** pending; no blocking threat (`threats_open: 0`), seven open items below the high threshold await the
owner's decision

## Security Audit 2026-12-14

| Metric | Count |
|---|---|
| Threats found | 58 |
| Closed | 51 |
| Open | 7 |
