import AnalyticsClient
import AppComponents
import AppLaunchAutomationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import HapticsClient
import ImageClient
@testable import ReadingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct MacReaderSaveTests {
    private static let pngBytes = Data([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82
    ])

    @Test
    func suggestedPageFileNameZeroPadsGalleryAndPage() {
        #expect(
            ReadingReducer.State.suggestedPageFileName(gid: "4217037", page: 6, pageCount: 24)
                == "4217037-006"
        )
        #expect(
            ReadingReducer.State.suggestedPageFileName(gid: "4217037", page: 1_200, pageCount: 1_500)
                == "4217037-1200"
        )
    }

    @MainActor
    @Test
    func canSaveCurrentPageReflectsLoadedImageState() async throws {
        let store = makeStore(initialPage: 2)
        #expect(store.state.canSaveCurrentPage == false)

        await store.send(.saveCurrentPage)
        await store.finish()

        let url = makeLocalPNGURL()
        await store.send(.fetchNormalImageURLsDone(
            index: 2,
            result: .success((imageURLs: [2: url], originalImageURLs: [:]))
        )) {
            $0.imageURLs = [2: url]
            for page in $0.previewConfig.batchRange(index: 2) {
                $0.imageURLLoadingStates[page] = .idle
            }
        }
        #expect(store.state.canSaveCurrentPage == false)

        let pixelSize = try #require(PagePixelSize(width: 1, height: 1))
        await store.send(.onWebImageSucceeded(2, pixelSize: pixelSize)) {
            $0.imageURLLoadingStates[2] = .idle
            $0.webImageLoadSuccessIndices.insert(2)
            $0.pageSizes[2] = KnownPageSize(
                pixelSize: pixelSize,
                source: .decodedImage
            )
        }
        await store.receive(\.captureCachedPage, 2)
        await store.finish()
        #expect(store.state.canSaveCurrentPage == true)
    }

    @MainActor
    @Test
    func saveCurrentPageShowsSavedToastOnSavedResult() async throws {
        let recordedName = LockIsolated<String?>(nil)
        let imageURL = try makeTempPNGFile()
        var state = makeInitialState(page: 6)
        state.imageURLs = [6: imageURL]
        state.webImageLoadSuccessIndices = [6]

        let store = makeStore(initialState: state) { client in
            client.saveImageData = { _, suggestedName in
                recordedName.withValue({ $0 = suggestedName })
                return .saved
            }
            client.saveImageDataToPhotoLibrary = { _ in true }
        }

        await store.send(.saveCurrentPage)
        await store.receive(\.saveImage)
        await store.receive(\.fetchImage)
        await store.receive(\.fetchImageDone)
        await store.receive(\.saveImageDone) {
            #if os(macOS)
            $0.toast = .saved
            #else
            $0.toast = .savedToPhotoLibrary
            #endif
        }
        await store.finish()

        #if os(macOS)
        #expect(recordedName.value == "4217037-006")
        #endif
    }

    @MainActor
    @Test
    func saveImageCancelledLeavesToastNil() async throws {
        let imageURL = try makeTempPNGFile()
        var state = makeInitialState(page: 6)
        state.imageURLs = [6: imageURL]
        state.webImageLoadSuccessIndices = [6]

        let store = makeStore(initialState: state) { client in
            client.saveImageData = { _, _ in .cancelled }
        }

        #if os(macOS)
        await store.send(.saveCurrentPage)
        await store.receive(\.saveImage)
        await store.receive(\.fetchImage)
        await store.receive(\.fetchImageDone)
        await store.receive(\.saveImageDone)
        #else
        await store.send(.saveImageDone(.cancelled))
        #endif
        await store.finish()

        #expect(store.state.toast == nil)
    }

    @MainActor
    @Test
    func saveImageFailedSetsDiagnosticErrorToast() async throws {
        let imageURL = try makeTempPNGFile()
        var state = makeInitialState(page: 6)
        state.imageURLs = [6: imageURL]
        state.webImageLoadSuccessIndices = [6]

        let store = makeStore(initialState: state) { client in
            client.saveImageData = { _, _ in .failed }
        }

        await store.send(.saveCurrentPage)
        await store.receive(\.saveImage)
        await store.receive(\.fetchImage)
        await store.receive(\.fetchImageDone)
        await store.receive(\.saveImageDone) {
            #if os(macOS)
            let error = AppError.fileOperationFailed("Save image")
            $0.toast = .error(
                ErrorInfo(
                    error: error,
                    context: [
                        .action: AnyHashableBox(String(localized: .save)),
                        .reason: AnyHashableBox(error.alertText),
                        .gid: AnyHashableBox(4_217_037)
                    ]
                )
            )
            #else
            $0.toast = .error()
            #endif
        }
        await store.finish()

        #if os(macOS)
        #expect(store.state.toast?.errorInfo != nil)
        #endif
    }

    @MainActor
    @Test
    func reloadCurrentPageClearsLoadedFlagAndRefetchesPage() async throws {
        let imageURL = try makeTempPNGFile()
        var state = makeInitialState(page: 6)
        state.imageURLs = [6: imageURL]
        state.webImageLoadSuccessIndices = [6]

        let store = makeStore(initialState: state)
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.reloadCurrentPage) {
            $0.webImageLoadSuccessIndices.remove(6)
        }
        await store.receive(\.refetchImageURLs, 6)
        await store.skipInFlightEffects(strict: false)
    }
}

private extension MacReaderSaveTests {
    static let gallery = Gallery(
        gid: "4217037",
        token: "abc123",
        title: "Save Test",
        rating: 4.5,
        tags: [],
        category: .doujinshi,
        pageCount: 24,
        postedDate: .init(timeIntervalSince1970: 0),
        coverURL: nil,
        galleryURL: URL(string: "https://example.com/g/4217037/abc123/")
    )

    @MainActor
    func makeInitialState(page: Int) -> ReadingReducer.State {
        var state = ReadingReducer.State(gallery: Self.gallery)
        state.position = ReaderPosition(page: page)
        return state
    }

    @MainActor
    func makeStore(
        initialPage: Int = 1,
        configureImageClient: @escaping (inout ImageClient) -> Void = { _ in }
    ) -> TestStoreOf<ReadingReducer> {
        makeStore(initialState: makeInitialState(page: initialPage), configureImageClient: configureImageClient)
    }

    @MainActor
    func makeStore(
        initialState: ReadingReducer.State,
        configureImageClient: @escaping (inout ImageClient) -> Void = { _ in }
    ) -> TestStoreOf<ReadingReducer> {
        let storage = InMemoryStorage()
        var client = ImageClient.noop
        configureImageClient(&client)
        return withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            TestStore(
                initialState: initialState,
                reducer: ReadingReducer.init,
                withDependencies: {
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.continuousClock = TestClock()
                    $0.cookieClient = .noop
                    $0.date = .constant(.init(timeIntervalSince1970: 1_000))
                    $0.defaultInMemoryStorage = storage
                    $0.downloadClient = .noop
                    $0.hapticsClient = .noop
                    $0.imageClient = client
                }
            )
        }
    }

    func makeLocalPNGURL() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "MacReaderSaveTests-\(UUID().uuidString).png")
    }

    func makeTempPNGFile() throws -> URL {
        let url = makeLocalPNGURL()
        try Self.pngBytes.write(to: url, options: .atomic)
        return url
    }
}
