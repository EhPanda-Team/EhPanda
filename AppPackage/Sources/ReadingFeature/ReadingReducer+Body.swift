import AnalyticsClient
import AppComponents
import AppLaunchAutomationClient
import AppModels
import AppTools
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import HapticsClient
import ImageClient
import ImageLimitFeature
import Kingfisher
import LiveTextTranslation
import ReadingSettingFeature
import Resources
import SwiftUI

// MARK: - CancelID
enum ReadingCancelID {
    case fetchImage
    case progressFlush
    case observeDownloads
    case loadLocalPageURLs
    case fetchPreviewURLs
    case fetchThumbnailURLs
    case fetchNormalImageURLs
    case refetchNormalImageURLs
    case fetchMPVKeys
    case fetchMPVImageURL
    case observeVolumeButtons
}

// MARK: - Reducer Body
extension ReadingReducer {
    @ReducerBuilder<State, Action>
    func makeBody() -> some Reducer<State, Action> {
        CombineReducers {
            BindingReducer()
                .onChange(of: \.showsSliderPreview) { _, _ in
                    .run(operation: { _ in await hapticsClient.generateFeedback(.soft) })
                }
            mainReducer
        }
        .onChange(of: \.shouldObserveVolumeButtons) { _, state in
            volumeButtonObservationEffect(shouldObserve: state.shouldObserveVolumeButtons)
        }
    }

    @ReducerBuilder<State, Action>
    var mainReducer: some ReducerOf<Self> {
        Scope(state: \.imageLimit, action: \.imageLimit, child: ImageLimitReducer.init)

        CombineReducers {
            lifecycleReducer
            layoutReducer
            sessionReducer
            positionReducer
            imageFetchReducer
            webtoonReducer
            volumeButtonsReducer
        }
        .haptics(
            unwrapping: \.destination,
            case: \.readingSetting,
            hapticsClient: hapticsClient
        )
        .haptics(
            unwrapping: \.destination,
            case: \.share,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$toast, action: \.toast)
        // `previewLoadingStates` is not observed: no view shows its failure.
        .signalsErrors(of: \.imageURLLoadingStates, on: .reading, oncePerKindIn: \.surfacedErrorKinds)
    }

