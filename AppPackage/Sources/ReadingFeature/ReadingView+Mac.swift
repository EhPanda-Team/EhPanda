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
    var pinsThumbnailStrip = true
    var isHoveringTopBar = false
    var isHoveringBottomStrip = false
    var isPointerInRevealZone = false
    var lowerPanelHeight: CGFloat = 0
    var verticalScrollRequest: VerticalScrollRequest?
    var autoHideRevision = 0

    @ObservationIgnored
    private var autoHideTask: Task<Void, Never>?

    func toggleControls() {
        showsControls.toggle()
        autoHideRevision += 1
    }

    func toggleThumbnailStrip() {
        pinsThumbnailStrip.toggle()
        if pinsThumbnailStrip {
            showsControls = true
        }
        autoHideRevision += 1
    }

    func updateRevealZone(isInZone: Bool) {
        isPointerInRevealZone = isInZone
        if isInZone, !showsControls {
            showsControls = true
        }
    }

    func hideForKeyboardTurn(isAutoHidePaused: Bool) {
        if !isAutoHidePaused {
            showsControls = false
        }
    }

    func scheduleAutoHideIfNeeded(isPaused: Bool) {
        cancelAutoHide()
        guard showsControls, !isPaused else { return }
        autoHideTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(3))
            } catch {
                return
            }
            guard !Task.isCancelled, let self, self.showsControls else { return }
            self.showsControls = false
        }
    }

    func cancelAutoHide() {
        autoHideTask?.cancel()
        autoHideTask = nil
    }
}

private struct MacReaderAutoHideTrigger: Equatable {
    let showsControls: Bool
    let isPaused: Bool
    let revision: Int
}

extension ReadingView {
    private var isAutoHidePaused: Bool {
        macControls.isHoveringTopBar
            || macControls.isHoveringBottomStrip
            || macControls.isPointerInRevealZone
            || store.destination != nil
            || store.showsSliderPreview
            || (macFocusTarget != nil && macFocusTarget != .canvas)
    }

    private var autoHideTrigger: MacReaderAutoHideTrigger {
        MacReaderAutoHideTrigger(
            showsControls: macControls.showsControls,
            isPaused: isAutoHidePaused,
            revision: macControls.autoHideRevision
        )
    }

    private var macDisplayedPages: [Int] {
        let anchorPage = max(Int(store.sliderValue), 1)
        let pages = ReaderPagesAccessibility.shownPages(
            at: anchorPage,
            state: store.state,
            isLandscape: isLandscape
        )
        return pages.isEmpty ? [anchorPage] : pages
    }

    private var macTopBarSubtitle: String {
        let pages = macDisplayedPages
        let total = store.gallery.pageCount
        if pages.count >= 2, let first = pages.first, let last = pages.last {
            return String(localized: .macReaderPagesOf(first: first, last: last, total: total))
        }
        return String(localized: .macReaderPageOf(current: pages.first ?? 1, total: total))
    }

