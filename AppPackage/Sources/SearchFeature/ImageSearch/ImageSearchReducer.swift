public import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
public import Foundation
import HapticsClient
public import ImageSearchClient
public import Sharing

/// Handed from `ImageSearchReducer` to `SearchRootReducer` / `SearchReducer` once Stage 1 finishes.
public struct ImageSearchSession: Equatable, Hashable, Sendable {
    public let source: ImageSearchSource
    public let previewData: Data?

    public init(
        source: ImageSearchSource,
        previewData: Data? = nil
    ) {
        self.source = source
        self.previewData = previewData
    }
}

/// Inline Section 0 error banner states surfaced inside `ImageSearchView`.
public enum ImageSearchBannerError: Equatable, Hashable, Sendable {
    case rateLimited
    case exactFileRefused
    case refusedFile
    case networkFailed
    case signedOutExHentai
}

@Reducer
public struct ImageSearchReducer: Sendable {
    private enum CancelID: Hashable, Sendable {
        case prepare
        case upload
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case completed(ImageSearchSession)
        case openLogin
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @SharedReader(.setting) public var setting: Setting
        public var options: ImageSearchOptions
        public var isLoadingPickerItem = false
        public var rawPickedData: Data?
        public var preparedPayload: ImageSearchUploadPayload?
        public var previewData: Data?
        public var isUploading = false
        public var uploadProgress: Double?
        public var error: ImageSearchBannerError?
        public var errorFocusTrigger = 0

        public init(
            options: ImageSearchOptions = ImageSearchOptions(),
            previewData: Data? = nil
        ) {
            self.options = options
            self.previewData = previewData
        }

