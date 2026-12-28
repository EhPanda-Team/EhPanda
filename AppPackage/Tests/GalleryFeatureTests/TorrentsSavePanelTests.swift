import AppComponents
import AppModels
import ComposableArchitecture
import FileClient
import Foundation
@testable import GalleryFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct TorrentsSavePanelTests {
    @MainActor
    @Test
    func savePanelSuccessShowsSavedToast() async {
        let data = Data("torrent bytes".utf8)
        let store = TestStore(initialState: TorrentsReducer.State(), reducer: TorrentsReducer.init) {
            $0.fileClient.saveTorrentWithPanel = { fileName, payload in
                #expect(fileName == "Sample [2400x].torrent")
                #expect(payload == data)
                return .saved
            }
        }

        await store.send(.presentTorrentSavePanel(fileName: "Sample [2400x].torrent", data: data))
        await store.receive(.saveTorrentDone(.saved)) {
            $0.toast = .saved
        }
    }

    @MainActor
    @Test
    func savePanelCancelStaysSilentWithoutToast() async {
        let data = Data("torrent bytes".utf8)
        let store = TestStore(initialState: TorrentsReducer.State(), reducer: TorrentsReducer.init) {
            $0.fileClient.saveTorrentWithPanel = { _, _ in .cancelled }
        }

        await store.send(.presentTorrentSavePanel(fileName: "Sample.torrent", data: data))
        await store.receive(.saveTorrentDone(.cancelled))
        #expect(store.state.toast == nil)
    }

    @MainActor
    @Test
    func savePanelFailureShowsPersistentDiagnosticToastAndOpensErrorInfo() async throws {
        let data = Data("torrent bytes".utf8)
        let store = TestStore(initialState: TorrentsReducer.State(), reducer: TorrentsReducer.init) {
            $0.fileClient.saveTorrentWithPanel = { _, _ in .failed("Disk full") }
        }

        await store.send(.presentTorrentSavePanel(fileName: "Sample.torrent", data: data))
        await store.receive(.saveTorrentDone(.failed("Disk full"))) {
            let expectedInfo = ErrorInfo(
                error: .fileOperationFailed("Disk full"),
                context: [
                    .action: AnyHashableBox(String(localized: .accessibilityDownload)),
                    .reason: AnyHashableBox("Disk full")
                ]
            )
            $0.toast = .error(expectedInfo)
        }

        let errorInfo = try #require(store.state.toast?.errorInfo)
        await store.send(.presentErrorInfo(errorInfo)) {
            $0.destination = .errorInfo(errorInfo)
        }
    }

    @Test
    func sanitizesTorrentFileNames() {
        #expect(FileClient.sanitizedTorrentFileName("Sample [2400x].torrent") == "Sample [2400x].torrent")
        #expect(FileClient.sanitizedTorrentFileName("Sample") == "Sample.torrent")
        #expect(FileClient.sanitizedTorrentFileName("folder/name:part") == "folder-name-part.torrent")
        #expect(FileClient.sanitizedTorrentFileName("   ") == "download.torrent")
    }

    #if os(macOS)
    @MainActor
    @Test
    func macFetchTorrentDoneRoutesToSavePanelAndSurfacesNetworkErrors() async {
        let data = Data("torrent bytes".utf8)
        let store = TestStore(initialState: TorrentsReducer.State(), reducer: TorrentsReducer.init) {
            $0.fileClient.saveTorrentWithPanel = { fileName, payload in
                #expect(fileName == "Sample [2400x].torrent")
                #expect(payload == data)
                return .saved
            }
        }

        await store.send(
            .fetchTorrentDone(hash: "abc", fileName: "Sample [2400x].torrent", result: .success(data))
        )
        await store.receive(.presentTorrentSavePanel(fileName: "Sample [2400x].torrent", data: data))
        await store.receive(.saveTorrentDone(.saved)) {
            $0.toast = .saved
        }

        await store.send(
            .fetchTorrentDone(hash: "abc", fileName: "Sample [2400x].torrent", result: .failure(.networkingFailed))
        ) {
            let reason = AppError.networkingFailed.alertText
            $0.toast = .error(
                ErrorInfo(
                    error: .networkingFailed,
                    context: [
                        .action: AnyHashableBox(String(localized: .accessibilityDownload)),
                        .reason: AnyHashableBox(reason)
                    ]
                )
            )
        }
    }
    #endif
}
