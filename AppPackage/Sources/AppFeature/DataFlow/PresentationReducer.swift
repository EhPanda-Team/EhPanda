import AnalyticsClient
import AppComponents
import AppModels
import AppTools
import ClipboardClient
import ComposableArchitecture
import GalleryFeature
import HapticsClient
import NetworkingFeature
import Sharing
import SwiftUI
import UserDefaultsClient

@Reducer
struct PresentationReducer {
    private enum CancelID {
        case fetchGallery
    }

    @Reducer
    enum Destination {
        @ReducerCaseIgnored
        case errorInfo(ErrorInfo)
        @ReducerCaseIgnored
        case setting(EquatableVoid)
        @ReducerCaseIgnored
        case newDawn(Greeting)
    }

    struct PendingGalleryLink: Equatable, Sendable {
        let url: URL
        let gallery: Gallery
    }

    @CasePathable
    enum Delegate: Equatable, Sendable {
        case pushDeepLinkGallery(gallery: Gallery, deepLink: GalleryDeepLink?)
        case openErrorInfoWindow(ErrorInfo)
        case openNewDawnWindow(Greeting)
        case openLogin
    }

    @ObservableState
    struct State: Equatable {
        @Presents var toast: AppAlertState<Never>?
        // The deep-link/clipboard gallery, presented modally as the root of its own gallery stack
        // when the platform uses modal presentation.
        @Presents var gallery: GallerySheetReducer.State?
        @Presents var destination: Destination.State?
        var isAwaitingGalleryDismissal = false
        var pendingGalleryLink: PendingGalleryLink?
        var usesMacWindowRouting: Bool
        var pushesGalleryDeepLinks: Bool

        init(usesMacWindowRouting: Bool? = nil, pushesGalleryDeepLinks: Bool? = nil) {
            let resolvedMacWindowRouting: Bool
            if let usesMacWindowRouting {
                resolvedMacWindowRouting = usesMacWindowRouting
            } else {
                #if os(macOS)
                resolvedMacWindowRouting = true
                #else
                resolvedMacWindowRouting = false
                #endif
            }
            self.usesMacWindowRouting = resolvedMacWindowRouting

            if let pushesGalleryDeepLinks {
                self.pushesGalleryDeepLinks = pushesGalleryDeepLinks
            } else if let usesMacWindowRouting {
                self.pushesGalleryDeepLinks = usesMacWindowRouting
            } else {
                #if os(macOS) || os(visionOS)
                self.pushesGalleryDeepLinks = true
                #else
                self.pushesGalleryDeepLinks = false
                #endif
            }
        }
    }

    enum Action: BindableAction {
        case binding(BindingAction<State>)
        case delegate(Delegate)
        case toast(PresentationAction<Never>)
        case destination(PresentationAction<Destination.Action>)
        case gallery(PresentationAction<GallerySheetReducer.Action>)
        case presentErrorInfo(ErrorInfo)
        case presentSetting
        case presentNewDawn(Greeting)
        case presentGalleryDetail(
            gallery: Gallery,
            downloaded: DownloadedGallery?,
            heroOrigin: GalleryHeroID? = nil
        )

        case detectClipboardURL
        case openGalleryFromClipboard
        case galleryDismissalCompleted
        case handleDeepLink(URL)
        case handleGalleryLink(url: URL, gallery: Gallery)

        case updateReadingProgress(gid: String, token: String, progress: Int)

        case fetchGallery(url: URL, isGalleryImageURL: Bool)
        case fetchGalleryDone(url: URL, result: Result<Gallery, AppError>)
        case fetchGreetingDone(Result<Greeting, AppError>)
    }

