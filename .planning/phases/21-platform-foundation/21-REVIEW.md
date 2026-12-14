---
phase: 21-platform-foundation
reviewed: 2026-12-15T03:45:00+08:00
depth: deep
iteration: 2
files_reviewed: 81
files_reviewed_list:
  - .github/workflows/dependencies.yml
  - .github/workflows/platforms.yml
  - .swiftlint.yml
  - AGENTS.md
  - App/AppDelegate.swift
  - App/EhPandaApp.swift
  - App/Info-macOS.plist
  - AppPackage/Package.swift
  - AppPackage/Sources/AnimatedImageFeature/AnimatedImage+.swift
  - AppPackage/Sources/AnimatedImageFeature/Platform/AnimatedImage+PlatformImage.swift
  - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
  - AppPackage/Sources/AppComponents/Platform/ActivityView.swift
  - AppPackage/Sources/AppComponents/Platform/FirstLineCapMetrics.swift
  - AppPackage/Sources/AppComponents/Platform/SessionWebViewController.swift
  - AppPackage/Sources/AppComponents/Platform/TitleWidowGuardFont.swift
  - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
  - AppPackage/Sources/AppComponents/PlatformToolbarOverflowMenu.swift
  - AppPackage/Sources/AppComponents/PreviewImageView.swift
  - AppPackage/Sources/AppComponents/ViewModifiers.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
  - AppPackage/Sources/AppFeature/Platform/AppDelegate+AppKit.swift
  - AppPackage/Sources/AppFeature/Platform/AppDelegate+UIKit.swift
  - AppPackage/Sources/AppFeature/RootView.swift
  - AppPackage/Sources/AppFeature/UITestSupport/Platform/CaptureDiagnostics+UIKit.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
  - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
  - AppPackage/Sources/AppTools/InteractiveHover.swift
  - AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift
  - AppPackage/Sources/AppTools/Platform/DeviceType+UIKit.swift
  - AppPackage/Sources/AppTools/Platform/EndEditing+UIKit.swift
  - AppPackage/Sources/AppTools/Platform/PlatformColor.swift
  - AppPackage/Sources/AppTools/Platform/PlatformImage.swift
  - AppPackage/Sources/AppTools/SystemColor.swift
  - AppPackage/Sources/AppTools/View+PlatformToolbar.swift
  - AppPackage/Sources/ApplicationClient/ApplicationClient.swift
  - AppPackage/Sources/ApplicationClient/ExternalLink.swift
  - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift
  - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+UIKit.swift
  - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift
  - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+UIKit.swift
  - AppPackage/Sources/DeviceClient/Platform/DeviceClient+Live.swift
  - AppPackage/Sources/GalleryFeature/Comments/CommentsReducer.swift
  - AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
  - AppPackage/Sources/HomeFeature/HomeReducer+Body.swift
  - AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift
  - AppPackage/Sources/ImageClient/ImageClient.swift
  - AppPackage/Sources/LibraryClient/LibraryClient.swift
  - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextPreviewDrawing+UIKit.swift
  - AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift
  - AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift
  - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
  - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
  - AppPackage/Sources/SearchFeature/Platform/LeadingGalleryAnchor.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
  - AppPackage/Sources/SettingFeature/Platform/ChallengeWebView.swift
  - AppPackage/Sources/SettingFeature/Platform/WebView.swift
  - AppPackage/Tests/AppComponentsTests/.swiftlint.yml
  - AppPackage/Tests/AppComponentsTests/FirstLineCapMetricsTests.swift
  - AppPackage/Tests/AppFeatureTests/AppLaunchTests.swift
  - AppPackage/Tests/AppToolsTests/PlatformColorTests.swift
  - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
  - AppPackage/Tests/FeatureTests.xctestplan
  - AppPackage/Tests/GalleryFeatureTests/ExternalLinkTests.swift
  - AppPackage/Tests/ImageClientTests/ImageClientTests.swift
  - AppPackage/Tests/ImageClientTests/PhotoLibraryPurposeTests.swift
  - AppPackage/Tests/QuickSearchFeatureTests/QuickSearchListEditingTests.swift
  - AppPackage/Tests/ReadingFeatureTests/ShareItemTests.swift
  - EhPanda.xcodeproj/project.pbxproj
  - Scripts/lint/bundle_keys.py
  - Scripts/lint/lint_check.py
  - Scripts/lint/platform_build_check.py
  - Scripts/lint/public_api_check.py
  - Scripts/lint/test_bundle_keys.py
  - Scripts/lint/test_lint_check.py
  - Scripts/lint/test_platform_build_check.py
  - Scripts/lint/test_public_api_check.py
  - Scripts/lint/test_uikit_boundary.py
  - actions-tool/tests/test_platforms_workflow.py
  - actions-tool/tests/test_workflows.py
