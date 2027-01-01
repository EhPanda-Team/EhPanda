import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
import HapticsClient
import ImageSearchClient
@testable import SearchFeature
import Sharing
import Synchronization
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ImageSearchReducerTests {
    @MainActor
    @Test
    func defaultOptionsAndReadyStateAfterPreparation() async {
        let prepared = makePrepared(filename: "image.jpg")
        let rawBytes = Data([0x01, 0x02, 0x03])

        let store = TestStore(
            initialState: ImageSearchReducer.State(),
            reducer: ImageSearchReducer.init
        ) {
            $0.cookieClient = .noop
            $0.imageSearchClient.prepareImage = { data, similarity in
                #expect(data == rawBytes)
                #expect(similarity == true)
                return prepared
            }
        }

        #expect(store.state.options == ImageSearchOptions(useSimilarityScan: true, onlySearchCovers: false))
        #expect(!store.state.canStartSearch)

        await store.send(.pickerLoadStarted) {
            $0.isLoadingPickerItem = true
        }
        await store.send(.pickerLoadCompleted(rawBytes)) {
            $0.isLoadingPickerItem = false
            $0.rawPickedData = rawBytes
        }
        await store.receive(\.prepareImageDone.success) {
            $0.preparedPayload = prepared.payload
            $0.previewData = prepared.previewData
        }
        #expect(store.state.canStartSearch)
    }

    @MainActor
    @Test
    func exactFileRefusalAndOneTapSimilarityRecovery() async {
        let rawBytes = Data("heic-bytes".utf8)
        let recovered = makePrepared(filename: "image.jpg")
        let haptics = Mutex([HapticNotification]())

        let store = TestStore(
            initialState: {
                var state = ImageSearchReducer.State()
                state.rawPickedData = rawBytes
                state.preparedPayload = makePrepared(filename: "image.jpg").payload
                state.previewData = Data([0xAA])
                return state
            }(),
            reducer: ImageSearchReducer.init
        ) {
            $0.cookieClient = .noop
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { feedback in
                    haptics.withLock {
                        $0.append(feedback)
                    }
                }
            )
            $0.imageSearchClient.prepareImage = { _, similarity in
                if similarity {
                    return recovered
                }
                throw ImageSearchError.exactFileRefused
            }
        }

        await store.send(.binding(.set(\.options.useSimilarityScan, false))) {
            $0.options.useSimilarityScan = false
        }
        await store.receive(\.prepareImageDone.failure) {
            $0.preparedPayload = nil
            $0.error = .exactFileRefused
            $0.errorFocusTrigger = 1
        }
        #expect(!store.state.canStartSearch)
        #expect(haptics.withLock({ $0 }) == [.error])

        await store.send(.enableSimilarityScanRecoveryTapped) {
            $0.options.useSimilarityScan = true
            $0.error = nil
        }
        await store.receive(\.prepareImageDone.success) {
            $0.preparedPayload = recovered.payload
            $0.previewData = recovered.previewData
        }
        #expect(store.state.canStartSearch)
    }

    @MainActor
    @Test
    func uploadProgressCompletionClearsRawBytesAndEmitsSession() async throws {
        let resultURL = try #require(
            URL(string: "https://e-hentai.org/?f_shash=0123456789abcdef0123456789abcdef01234567")
        )
        let rawBytes = Data([0x10, 0x20, 0x30])
        let prepared = makePrepared(filename: "image.jpg")

        let store = TestStore(
            initialState: {
                var state = ImageSearchReducer.State()
                state.rawPickedData = rawBytes
                state.preparedPayload = prepared.payload
                state.previewData = prepared.previewData
                return state
            }(),
            reducer: ImageSearchReducer.init
        ) {
            $0.cookieClient = .noop
            $0.imageSearchClient.upload = { _, _, _ in
                AsyncThrowingStream { continuation in
                    continuation.yield(.progress(0.25))
                    continuation.yield(.progress(0.75))
                    continuation.yield(.completed(resultURL))
                    continuation.finish()
                }
            }
        }

        await store.send(.searchButtonTapped) {
            $0.isUploading = true
            $0.uploadProgress = 0
        }
        await store.receive(\.uploadEventReceived) {
            $0.uploadProgress = 0.25
        }
        await store.receive(\.uploadEventReceived) {
            $0.uploadProgress = 0.75
        }
        await store.receive(\.uploadEventReceived) {
            $0.isUploading = false
            $0.uploadProgress = nil
            $0.rawPickedData = nil
            $0.preparedPayload = nil
            $0.previewData = nil
        }
        await store.receive { action in
            guard case .delegate(.completed(let session)) = action else {
                return false
            }
            return session == ImageSearchSession(
                source: ImageSearchSource(
                    resultURL: resultURL,
                    options: ImageSearchOptions()
                ),
                previewData: prepared.previewData
            )
        }
    }

    @MainActor
    @Test
    func cancelUploadAbortsAndPreservesPhotoAndOptions() async {
        let rawBytes = Data([0x01, 0x02])
        let prepared = makePrepared(filename: "image.png")
        let options = ImageSearchOptions(useSimilarityScan: false, onlySearchCovers: true)
        let cancelled = LockIsolated(false)

        let store = TestStore(
            initialState: {
                var state = ImageSearchReducer.State(options: options)
                state.rawPickedData = rawBytes
                state.preparedPayload = prepared.payload
                state.previewData = prepared.previewData
                return state
            }(),
            reducer: ImageSearchReducer.init
        ) {
            $0.cookieClient = .noop
            $0.imageSearchClient.upload = { _, _, _ in
                AsyncThrowingStream { continuation in
                    continuation.yield(.progress(0.4))
                    continuation.onTermination = { _ in
                        cancelled.setValue(true)
                    }
                }
            }
        }

        await store.send(.searchButtonTapped) {
            $0.isUploading = true
            $0.uploadProgress = 0
        }
        await store.receive(\.uploadEventReceived) {
            $0.uploadProgress = 0.4
        }
        await store.send(.cancelUploadTapped) {
            $0.isUploading = false
            $0.uploadProgress = nil
        }

        #expect(cancelled.value)
        #expect(store.state.rawPickedData == rawBytes)
        #expect(store.state.preparedPayload == prepared.payload)
        #expect(store.state.previewData == prepared.previewData)
        #expect(store.state.options == options)
    }

    @MainActor
    @Test(arguments: [
        (ImageSearchError.rateLimited, ImageSearchBannerError.rateLimited, true),
        (ImageSearchError.networkFailed, ImageSearchBannerError.networkFailed, true),
        (ImageSearchError.refusedFile, ImageSearchBannerError.refusedFile, false)
    ])
    func uploadErrorsMapCleanlyAndPreserveRetryability(
        uploadError: ImageSearchError,
        expectedBanner: ImageSearchBannerError,
        expectedCanRetry: Bool
    ) async {
        let prepared = makePrepared(filename: "image.jpg")
        let haptics = Mutex([HapticNotification]())

        let store = TestStore(
            initialState: {
                var state = ImageSearchReducer.State()
                state.rawPickedData = Data([0x01])
                state.preparedPayload = prepared.payload
                state.previewData = prepared.previewData
                return state
            }(),
            reducer: ImageSearchReducer.init
        ) {
            $0.cookieClient = .noop
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { feedback in
                    haptics.withLock {
                        $0.append(feedback)
                    }
                }
            )
            $0.imageSearchClient.upload = { _, _, _ in
                AsyncThrowingStream { $0.finish(throwing: uploadError) }
            }
        }

        await store.send(.searchButtonTapped) {
            $0.isUploading = true
            $0.uploadProgress = 0
        }
        await store.receive(\.uploadFailed) {
            $0.isUploading = false
            $0.uploadProgress = nil
            $0.error = expectedBanner
            $0.errorFocusTrigger = 1
        }
        #expect(store.state.canStartSearch == expectedCanRetry)
        #expect(haptics.withLock({ $0 }) == [.error])
    }

    @MainActor
    @Test
    func signedOutExHentaiShowsPromptAndRoutesLoginDelegate() async {
        @Shared(.setting) var setting
        $setting.withLock {
            $0.galleryHost = .exhentai
        }

        let store = TestStore(
            initialState: ImageSearchReducer.State(),
            reducer: ImageSearchReducer.init
        ) {
            $0.cookieClient = .noop
        }

        await store.send(.onPresented) {
            $0.error = .signedOutExHentai
        }
        #expect(!store.state.canStartSearch)

        await store.send(.loginButtonTapped)
        await store.receive(\.delegate.openLogin)
    }

    private func makePrepared(filename: String) -> PreparedImageSearch {
        PreparedImageSearch(
            payload: ImageSearchUploadPayload(
                data: Data([0xFF, 0xD8, 0xFF, 0xD9]),
                filename: filename,
                mimeType: filename.hasSuffix(".png") ? "image/png" : "image/jpeg"
            ),
            previewData: Data([0x01, 0x02])
        )
    }
}