    private var macReadoutText: String {
        let pages = macDisplayedPages
        let total = store.gallery.pageCount
        if pages.count >= 2, let first = pages.first, let last = pages.last {
            return "\(first)-\(last) / \(total)"
        }
        return "\(pages.first ?? 1) / \(total)"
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

    var macReaderBody: some View {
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
                .onContinuousHover(coordinateSpace: .local) { phase in
                    handleContinuousHover(phase)
                }

            VStack(spacing: 0) {
                if macControls.showsControls {
                    MacReaderTopBar(
                        presentationMode: macPresentationMode,
                        galleryTitle: store.gallery.displayTitle(
                            prefersJapanese: store.setting.displayJapaneseTitle
                        ),
                        subtitle: macTopBarSubtitle,
                        showsThumbnailStrip: macControls.pinsThumbnailStrip,
                        isDualPageActive: store.readingSetting.enableDualPageMode
                            && isLandscape
                            && store.readingSetting.readingDirection != .vertical,
                        canToggleDualPage: isLandscape && !store.forcesVerticalReading,
                        isLiveTextEnabled: liveTextHandler.enablesLiveText,
                        exceptCover: Binding($setting).exceptCover,
                        focusedTarget: $macFocusTarget,
                        dismissAction: { store.send(.onPerformDismiss) },
                        toggleThumbnailStripAction: { macControls.toggleThumbnailStrip() },
                        toggleDualPageAction: {
                            $setting.withLock({ $0.usesHorizontalDualPages.toggle() })
                        },
                        toggleLiveTextAction: { liveTextHandler.enablesLiveText.toggle() },
                        openSettingsAction: { store.send(.presentReadingSetting) },
                        onHoverChange: { macControls.isHoveringTopBar = $0 }
                    )
                    .transition(.opacity)
                }

                Spacer(minLength: 0)

                if macControls.showsControls {
                    MacReaderThumbnailStrip(
                        showsSliderPreview: $store.showsSliderPreview,
                        sliderValue: $store.sliderValue,
                        items: macThumbnailItems,
                        activeItemID: activeStackIndex(for: store.readingSetting)
                            ?? max(Int(store.sliderValue), 1),
                        pageCount: store.gallery.pageCount,
                        readoutText: macReadoutText,
                        isReversed: store.readingSetting.readingDirection == .rightToLeft,
                        previewURLs: store.displayPreviewURLs,
                        focusedTarget: $macFocusTarget,
                        showsStripTiles: macControls.pinsThumbnailStrip,
                        onSelectPage: { page in
                            store.send(.turn(toPage: page))
                        },
                        fetchPreviewURLsAction: { store.send(.fetchPreviewURLs($0)) },
                        onHoverChange: { macControls.isHoveringBottomStrip = $0 },
                        onHeightChange: { macControls.lowerPanelHeight = $0 }
                    )
                    .transition(.opacity)
                }
            }
            .animation(
                reduceMotion ? .easeInOut(duration: 0.15) : .default,
                value: macControls.showsControls
            )
            .animation(
                reduceMotion ? .easeInOut(duration: 0.15) : .default,
                value: macControls.pinsThumbnailStrip
            )
        }
        .defaultFocus($macFocusTarget, .canvas)
        .onExitCommand {
            if store.destination == nil {
                store.send(.onPerformDismiss)
            }
        }
        .onChange(of: store.destination != nil) { wasPresented, isPresented in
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
        .onChange(of: autoHideTrigger, initial: true) { _, trigger in
            macControls.scheduleAutoHideIfNeeded(isPaused: trigger.isPaused)
        }
    }

    private func handleContinuousHover(_ phase: HoverPhase) {
        switch phase {
        case .active(let location):
            let height = gestureHandler.containerSize.height
            guard height > 0 else { return }
            let inTopZone = location.y <= 72
            let bottomZoneThreshold = max(macControls.lowerPanelHeight + 24, 150)
            let inBottomZone = macControls.pinsThumbnailStrip
                && location.y >= height - bottomZoneThreshold
            macControls.updateRevealZone(isInZone: inTopZone || inBottomZone)

        case .ended:
            macControls.updateRevealZone(isInZone: false)
        }
    }

    private func handleMacKeyPress(_ keyPress: KeyPress) -> KeyPress.Result {
        guard store.destination == nil else {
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
            macControls.hideForKeyboardTurn(isAutoHidePaused: isAutoHidePaused)
            return .handled

        case .scrollVertical(let step):
            macControls.verticalScrollRequest = VerticalScrollRequest(step: step)
            macControls.hideForKeyboardTurn(isAutoHidePaused: isAutoHidePaused)
            return .handled

        case .dismiss:
            store.send(.onPerformDismiss)
            return .handled

        case .copyLiveText:
            if let text = liveTextHandler.focusedLiveTextGroup?.text {
                store.send(.copyLiveText(text))
                return .handled
            }
            return .ignored
        }
    }

    private func resetZoomForLayoutOrPageChange() {
        guard gestureHandler.scale != 1 || gestureHandler.offset != .zero else { return }
        if reduceMotion {
            gestureHandler.resetZoom()
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                gestureHandler.resetZoom()
            }
        }
    }
}
#endif
