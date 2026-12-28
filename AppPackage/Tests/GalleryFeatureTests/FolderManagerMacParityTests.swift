import AnalyticsClient
import AppComponents
import AppModels
import ComposableArchitecture
import DownloadClient
import Foundation
@testable import GalleryFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FolderManagerMacParityTests {
    @MainActor
    @Test
    func renameFlowRenamesFolderAndRefreshesList() async {
        let renamedPairs = LockIsolated<[(oldName: String, newName: String)]>([])
        var initialState = FolderManagerReducer.State()
        initialState.folders = ["Visual Folder A", "Visual Folder B"]

        let store = TestStore(initialState: initialState, reducer: FolderManagerReducer.init) {
            $0.analyticsClient = .noop
            $0.downloadClient = DownloadClient()
            $0.downloadClient.renameFolder = { oldName, newName in
                renamedPairs.withValue({ $0.append((oldName, newName)) })
            }
            $0.downloadClient.fetchFolders = { ["Visual Folder A Renamed", "Visual Folder B"] }
        }

        await store.send(.setEditingField(.renameFolder("Visual Folder A"))) {
            $0.editingField = .renameFolder("Visual Folder A")
            $0.editingFolderName = "Visual Folder A"
        }

        await store.send(.binding(.set(\.editingFolderName, "Visual Folder A Renamed"))) {
            $0.editingFolderName = "Visual Folder A Renamed"
        }

        await store.send(.submitEditingField) {
            $0.editingField = nil
        }
        await store.receive(\.renameFolder, "Visual Folder A") {
            $0.loadingState = .loading
        }
        await store.receive(\.renameFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone, ["Visual Folder A Renamed", "Visual Folder B"]) {
            $0.loadingState = .idle
            $0.folders = ["Visual Folder A Renamed", "Visual Folder B"]
        }

        let recorded = renamedPairs.value
        #expect(recorded.count == 1)
        #expect(recorded.first?.oldName == "Visual Folder A")
        #expect(recorded.first?.newName == "Visual Folder A Renamed")
    }

    @MainActor
    @Test
    func deleteConfirmationFlowDeletesTargetedFolder() async {
        let deletedFolders = LockIsolated<[String]>([])
        var initialState = FolderManagerReducer.State()
        initialState.folders = ["Visual Folder A", "Visual Folder B"]

        let store = TestStore(initialState: initialState, reducer: FolderManagerReducer.init) {
            $0.analyticsClient = .noop
            $0.downloadClient = DownloadClient()
            $0.downloadClient.deleteFolder = { folder in
                deletedFolders.withValue({ $0.append(folder) })
            }
            $0.downloadClient.fetchFolders = { ["Visual Folder B"] }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.deleteButtonTapped("Visual Folder A"))
        #expect(store.state.pendingDeletion == "Visual Folder A")
        #expect(store.state[deleteConfirmationFor: "Visual Folder A"].wrappedValue != nil)
        #expect(store.state[deleteConfirmationFor: "Visual Folder A"].wrappedValue == store.state.confirmationDialog)
        #expect(store.state[deleteConfirmationFor: "Visual Folder B"].wrappedValue == nil)

        await store.send(.confirmationDialog(.presented(.confirmDelete("Visual Folder A"))))
        await store.receive(\.deleteFolder)
        await store.receive(\.deleteFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone)

        #expect(store.state.pendingDeletion == nil)
        #expect(store.state.confirmationDialog == nil)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.folders == ["Visual Folder B"])
        #expect(deletedFolders.value == ["Visual Folder A"])
    }

    @MainActor
    @Test
    func cancellingRenameClearsEditingStateWithoutMutatingFolders() async {
        let renamedPairs = LockIsolated<[(String, String)]>([])
        var initialState = FolderManagerReducer.State()
        initialState.folders = ["Visual Folder A"]

        let store = TestStore(initialState: initialState, reducer: FolderManagerReducer.init) {
            $0.analyticsClient = .noop
            $0.downloadClient = DownloadClient()
            $0.downloadClient.renameFolder = { oldName, newName in
                renamedPairs.withValue({ $0.append((oldName, newName)) })
            }
        }

        await store.send(.setEditingField(.renameFolder("Visual Folder A"))) {
            $0.editingField = .renameFolder("Visual Folder A")
            $0.editingFolderName = "Visual Folder A"
        }
        await store.send(.setEditingField(nil)) {
            $0.editingField = nil
            $0.editingFolderName = ""
        }

        #expect(renamedPairs.value.isEmpty)
        #expect(store.state.folders == ["Visual Folder A"])
    }
}
