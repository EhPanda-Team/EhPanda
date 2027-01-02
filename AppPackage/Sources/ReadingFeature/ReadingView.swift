import AnimatedImageFeature
import AppComponents
public import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import CookieClient
import Dependencies
import HapticsClient
import Observation
import ReadingSettingFeature
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
public import SwiftUI
import SystemNotification
#if !os(visionOS)
import LiveTextTranslation
#endif
#if DEBUG
import Synchronization
#endif

public struct ReadingView: View {
    @Dependency(\.dataCache) var dataCache
    @Dependency(\.hapticsClient) private var hapticsClient
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) var locale
    @Environment(\.scenePhase) private var scenePhase
    #if os(iOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif
    #if os(macOS)
    @Environment(\.presentMacErrorInfo) private var presentMacErrorInfo
    #endif
    #if DEBUG
    @Environment(\.captureSystemOverlayVisibility) private var captureSystemOverlayVisibility
    #endif

    @Bindable var store: StoreOf<ReadingReducer>
    @SharedReader(.didLogin) private var didLogin: Bool
    // Write handle backing the reader toolbar's two-page controls. The reading-setting sheet owns its own
    // `@Shared(.setting)`. The reader lays its pages out and turns them with `store.readingSetting`, which reads a
    // webtoon vertically (D-02), and reads every other value through `store.setting`. Same underlying storage — the
    // model clamps keep every write safe.
    @Shared(.setting) var setting: Setting

    #if !os(visionOS)
    @State var liveTextHandler = LiveTextHandler()
    #endif
    @State var autoPlayHandler = AutoPlayHandler()
    @State var gestureHandler = GestureHandler()
    #if os(iOS)
    @State var closeSwipeController = CloseSwipeController()
    @State private var lowerPanelHeight: CGFloat = 0
    #endif
    @State var deviceState: WindowDevice?
    @State var pagerSeed = PagerSeed()
    @State var verticalAnimatablePages = Set<Int>()
    @State private var activeLimitDialogPage: Int?
    #if os(macOS)
    @State var macControls = MacReaderControlsState()
    @FocusState var macFocusTarget: MacReaderFocusTarget?
    #elseif os(visionOS)
    @State var visionVerticalScrollRequest: VerticalScrollRequest?
    @FocusState var visionFocusTarget: VisionReaderFocusTarget?
    #endif
    let macPresentationMode: MacReaderPresentationMode
    let onErrorTap: (@MainActor @Sendable (ErrorInfo) -> Void)?
    let pageHandler = PageHandler()

    // The reader opens on the resume page the reducer computed in `State.init`: the first pager is
    // built placed on `store.position`, once the reading area is measured (`PagerSeed`).
    public init(
        store: StoreOf<ReadingReducer>,
        macPresentationMode: MacReaderPresentationMode = .inWindow,
        onErrorTap: (@MainActor @Sendable (ErrorInfo) -> Void)? = nil
    ) {
        self.store = store
        self.macPresentationMode = macPresentationMode
        self.onErrorTap = onErrorTap
    }

    var backgroundColor: Color {
        colorScheme == .light ? Color(system: .gray4) : Color(system: .gray6)
    }

    func resetZoomForLayoutOrPageChange() {
        guard gestureHandler.scale != 1 || gestureHandler.offset != .zero else { return }
        if reduceMotion {
            gestureHandler.resetZoom()
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                gestureHandler.resetZoom()
            }
        }
    }

    var isLandscape: Bool {
        gestureHandler.containerSize.width > gestureHandler.containerSize.height
    }

    static func effectiveStripWidthFraction(readingSetting: Setting, isLandscape: Bool) -> CGFloat {
        readingSetting.readingDirection == .vertical && isLandscape
            ? CGFloat(readingSetting.landscapePageWidthFraction)
            : 1
    }

    var effectiveStripWidthFraction: CGFloat {
        Self.effectiveStripWidthFraction(readingSetting: store.readingSetting, isLandscape: isLandscape)
    }

    #if os(iOS)
    private var closeSwipeMode: CloseSwipeMode {
        store.readingSetting.readingDirection == .vertical ? .verticalEdgeInward : .horizontalSwipeDown
    }

    private var systemOverlayVisibility: Visibility {
        #if DEBUG
        if let captureSystemOverlayVisibility {
            return captureSystemOverlayVisibility
        }
        #endif
        return store.showsPanel ? .automatic : .hidden
    }
    #endif

    private var effectiveToastBottomInset: CGFloat {
        #if os(macOS)
        macControls.showsControls ? macControls.lowerPanelHeight : 0
        #elseif os(visionOS)
        0
        #else
        store.showsPanel ? lowerPanelHeight : 0
        #endif
    }

    public var body: some View {
        Group {
            #if os(macOS)
            macReaderBody
                .overlay {
                    let baseClearance: CGFloat = macControls.showsControls ? 58 : 14
                    let fullScreenOffset = macControls.isFullScreen ? macControls.fullScreenTopClearance : 0
                    liveTextScanCapsuleOverlay(topClearance: baseClearance + fullScreenOffset)
                }
            #elseif os(visionOS)
            visionReaderBody
            #else
            iosReaderBody
            #endif
        }
        .readerZoomDismissGuard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.readingView)
        .accessibilityAction(.escape) {
            store.send(.onPerformDismiss)
        }
        .background {
            WindowDeviceObservation { state in
                deviceState = state
                updateReadingLayout()
            }
        }
        .onChange(of: store.setting.readingOrientation) {
            store.send(.readingOrientationPreferencesChanged)
        }
        .onChange(of: store.setting.alwaysReadsWebtoonsVertically) {
            store.send(.webtoonReadingPreferenceChanged)
        }
        .onChange(of: store.setting.turnsPagesWithVolumeButtons) {
            store.send(.refreshVolumeButtonObservation)
        }
        .onChange(of: scenePhase, initial: true) {
            let isActive = scenePhase == .active
            store.send(.onScenePhaseChanged(isActive))
            #if os(iOS)
            if !isActive {
                closeSwipeController.cancelPopForInactiveScene()
            }
            #endif
        }
        .onChange(of: store.manualTurnCount) {
            autoPlayHandler.policy = .off
        }
        #if os(macOS)
        .background {
            MacSharingServicePickerBridge(item: $store.destination.share)
        }
        #else
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).readingSetting
        ) { readingSettingStore in
            NavigationStack {
                #if os(visionOS)
                ReadingSettingView(store: readingSettingStore, showsDoneButton: true)
                #else
                ReadingSettingView(store: readingSettingStore)
                    .toolbar {
                        // In a window compact in height the sheet covers the whole screen, so it carries
                        // its own close button.
                        if verticalSizeClass == .compact {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    store.send(.destination(.dismiss))
                                } label: {
                                    Label(.close, systemSymbol: .chevronDown)
                                }
                            }
                        }
                    }
                #endif
            }
            #if os(visionOS)
            .frame(minWidth: 440, idealWidth: 480, minHeight: 480, idealHeight: 560)
            #endif
            .privacyMask()
        }
        .sheet(item: $store.destination.share, id: \.id) { shareItemBox in
            ActivityView(activityItems: [shareItemBox.wrappedValue.associatedValue])
                .platformScrollEdgeEffect(.soft, for: .top)
                .privacyMask()
        }
        .sheet(item: $store.destination.errorInfo) { errorInfo in
            ErrorInfoView(errorInfo: errorInfo.wrappedValue)
                .privacyMask()
        }
        #endif
        // The control panel is an overlay, outside the safe area the toast stands on, so while it shows the toast
        // stands above its measured lower panel, and with the panel hidden on the bottom edge; the panel's own
        // animation carries the toast with it (T-1).
        .toast(
            $store.scope(\.$toast, action: \.toast),
            bottomInset: effectiveToastBottomInset,
            onErrorTap: { errorInfo in
                if let onErrorTap {
                    onErrorTap(errorInfo)
                } else {
                    #if os(macOS)
                    presentMacErrorInfo?(errorInfo)
                    #else
                    store.send(.presentErrorInfo(errorInfo))
                    #endif
                }
            }
        )
        #if !os(visionOS)
        .environment(liveTextHandler.translator)
        .liveTextTranslations(for: liveTextHandler.translator)
        .animation(.default, value: liveTextHandler.enablesLiveText)
        .animation(.default, value: liveTextHandler.liveTextGroups)
        .animation(.default, value: liveTextHandler.translator.translatedPages)
        .animation(.default, value: isScanningVisiblePage)
        #endif

        // Pan and zoom: the page still follows the finger — these animate only the eased settle
        // after each gesture step, which is position / size motion, so Reduce Motion drops it. The
        // Live Text swaps are opacity-only and stay animated; `showsPanel` keeps its animation for
        // the panel's fade, whose slide `ControlPanel` removes on its own (D-29).
        .animation(reduceMotion ? nil : .linear(duration: 0.1), value: gestureHandler.offset)
        .animation(reduceMotion ? nil : .default, value: gestureHandler.scale)
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : .default, value: store.showsPanel)
        // D-02 exception candidate: teardown of two view-owned `@State` handlers that hold live
        // work of their own — `liveTextHandler`'s in-flight Vision requests and `autoPlayHandler`'s
        // ticking task. Neither is reducer state, so no reducer action can stand in for this,
        // and no value change marks the view's removal. Dropping it would leave the autoplay task
        // ticking until SwiftUI releases the view's state, which the removal does not pin down.
        // Progress is NOT flushed here: the reducer flushes on `.onPerformDismiss`, before the
        // presentation is torn down; a send from here would arrive after the destination is
        // nil'd and be dropped. So only non-persistence teardown happens here.
        // reason: cancels view-owned live-text and autoplay handlers on view teardown.
        // swiftlint:disable:next lifecycle_modifiers
        .onDisappear {
            #if !os(visionOS)
            liveTextHandler.cancelRequests()
            #endif
            autoPlayHandler.policy = .off
        }
    }

    #if os(visionOS)
    private var visionReaderBody: some View {
        applyVisionLifecycle {
            NavigationStack {
                visionCanvas {
                    readerCanvasContent
                }
                .toolbar(content: visionReadingToolbar)
                .toolbarTitleDisplayMode(.inline)
                .platformNavigationBarVisibility(store.showsPanel ? .visible : .hidden)
                .platformNavigationBarBackground(.hidden)
            }
            .ornament(
                visibility: store.showsPanel && store.gallery.pageCount > 1 ? .visible : .hidden,
                attachmentAnchor: .scene(.bottom),
                contentAlignment: .center
            ) {
                VisionReaderOrnament(
                    showsPanel: store.showsPanel,
                    showsSliderPreview: $store.showsSliderPreview,
                    sliderValue: $store.sliderValue,
                    isReversed: store.readingSetting.readingDirection == .rightToLeft,
                    range: 1...Float(max(store.gallery.pageCount, 1)),
                    previewURLs: store.displayPreviewURLs,
                    fetchPreviewURLsAction: { store.send(.fetchPreviewURLs($0)) }
                )
            }
        }
    }
    #endif

    #if os(iOS)
    private var iosReaderBody: some View {
        NavigationStack {
            content
                .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
                // The bottom edge softens only under the shown control panel; a hidden panel
                // leaves the page edge to edge.
                .platformScrollEdgeEffectHidden(!store.showsPanel, for: .bottom)
                .toolbar(content: readingToolbar)
                .toolbarTitleDisplayMode(.inline)
                .platformNavigationBarMinimizationBehavior(.never)
                .platformNavigationBarVisibility(store.showsPanel ? .visible : .hidden)
                .platformStatusBarVisibility(store.showsPanel ? .visible : .hidden)
                .platformNavigationBarBackground(.hidden)
                // Outside captures, the home indicator follows the controls like the status bar.
                // The system still answers a swipe from the edge when its indicator is hidden.
                .persistentSystemOverlays(systemOverlayVisibility)
        }
        .allowsHitTesting(!closeSwipeController.isPopping)
    }

    private func readingToolbar() -> some ToolbarContent {
        @Bindable var bindableLiveTextHandler = liveTextHandler
        return ReadingToolbar(
            setting: Binding($setting),
            enablesLiveText: $bindableLiveTextHandler.enablesLiveText,
            autoPlayHandler: autoPlayHandler,
            title: ReaderReadout.compact(
                pages: [max(Int(store.sliderValue), 1)],
                total: store.gallery.pageCount,
                locale: locale
            ),
            isLandscape: isLandscape,
            forcesVerticalReading: store.forcesVerticalReading,
            dismissAction: { store.send(.onPerformDismiss) },
            navigateSettingAction: { store.send(.presentReadingSetting) },
            reloadAllImagesAction: { store.send(.reloadAllWebImages) },
            retryAllFailedImagesAction: { store.send(.retryAllFailedWebImages) }
        )
    }
    #endif

    private var hasBlockedShownPage: Bool {
        let pages = ReaderPagesAccessibility.shownPages(
            at: store.position.displayedPage,
            state: store.state,
            isLandscape: isLandscape
        )
        return pages.contains(where: { store.imageURLLoadingStates[$0] == .failed(.imageLimitReached) })
    }

    @ContentBuilder
    var readerCanvasContent: some View {
        VStack {
            // The pager is built only once the reading area is measured, so its first layout already
            // sits on the position its placement maps to for the measured aspect ratio.
            if !pagerSeed.isMeasured {
                Color.clear
            } else {
                changeTriggers(content: { pages })
            }
        }
        .scaleEffect(gestureHandler.scale, anchor: gestureHandler.scaleAnchor)
        .offset(gestureHandler.offset)
        .coordinateSpace(.readerSurface)
        .environment(\.readerZoom, ReaderZoom(zoom: zoom(at:)))
        .highPriorityGesture(
            dragGesture.simultaneously(with: tapGesture),
            isEnabled: gestureHandler.scale > 1 && !hasBlockedShownPage
        )
        .gesture(tapGesture, isEnabled: gestureHandler.scale == 1 && !hasBlockedShownPage)
        .gesture(magnificationGesture, isEnabled: !hasBlockedShownPage)
        .modifier(
            PagesAccessibilityAttachment(
                hasBlockedShownPage: hasBlockedShownPage,
                accessibility: ReaderPagesAccessibility(
                    store: store,
                    page: store.position.displayedPage,
                    isLandscape: isLandscape,
                    isSignedIn: didLogin,
                    turnPage: turnPage(by:)
                )
            )
        )
        // Assistive alternatives to the edge taps and the pinch (VoiceOver criterion 5, Voice
        // Control criterion 2). Both page actions reach `turnPage(by:)`, the one turn path the tap
        // zones' offset closure already lands on. "Next" is +1 in the data source, which stays
        // forward under every reading direction — RTL flips only the paging axis, never the index
        // order — so no direction is derived here and no second page-turn path exists.
        .accessibilityAction(named: .accessibilityNextPage) {
            turnPage(by: 1)
        }
        .accessibilityAction(named: .accessibilityPreviousPage) {
            turnPage(by: -1)
        }
        .accessibilityZoomAction(performAccessibilityZoom)
        .ignoresSafeArea()
        // A forced refresh builds the pages anew; the reducer starts a new pager generation with it.
        .id(store.forceRefreshID)
        .background {
            backgroundColor
                .ignoresSafeArea()
        }
    }

    #if os(iOS)
    @ContentBuilder
    var content: some View {
        readerCanvasContent
        // The control panel is an overlay, so the scroll views can't see it as a bar. This
        // invisible bar spans the lower panel to give the bottom edge the soft effect the
        // navigation bar gives the top; `.scrollEdgeEffectHidden` drops it with the panel. The
        // pages above already ignore the safe area, so the bar's inset never reaches them: pager
        // frames, paging snaps and the vertical list's center anchor keep their geometry.
        .safeAreaBar(edge: .bottom, spacing: 0) {
            // The bar waits for a reading area. While the reader is presented it is offered no size,
            // and the bar's padding and height alone made it measure 32 by 118 pt, which seeded the
            // vertical list at that width: the pages built above the resume page kept the heights
            // they had there, and a rotation then left the page off the top of the screen.
            if PagerSeed.isReadingArea(gestureHandler.containerSize) {
                // The effect only follows bar elements such as text, so the bar holds a blank line.
                // It stays inset like the panel: a full-width bar moved the vertical reader's
                // opening page on iOS 26.
                Text(verbatim: " ")
                    .frame(maxWidth: .infinity)
                    .frame(height: lowerPanelHeight)
                    .padding(.horizontal)
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .overlay {
            let usesHalfWidth = deviceState?.supportsLandscapePanes(in: gestureHandler.containerSize) == true
            ControlPanel(
                showsPanel: $store.showsPanel,
                showsSliderPreview: $store.showsSliderPreview,
                sliderValue: $store.sliderValue,
                isReversed: store.readingSetting.readingDirection == .rightToLeft,
                containerSize: gestureHandler.containerSize,
                usesHalfWidth: usesHalfWidth,
                range: 1...Float(store.gallery.pageCount),
                previewURLs: store.displayPreviewURLs,
                fetchPreviewURLsAction: { store.send(.fetchPreviewURLs($0)) },
                lowerPanelHeightChangeAction: { lowerPanelHeight = $0 }
            )
        }
        .onGeometryChange(for: CGSize.self, of: \.size) { size in
            gestureHandler.containerSize = size
            updateReadingLayout()
        }
        .onChange(of: effectiveStripWidthFraction, initial: true) { _, newValue in
            gestureHandler.contentWidthFraction = Double(newValue)
        }
        .onChange(of: gestureHandler.scale == 1, initial: true) { _, isUnzoomed in
            closeSwipeController.configure(
                hapticsClient: hapticsClient,
                onSaveProgress: {
                    store.send(.flushReadingProgress)
                    store.send(.willDismissBySwipeClose)
                },
                onDismiss: { animated in
                    if animated {
                        store.send(.onPerformDismiss)
                    } else {
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            _ = store.send(.onPerformDismiss)
                        }
                    }
                }
            )
            if !isUnzoomed {
                closeSwipeController.cancel()
            }
        }
        .closeSwipeGesture(
            controller: closeSwipeController,
            mode: closeSwipeMode,
            context: CloseSwipeGestureContext(
                isZoomed: gestureHandler.scale > 1,
                isLiveTextActive: liveTextHandler.enablesLiveText,
                isDestinationPresented: store.hasActiveModalOrDialog,
                showsPanel: store.showsPanel,
                lowerPanelHeight: lowerPanelHeight,
                cancelToken: closeSwipeController.cancelToken
            )
        )
        .overlay {
            if closeSwipeController.isPopping {
                Color.clear
                    .contentShape(.rect)
                    .ignoresSafeArea()
            }
        }
        .overlay {
            SwipeCloseBubbleView(controller: closeSwipeController)
                .ignoresSafeArea()
        }
        .overlay {
            liveTextScanCapsuleOverlay(topClearance: store.showsPanel ? 12 : 8)
        }
    }
    #endif

    #if !os(visionOS)
    private var isScanningVisiblePage: Bool {
        guard liveTextHandler.enablesLiveText else { return false }
        let pages = ReaderPagesAccessibility.shownPages(
            at: store.position.displayedPage,
            state: store.state,
            isLandscape: isLandscape
        )
        return pages.contains(where: { liveTextHandler.isScanning(page: $0) })
    }

    @ViewBuilder
    private func liveTextScanCapsuleOverlay(topClearance: CGFloat) -> some View {
        VStack(spacing: 0) {
            if isScanningVisiblePage {
                LiveTextScanCapsuleView()
                    .padding(.top, topClearance)
                    .transition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }
    #endif

    func updateReadingLayout() {
        let size = gestureHandler.containerSize
        guard let deviceState, PagerSeed.isReadingArea(size) else { return }
        store.send(.layoutChanged(
            isLandscape: isLandscape, supportsAutomaticLayout: deviceState.supportsAutomaticLayout
        ))
        _ = pagerSeed.measures()
    }

    /// The pager of the current generation: built anew, on the page the reader names, whenever the generation
    /// changes (`ReaderPosition.pagerRebuilt()`).
    @ContentBuilder
    var pages: some View {
        let placement = store.position.placement
        Group {
            switch store.readingSetting.readingDirection {
            case .vertical:
                AdvancedList(
                    placement: placement,
                    command: store.position.issued,
                    data: store.state.containerDataSource(
                        setting: store.readingSetting,
                        isLandscape: isLandscape
                    ),
                    id: \.self,
                    spacing: store.setting.contentDividerHeight,
                    gesture: SimultaneousGesture(magnificationGesture, tapGesture),
                    isGestureEnabled: !hasBlockedShownPage,
                    phaseChangeAction: reportPhaseChange,
                    settleAction: reportSettle,
                    activePageID: activeStackIndex(for: store.readingSetting),
                    animatablePagesChangeAction: { verticalAnimatablePages = $0 },
                    pageWidthFraction: effectiveStripWidthFraction,
                    verticalScrollRequest: macVerticalScrollRequest,
                    content: imageStack
                )
                .scrollDisabled(gestureHandler.scale != 1)

            case .leftToRight, .rightToLeft:
                horizontalPagingList(placement: placement)
            }
        }
        .id(placement.generation)
    }

    private var macVerticalScrollRequest: VerticalScrollRequest? {
        #if os(macOS)
        macControls.verticalScrollRequest
        #elseif os(visionOS)
        visionVerticalScrollRequest
        #else
        nil
        #endif
    }

    // D-04/D-05: the non-vertical reader pages through a stock horizontal paging ScrollView.
    // The `.scrollPosition(id:)` ids are the 0-based POSITIONS in `containerDataSource`, the
    // index space of `PageHandler.mapToPager` (in dual-page mode the element values are
    // non-uniform reading pages, so positions, not elements, are the ids).
    private func horizontalPagingList(placement: PagerCommand) -> some View {
        let setting = store.readingSetting
        let pageCount = store.gallery.pageCount
        let isLandscape = isLandscape
        let pageHandler = pageHandler
        return HorizontalPager(
            placement: placement,
            command: store.position.issued,
            positions: store.state.containerDataSource(setting: setting, isLandscape: isLandscape),
            positionOfPage: { pageHandler.mapToPager(index: $0, setting: setting, isLandscape: isLandscape) },
            pageAtPosition: {
                pageHandler.mapFromPager(index: $0, pageCount: pageCount, setting: setting, isLandscape: isLandscape)
            },
            isReversed: setting.readingDirection == .rightToLeft,
            phaseChangeAction: reportPhaseChange,
            settleAction: reportSettle,
            content: imageStack
        )
        .scrollDisabled(gestureHandler.scale != 1)
    }

    @ContentBuilder
    private func changeTriggers<Content: View>(@ContentBuilder content: () -> Content) -> some View {
        #if os(visionOS)
        pageAndAutoPlayTriggers(content: content)
        #else
        pageAndAutoPlayTriggers(content: content)
            // LiveText
            .onChange(of: liveTextHandler.enablesLiveText) { _, newValue in
                if newValue {
                    liveTextHandler.pagesToAnalyze(loadedBefore: [], loadedNow: store.webImageLoadSuccessIndices)
                        .forEach(analyzeImageForLiveText)
                }
            }
            .onChange(of: store.webImageLoadSuccessIndices) { oldValue, newValue in
                if liveTextHandler.enablesLiveText {
                    liveTextHandler.pagesToAnalyze(loadedBefore: oldValue, loadedNow: newValue)
                        .forEach(analyzeImageForLiveText)
                }
            }
            // A one-way hint for the translator, which nothing in the reader reads back.
            .onChange(of: store.sliderValue, initial: true) { _, newValue in
                liveTextHandler.translator.readingPage = Int(newValue)
            }
            .onChange(of: liveTextHandler.translator.failure) {
                if let failure = liveTextHandler.translator.takeFailure() {
                    store.send(.liveTextTranslationFailed(failure))
                }
            }
        #endif
    }

    @ContentBuilder
    private func pageAndAutoPlayTriggers<Content: View>(@ContentBuilder content: () -> Content) -> some View {
        content()
            // Page: a change of direction or of the positions laid out builds a new pager.
            .onChange(
                of: PagerLayout(
                    direction: store.readingSetting.readingDirection,
                    positions: store.state.containerDataSource(setting: store.readingSetting, isLandscape: isLandscape)
                )
            ) {
                store.send(.pagerRebuilt)
            }
            .onChange(of: store.position.placement.generation) {
                verticalAnimatablePages = []
            }
            .onChange(of: store.showsSliderPreview) {
                autoPlayHandler.policy = .off
            }
            // AutoPlay
            .onChange(of: store.hasActiveModalOrDialog) { _, isPresented in
                if isPresented {
                    autoPlayHandler.policy = .off
                }
            }
            .onChange(of: store.autoPlayInterruptCount) {
                autoPlayHandler.policy = .off
            }
            .onChange(of: autoPlayHandler.tickCount) {
                let setting = store.readingSetting
                let dataSource = store.state.containerDataSource(setting: setting, isLandscape: isLandscape)
                let position = pageHandler.mapToPager(
                    index: store.position.displayedPage, setting: setting, isLandscape: isLandscape
                )
                let tick = AutoPlayHandler.tick(from: position, count: dataSource.count)
                store.send(.turn(toPage: pageHandler.mapFromPager(
                    index: tick.target, pageCount: store.gallery.pageCount, setting: setting, isLandscape: isLandscape
                )))
                if tick.stops {
                    autoPlayHandler.policy = .off
                }
            }
    }

    @ContentBuilder private func imageStack(index: Int) -> some View {
        let setting = store.readingSetting
        let imageStackConfig = store.state.imageContainerConfigs(
            index: index,
            setting: setting,
            isLandscape: isLandscape
        )
        let slot: PageSlot = setting.readingDirection == .vertical
            ? .strip
            : .pager(isDualPage: setting.enableDualPageMode && isLandscape)
        let activeStackIndex = activeStackIndex(for: setting)
        let isActive = setting.readingDirection == .vertical
            ? index == activeStackIndex || verticalAnimatablePages.contains(index)
            : index == activeStackIndex
        #if os(visionOS)
        let enablesLiveText = false
        let liveTextGroups = [Int: [LiveTextGroup]]()
        let focusedLiveTextGroup: LiveTextGroup? = nil
        let liveTextTapAction: (LiveTextGroup) -> Void = { _ in }
        #else
        let enablesLiveText = liveTextHandler.enablesLiveText
        let liveTextGroups = liveTextHandler.liveTextGroups
        let focusedLiveTextGroup = liveTextHandler.focusedLiveTextGroup
        let liveTextTapAction = liveTextHandler.setFocusedLiveTextGroup
        #endif
        HorizontalImageStack(
            index: index,
            slot: slot,
            isActive: isActive,
            backgroundColor: backgroundColor,
            config: imageStackConfig,
            imageURLs: store.displayImageURLs,
            originalImageURLs: store.displayOriginalImageURLs,
            pageSizes: store.pageSizes,
            loadingStates: store.imageURLLoadingStates,
            pageReloadTokens: store.pageReloadTokens,
            webImageLoadSuccessIndices: store.webImageLoadSuccessIndices,
            isSignedIn: didLogin,
            isLimitDialogHost: index == activeStackIndex,
            activeLimitDialogPage: activeLimitDialogPage,
            imageLimitStore: store.scope(\.imageLimit, action: \.imageLimit),
            enablesLiveText: enablesLiveText,
            liveTextGroups: liveTextGroups,
            focusedLiveTextGroup: focusedLiveTextGroup,
            liveTextTapAction: liveTextTapAction,
            fetchAction: { store.send(.fetchImageURLs($0)) },
            refetchAction: { store.send(.refetchImageURLs($0)) },
            limitReloadAction: { store.send(.reloadLimitBlockedPage($0)) },
            prefetchAction: { store.send(.prefetchImages(fromIndex: $0, prefetchLimit: store.setting.prefetchLimit)) },
            loadRetryAction: { store.send(.onWebImageRetry($0)) },
            loadSucceededAction: { store.send(.onWebImageSucceeded($0, pixelSize: $1)) },
            loadFailedAction: { store.send(.onWebImageFailed($0, $1)) },
            imageLimitPurchaseAction: { page, visiblePages in
                activeLimitDialogPage = page
                store.send(.imageLimitPurchaseTapped(page: page, visiblePages: visiblePages))
            },
            copyImageAction: { store.send(.copyImage($0)) },
            saveImageAction: { store.send(.saveImage(page: $0, url: $1)) },
            shareImageAction: { store.send(.shareImage($0)) }
        )
    }

    func activeStackIndex(for setting: Setting) -> Int? {
        let dataSource = store.state.containerDataSource(setting: setting, isLandscape: isLandscape)
        let activePosition = pageHandler.mapToPager(
            index: store.position.displayedPage, setting: setting, isLandscape: isLandscape
        )
        return dataSource.indices.contains(activePosition) ? dataSource[activePosition] : nil
    }
}

// MARK: Handler methods
extension ReadingView {
    /// Turns the page by `offset` positions, forward when positive: tap-to-turn and the accessibility page actions.
    /// Every turn reaches the reducer as `.turn(toPage:)`, which clamps it to the gallery and sends the pager there.
    func turnPage(by offset: Int) {
        store.send(.turn(toPage: pageHandler.page(
            turningFrom: store.position.displayedPage, by: offset, pageCount: store.gallery.pageCount,
            setting: store.readingSetting, isLandscape: isLandscape
        )))
    }
    private func reportPhaseChange(_ motion: PagerMotion, generation: Int) {
        store.send(.pagerPhaseChanged(motion, generation: generation))
    }
    private func reportSettle(_ shown: Int?, generation: Int) {
        store.send(.pagerSettled(shown: shown, generation: generation))
    }
}

/// What the pager lays out: a change builds a new pager (`ReadingReducer.Action.pagerRebuilt`), placed on the page the
/// reader names for the new layout, rather than moving the old one to it.
private struct PagerLayout: Equatable {
    let direction: ReadingDirection
    let positions: [Int]
}

/// The horizontal pager of one generation, which carries out the reducer's commands and reports what it shows.
///
/// It writes its scroll position only for a command of its own generation, and it reports its scroll phase and, at
/// rest, the page alone on screen, stamped with that generation. A pager built anew starts at its placement, the page
/// the reader names, and its state with it, so nothing of a pager torn down mid-turn is left to reconcile.
private struct HorizontalPager<PageView: View>: View {
    /// How long after a turn is sent the page on screen is checked. A turn that lands as the pager comes to rest can
    /// be lost without a scroll starting, so nothing reports a rest; by this delay a scroll that did start is under
    /// way, and its own rest is reported instead (timing verified by device UAT in Phase 17).
    static var landingCheckDelay: Double { 0.2 }

    @Environment(\.accessibilityReduceMotion) var reduceMotion
    #if DEBUG
    @Environment(\.dropsReaderInitialIdleReport) private var dropsInitialIdleReport
    @State private var hasDroppedInitialIdleReport = false
    #endif

    private let generation: Int
    private let command: IssuedPagerCommand?
    private let positions: [Int]
    private let positionOfPage: (Int) -> Int
    private let pageAtPosition: (Int) -> Int
    private let isReversed: Bool
    private let phaseChangeAction: (PagerMotion, Int) -> Void
    private let settleAction: (Int?, Int) -> Void
    private let content: (Int) -> PageView
    @State private var scrollPositionID: Int?
    /// The position that alone fills the pager, read from the screen rather than from the position binding: the
    /// binding can name a page the pager stopped short of.
    @State private var shownPosition: Int?
    #if os(macOS)
    @State private var macViewportSize: CGSize = .zero
    #endif

    init(
        placement: PagerCommand, command: IssuedPagerCommand?, positions: [Int],
        positionOfPage: @escaping (Int) -> Int, pageAtPosition: @escaping (Int) -> Int, isReversed: Bool,
        phaseChangeAction: @escaping (PagerMotion, Int) -> Void, settleAction: @escaping (Int?, Int) -> Void,
        @ContentBuilder content: @escaping (Int) -> PageView
    ) {
        generation = placement.generation
        self.command = command
        self.positions = positions
        self.positionOfPage = positionOfPage
        self.pageAtPosition = pageAtPosition
        self.isReversed = isReversed
        self.phaseChangeAction = phaseChangeAction
        self.settleAction = settleAction
        self.content = content
        _scrollPositionID = State(initialValue: positionOfPage(placement.page))
    }

    var body: some View {
        #if os(macOS)
        Color.clear
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { newSize in
                macViewportSize = newSize
            }
            .overlay {
                if macViewportSize.width > 0, macViewportSize.height > 0 {
                    pagerBody(macPageSize: macViewportSize)
                        .frame(width: macViewportSize.width, height: macViewportSize.height)
                }
            }
        #else
        pagerBody(macPageSize: nil)
        #endif
    }

    private func pagerBody(macPageSize: CGSize?) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                // `enumerated()` rather than indexing by position: `\.offset` is the identical
                // 0-based position id the `indices` form produced, so the scroll ids are unchanged,
                // and the page is read as an element instead of through an unguarded subscript.
                ForEach(positions.enumerated(), id: \.offset) { _, page in
                    content(page)
                        #if os(macOS)
                        .frame(
                            width: macPageSize.map({ max($0.width, 1) }),
                            height: macPageSize.map({ max($0.height, 1) })
                        )
                        #else
                        .containerRelativeFrame(.horizontal)
                        #endif
                        // Pages re-normalize to LTR: `imageContainerConfigs` already swaps the
                        // spread order for RTL, so the environment flip on the ScrollView may
                        // only reverse the paging axis, never the in-page order (no double-flip).
                        .environment(\.layoutDirection, .leftToRight)
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.paging)
        .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
        .scrollPosition(id: $scrollPositionID)
        .onScrollTargetVisibilityChange(idType: Int.self, threshold: 0.5) { positions in
            shownPosition = positions.count == 1 ? positions.first : nil
        }
        // RTL flips only the paging axis; the data source stays forward so every index keeps
        // its logical meaning (PageHandler stays direction-agnostic).
        .environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)
        .onScrollPhaseChange { _, newValue in
            #if DEBUG
            if dropsInitialIdleReport, newValue == .idle, !hasDroppedInitialIdleReport {
                hasDroppedInitialIdleReport = true
                return
            }
            #endif
            phaseChangeAction(PagerMotion(newValue), generation)
            if newValue == .idle {
                // The screen's report can trail the rest; read it once it has caught up.
                DispatchQueue.main.async { reportShown() }
            }
        }
        .onChange(of: command) { _, command in
            carryOut(command?.command)
        }
    }

    private func reportShown() {
        settleAction(shownPosition.map(pageAtPosition), generation)
    }

    private func carryOut(_ command: PagerCommand?) {
        guard let command, command.generation == generation else { return }
        let target = positionOfPage(command.page)
        switch command {
        case .place:
            scrollPositionID = target

        case .drive:
            guard scrollPositionID == target, let shownPosition, shownPosition != target else {
                scroll(to: target)
                return
            }
            // The binding still names a page the pager stopped short of. Pointing it at the page on screen moves
            // nothing, and lets the turn register as a change again.
            scrollPositionID = shownPosition
            DispatchQueue.main.async { scroll(to: target) }
        }
    }

    /// Slides the pager across every page in between; under Reduce Motion it lands instantly (D-29).
    private func scroll(to target: Int) {
        withAnimation(reduceMotion ? nil : .default) {
            scrollPositionID = target
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.landingCheckDelay) {
            reportShown()
        }
    }
}