    var lifecycleReducer: some ReducerOf<Self> {
        Reduce<State, Action> { state, action in
            switch action {
            case .binding:
                return .none

            case .destination:
                return .none

            case .presentShare(let shareItem):
                state.destination = .share(shareItem)
                return .none

            case .presentErrorInfo(let errorInfo):
                state.destination = .errorInfo(errorInfo)
                return .none

            case .presentReadingSetting:
                // The editor locks its direction picker for a webtoon read vertically, and is kept current should the
                // verdict land while it is open (webtoonReducer, D-03).
                state.destination = .readingSetting(.init(galleryIsWebtoon: state.isWebtoon == true))
                return .none

            case .toggleShowsPanel:
                state.showsPanel.toggle()
                return .none

            case .willDismissBySwipeClose:
                state.suppressesNextDismissHaptic = true
                return .none

            case .onPerformDismiss:
                state.isReaderPresented = false
                state.pendingLimitReloadPages.removeAll()
                state.imageLimit.confirmationDialog = nil
                let cancelVolumeButtons: Effect<Action> = .cancel(id: ReadingCancelID.observeVolumeButtons)
                // Flush synchronously here — this runs before the parent nils the presentation and
                // cancels the pending debounce, so the last page swiped-to isn't lost on a normal close.
                flushReadingProgress(state)
                let suppressHaptic = state.suppressesNextDismissHaptic
                state.suppressesNextDismissHaptic = false
                let haptics: Effect<Action> = suppressHaptic
                    ? .none
                    : .run(operation: { _ in
                        await hapticsClient.generateFeedback(.light)
                    })
                // One end-of-session signal rather than a start/end pair: a start without a matching
                // end is unanalyzable, the vendor bills per signal, and this synchronous teardown seam
                // is the one place both the visited-page count and the elapsed time are still known.
                // The duration is bucketed here rather than delegated to the SDK's duration-signal
                // pair, which transmits an exact rounded second count that D-08 forbids.
                // A reader torn down without ever being presented has no start instant and emits
                // nothing, rather than reporting a zero-duration session that never happened.
                guard let sessionStartDate = state.sessionStartDate else {
                    return .merge(haptics, cancelVolumeButtons)
                }
                let elapsed = date.now.timeIntervalSince(sessionStartDate)
                let pagesRead = CountBucket(count: state.visitedPages.count)
                let duration = DurationBucket(seconds: elapsed)
                return .merge(
                    haptics,
                    cancelVolumeButtons,
                    .run(operation: { _ in
                        analyticsClient.send(.readingSessionEnded(pagesRead: pagesRead, duration: duration))
                    })
                )

            // Sent by whoever presents the reader, in the same transition that sets the
            // destination. The gid used to arrive from the view; every construction site seeds
            // `gallery`, so it was always this value.
            case .onPresented:
                state.isReaderPresented = true
                let gid = state.gallery.id
                let openDate = date.now
                recordGalleryOpen(state, at: openDate)
                // Session tracking starts here and emits nothing: the signal is sent once at
                // dismissal, where both facts are known. Seed the visited set with the page the
                // reader opens on, which a resumed session makes non-zero. The per-kind error
                // de-duplication starts here too, so each presentation counts its errors afresh.
                state.sessionStartDate = openDate
                state.surfacedErrorKinds = []
                state.visitedPages = [state.readingProgress]
                // The reducer owns the first fetch. A page's own `.onAppear` is the only other
                // trigger, and it never fires for the programmatic non-zero initial position of a
                // reader opened on a preview or resumed: nothing loaded until the first drag or
                // page flip. Opening at a page loads that page, and the window around it, at once.
                // The later `.onAppear` of the same page is a no-op: the fetch marks its whole
                // batch `.loading` (until its response), and `fetchImageURLs` / `fetchMPVImageURL`
                // drop a page that is loading. Offline and local pages return early in
                // `fetchImageURLs` and `prefetchImages`.
                let page = state.position.displayedPage
                let prefetchLimit = state.setting.prefetchLimit
                return .merge(
                    .send(.observeDownloads(gid)),
                    .send(.loadLocalPageURLs(gid)),
                    .send(.fetchImageURLs(page)),
                    .send(.prefetchImages(fromIndex: page, prefetchLimit: prefetchLimit)),
                    captureRouteEffect(gid: gid)
                )

            case .onWebImageRetry(let page):
                state.imageURLLoadingStates[page] = .idle
                return .none

            case .onWebImageSucceeded(let page, let pixelSize):
                state.imageURLLoadingStates[page] = .idle
                state.webImageLoadSuccessIndices.insert(page)
                state.recordSize(pixelSize, ofPage: page, from: .decodedImage)
                guard !state.isOffline,
                      state.gallery.id.isValidGID,
                      state.localPageURLs[page] == nil
                else {
                    return .none
                }
                return .send(.captureCachedPage(page))

            case .onWebImageFailed(let page, let error):
                if error == .imageLimitReached {
                    state.imageURLLoadingStates[page] = .failed(.imageLimitReached)
                    guard cookieClient.didLogin else {
                        return .none
                    }
                    return .send(.imageLimit(.refreshIfIdle(host: state.setting.galleryHost)))
                }
                state.imageURLLoadingStates[page] = .failed(.webImageFailed)
                guard let url = state.localPageURLs[page], url.isFileURL,
                      state.gallery.id.isValidGID
                else {
                    return .none
                }
                let gid = state.gallery.id
                let requestID = UUID()
                state.localPageRequestID = requestID
                return .run { send in
                    let localPageURLs = await downloadClient.rescanLocalPageURLs(gid) ?? [:]
                    await send(.loadLocalPageURLsDone(requestID: requestID, urls: localPageURLs))
                }
                .cancellable(id: ReadingCancelID.loadLocalPageURLs, cancelInFlight: true)

            case .imageLimitPurchaseTapped(let page, let visiblePages):
                let blockedVisible = visiblePages.filter {
                    state.imageURLLoadingStates[$0] == .failed(.imageLimitReached)
                }
                state.pendingLimitReloadPages = Set([page]).union(blockedVisible)
                state.autoPlayInterruptCount += 1
                return .send(.imageLimit(.purchaseButtonTapped))

            case .reloadLimitBlockedPage(let page):
                guard !state.isOffline, state.localPageURLs[page] == nil else {
                    state.imageURLLoadingStates[page] = .idle
                    return .none
                }
                state.webImageLoadSuccessIndices.remove(page)
                if let existingURL = state.imageURLs[page],
                   !ImagePlaceholderFingerprint.isImageLimitReachedURL(existingURL) {
                    state.imageURLLoadingStates[page] = .idle
                    state.pageReloadTokens[page, default: 0] += 1
                    return .none
                }
                state.imageURLs[page] = nil
                state.originalImageURLs[page] = nil
                state.imageURLLoadingStates[page] = .idle
                return .send(.fetchImageURLs(page))

            case .imageLimit(.delegate(.purchaseSucceeded)):
                state.toast = .success(caption: .ImageLimit.purchaseSucceeded)
                let pagesToReload = state.pendingLimitReloadPages.sorted()
                state.pendingLimitReloadPages.removeAll()
                let hapticEffect: Effect<Action> = .run(operation: { _ in
                    await hapticsClient.generateNotificationFeedback(.success)
                })
                if pagesToReload.isEmpty {
                    return hapticEffect
                }
                return .merge(
                    [hapticEffect] + pagesToReload.map({ .send(.reloadLimitBlockedPage($0)) })
                )

            case .imageLimit(.delegate(.purchaseFailed(let title, let message))):
                state.toast = .error(title: title, caption: message)
                return .run(operation: { _ in
                    await hapticsClient.generateNotificationFeedback(.error)
                })

            case .imageLimit:
                return .none

            case .reloadAllWebImages:
                guard state.contentSource == .remote else {
                    if case .local(let download, let manifest) = state.contentSource {
                        applyLocalSource(state: &state, download: download, manifest: manifest)
                    }
                    return .none
                }
                state.previewURLs = .init()
                state.thumbnailURLs = .init()
                state.imageURLs = .init()
                state.originalImageURLs = .init()
                state.mpvKey = nil
                state.mpvImageKeys = .init()
                state.mpvSkipServerIdentifiers = .init()
                state.refreshPages()
                // URL maps live only in reducer state now; clearing them above is the whole reset.
                return .none

            case .retryAllFailedWebImages:
                guard !state.isOffline else { return .none }
                state.imageURLLoadingStates.forEach { (page, loadingState) in
                    if case .failed(let error) = loadingState, error != .imageLimitReached {
                        state.imageURLLoadingStates[page] = .idle
                    }
                }
                state.previewLoadingStates.forEach { (page, loadingState) in
                    if case .failed = loadingState {
                        state.previewLoadingStates[page] = .idle
                    }
                }
                return .none

            case .copyImage(let imageURL):
                return .send(.fetchImage(action: .copy, url: imageURL))

            case .copyLiveText(let text):
                state.toast = .copiedToClipboardSucceeded
                return .run(operation: { _ in clipboardClient.saveText(text) })

            case .saveImage(let page, let imageURL):
                return .send(.fetchImage(action: .save(page: page), url: imageURL))

            case .saveImageDone(let result):
                switch result {
                case .saved:
                    #if os(macOS)
                    state.toast = .saved
                    #else
                    state.toast = .savedToPhotoLibrary
                    #endif
                case .cancelled:
                    break
                case .failed:
                    #if os(macOS)
                    state.toast = .error(Self.saveImageErrorInfo(
                        error: .fileOperationFailed("Save image"),
                        gid: state.gallery.id,
                        actionTitle: String(localized: .save)
                    ))
                    #else
                    state.toast = .error()
                    #endif
                }
                return .none

            case .saveCurrentPage:
                let page = state.position.displayedPage
                guard state.webImageLoadSuccessIndices.contains(page),
                      let url = state.displayImageURLs[page]
                else { return .none }
                return .send(.saveImage(page: page, url: url))

            case .reloadCurrentPage:
                let isLandscape = state.layoutIsLandscape ?? false
                let shown = state.shownPages(at: state.position.displayedPage, isLandscape: isLandscape)
                let pages = shown.isEmpty ? [state.position.displayedPage] : shown
                var effects = [Effect<Action>]()
                for page in pages {
                    if state.localPageURLs[page] != nil {
                        state.imageURLLoadingStates[page] = .idle
                        continue
                    }
                    state.webImageLoadSuccessIndices.remove(page)
                    if state.imageURLs[page] != nil || state.mpvKey != nil {
                        if case .failed = state.imageURLLoadingStates[page] {
                            state.imageURLLoadingStates[page] = .idle
                        }
                        effects.append(.send(.refetchImageURLs(page)))
                    } else {
                        state.imageURLLoadingStates[page] = .idle
                        effects.append(.send(.fetchImageURLs(page)))
                    }
                }
                return effects.isEmpty ? .none : .merge(effects)

            case .liveTextTranslationFailed(let failure):
                state.toast = .error(caption: failure.caption)
                return .none

            case .shareImage(let imageURL):
                return .send(.fetchImage(action: .share, url: imageURL))

            case .fetchImage(let action, let imageURL):
                return .run { send in
                    let result = await imageClient.fetchImageAsset(url: imageURL)
                    await send(.fetchImageDone(action: action, result: result))
                }
                .cancellable(id: ReadingCancelID.fetchImage)

            case .fetchImageDone(let action, let result):
                switch result {
                case .success(let asset):
                    switch action {
                    case .copy:
                        state.toast = .copiedToClipboardSucceeded
                        return .run(operation: { _ in _ = clipboardClient.saveImageData(asset.data) })
                    case .save(let page):
                        #if os(macOS)
                        let suggestedName = State.suggestedPageFileName(
                            gid: state.gallery.id,
                            page: page,
                            pageCount: state.gallery.pageCount
                        )
                        return .run { send in
                            let saveResult = await imageClient.saveImageData(asset.data, suggestedName)
                            await send(.saveImageDone(saveResult))
                        }
                        #else
                        _ = page
                        return .run { send in
                            let success = await imageClient.saveImageDataToPhotoLibrary(asset.data)
                            await send(.saveImageDone(success ? .saved : .failed))
                        }
                        #endif
                    case .share:
                        let shareItem: ShareItem = asset.isAnimated
                            ? .data(asset.data)
                            : .image(asset.image)
                        return .send(.presentShare(.init(value: shareItem)))
                    }
                case .failure(let error):
                    #if os(macOS)
                    let appError = (error as? AppError) ?? .networkingFailed
                    state.toast = .error(Self.saveImageErrorInfo(
                        error: appError,
                        gid: state.gallery.id,
                        actionTitle: String(localized: Self.actionTitle(for: action))
                    ))
                    #else
                    _ = error
                    state.toast = .error()
                    #endif
                    return .none
                }

            default:
                return .none
            }
        }
    }

