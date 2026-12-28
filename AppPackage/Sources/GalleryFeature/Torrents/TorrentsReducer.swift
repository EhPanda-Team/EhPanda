import AnalyticsClient
public import AppComponents
public import AppModels
import ClipboardClient
public import ComposableArchitecture
public import FileClient
public import Foundation
import HapticsClient
import NetworkingFeature
import Sharing

@Reducer
public struct TorrentsReducer: Sendable {
    @Reducer
    public enum Destination {
        @ReducerCaseIgnored
        case share(URL)
        @ReducerCaseIgnored
        case errorInfo(ErrorInfo)
    }

    private enum CancelID {
        case fetchTorrent, fetchGalleryTorrents
    }

    @ObservableState
    public struct State: Equatable {
        @SharedReader(.setting) public var setting: Setting
        @Presents public var toast: AppAlertState<Never>?
        @Presents public var destination: Destination.State?
        public var torrents = [GalleryTorrent]()
        public var loadingState: LoadingState = .idle
    }

    public enum Action: BindableAction, Equatable {
        case binding(BindingAction<State>)
        case toast(PresentationAction<Never>)
        case destination(PresentationAction<Destination.Action>)
        case presentShare(URL)
        case presentErrorInfo(ErrorInfo)

        case copyText(String)
        case presentTorrentActivity(hash: String, data: Data)
        case presentTorrentSavePanel(fileName: String, data: Data)
        case saveTorrentDone(FileSaveResult)

        case fetchTorrent(hash: String, fileName: String, url: URL)
        case fetchTorrentDone(hash: String, fileName: String, result: Result<Data, AppError>)
        case fetchGalleryTorrents(gid: String, token: String)
        case fetchGalleryTorrentsDone(Result<[GalleryTorrent], AppError>)
    }

    @Dependency(\.clipboardClient) private var clipboardClient
    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.fileClient) private var fileClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .toast:
                return .none

            case .destination:
                return .none

            case .presentShare(let url):
                state.destination = .share(url)
                return .none

            case .presentErrorInfo(let errorInfo):
                state.destination = .errorInfo(errorInfo)
                return .none

            case .copyText(let magnetURL):
                state.toast = .copiedToClipboardSucceeded
                return .merge(
                    .run(operation: { _ in clipboardClient.saveText(magnetURL) }),
                    .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                )

            case .presentTorrentActivity(let hash, let data):
                return .run { send in
                    if let url = await fileClient.saveTorrent(hash: hash, data: data) {
                        await send(.presentShare(url))
                    }
                }

            case .presentTorrentSavePanel(let fileName, let data):
                return .run { send in
                    let result = await fileClient.saveTorrentWithPanel(fileName, data)
                    await send(.saveTorrentDone(result))
                }

            case .saveTorrentDone(let result):
                switch result {
                case .saved:
                    state.toast = .saved
                case .cancelled:
                    break
                case .failed(let reason):
                    state.toast = .error(
                        torrentErrorInfo(error: .fileOperationFailed(reason), reasonOverride: reason)
                    )
                }
                return .none

            case .fetchTorrent(let hash, let fileName, let torrentURL):
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await DataRequest(url: torrentURL).response()
                    }
                    await send(.fetchTorrentDone(hash: hash, fileName: fileName, result: result))
                }
                .cancellable(id: CancelID.fetchTorrent)

            case .fetchTorrentDone(let hash, let fileName, let result):
                #if os(macOS)
                switch result {
                case .success(let data) where !data.isEmpty:
                    let resolvedFileName = fileName.isEmpty ? "\(hash).torrent" : fileName
                    return .send(.presentTorrentSavePanel(fileName: resolvedFileName, data: data))
                case .success:
                    state.toast = .error(torrentErrorInfo(error: .parseFailed))
                    return .none
                case .failure(let error):
                    state.toast = .error(torrentErrorInfo(error: error))
                    return .none
                }
                #else
                if case .success(let data) = result, !data.isEmpty {
                    return .send(.presentTorrentActivity(hash: hash, data: data))
                }
                return .none
                #endif

            case .fetchGalleryTorrents(let gid, let token):
                guard state.loadingState != .loading else { return .none }
                state.loadingState = .loading
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await GalleryTorrentsRequest(
                            host: host,
                            gid: gid,
                            token: token
                        )
                        .response()
                    }
                    await send(.fetchGalleryTorrentsDone(result))
                }
                .cancellable(id: CancelID.fetchGalleryTorrents)

            case .fetchGalleryTorrentsDone(let result):
                state.loadingState = .idle
                switch result {
                case .success(let torrents):
                    guard !torrents.isEmpty else {
                        state.loadingState = .failed(.notFound)
                        return .none
                    }
                    state.torrents = torrents
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return .none
            }
        }
        .haptics(
            unwrapping: \.destination,
            case: \.share,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$toast, action: \.toast)
        .signalsErrors(of: \.loadingState.failed, on: .torrents)
    }

    private func torrentErrorInfo(error: AppError, reasonOverride: String? = nil) -> ErrorInfo {
        let reason = reasonOverride ?? (error.alertText.isEmpty ? error.localizedDescription : error.alertText)
        return ErrorInfo(
            error: error,
            context: [
                .action: AnyHashableBox(String(localized: .accessibilityDownload)),
                .reason: AnyHashableBox(reason)
            ]
        )
    }
}

extension TorrentsReducer.Destination.State: Equatable, Sendable {}
extension TorrentsReducer.Destination.Action: Equatable, Sendable {}
