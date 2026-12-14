---
phase: 21-platform-foundation
reviewed: 2026-12-14T19:10:00+08:00
depth: deep
files_reviewed: 190
files_reviewed_list:
  - .github/workflows/platforms.yml
  - .swiftlint.yml
  - AGENTS.md
  - App/EhPandaApp.swift
  - AppPackage/Package.swift
  - AppPackage/Sources/AnimatedImageFeature/AnimatedImage+.swift
  - AppPackage/Sources/AnimatedImageFeature/Platform/AnimatedImage+PlatformImage.swift
  - AppPackage/Sources/AppComponents/AppAlertState.swift
  - AppPackage/Sources/AppComponents/CheckboxToggleStyle.swift
  - AppPackage/Sources/AppComponents/ChoiceCard.swift
  - AppPackage/Sources/AppComponents/ErrorInfoView.swift
  - AppPackage/Sources/AppComponents/FirstLaunchContinueButton.swift
  - AppPackage/Sources/AppComponents/FirstLineCapAlignment.swift
  - AppPackage/Sources/AppComponents/GalleryCover.swift
  - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
  - AppPackage/Sources/AppComponents/LibraryTitleMenuIndicator.swift
  - AppPackage/Sources/AppComponents/NewDawnView.swift
  - AppPackage/Sources/AppComponents/Placeholder.swift
  - AppPackage/Sources/AppComponents/Platform/ActivityView.swift
  - AppPackage/Sources/AppComponents/Platform/FirstLineCapMetrics.swift
  - AppPackage/Sources/AppComponents/Platform/SessionWebViewController.swift
  - AppPackage/Sources/AppComponents/Platform/TitleWidowGuardFont.swift
  - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
  - AppPackage/Sources/AppComponents/PlatformToolbarOverflowMenu.swift
  - AppPackage/Sources/AppComponents/PreviewImageView.swift
  - AppPackage/Sources/AppComponents/SessionWebView.swift
  - AppPackage/Sources/AppComponents/SettingTextField.swift
  - AppPackage/Sources/AppComponents/SheetCloseToolbar.swift
  - AppPackage/Sources/AppComponents/StateViews.swift
  - AppPackage/Sources/AppComponents/TitleWidowGuard.swift
  - AppPackage/Sources/AppComponents/ViewModifiers.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AgeWallView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift
  - AppPackage/Sources/AppFeature/Platform/AppDelegate+AppKit.swift
  - AppPackage/Sources/AppFeature/Platform/AppDelegate+UIKit.swift
  - AppPackage/Sources/AppFeature/UITestSupport/CaptureDiagnostics.swift
  - AppPackage/Sources/AppFeature/UITestSupport/CaptureScenePreparation.swift
  - AppPackage/Sources/AppFeature/UITestSupport/Platform/CaptureDiagnostics+UIKit.swift
  - AppPackage/Sources/AppFeature/UITestSupport/Platform/UITestStubPageImage.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift
  - AppPackage/Sources/AppFeature/View/Library/LibraryView.swift
  - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
  - AppPackage/Sources/AppModels/Gallery/UserRatingTint.swift
  - AppPackage/Sources/AppModels/Persistent/Setting.swift
  - AppPackage/Sources/AppTools/ColorCodable.swift
  - AppPackage/Sources/AppTools/DataCache.swift
  - AppPackage/Sources/AppTools/DeviceType.swift
  - AppPackage/Sources/AppTools/Extensions.swift
  - AppPackage/Sources/AppTools/InteractiveHover.swift
  - AppPackage/Sources/AppTools/InterfaceStyle.swift
  - AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift
  - AppPackage/Sources/AppTools/Platform/DeviceType+UIKit.swift
  - AppPackage/Sources/AppTools/Platform/EndEditing+UIKit.swift
  - AppPackage/Sources/AppTools/Platform/PlatformColor.swift
  - AppPackage/Sources/AppTools/Platform/PlatformImage.swift
  - AppPackage/Sources/AppTools/SystemColor.swift
  - AppPackage/Sources/AppTools/View+PlatformGlass.swift
  - AppPackage/Sources/AppTools/View+PlatformPresentation.swift
  - AppPackage/Sources/AppTools/View+PlatformScrollEdge.swift
  - AppPackage/Sources/AppTools/View+PlatformTextInput.swift
  - AppPackage/Sources/AppTools/View+PlatformToolbar.swift
  - AppPackage/Sources/ApplicationClient/ApplicationClient.swift
  - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift
  - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+UIKit.swift
  - AppPackage/Sources/BackgroundProcessingClient/ContinuedTaskScheduling.swift
  - AppPackage/Sources/BackgroundProcessingClient/Platform/ContinuedTaskScheduling+BackgroundTasks.swift
  - AppPackage/Sources/ClipboardClient/ClipboardClient.swift
  - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift
  - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+UIKit.swift
  - AppPackage/Sources/CrashReporting/CrashReporter.swift
  - AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift
  - AppPackage/Sources/DateSeekFeature/DateSeekReducer.swift
  - AppPackage/Sources/DeviceClient/DeviceClient.swift
  - AppPackage/Sources/DeviceClient/InterfaceOrientation.swift
  - AppPackage/Sources/DeviceClient/Platform/DeviceClient+Live.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
  - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
  - AppPackage/Sources/FiltersFeature/FiltersView.swift
  - AppPackage/Sources/GalleryFeature/Archives/ArchivesReducer.swift
  - AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift
  - AppPackage/Sources/GalleryFeature/Comments/CommentsReducer.swift
  - AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift
  - AppPackage/Sources/GalleryFeature/Components/PostCommentView.swift
  - AppPackage/Sources/GalleryFeature/Components/PreviewThumbnail.swift
  - AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift
  - AppPackage/Sources/GalleryFeature/FolderManager/FolderManagerView.swift
  - AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoReducer.swift
  - AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift
  - AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer+Download.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer+Fetch.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
  - AppPackage/Sources/GalleryFeature/GallerySheetView.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+CommentCells.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
  - AppPackage/Sources/GalleryFeature/GalleryView.swift
  - AppPackage/Sources/GalleryFeature/Moderation/BlockedCommentCard.swift
  - AppPackage/Sources/GalleryFeature/Moderation/ReportFormView.swift
  - AppPackage/Sources/GalleryFeature/Moderation/ReportPageSheet.swift
  - AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift
  - AppPackage/Sources/GalleryFeature/Torrents/TorrentsReducer.swift
  - AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
  - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/HapticsClient/HapticImpact.swift
  - AppPackage/Sources/HapticsClient/HapticNotification.swift
  - AppPackage/Sources/HapticsClient/HapticsClient.swift
  - AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift
  - AppPackage/Sources/HapticsClient/Reducer+Haptics.swift
  - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
  - AppPackage/Sources/HomeFeature/GalleryCardCell.swift
  - AppPackage/Sources/HomeFeature/History/HistoryView.swift
  - AppPackage/Sources/HomeFeature/HomeGalleryInformation.swift
  - AppPackage/Sources/HomeFeature/HomeHingeCrease.swift
  - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
  - AppPackage/Sources/HomeFeature/HomePane.swift
  - AppPackage/Sources/HomeFeature/HomeSectionsView.swift
  - AppPackage/Sources/HomeFeature/HomeSheetView.swift
  - AppPackage/Sources/HomeFeature/HomeSlideshowTags.swift
  - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
  - AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift
  - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
  - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
  - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
  - AppPackage/Sources/ImageClient/ImageClient.swift
  - AppPackage/Sources/LibraryClient/LibraryClient.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextLanguageResolver.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextTextLayout.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextTranslationClient.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextTranslationPreviews.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextTranslations.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextTranslator.swift
  - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextFont+AppKit.swift
  - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextFont+UIKit.swift
  - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextPreviewDrawing+UIKit.swift
  - AppPackage/Sources/MyTagEditor/HexColorField.swift
  - AppPackage/Sources/MyTagEditor/MyTagEditorView.swift
  - AppPackage/Sources/ParserFeature/XMLElement+.swift
  - AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift
  - AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift
  - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
  - AppPackage/Sources/ReadingFeature/ReadingView.swift
  - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
  - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
  - AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift
  - AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift
  - AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift
  - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
  - AppPackage/Sources/SearchFeature/Platform/LeadingGalleryAnchor.swift
  - AppPackage/Sources/SearchFeature/SearchRootView.swift
  - AppPackage/Sources/SearchFeature/SearchView.swift
  - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift
  - AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift
  - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
  - AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift
  - AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersView.swift
  - AppPackage/Sources/SettingFeature/Components/AboutView.swift
  - AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift
  - AppPackage/Sources/SettingFeature/Components/LaboratorySettingReducer.swift
  - AppPackage/Sources/SettingFeature/Components/LaboratorySettingView.swift
  - AppPackage/Sources/SettingFeature/Components/SiteSessionPageSheet.swift
  - AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections3.swift
  - AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift
  - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift
  - AppPackage/Sources/SettingFeature/Login/LoginView.swift
  - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
  - AppPackage/Sources/SettingFeature/Platform/ChallengeWebView.swift
  - AppPackage/Sources/SettingFeature/Platform/WebView.swift
  - AppPackage/Sources/SettingFeature/SettingView.swift
  - AppPackage/Sources/SystemNotification/View+Toast.swift
  - AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift
  - AppPackage/Tests/AppToolsTests/PlatformColorTests.swift
  - AppPackage/Tests/AppToolsTests/PlatformImageTests.swift
  - EhPanda.xcodeproj/project.pbxproj
  - EhPandaUITests/LandscapePaneUITests.swift
  - EhPandaUITests/ReaderLiveTextTapUITests.swift
  - Scripts/lint/platform_build_check.py
  - Scripts/lint/test_platform_build_check.py
  - Scripts/lint/test_uikit_boundary.py
  - Scripts/visual/README.md
  - actions-tool/tests/test_platforms_workflow.py