findings:
  critical: 0
  warning: 1
  info: 5
  total: 6
  necessity: 0
status: issues_found
---

# Phase 21: Code Review Report (iteration 2, the gap closure)

**Reviewed:** 2026-12-15T03:45:00+08:00
**Depth:** deep
**Files Reviewed:** 81 (the code of `git diff d9d2121de HEAD -- . ':!.planning'`: the five review fix commits and plans 21-30 to 21-40; plan 21-41 changes no code)
**Status:** issues_found

## Summary

The gap closure does what it promises. I found no critical issue and no change of iPhone or iPad behavior other than the intended link refusal of 21-35. One warning (a contradictory CI step summary on the platform gates) and five info items remain; none touches runtime behavior.

What I checked, and how:

- **Public API guard and its wiring (21-30, 21-34).** I read `public_api_check.py` in full against the symbol-graph model: the platform types are read from the SDK's own UIKit or AppKit graph plus the SwiftUI `UI*` and `NS*` symbols, identity is the precise identifier (so a lookalike name is not a hit), aliases are followed across modules and through chains, an unreadable module, SDK graph or alias target is a finding of its own, and an internal error is a finding rather than a traceback. The two gates call it only after every build succeeded, with the same derived data and output folders, and a failed build skips it with a printed reason while the build failure fails the run on its own. `build()` now returns `(findings, succeeded)` and no other caller exists. I ran the whole `Scripts/lint` suite: 158 tests pass, including the compiled probe.
- **Neutral surface (21-31 to 21-33).** On iOS every wrapper keeps its old body: `ActivityView`, `SessionWebView` and `WindowDeviceObservation` are now plain `View` structs whose `body` is the old representable with the old `make`, `update` and `dismantle` code moved unchanged and no modifier added. `PlatformImage` is a struct holding the `UIImage`, and every call site reaches it through `native`; the moved Kingfisher modifiers, the Library cache reads, the pasteboard writes and the share item keep the same object. `AppDelegate` moved into `App/AppDelegate.swift` with the same launch order. `PlatformColor` and the four Kingfisher modifiers are `package`.
- **Link allow-list (21-35).** `ExternalLink.isAllowed` accepts only `http` and `https` with a non-empty host, scheme case-insensitive, and `openURL` is internal, so the compiler forces every feature through `openExternalLink`. The only page-content links are the comment `LinkedText` (routed through `handleCommentLink`) and the tag links (`LinksSection`); the parser puts no `.link` attribute on comment text, so the gallery comment card has no tappable link that could use the system handler. The remaining `Link(destination:)` uses (about and privacy rows) take fixed or localized URLs. A bare `mailto:` or custom-scheme link in a comment now does nothing without feedback; that is the recorded intent.
- **macOS Info plist, bundle keys, Photos guard (21-36).** `App/Info-macOS.plist` equals `App/Info.plist` minus exactly the four keys and one comment (diffed after `plutil` normalization). Both EhPanda configurations carry `INFOPLIST_FILE[sdk=macosx*]`, and the file is in the folder's `membershipExceptions`. In the earlier macOS products the built `Contents/Info.plist` has none of the four keys and no `LSRequiresIPhoneOS`; the iOS products still carry all four. The Photos guard returns false before PhotoKit when the bundle lacks the purpose string; iOS and visionOS bundles have it.
- **Dependency workflow (21-37).** The new job holds only `actions: write`, has one step with no `uses`, takes the branch through `env`, never interpolates an expression into the script, and `platforms.yml` has `workflow_dispatch` and exactly the two required job names. Both Platforms checkouts set `persist-credentials: false`. The runtime effect (the PR showing both checks) is not provable offline; the plan records it as a hosted follow-up.
- **Comment-only plans (21-38 to 21-40).** The commits change no non-comment line (checked per commit), no platform name written as the bare short form is left in sources, tests, scripts, workflows or AGENTS.md, and the AGENTS.md scroll-edge clause is true now (no `scrollEdgeEffectStyle` call site is left outside `AppTools`).