    @Dependency(\.userDefaultsClient) private var userDefaultsClient
    @Dependency(\.clipboardClient) private var clipboardClient
    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.date) private var date

    var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .gallery(.presented(.delegate(.openLogin))):
                if !state.usesMacWindowRouting {
                    state.gallery = nil
                }
                return .send(.delegate(.openLogin))

            case .binding, .delegate, .toast, .destination, .gallery:
                return .none

            case .presentErrorInfo(let errorInfo):
                // Deliberately emits no analytics signal. This is the user drilling into a toast whose
                // error was already counted when the toast turned into an error toast; emitting here would
                // double-count every error a curious user inspects and skew the distribution toward errors
                // with interesting details. Do not add one here for symmetry with the other presentation
                // cases (T-14-13).
                if state.usesMacWindowRouting {
                    return .send(.delegate(.openErrorInfoWindow(errorInfo)))
                }
                state.destination = .errorInfo(errorInfo)
                return .none

            case .presentSetting:
                guard !state.usesMacWindowRouting else { return .none }
                state.destination = .setting(.init())
                return .none

            case .presentNewDawn(let greeting):
                if state.usesMacWindowRouting {
                    return .send(.delegate(.openNewDawnWindow(greeting)))
                }
                state.destination = .newDawn(greeting)
                return .none

            case .presentGalleryDetail(let gallery, let download, let heroOrigin):
                if state.pushesGalleryDeepLinks {
                    return .send(.delegate(.pushDeepLinkGallery(
                        gallery: download?.gallery ?? gallery,
                        deepLink: nil
                    )))
                }
                // A gallery opened from a tab in a window regular in both dimensions: modal detail
                // rooting its own gallery stack, seeded from the local download when one exists so
                // it renders offline, otherwise from the tapped gallery.
                // Derive the analytics payload from the same source the detail is seeded from — the
                // download's gallery projection or the tapped gallery — so this fifth (modal) entry
                // path emits an identical `galleryDetailOpened` shape to the four push paths.
                let sourceGallery = download?.gallery ?? gallery
                if let download {
                    state.gallery = .init(gallery: .init(seededFrom: download, heroOrigin: heroOrigin))
                } else {
                    state.gallery = .init(gallery: .init(gallery: gallery, heroOrigin: heroOrigin))
                }
                // Presenting the modal is what starts its load — the reducer-side replacement for
                // the detail view's former `onAppear`.
                return .merge(
                    .send(.gallery(.presented(.onPresented))),
                    // Payload is a closed `Category` plus exact per-namespace tag counts — no
                    // identifier, no title, no URL. `TagNamespaceCounts` and `Category` are the same
                    // audited, content-free reduction entry points the push paths use (D-06, D-09).
                    .run(operation: { _ in
                        analyticsClient.send(.galleryDetailOpened(
                            category: sourceGallery.category,
                            tagNamespaces: TagNamespaceCounts(tags: sourceGallery.tags)
                        ))
                    })
                )

            case .detectClipboardURL:
                let currentChangeCount = clipboardClient.changeCount()
                guard currentChangeCount != userDefaultsClient
                        .getValue(.clipboardChangeCount) else { return .none }
                var effects: [Effect<Action>] = [
                    .run(operation: { _ in userDefaultsClient.setValue(currentChangeCount, .clipboardChangeCount) })
                ]
                if let url = clipboardClient.url(), GalleryURLParser.parse(url) != nil {
                    effects.append(.send(.handleDeepLink(url)))
                }
                return .merge(effects)

            case .openGalleryFromClipboard:
                guard let url = clipboardClient.url() else {
                    let errorInfo = ErrorInfo(
                        error: .unsupportedDeepLink,
                        context: .unsupportedLink()
                    )
                    state.toast = .error(errorInfo)
                    return .none
                }
                return .send(.handleDeepLink(url))

            case .galleryDismissalCompleted:
                guard state.isAwaitingGalleryDismissal else { return .none }
                state.isAwaitingGalleryDismissal = false
                guard let pendingGalleryLink = state.pendingGalleryLink else { return .none }
                state.pendingGalleryLink = nil
                return .send(.handleGalleryLink(
                    url: pendingGalleryLink.url,
                    gallery: pendingGalleryLink.gallery
                ))

            case .handleDeepLink(let url):
                guard let route = GalleryURLParser.parse(url) else {
                    let errorInfo = ErrorInfo(
                        error: .unsupportedDeepLink,
                        context: .unsupportedLink(url: url)
                    )
                    state.toast = .error(errorInfo)
                    return .none
                }
                if state.gallery != nil {
                    state.isAwaitingGalleryDismissal = true
                    state.gallery = nil
                }
                if state.isAwaitingGalleryDismissal {
                    // A later deep link supersedes any fetched link still waiting for the same
                    // dismissal completion. Its in-flight fetch also replaces the previous one.
                    state.pendingGalleryLink = nil
                }
                // Always fetch the gallery so the pushed detail is seeded from it.
                return .send(.fetchGallery(url: route.url, isGalleryImageURL: route.isGalleryImageURL))

            case .handleGalleryLink(let url, let gallery):
                let route = GalleryURLParser.parse(url)
                let deepLink = GalleryDeepLink(pageIndex: route?.pageIndex, commentID: route?.commentID)
                var effects = [Effect<Action>]()
                if let pageIndex = route?.pageIndex {
                    effects.append(.send(.updateReadingProgress(
                        gid: gallery.id, token: gallery.token, progress: pageIndex
                    )))
                }
                if state.pushesGalleryDeepLinks {
                    effects.append(.send(.delegate(.pushDeepLinkGallery(gallery: gallery, deepLink: deepLink))))
                } else {
                    state.gallery = .init(gallery: .init(gallery: gallery, pendingDeepLink: deepLink))
                    // The deep-link/clipboard entry constructs its detail here, so it carries the load
                    // send too — the same presentation seam as the tap path, no view `onAppear`.
                    effects.append(.send(.gallery(.presented(.onPresented))))
                }
                effects.append(.run(operation: { _ in await hapticsClient.generateFeedback(.light) }))
                return .merge(effects)

            case let .updateReadingProgress(gid, token, progress):
                // The linked gallery is in scope, so persist the real token — the entry resolves
                // immediately rather than waiting for the detail screen to backfill it. Invalid
                // gid/token records are rejected inside the shared mutator.
                @Shared(.galleryHistory) var galleryHistory
                $galleryHistory.withLock {
                    $0.updateReadingProgress(gid: gid, token: token, progress: progress, date: date.now)
                }
                return .none

            case .fetchGallery(let url, let isGalleryImageURL):
                state.toast = .loading()
                return .run { send in
                    do throws(AppError) {
                        let gallery = try await GalleryReverseRequest(
                            url: url,
                            isGalleryImageURL: isGalleryImageURL
                        )
                        .response()
                        await send(.fetchGalleryDone(url: url, result: .success(gallery)))
                    } catch {
                        guard Task.isCancelled == false else { return }
                        await send(.fetchGalleryDone(url: url, result: .failure(error)))
                    }
                }
                .cancellable(id: CancelID.fetchGallery, cancelInFlight: true)

            case .fetchGalleryDone(let url, let result):
                switch result {
                case .success(let gallery):
                    state.toast = nil
                    if state.isAwaitingGalleryDismissal {
                        state.pendingGalleryLink = .init(url: url, gallery: gallery)
                        return .none
                    }
                    return .send(.handleGalleryLink(url: url, gallery: gallery))
                case .failure(let error):
                    let context = Context.galleryFailure(
                        url: url,
                        action: String(localized: .loadGallery),
                        reason: error.localizedDescription
                    )
                    let errorInfo = ErrorInfo(error: error, context: context)
                    state.toast = .error(errorInfo)
                    return .none
                }

            case .fetchGreetingDone(let result):
                if case .success(let greeting) = result, !greeting.gainedNothing {
                    return .send(.presentNewDawn(greeting))
                }
                return .none
            }
        }
        .haptics(
            unwrapping: \.destination,
            case: \.newDawn,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$gallery, action: \.gallery, destination: GallerySheetReducer.init)
        .ifLet(\.$toast, action: \.toast)
        .signalsErrors(of: \.toast?.errorInfo?.error, on: .deepLink)
    }
}

extension PresentationReducer.Destination.State: Equatable, Sendable {}
extension PresentationReducer.Destination.Action: Equatable, Sendable {}
