import AnalyticsClient
public import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
public import Foundation
import HapticsClient
public import NetworkingFeature
import Resources
public import Sharing

@Reducer
public struct ArchivesReducer: Sendable {
    private enum CancelID {
        case fetchArchive, fetchArchiveFunds, fetchDownloadResponse
    }

    @ObservableState
    public struct State: Equatable {
        @Shared(.user) public var user: User
        @Presents public var toast: AppAlertState<Never>?
        public var selectedArchive: GalleryArchive.HathArchive?

        public var loadingState: LoadingState = .idle
        public var hathArchives = [GalleryArchive.HathArchive]()
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case openLogin
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case delegate(Delegate)
        case toast(PresentationAction<Never>)

        case loginButtonTapped
        case syncGalleryFunds(galleryPoints: String, credits: String)

        case fetchArchive(gid: String, galleryURL: URL, archiveURL: URL)
        case fetchArchiveDone(gid: String, galleryURL: URL, result: Result<GalleryArchiveResponse, AppError>)
        case fetchArchiveFunds(gid: String, galleryURL: URL)
        case fetchArchiveFundsDone(Result<(galleryPoints: String, credits: String), AppError>)
        case fetchDownloadResponse(URL)
        case fetchDownloadResponseDone(Result<String, AppError>)
    }

    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.cookieClient) private var cookieClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .delegate:
                return .none

            case .toast:
                return .none

            case .loginButtonTapped:
                return .send(.delegate(.openLogin))

            case .syncGalleryFunds(let galleryPoints, let credits):
                state.$user.withLock {
                    $0.galleryPoints = galleryPoints
                    $0.credits = credits
                }
                return .none

            case .fetchArchive(let gid, let galleryURL, let archiveURL):
                guard cookieClient.didLogin else {
                    state.loadingState = .idle
                    return .none
                }
                guard state.loadingState != .loading else { return .none }
                state.loadingState = .loading
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await GalleryArchiveRequest(archiveURL: archiveURL)
                            .response()
                    }
                    await send(.fetchArchiveDone(gid: gid, galleryURL: galleryURL, result: result))
                }
                .cancellable(id: CancelID.fetchArchive)

            case .fetchArchiveDone(let gid, let galleryURL, let result):
                state.loadingState = .idle
                switch result {
                case .success(let response):
                    guard !response.archive.hathArchives.isEmpty else {
                        state.loadingState = .failed(.notFound)
                        return .none
                    }
                    state.hathArchives = response.archive.hathArchives
                    if let galleryPoints = response.galleryPoints, let credits = response.credits {
                        return .send(.syncGalleryFunds(galleryPoints: galleryPoints, credits: credits))
                    } else if cookieClient.isSameAccount {
                        return .send(.fetchArchiveFunds(gid: gid, galleryURL: galleryURL))
                    } else {
                        return .none
                    }
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return .none

            case .fetchArchiveFunds(let gid, let galleryURL):
                guard let galleryURL = galleryURL.replaceHost(
                    to: Defaults.URL.ehentai.host(percentEncoded: false)
                ) else {
                    return .none
                }
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await GalleryArchiveFundsRequest(
                            gid: gid,
                            galleryURL: galleryURL
                        )
                        .response()
                    }
                    await send(.fetchArchiveFundsDone(result))
                }
                .cancellable(id: CancelID.fetchArchiveFunds)

            case .fetchArchiveFundsDone(let result):
                if case .success(let (galleryPoints, credits)) = result {
                    return .send(.syncGalleryFunds(galleryPoints: galleryPoints, credits: credits))
                }
                return .none

            case .fetchDownloadResponse(let archiveURL):
                guard let selectedArchive = state.selectedArchive,
                      state.toast != .communicating
                else { return .none }
                state.toast = .communicating
                return .run {send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await SendDownloadCommandRequest(
                            archiveURL: archiveURL,
                            resolution: selectedArchive.resolution.parameter
                        )
                        .response()
                    }
                    await send(.fetchDownloadResponseDone(result))
                }
                .cancellable(id: CancelID.fetchDownloadResponse)

            case .fetchDownloadResponseDone(let result):
                let isSuccess: Bool
                switch result {
                case .success(let response):
                    switch response {
                    case String(localized: .Constant.responseHathClientNotFound):
                        state.toast = .error(caption: .hathClientNotFound)
                        isSuccess = false
                    case String(localized: .Constant.responseHathClientNotOnline):
                        state.toast = .error(caption: .hathClientNotOnline)
                        isSuccess = false
                    case String(localized: .Constant.responseInvalidResolution):
                        state.toast = .error(caption: .invalidResolution)
                        isSuccess = false
                    default:
                        state.toast = .success(caption: response)
                        isSuccess = true
                    }
                case .failure:
                    state.toast = .error()
                    isSuccess = false
                }
                return .run { _ in
                    await hapticsClient.generateNotificationFeedback(isSuccess ? .success : .error)
                }
            }
        }
        .ifLet(\.$toast, action: \.toast)
        .signalsErrors(of: \.loadingState.failed, on: .archives)
    }
}