private struct PagesAccessibilityAttachment: ViewModifier {
    let hasBlockedShownPage: Bool
    let accessibility: ReaderPagesAccessibility

    func body(content: Content) -> some View {
        if hasBlockedShownPage {
            content.background {
                Color.clear
                    .allowsHitTesting(false)
                    .modifier(accessibility)
            }
        } else {
            content.modifier(accessibility)
        }
    }
}

#if DEBUG
/// The reader's UI-test options. The app's UI-test automation sets them once at launch, before any reader is built,
/// from its own launch keys (`EHPANDA_UITEST_DROP_INITIAL_IDLE`); no launch key is read in this module.
public enum ReaderUITestOptions {
    private static let dropsInitialIdleReportValue = Mutex(false)

    /// The default of `EnvironmentValues.dropsReaderInitialIdleReport`; false unless a UI-test launch asks for it.
    public static var dropsInitialIdleReport: Bool {
        get { dropsInitialIdleReportValue.withLock({ $0 }) }
        set { dropsInitialIdleReportValue.withLock({ $0 = newValue }) }
    }
}

public extension EnvironmentValues {
    /// Drops the first `.idle` report of each horizontal pager the reader builds, so a UI test can show that a new
    /// pager's turns and its page do not depend on that report (17-VERIFICATION.md R5-1). Ordinary launches leave it
    /// false; a UI-test launch sets the default through `ReaderUITestOptions`.
    @Entry var dropsReaderInitialIdleReport = ReaderUITestOptions.dropsInitialIdleReport
}
#endif

#Preview("Loaded") {
    NavigationStack {
        Color.clear
            .platformFullScreenCover(isPresented: .constant(true)) {
                ReadingView(
                    store: .init(initialState: .init(gallery: .preview), reducer: ReadingReducer.init)
                )
            }
    }
}