        public var canStartSearch: Bool {
            !isUploading
                && !isLoadingPickerItem
                && preparedPayload != nil
                && error != .exactFileRefused
                && error != .refusedFile
                && error != .signedOutExHentai
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case pickerLoadStarted
        case pickerLoadCompleted(Data?)
        case pickerLoadFailed
        case prepareImageDone(Result<PreparedImageSearch, ImageSearchError>)
        case enableSimilarityScanRecoveryTapped
        case searchButtonTapped
        case uploadEventReceived(ImageSearchUploadEvent)
        case uploadFailed(ImageSearchError)
        case cancelUploadTapped
        case loginButtonTapped
        case closeButtonTapped
        case delegate(Delegate)
    }

    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.dismiss) private var dismiss
    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.imageSearchClient) private var imageSearchClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .onPresented:
                if !hasExHentaiAuth(for: state.setting.galleryHost) {
                    state.error = .signedOutExHentai
                } else if state.error == .signedOutExHentai {
                    state.error = nil
                }
                return .none

            case .pickerLoadStarted:
                state.isLoadingPickerItem = true
                return .cancel(id: CancelID.prepare)

            case .pickerLoadCompleted(let data):
                state.isLoadingPickerItem = false
                guard let data, !data.isEmpty else {
                    state.rawPickedData = nil
                    state.preparedPayload = nil
                    state.previewData = nil
                    return failStage1(with: .refusedFile, state: &state)
                }
                state.rawPickedData = data
                return prepareEffect(rawData: data, useSimilarityScan: state.options.useSimilarityScan)

            case .pickerLoadFailed:
                state.isLoadingPickerItem = false
                state.rawPickedData = nil
                state.preparedPayload = nil
                state.previewData = nil
                return failStage1(with: .refusedFile, state: &state)

            case .prepareImageDone(.success(let prepared)):
                state.preparedPayload = prepared.payload
                state.previewData = prepared.previewData
                state.error = hasExHentaiAuth(for: state.setting.galleryHost) ? nil : .signedOutExHentai
                return .none

            case .prepareImageDone(.failure(let imageError)):
                state.preparedPayload = nil
                return failStage1(with: imageError, state: &state)

            case .enableSimilarityScanRecoveryTapped:
                if !hasExHentaiAuth(for: state.setting.galleryHost) {
                    state.error = .signedOutExHentai
                } else {
                    state.error = nil
                }
                if !state.options.useSimilarityScan {
                    state.options.useSimilarityScan = true
                    return .none
                }
                guard let rawData = state.rawPickedData else {
                    return .none
                }
                return prepareEffect(rawData: rawData, useSimilarityScan: true)

            case .searchButtonTapped:
                guard !state.isUploading, !state.isLoadingPickerItem else {
                    return .none
                }
                guard hasExHentaiAuth(for: state.setting.galleryHost) else {
                    return failStage1(with: .loginRequired, state: &state)
                }
                guard let payload = state.preparedPayload,
                      state.error != .exactFileRefused,
                      state.error != .refusedFile
                else {
                    return .none
                }
                state.isUploading = true
                state.uploadProgress = 0
                state.error = nil

                let host = state.setting.galleryHost
                let options = state.options
                return .run { send in
                    do {
                        var receivedCompleted = false
                        for try await event in imageSearchClient.upload(host, payload, options) {
                            if case .completed = event {
                                receivedCompleted = true
                            }
                            await send(.uploadEventReceived(event))
                        }
                        if !receivedCompleted && !Task.isCancelled {
                            await send(.uploadFailed(.networkFailed))
                        }
                    } catch let imageError as ImageSearchError {
                        await send(.uploadFailed(imageError))
                    } catch is CancellationError {
                        return
                    } catch {
                        await send(.uploadFailed(.networkFailed))
                    }
                }
                .cancellable(id: CancelID.upload, cancelInFlight: true)

            case .uploadEventReceived(.progress(let progress)):
                guard state.isUploading else {
                    return .none
                }
                state.uploadProgress = min(max(progress, 0), 1)
                return .none

            case .uploadEventReceived(.completed(let resultURL)):
                state.isUploading = false
                state.uploadProgress = nil
                state.error = nil
                state.rawPickedData = nil
                state.preparedPayload = nil
                let previewData = state.previewData
                state.previewData = nil
                let session = ImageSearchSession(
                    source: ImageSearchSource(resultURL: resultURL, options: state.options),
                    previewData: previewData
                )
                return .send(.delegate(.completed(session)))

            case .uploadFailed(let imageError):
                state.isUploading = false
                state.uploadProgress = nil
                return failStage1(with: imageError, state: &state)

            case .cancelUploadTapped:
                state.isUploading = false
                state.uploadProgress = nil
                return .cancel(id: CancelID.upload)

            case .loginButtonTapped:
                return .send(.delegate(.openLogin))

            case .closeButtonTapped:
                guard !state.isUploading else {
                    return .none
                }
                state.rawPickedData = nil
                state.preparedPayload = nil
                state.previewData = nil
                return .merge(
                    .cancel(id: CancelID.prepare),
                    .cancel(id: CancelID.upload),
                    .run { _ in await dismiss() }
                )

            case .delegate:
                return .none
            }
        }
        .onChange(of: \.options.useSimilarityScan) { _, newValue in
            Reduce { state, _ in
                guard !state.isUploading, let rawData = state.rawPickedData else {
                    return .none
                }
                return prepareEffect(rawData: rawData, useSimilarityScan: newValue)
            }
        }
    }

    private func prepareEffect(
        rawData: Data,
        useSimilarityScan: Bool
    ) -> Effect<Action> {
        .run { send in
            do {
                let prepared = try await imageSearchClient.prepareImage(rawData, useSimilarityScan)
                await send(.prepareImageDone(.success(prepared)))
            } catch let error as ImageSearchError {
                await send(.prepareImageDone(.failure(error)))
            } catch {
                await send(.prepareImageDone(.failure(.refusedFile)))
            }
        }
        .cancellable(id: CancelID.prepare, cancelInFlight: true)
    }

    private func failStage1(
        with error: ImageSearchError,
        state: inout State
    ) -> Effect<Action> {
        state.error = mapBannerError(error)
        state.errorFocusTrigger += 1
        return .run { _ in
            await hapticsClient.generateNotificationFeedback(.error)
        }
    }

    private func mapBannerError(_ error: ImageSearchError) -> ImageSearchBannerError {
        switch error {
        case .rateLimited:
            .rateLimited
        case .exactFileRefused:
            .exactFileRefused
        case .refusedFile:
            .refusedFile
        case .loginRequired:
            .signedOutExHentai
        case .networkFailed, .ipBanned, .cloudflareChallengeFailed:
            .networkFailed
        }
    }

    private func hasExHentaiAuth(for host: GalleryHost) -> Bool {
        guard host == .exhentai else { return true }
        let cookies = cookieClient.sessionCookies(for: host.url)
        let values = Dictionary(
            cookies.map({ ($0.name, $0.value) }),
            uniquingKeysWith: { _, latest in latest }
        )
        guard let memberID = values[Defaults.Cookie.ipbMemberId], !memberID.isEmpty,
              let passHash = values[Defaults.Cookie.ipbPassHash], !passHash.isEmpty,
              let igneous = values[Defaults.Cookie.igneous],
              !igneous.isEmpty,
              igneous != Defaults.Cookie.mystery
        else {
            return false
        }
        return true
    }
}
