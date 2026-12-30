#if os(macOS)
import AppKit
#endif
import AppModels
@testable import ReadingFeature
import Sharing
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct MacReaderKeyboardTests {
    @Test
    func leftAndRightArrowsAndSpaceMapForLeftToRight() {
        #expect(
            MacReaderKeyCommand.map(
                key: .leftArrow,
                modifiers: [],
                readingDirection: .leftToRight,
                hasFocusedLiveText: false
            ) == .turnPage(-1)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .rightArrow,
                modifiers: [],
                readingDirection: .leftToRight,
                hasFocusedLiveText: false
            ) == .turnPage(1)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .space,
                modifiers: [],
                readingDirection: .leftToRight,
                hasFocusedLiveText: false
            ) == .turnPage(1)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .space,
                modifiers: .shift,
                readingDirection: .leftToRight,
                hasFocusedLiveText: false
            ) == .turnPage(-1)
        )
    }

    @Test
    func leftAndRightArrowsReverseForRightToLeftWhileSpaceStaysLogical() {
        #expect(
            MacReaderKeyCommand.map(
                key: .leftArrow,
                modifiers: [],
                readingDirection: .rightToLeft,
                hasFocusedLiveText: false
            ) == .turnPage(1)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .rightArrow,
                modifiers: [],
                readingDirection: .rightToLeft,
                hasFocusedLiveText: false
            ) == .turnPage(-1)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .space,
                modifiers: [],
                readingDirection: .rightToLeft,
                hasFocusedLiveText: false
            ) == .turnPage(1)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .space,
                modifiers: .shift,
                readingDirection: .rightToLeft,
                hasFocusedLiveText: false
            ) == .turnPage(-1)
        )
    }

    @Test
    func verticalModeMapsArrowsPageKeysAndSpaceToScrollSteps() {
        #expect(
            MacReaderKeyCommand.map(
                key: .upArrow,
                modifiers: [],
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == .scrollVertical(.lineUp)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .downArrow,
                modifiers: [],
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == .scrollVertical(.lineDown)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .pageUp,
                modifiers: [],
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == .scrollVertical(.pageUp)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .pageDown,
                modifiers: [],
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == .scrollVertical(.pageDown)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .space,
                modifiers: [],
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == .scrollVertical(.pageDown)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .space,
                modifiers: .shift,
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == .scrollVertical(.pageUp)
        )
        #expect(
            MacReaderKeyCommand.map(
                key: .leftArrow,
                modifiers: [],
                readingDirection: .vertical,
                hasFocusedLiveText: false
            ) == nil
        )
    }

    @Test
    func escapeDismissesAndCommandCCopiesOnlyFocusedLiveText() {
        for direction in ReadingDirection.allCases {
            #expect(
                MacReaderKeyCommand.map(
                    key: .escape,
                    modifiers: [],
                    readingDirection: direction,
                    hasFocusedLiveText: false
                ) == .dismiss
            )
        }

        #expect(
            MacReaderKeyCommand.map(
                key: KeyEquivalent("c"),
                modifiers: .command,
                readingDirection: .leftToRight,
                hasFocusedLiveText: true
            ) == .copyLiveText
        )
        #expect(
            MacReaderKeyCommand.map(
                key: KeyEquivalent("c"),
                modifiers: .command,
                readingDirection: .leftToRight,
                hasFocusedLiveText: false
            ) == nil
        )
    }

    @Test
    func dualPageSpreadSteppingHonorsShowCoverAlone() {
        let handler = PageHandler()
        var settingWithoutCover = Setting()
        settingWithoutCover.readingDirection = .leftToRight
        settingWithoutCover.enableDualPageMode = true
        settingWithoutCover.exceptCover = false

        #expect(
            handler.page(
                turningFrom: 1,
                by: 1,
                pageCount: 10,
                setting: settingWithoutCover,
                isLandscape: true
            ) == 3
        )
        #expect(
            handler.page(
                turningFrom: 3,
                by: -1,
                pageCount: 10,
                setting: settingWithoutCover,
                isLandscape: true
            ) == 1
        )

        var settingWithCover = settingWithoutCover
        settingWithCover.exceptCover = true

        #expect(
            handler.page(
                turningFrom: 1,
                by: 1,
                pageCount: 10,
                setting: settingWithCover,
                isLandscape: true
            ) == 2
        )
        #expect(
            handler.page(
                turningFrom: 2,
                by: 1,
                pageCount: 10,
                setting: settingWithCover,
                isLandscape: true
            ) == 4
        )
        #expect(
            handler.page(
                turningFrom: 4,
                by: -1,
                pageCount: 10,
                setting: settingWithCover,
                isLandscape: true
            ) == 2
        )
        #expect(
            handler.page(
                turningFrom: 2,
                by: -1,
                pageCount: 10,
                setting: settingWithCover,
                isLandscape: true
            ) == 1
        )
    }

    #if os(macOS)
    @MainActor
    @Test
    func thumbnailItemsGroupSpreadsMatchingShowCoverAlone() {
        let gallery = Gallery(
            gid: "4217037",
            token: "abc",
            title: "Spread Test",
            rating: 4.0,
            tags: [],
            category: .doujinshi,
            pageCount: 5,
            postedDate: .init(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
        let state = ReadingReducer.State(gallery: gallery)
        var setting = Setting()
        setting.readingDirection = .leftToRight
        setting.enableDualPageMode = true
        setting.exceptCover = true

        let positions = state.containerDataSource(setting: setting, isLandscape: true)
        let items = MacReaderThumbnailItem.items(
            positions: positions,
            state: state,
            setting: setting,
            isLandscape: true
        )

        #expect(items.map(\.badgeText) == ["1", "2-3", "4-5"])
        #expect(items.first?.isSpread == false)
        #expect(items.last?.isSpread == true)
    }

    @MainActor
    @Test
    func thumbnailStripScrollAnchorAlignsStartMiddleAndEndSpreads() {
        let gallery = Gallery(
            gid: "4217037",
            token: "abc",
            title: "RTL Spread Test",
            rating: 4.0,
            tags: [],
            category: .doujinshi,
            pageCount: 6,
            postedDate: .init(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
        let state = ReadingReducer.State(gallery: gallery)
        var setting = Setting()
        setting.readingDirection = .rightToLeft
        setting.enableDualPageMode = true
        setting.exceptCover = false

        let positions = state.containerDataSource(setting: setting, isLandscape: true)
        let items = MacReaderThumbnailItem.items(
            positions: positions,
            state: state,
            setting: setting,
            isLandscape: true
        )

        #expect(items.map(\.badgeText) == ["1-2", "3-4", "5-6"])
        #expect(MacReaderThumbnailStrip.scrollAnchor(for: 1, in: items) == .leading)
        #expect(MacReaderThumbnailStrip.scrollAnchor(for: 3, in: items) == .center)
        #expect(MacReaderThumbnailStrip.scrollAnchor(for: 5, in: items) == .trailing)
    }

    @MainActor
    @Test
    func activeThumbnailItemFollowsLiveSliderScrubInsteadOfSettledPosition() {
        let gallery = Gallery(
            gid: "4217037",
            token: "abc",
            title: "Live Scrub Test",
            rating: 4.0,
            tags: [],
            category: .doujinshi,
            pageCount: 6,
            postedDate: .init(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
        var state = ReadingReducer.State(gallery: gallery)
        let handler = PageHandler()

        state.$setting.withLock {
            $0.readingDirection = .leftToRight
            $0.enableDualPageMode = true
            $0.exceptCover = true
        }
        state.position.commit(page: 1)
        state.showsSliderPreview = true
        state.sliderValue = 5

        let activeID = MacReaderThumbnailItem.activeItemID(
            for: state.sliderValue,
            state: state,
            pageHandler: handler,
            isLandscape: true
        )
        #expect(activeID == 4)
    }

    @MainActor
    @Test
    func controlsStateTogglesOnlyOnExplicitToggle() {
        let controls = MacReaderControlsState()
        #expect(controls.showsControls == true)

        controls.toggleControls()
        #expect(controls.showsControls == false)

        controls.toggleControls()
        #expect(controls.showsControls == true)
    }

    @Test
    func compactReadoutUsesSlashFormatForSingleAndDualPages() {
        #expect(MacReaderReadout.compact(pages: [6, 7], total: 80) == "6-7 / 80")
        #expect(MacReaderReadout.compact(pages: [27], total: 70) == "27 / 70")
        #expect(MacReaderReadout.compact(pages: [], total: 80) == "1 / 80")
    }

    @MainActor
    @Test
    func standaloneReaderTopBarClearsTrafficLightsWindowedAndAlignsLeadingInFullScreen() {
        #expect(MacReaderTopBar.leadingInset(isFullScreen: false) == 80)
        #expect(MacReaderTopBar.leadingInset(isFullScreen: true) == 14)
        #expect(MacReaderTopBar.topInset(isFullScreen: false, fullScreenTopClearance: 33) == 6)
        #expect(MacReaderTopBar.topInset(isFullScreen: true, fullScreenTopClearance: 33) == 41)

        var didClose = false
        var didExitFullScreen = false
        let coordinator = MacReaderTrafficLightsView.Coordinator(
            onClose: { didClose = true },
            onExitFullScreen: { didExitFullScreen = true }
        )
        let trafficLights = MacReaderTrafficLightsView.TrafficLightsContainerView(coordinator: coordinator)
        #expect(trafficLights.closeButton != nil)
        #expect(trafficLights.miniaturizeButton?.isEnabled == false)
        #expect(trafficLights.zoomButton != nil)

        coordinator.handleClose(nil)
        coordinator.handleZoom(nil)
        #expect(didClose)
        #expect(didExitFullScreen)
    }

    @MainActor
    @Test
    func standaloneReaderWindowConfiguratorRemovesToolbarAndExtendsFullSizeContent() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 780),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: true
        )
        let existingToolbar = NSToolbar(identifier: "SwiftUIOwnedReaderToolbar")
        window.toolbar = existingToolbar
        window.titlebarAppearsTransparent = false
        window.titleVisibility = .visible
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.fullScreenPrimary]

        MacReaderWindowConfigurator.configure(window)

        #expect(window.styleMask.contains(.fullSizeContentView))
        #expect(window.titlebarAppearsTransparent)
        #expect(window.titleVisibility == .hidden)
        #expect(!window.isMovableByWindowBackground)
        #expect(!window.collectionBehavior.contains(.fullScreenPrimary))
        #expect(window.collectionBehavior.contains(.fullScreenNone))
        #expect(window.toolbar === existingToolbar)
    }

    @MainActor
    @Test
    func standaloneReaderBorderlessFullScreenExpandsToFullDisplayAndRestoresWindowedState() {
        let initialFrame = NSRect(x: 120, y: 80, width: 1100, height: 780)
        let fullDisplayFrame = NSRect(x: 0, y: 0, width: 1512, height: 982)
        let window = NSWindow(
            contentRect: initialFrame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: true
        )
        var reportedStates = [Bool]()
        var reportedClearances = [CGFloat]()
        var exitHandler: (@MainActor () -> Void)?
        let coordinator = MacReaderWindowConfigurator.Coordinator(
            onFullScreenChange: { isFullScreen, clearance in
                reportedStates.append(isFullScreen)
                reportedClearances.append(clearance)
            },
            onExitFullScreenHandlerChange: { exitHandler = $0 }
        )

        let configuratorView = MacReaderWindowConfigurator.ConfiguratorNSView()
        configuratorView.onWindowDidChange = { [weak coordinator] window in
            coordinator?.attach(to: window)
        }
        window.contentView?.addSubview(configuratorView)
        #expect(reportedStates == [false])
        #expect(exitHandler != nil)
        let savedFrame = window.frame

        coordinator.enterBorderlessFullScreen(targetFrame: fullDisplayFrame)
        #expect(coordinator.isBorderlessFullScreen)
        #expect(reportedStates == [false, true])
        #expect((reportedClearances.last ?? 0) >= NSStatusBar.system.thickness)
        let fsWindow = coordinator.activeWindow
        #expect(fsWindow != nil)
        #expect(fsWindow !== window)
        #expect(fsWindow?.canBecomeKey == true)
        #expect(fsWindow?.canBecomeMain == true)
        #expect(fsWindow?.styleMask.contains(.titled) == false)
        #expect(fsWindow?.hasShadow == false)
        #expect(fsWindow?.frame == fullDisplayFrame)

        exitHandler?()
        #expect(!coordinator.isBorderlessFullScreen)
        #expect(reportedStates == [false, true, false])
        #expect(coordinator.activeWindow === window)
        #expect(window.styleMask.contains(.titled))
        #expect(window.styleMask.contains(.fullSizeContentView))
        #expect(window.titlebarAppearsTransparent)
        #expect(window.titleVisibility == .hidden)
        #expect(window.hasShadow)
        #expect(window.frame == savedFrame)

        configuratorView.removeFromSuperview()
        coordinator.detach()
        #expect(exitHandler == nil)
    }
    #endif
}