I did not run any xcodebuild or Swift test, so the macOS and visionOS behavior below rests on reading plus the plans' recorded gate runs and the macOS products the plans left in `.capture`.

## Disposition of the iteration-1 findings

| Id | Iteration-1 finding | Disposition | Evidence |
|---|---|---|---|
| WR-01 | macOS symbol-ink measure always returned 0 | Fixed at the root cause | `FirstLineCapMetrics.swift:191-212`: the symbol is drawn into a premultiplied RGBA sRGB context and `firstRow(reaching:in:)` takes the alpha, as the UIKit twin does. The test is real only on a macOS host (see IN-02). |
| WR-02 | macOS `PlatformImage.pixelSize`, cropping and rounding used the display scale | Fixed at the root cause | `PlatformImage.swift:148-203`: `pixelSize`, `pixelsPerPoint` and `withRoundedCorners` read and draw the bitmap itself. One caller still reads a representation-based scale (IN-03). |
| WR-03 | quick-search animation stopped following `EditMode.transient` on iOS | Fixed at the root cause | `QuickSearchReducer.swift:39-55` and `QuickSearchView.swift:139`: the state names `listEditAnimationValue`, the whole `EditMode` on iOS and visionOS, the flag on macOS. No other `EditMode` animation trigger exists. The test pins the iOS trigger and would not compile without the property. |
| IN-01 | macOS and visionOS stubs present nothing; three share sheets are empty | Deferred on purpose (Phases 26 and 33), unchanged and still accurate | The stubs only changed wording. |
| IN-02 | macOS cache purge on every app deactivation | Deferred on purpose (Phase 26), unchanged | Only the platform wording changed. |
| IN-03 | `uikit_boundary` regex misses most AppKit types | Fixed as suggested, but the rule is still a deny-list | The listed prefixes now run through the type name and 13 names were added (`.swiftlint.yml:443`). Names outside the list still pass (IN-01 below). |

## Warnings

### WR-01: the platform gates' step summary says "no public declaration" and "no SwiftLint violation" above a list of public declarations

**File:** `Scripts/lint/platform_build_check.py:217-226` (with `Scripts/lint/lint_check.py:295-312`)
**Issue:** `step_summary` opens with `lint_check.summary(roots, allowed)`. When the build has no warning, that returns the clean sentence of the iOS lint gate, which 21-34 and 21-36 extended to: "No compiler warning or error, no SwiftLint violation in any target of this repository, no break of the app-storage isolation rule, no public declaration of a shared module that names a UIKit type, and no wrong key in the built Info.plist." The platform gates (`Build macOS`, `Build visionOS`) run neither SwiftLint nor the isolation rule, name AppKit on macOS, and append the guard and bundle sections below that sentence. I rendered `step_summary` for macOS with one guard finding: the job summary reads "no public declaration ... names a UIKit type" followed by "#### Public API: 3 public declaration(s) ... name a platform type". On a failing run the page that people read first contradicts the finding under it, and on a passing macOS run it claims checks that did not run. The console report (`report()`) is correct; only the step summary is wrong. `test_platform_build_check.py:221` pins the order of the two texts, so it asserts the contradiction instead of catching it.
**Fix:** Give the platform gate its own clean line, as `report()` already does, and keep the iOS sentence for the iOS gate:

