#if os(macOS)
import AppModels
import ComposableArchitecture
import Observation
import Resources
import Sharing
import SwiftUI

@Observable
@MainActor
final class MacReaderControlsState {
    var showsControls = true
    var isFullScreen = false
    var fullScreenTopClearance: CGFloat = 0
    var lowerPanelHeight: CGFloat = 0
    var verticalScrollRequest: VerticalScrollRequest?
    var exitFullScreenAction: (@MainActor () -> Void)?

    func toggleControls() {
        showsControls.toggle()
    }
}

extension ReadingView {

    private var macDisplayedPages: [Int] {
        let anchorPage = max(Int(store.sliderValue), 1)
        let pages = ReaderPagesAccessibility.shownPages(
            at: anchorPage,
            state: store.state,
            isLandscape: isLandscape
        )
        return pages.isEmpty ? [anchorPage] : pages
    }

    private var macGalleryTitle: String {
        store.gallery.displayTitle(
            prefersJapanese: store.setting.displayJapaneseTitle
        )
    }

    private var isMacDualPageActive: Bool {
        store.readingSetting.enableDualPageMode
            && isLandscape
            && store.readingSetting.readingDirection != .vertical
    }

    private var canToggleMacDualPage: Bool {
        isLandscape && !store.forcesVerticalReading
    }

    private var macReadoutText: String {
        MacReaderReadout.compact(pages: macDisplayedPages, total: store.gallery.pageCount)
    }

    private var macThumbnailItems: [MacReaderThumbnailItem] {
        let setting = store.readingSetting
        let positions = store.state.containerDataSource(
            setting: setting,
            isLandscape: isLandscape
        )
        return MacReaderThumbnailItem.items(
            positions: positions,
            state: store.state,
            setting: setting,
            isLandscape: isLandscape
        )
    }

    private var macActiveThumbnailItemID: Int {
        MacReaderThumbnailItem.activeItemID(
            for: store.sliderValue,
            state: store.state,
            pageHandler: pageHandler,
            isLandscape: isLandscape
        )
    }

    var macReaderBody: some View {
        macReaderCanvasAndOverlays
            .background {
                if macPresentationMode == .standaloneWindow {
                    MacReaderWindowConfigurator(
                        onFullScreenChange: { isFullScreen, topClearance in
                            macControls.isFullScreen = isFullScreen
                            macControls.fullScreenTopClearance = topClearance
                        },
                        onExitFullScreenHandlerChange: { handler in
                            macControls.exitFullScreenAction = handler
                        },
                        canEscapeExitFullScreen: {
                            !store.hasActiveModalOrDialog
                        }
                    )
                }
                MacReaderTrackpadPanMonitor(
                    canPan: { locationInWindow in
                        guard gestureHandler.scale > 1, !store.hasActiveModalOrDialog else {
                            return false
                        }
                        if macControls.showsControls,
                           macControls.lowerPanelHeight > 0,
                           locationInWindow.y <= macControls.lowerPanelHeight
                        {
                            return false
                        }
                        return true
                    },
                    onPan: { delta in
                        gestureHandler.onTrackpadPan(delta: delta)
                    }
                )
            }
            .toolbar {
                if macPresentationMode == .standaloneWindow {
                    ToolbarItem(placement: .automatic) {
                        Color.clear
                            .frame(width: 0, height: 0)
                            .accessibilityHidden(true)
                    }
                }
            }
            .toolbar(
                macPresentationMode == .standaloneWindow && !macControls.isFullScreen ? .visible : .hidden,
                for: .windowToolbar
            )
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            .defaultFocus($macFocusTarget, .canvas)
            .onExitCommand {
                if !store.hasActiveModalOrDialog {
                    handleMacEscapeOrDismiss()
                }
            }
            .onChange(of: store.destination?.is(\.readingSetting) == true) { wasPresented, isPresented in
                if wasPresented, !isPresented {
                    macFocusTarget = .settingsButton
                }
            }
            .onChange(
                of: store.hasActiveModalOrDialog && store.destination?.is(\.readingSetting) != true
            ) { wasPresented, isPresented in
                if wasPresented, !isPresented {
                    macFocusTarget = .canvas
                }
            }
            .onChange(of: store.position.displayedPage) {
                resetZoomForLayoutOrPageChange()
            }
            .onChange(of: store.readingSetting.readingDirection) {
                resetZoomForLayoutOrPageChange()
            }
            .onChange(of: effectiveStripWidthFraction, initial: true) { _, newValue in
                gestureHandler.contentWidthFraction = Double(newValue)
            }
    }