findings:
  critical: 0
  warning: 3
  info: 3
  total: 6
  necessity: 0
status: issues_found
---

# Phase 21: Code Review Report

**Reviewed:** 2026-12-14T19:10:00+08:00
**Depth:** deep
**Files Reviewed:** 190 (the code of `git diff 4be470bb7 fab30f830` minus `.planning/`; the one deleted file, `AppComponents/ActivityView.swift`, moved to `AppComponents/Platform/ActivityView.swift`)
**Status:** issues_found

## Summary

The phase does what it promises on iOS and iPadOS. Every wrapper in `AppTools` (`View+Platform*`, `Color(system:)`, `Color(light:dark:)`, `PlatformImage`, `InterfaceStyle`, the haptic enums) takes, on iOS, the same SwiftUI or UIKit call the call site made before. I read all 190 files, and I read the moved UIKit twins against the removed originals line by line (`FirstLineCapMetrics`, `SessionWebViewController`, `ContinuedTaskScheduling`, `CaptureDiagnostics`, `HomePaneSheet`, `ChallengeWebView`, `WebView`, the application and clipboard clients). They are unchanged except for the `#if` fences. Four things were checked beyond reading:

- `kCTFontAttributeName` and `NSAttributedString.Key.font` are both `"NSFont"`, so the font attribute that `LiveTextTextLayout` now builds from `liveTextLayoutFont` is the same key as before.
- The 17 `SystemColor.table` entries equal the iOS values (read against the UIKit constants), and I resolved all of them through the macOS `Color(system:)` branch in both appearances.
- Every module that imports `AppTools` declares it in `Package.swift`.
- The pointer-hover source audit still reads iOS code correctly after the new `#if os(...)` and `canImport` forms (its conditional evaluator treats `os(X)` as true only for iOS).