```python
def step_summary(target, roots, cascade, allowed, api_text='', bundle_text=''):
    clean = f'No compiler warning or error in repository code for {target.name}.'
    head = lint_check.summary(roots, allowed) if roots else clean
    ...
```

(or add a `clean` parameter to `lint_check.summary` and pass the platform sentence). Add a test that renders the summary with a guard finding and asserts the text does not contain "no public declaration".

## Info

### IN-01: `uikit_boundary` is still a deny-list of AppKit names; many common ones pass

**File:** `.swiftlint.yml:443`
**Issue:** The iteration-1 fix lengthened the list, but the rule still matches only the named prefixes. I ran the shipped regex over common AppKit types: `NSScrollView`, `NSTableView`, `NSCollectionView`, `NSStackView`, `NSBitmapImageRep`, `NSGraphicsContext`, `NSAppearance`, `NSSharingService`, `NSVisualEffectView`, `NSPopover`, `NSPanel`, `NSSlider`, `NSControl`, `NSDocument`, `NSStatusBar`, `NSTrackingArea`, `NSAnimationContext`, `NSTouchBar`, `NSSplitView` and `NSTextAttachment` do not match (`NSImageRep`, `NSColorSpace`, `NSFontManager` and `NSWorkspace` do, through the `\w*` tail). SwiftUI re-exports AppKit on macOS, so a shared file naming one of them inside `#if os(macOS)` needs no import and passes both the rule and the macOS build. No such use exists today (a scan of the shared sources finds none), and the public API guard catches the public forms, so this is a gap for internal code only.
**Fix:** Either extend the list again, or stop listing: ban `\bNS[A-Z]\w*` and keep an allow list of the Foundation names the shared code uses (`NSRange`, `NSNumber`, `NSPredicate`, `NSString`, `NSAttributedString`, `NSTextCheckingResult`, `NSCache`, `NSLock`, ...), with the `test_uikit_boundary.py` samples as they are. The guard already reads the SDK's AppKit symbol list; the rule can be checked against that list in a test.

### IN-02: the tests added for the macOS fixes run on no gate, and on iOS they pass without the fix

**File:** `AppPackage/Tests/AppComponentsTests/FirstLineCapMetricsTests.swift`, `AppPackage/Tests/AppToolsTests/PlatformImageTests.swift:120-131,149-158`
**Issue:** WR-01 and WR-02 of iteration 1 were AppKit-only defects. The tests that pin them execute only on a macOS host (the fix report says they failed there before the fix and pass after it), but the only place they run in CI is the `FeatureTests` plan on the iOS Simulator, where the UIKit branch is under test and the tests pass with or without the fix. The platform gates build, and running tests on macOS belongs to MAC-16, so this is the recorded scope, not a defect of the closure. The consequence is that the next change to the AppKit `SymbolInk` or `PlatformImage` can reintroduce the old bug with every gate green. The same holds for the macOS leg of `QuickSearchListEditingTests`.
**Fix:** No code change for the phase. Record in the phase verification that these three macOS results are one-time local evidence. When MAC-16 lands, run `AppToolsTests` and `AppComponentsTests` in `Build macOS`; they need no simulator and compile today.

### IN-03: `readerPixelSize` still reads a representation-based scale on macOS, and its comment is stale