    private var macReaderCanvasAndOverlays: some View {
        ZStack {
            readerCanvasContent
                .focusable()
                .focusEffectDisabled()
                .focused($macFocusTarget, equals: .canvas)
                .onKeyPress(phases: [.down, .repeat]) { keyPress in
                    handleMacKeyPress(keyPress)
                }
                .onGeometryChange(for: CGSize.self, of: \.size) { oldSize, newSize in
                    gestureHandler.containerSize = newSize
                    updateReadingLayout()
                    if oldSize != .zero, oldSize != newSize {
                        resetZoomForLayoutOrPageChange()
                    }
                }

            VStack(spacing: 0) {
                if macControls.showsControls {
                    MacReaderTopBar(
                        galleryTitle: macGalleryTitle,
                        readoutText: macReadoutText,
                        isDualPageActive: isMacDualPageActive,
                        canToggleDualPage: canToggleMacDualPage,
                        isLiveTextEnabled: liveTextHandler.enablesLiveText,
                        showsCloseButton: macPresentationMode == .inWindow,
                        isFullScreen: macPresentationMode == .standaloneWindow && macControls.isFullScreen,
                        fullScreenTopClearance: macControls.fullScreenTopClearance,
                        exceptCover: Binding($setting).exceptCover,
                        readingSettingStore: $store.scope(\.$destination, action: \.destination).readingSetting,
                        focusedTarget: $macFocusTarget,
                        dismissAction: { store.send(.onPerformDismiss) },
                        exitFullScreenAction: { macControls.exitFullScreenAction?() },
                        toggleDualPageAction: {
                            $setting.withLock({ $0.usesHorizontalDualPages.toggle() })
                        },
                        toggleLiveTextAction: { liveTextHandler.enablesLiveText.toggle() },
                        openSettingsAction: { store.send(.presentReadingSetting) }
                    )
                    .transition(.opacity)
                }

                Spacer(minLength: 0)

                if macControls.showsControls {
                    MacReaderThumbnailStrip(
                        showsSliderPreview: $store.showsSliderPreview,
                        sliderValue: $store.sliderValue,
                        items: macThumbnailItems,
                        activeItemID: macActiveThumbnailItemID,
                        pageCount: store.gallery.pageCount,
                        readoutText: macReadoutText,
                        isReversed: store.readingSetting.readingDirection == .rightToLeft,
                        previewURLs: store.displayPreviewURLs,
                        focusedTarget: $macFocusTarget,
                        onSelectPage: { page in
                            store.send(.turn(toPage: page))
                        },
                        fetchPreviewURLsAction: { store.send(.fetchPreviewURLs($0)) },
                        onHeightChange: { macControls.lowerPanelHeight = $0 }
                    )
                    .transition(.opacity)
                }
            }
            .ignoresSafeArea(.container, edges: .top)
            .animation(.default, value: macControls.showsControls)
        }
    }

    private func handleMacKeyPress(_ keyPress: KeyPress) -> KeyPress.Result {
        guard !store.hasActiveModalOrDialog else {
            return .ignored
        }
        guard let command = MacReaderKeyCommand.map(
            key: keyPress.key,
            modifiers: keyPress.modifiers,
            readingDirection: store.readingSetting.readingDirection,
            hasFocusedLiveText: liveTextHandler.enablesLiveText
                && liveTextHandler.focusedLiveTextGroup != nil
        ) else {
            return .ignored
        }

        switch command {
        case .turnPage(let offset):
            turnPage(by: offset)
            return .handled

        case .scrollVertical(let step):
            macControls.verticalScrollRequest = VerticalScrollRequest(step: step)
            return .handled

        case .dismiss:
            handleMacEscapeOrDismiss()
            return .handled

        case .copyLiveText:
            if let text = liveTextHandler.focusedLiveTextGroup?.text {
                store.send(.copyLiveText(text))
                return .handled
            }
            return .ignored
        }
    }

    private func handleMacEscapeOrDismiss() {
        if macControls.isFullScreen, let exitFullScreen = macControls.exitFullScreenAction {
            exitFullScreen()
        } else {
            store.send(.onPerformDismiss)
        }
    }
}
#endif