The archive evidence agrees: `UIDeviceFamily` is `[1, 2]`, and the advisory run in `.capture/advisory/phase-21` has 378 identical digests, 3 within tolerance, 0 beyond tolerance.

I also ran the Python suites of this phase (`test_platform_build_check`, `test_uikit_boundary`, `test_platforms_workflow`: 43 tests, all pass). The full `actions-tool` suite has 3 failures, all in `test_asc.CertificateFailureTests`, which fail on a TLS handshake error of this machine and do not touch phase 21.

The macOS branches are where the findings are. The gate only compiles them, and no test has ever run them. I compiled the macOS source of `PlatformImage`, `PlatformColor` and `SymbolInk` as a standalone harness on a retina macOS host and ran it. The colors are right. The image vocabulary and the symbol-ink measure are not (WR-01, WR-02). One iOS detail also differs from the old code (WR-03).

The CI workflow, the build script and its tests, the swiftlint rule and the project file (share extension filtered to iOS, multiplatform app settings) are sound; two small gaps are in IN-02 and IN-03.

## Warnings

### WR-01: the macOS symbol-ink measure always returns 0, so the first-line cap alignment is off on macOS

**File:** `AppPackage/Sources/AppComponents/Platform/FirstLineCapMetrics.swift:190-206` (the AppKit `SymbolInk.firstOpaqueRow`; the context is made at line 194-197)
**Issue:** The AppKit branch draws the symbol with `NSImage.draw(in:)` into an alpha-only gray `CGContext` (`CGColorSpaceCreateDeviceGray()` with `CGImageAlphaInfo.alphaOnly`). AppKit draws nothing into that context for an SF Symbol image. I ran it: for `circle` at 17 pt the context holds 0 non-zero bytes, so `firstRow(reaching:in:)` returns nil, `inkPadding` returns nil, and `SymbolInk.topPadding` returns 0 for every symbol, size and Dynamic Type setting I tried (`xmark.circle`, `heart.fill`, `star.fill`, `circle`, at 11, 17 and 28 pt). The UIKit twin renders through a `UIGraphicsImageRenderer` (RGBA) and only then reads the alpha, which is why it works. Drawing the same symbol into a premultiplied RGBA sRGB context gives 15986 non-zero pixels and a first row at 25 (a padding of 2.08 pt at 17 pt), which is a plausible value. The effect: `.firstLineCapTopAligned` (the age wall's checkbox card and `ChoiceCard`) lines up the image frame instead of the drawn circle on macOS, so the circle sits about 2 pt below the top of the capitals. It compiles and the gate passes, and nothing ever runs this branch.
**Fix:** Render into an RGBA context and let `firstRow(reaching:in:)` do the alpha-only conversion, as it already does for the UIKit twin:

```swift
private static func firstOpaqueRow(of image: NSImage) -> Int? {
    let width = Int((image.size.width * renderScale).rounded(.up))
    let height = Int((image.size.height * renderScale).rounded(.up))
    guard width > 0, height > 0,
          let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          )
    else { return nil }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    image.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
    NSGraphicsContext.restoreGraphicsState()
    guard let cgImage = context.makeImage() else { return nil }
    return firstRow(reaching: edgeAlpha, in: cgImage)
}
```

Then add a test that asserts a positive padding for one symbol, so the AppKit branch cannot silently measure 0 again (the existing `FirstLineCapMetrics` tests run on iOS only).

### WR-02: macOS `PlatformImage.pixelSize` and `cropping` use a display-dependent pixel size for images built from a bitmap

**File:** `AppPackage/Sources/AppTools/Platform/PlatformImage.swift:90-92` (`init(platformCGImage:)`), `106-113` (`pixelSize`), `115-117` (`pixelsPerPoint`), `119-131` (`cropping(to:)`), `139-158` (`withRoundedCorners`)
**Issue:** On macOS `pixelSize` reads `representations[].pixelsWide`. For an `NSImage(cgImage:size:)` the single representation is an `NSCGImageSnapshotRep`, whose pixel width is the point size times the backing scale of the screen, not the width of the bitmap. I ran it on a retina host: `PlatformImage(platformCGImage:)` of a 5 x 7 bitmap reports `pixelSize` (10, 14) while `cgImageValue` is 5 x 7. Two consequences follow, both confirmed by running the code:

- `cropping(to:)` takes `pixelsPerPoint` from `pixelSize`, so cropping a 2 x 2 pt rect out of that image cuts a 4 x 4 pixel region (the wrong region), and a crop of a bitmap-backed image reports a `pixelSize` twice its real size (an 8 x 4 crop reports 16 x 8).
- `withRoundedCorners` returns a lazily drawn `NSImage(size:flipped:drawingHandler:)`. Its `cgImageValue` is rendered at the backing scale (24 pt gives a 48 x 48 bitmap) while its `pixelSize` says 24, so `pixelSize`, `size` and the bitmap disagree again.

Images straight from `PlatformImage(imageData:)` at 72 dpi are fine, which is why the typical Kingfisher path looks right. The phase's own cross-platform `PlatformImageTests` would fail on a retina macOS host for exactly these cases (`anImageMadeFromABitmapKeepsItsPixels`, `aCropHasTheRequestedSize`, and the corner indices of `roundedCornersMakeTheCornerPixelsTransparentAndKeepTheCenter`). The tests never run there. The call sites that exist today are display-only (`ViewModifiers.swift:180-237`, `PreviewImageView.swift:152`), so nothing wrong is shown yet, but the vocabulary's contract ("the size in pixels, not points") is false on macOS.
**Fix:** Derive the pixel facts from the one bitmap the operations act on, and render the rounded image into a bitmap of that size:

```swift
public var pixelSize: CGSize {
    guard let bitmap = cgImageValue else { return size }
    return CGSize(width: bitmap.width, height: bitmap.height)
}

private var pixelsPerPoint: CGFloat {
    guard size.width > 0, let bitmap = cgImageValue else { return 1 }
    return CGFloat(bitmap.width) / size.width
}

public func withRoundedCorners(radius: CGFloat) -> PlatformImage? {
    guard let bitmap = cgImageValue, size.width > 0 else { return nil }
    let scale = CGFloat(bitmap.width) / size.width
    let maxRadius = min(size.width, size.height) / 2
    let cornerRadius = (radius > 0 && radius <= maxRadius ? radius : maxRadius) * scale
    guard let space = bitmap.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
            data: nil, width: bitmap.width, height: bitmap.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          )
    else { return nil }
    let rect = CGRect(x: 0, y: 0, width: bitmap.width, height: bitmap.height)
    context.addPath(CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
    context.clip()
    context.draw(bitmap, in: rect)
    return context.makeImage().map { PlatformImage(cgImage: $0, size: size) }
}
```

Keep the `init(platformCGImage:)` and `init?(named:in:)` as they are (they now report the bitmap's pixels through `pixelSize`). Then run `PlatformImageTests` on macOS (wrap `PlatformColorTests`, which imports UIKit unconditionally, in `#if canImport(UIKit)` so the `AppToolsTests` target compiles there) and keep it in the macOS checks.

### WR-03: the quick-search list animation no longer follows `EditMode.transient` on iOS

**File:** `AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift:137-139` (with `QuickSearchReducer.swift:39-47`)
**Issue:** The view used `.animation(listAnimation, value: store.listEditMode)`, which fires for all three `EditMode` values (`.inactive`, `.transient` while a row's swipe actions are open, `.active`). The phase changed it to `value: store.isListEditing`, which is `listEditMode == .active` on iOS, so the `.transient` transitions no longer animate. It was done so one expression works on macOS, where `listEditMode` does not exist. The promise of the phase is that iOS and iPadOS behaviour is unchanged, and this one line is not. The visible effect is small (the swipe-action reveal is system-drawn), but it is a real change of the trigger of an animation on the shipping platforms.
**Fix:** Keep the old value on every platform that has it:

```swift
#if os(macOS)
.animation(listAnimation, value: store.isListEditing)
#else
.environment(\.editMode, $store.listEditMode)
.animation(listAnimation, value: store.listEditMode)
#endif
```

## Info

### IN-01: macOS and visionOS stubs present nothing, and three share sheets show an empty or bare sheet

**File:** `AppPackage/Sources/AppComponents/Platform/ActivityView.swift:16-37`, with call sites `GalleryFeature/GalleryView.swift:322-326`, `GalleryFeature/Torrents/TorrentsView.swift:54-58`, `ReadingFeature/ReadingView.swift:122-126`; also `HomeFeature/Platform/HomePaneSheet.swift`, `SettingFeature/Platform/WebView.swift`, `SettingFeature/Platform/ChallengeWebView.swift`, `AppComponents/Platform/SessionWebViewController.swift`
**Issue:** Off iOS, `ActivityView` is a `ShareLink` for URL items and an `EmptyView` for anything else, but all three call sites present it inside `.sheet(item:)`. On macOS, sharing a reader page (an image or its data) opens a sheet with no content and no close control, and sharing a URL opens a sheet holding one bare share button. `HomePaneSheet` never presents its item, so on macOS and visionOS a gallery opened from Home in the split layout silently does nothing while the destination state stays set; the web views never load. All of this is the documented scope (D-13, D-16, D-22: Phases 26 and 33 build these), and the macOS and visionOS apps are not shipped, so this is not a defect of the phase. It is recorded so the later phases do not forget that the share sheets are the first three places that need a design.
**Fix:** In the phase that owns macOS sharing, drop the sheet and present the share control directly (a toolbar `ShareLink` or a `platformShare` wrapper in `AppTools` that takes the item), so the `Platform` stub never has to be a full sheet.

### IN-02: macOS cache purge on every app deactivation

**File:** `AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift:21`
**Issue:** The macOS twin maps `leaving` to `NSApplication.didResignActiveNotification`, so each time the user switches to another app the in-memory cache is emptied and `sweepDisk()` runs, while the app stays open (a reader window stays in front of the user's eyes). The file says Phase 26 decides the cache policy, so this is a placeholder, but it is the sort of placeholder that survives. It also differs from the iOS meaning ("the app went to the background").
**Fix:** In Phase 26, use `NSApplication.willHideNotification` or a delay after resign-active, and keep the disk sweep for hide or quit. Until then, a comment on the line that a deactivation is not a background state would stop a copy of this trigger elsewhere.

### IN-03: the `uikit_boundary` regex misses most AppKit types that SwiftUI re-exports

**File:** `.swiftlint.yml:443`
**Issue:** The `NS` branch lists `Image|Color|Pasteboard|Font|Application|Window|View|Screen|Workspace`, each followed by `\b`, so `NSViewRepresentable`, `NSViewControllerRepresentable`, `NSHostingView`, `NSHostingController`, `NSEvent`, `NSCursor`, `NSMenu`, `NSAlert`, `NSBezierPath`, `NSOpenPanel`, `NSTextView` and `NSApplicationDelegateAdaptor` do not match (I ran the regex over each). On macOS SwiftUI re-exports AppKit, so such a type needs no `import AppKit` and passes the import branch too. A shared file that names one of them inside `#if os(macOS)` is exactly what D-08 says must live in a `Platform` directory, and the rule would let it through. The macOS build still catches the reverse case (UIKit in shared code), so the exposure is one-sided and small.
**Fix:** Let the listed prefixes run on through the type name and add the missing ones, and add the cases to `test_uikit_boundary.py` `MUST_MATCH` (and a Foundation sample such as `NSTextCheckingResult` to `MUST_NOT_MATCH`):

```yaml
regex: '\bimport\s+(?:UIKit|AppKit|BackgroundTasks)\b|\bUI(?!Test|Bindable\b|Binding\b)[A-Z]\w*|\bNS(?:Image|Color|Pasteboard|Font|Application|Window|View|Screen|Workspace|Hosting|Event|Cursor|Menu|Alert|BezierPath|OpenPanel|SavePanel|TextView)\w*|\bNSApp\b|...'
```

---

_Reviewed: 2026-12-14T19:10:00+08:00_
_Reviewer: the code reviewer (gsd-code-reviewer)_
_Depth: deep_