    /// Ends a capture route on the reading screen, which shows the reader with its control panel,
    /// with the action a tap on the page sends. The reading-live-text screen keeps the panel hidden
    /// over its Live Text. Only a capture launch has a route, and only in DEBUG builds.
    private func captureRouteEffect(gid: String) -> Effect<Action> {
        guard case .reading(let gallery, _) = appLaunchAutomationClient.current()?.captureRoute,
              gallery.id == gid
        else {
            return .none
        }
        return .send(.toggleShowsPanel)
    }

    private static func actionTitle(for action: ImageAction) -> LocalizedStringResource {
        switch action {
        case .copy: .copy
        case .save: .save
        case .share: .RLocalizable.share
        }
    }

    private static func saveImageErrorInfo(
        error: AppError,
        gid: String,
        actionTitle: String
    ) -> ErrorInfo {
        let reason = error.alertText.isEmpty ? error.localizedDescription : error.alertText
        var context: Context = [
            .action: AnyHashableBox(actionTitle),
            .reason: AnyHashableBox(reason)
        ]
        if !gid.isEmpty,
           gid.utf8.allSatisfy({ (48...57).contains($0) }),
           let galleryID = Int(gid) {
            context[.gid] = AnyHashableBox(galleryID)
        }
        return ErrorInfo(error: error, context: context)
    }
}