**File:** `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift:471-479`
**Issue:** After WR-02 `PlatformImage.pixelSize` is the bitmap's size on every platform. `readerPixelSize` still multiplies `native.size` by `native.scale`. On iOS that is the same number as `pixelSize`; on macOS `scale` is SDWebImage's `NSImage.scale` category, computed from the best representation's `pixelsWide / size.width`, which is the display-dependent quantity WR-02 removed from `PlatformImage` (it is right for images decoded from data, wrong for an image built from a bitmap). The comment above it ("Named apart from `PlatformImage.pixelSize`, the plain `CGSize`, which a call site could otherwise pick on macOS") describes the state before the fix. No macOS reader exists yet (Phase 26), so nothing is wrong on screen.
**Fix:** Have the reader use the one source: `PagePixelSize(width: Int(pixelSize.width.rounded()), height: Int(pixelSize.height.rounded()))`, delete the comment, and check once on a macOS host that an EXIF-rotated JPEG gives the size the reader needs (UIKit's `size` has the orientation applied; a bitmap's width and height do not). I did not run that macOS case.

### IN-04: AGENTS.md "Platform boundary" does not name the public API guard

**File:** `AGENTS.md` (the "Platform boundary" paragraph)
**Issue:** The paragraph says the platform checks fail a change that does not compile. Since 21-34 they also fail a change that makes a public declaration of a shared module name a UIKit or AppKit type, and since 21-31 to 21-33 the platform images and colors are reachable inside the package only (`PlatformImage.native`, `PlatformColor` are `package`). A contributor learns that from a red check, not from the rules.
**Fix:** Add one sentence: "A public declaration of a shared module never names a UIKit or AppKit type (`Scripts/lint/public_api_check.py` fails `Build macOS`, `Build visionOS` and the lint gate on it); use the neutral vocabulary or `package` access, and reach the platform image through `PlatformImage.native` inside the package only."

### IN-05: the macOS bundle keeps the other iOS-only keys, and the guard hard-codes the deployment version

**File:** `App/Info-macOS.plist:5-8,132-170`, `Scripts/lint/public_api_check.py:56`
**Issue:** Two small carry-overs, neither a defect now.
- The macOS plist drops the four keys of T-21-55 and keeps `BGTaskSchedulerPermittedIdentifiers`, `CADisableMinimumFrameDurationOnPhone`, `UIApplicationSceneManifest`, `UILaunchScreen`, `UIRequiredDeviceCapabilities` (`armv7`), the orientation keys, the alternate icon dictionaries and `UIApplicationSupportsIndirectInputEvents`. The products of the plan's macOS build show Xcode removes only `LSRequiresIPhoneOS` and adds `LSMinimumSystemVersion` 27.0. Background tasks and alternate icons are explicit no-ops on macOS (D-12), so the identifiers and icon tables describe nothing there. The bundle key check does not look at them.
- `DEPLOYMENT = '27.0'` in the guard repeats the floor of `Package.swift`. If the floor moves, the extraction targets a version the products were not built for and fails, which is a finding (the guard fails closed), but the cause is not obvious from the message.
**Fix:** Trim the macOS plist when Phase 26 and 32 build the real macOS bundle (they own the scene, icon and background decisions), and have `test_public_api_check.py` assert that `DEPLOYMENT` equals the `.v<N>` of `AppPackage/Package.swift`'s `platforms`.

## Not checked

- No xcodebuild, simulator or Swift test run (the brief). The macOS and visionOS claims rest on reading and on the recorded gate runs.
- `lint_check.py` end to end has not run with the guard and the bundle check wired in: 21-34 and 21-36 state that only mocked tests and `dd-ios` products prove it. The first hosted lint run is the proof.
- The dependency workflow's dispatch cannot be proven offline: it needs a hosted run in which `Start the required checks` dispatches `Platforms` on `update-dependencies` and the pull request then shows `Build macOS` and `Build visionOS`.
- Launching the macOS app (the plist, the delegate) is Phase 26; only the build is evidenced.

---

_Reviewed: 2026-12-15T03:45:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: deep_
_Iteration: 2_
