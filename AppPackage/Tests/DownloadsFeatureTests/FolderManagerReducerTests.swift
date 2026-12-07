import AnalyticsClient
@testable import AppFeature
import AppModels
import ComposableArchitecture
import DownloadClient
import Foundation
@testable import GalleryFeature
import Testing
import TestingSupport

// `@MainActor` here is compiler-required, not stylistic: the annotated cases build a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. The unannotated
// cases deliberately stay nonisolated so they keep running concurrently rather than being
// hopped onto the main actor by a suite-wide annotation.
@Suite(.isolatedAppStorage)
struct FolderManagerReducerTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func testFetchFoldersPopulatesState() async {
        let store = makeStore(folders: { ["Alpha", "Beta"] })

        await store.send(.fetchFolders) {
            $0.loadingState = .loading
        }
        await store.receive(\.fetchFoldersDone, ["Alpha", "Beta"]) {
            $0.loadingState = .idle
            $0.folders = ["Alpha", "Beta"]
        }
    }

    @MainActor
    @Test
    func testCreateFolderForwardsNormalizedEditingNameAndRefetches() async {
        let createdName = LockedBox<String?>(nil)
        let store = makeStore(
            folders: { createdName.value.map({ [$0] }) ?? [] },
            createFolder: { name in
                createdName.value = name
            }
        )
        store.exhaustivity = .off

        await store.send(.binding(.set(\.editingFolderName, " Favorites/2026 ")))
        await store.send(.createFolder) {
            $0.loadingState = .loading
        }
        await store.receive(\.createFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone) {
            $0.loadingState = .idle
            $0.folders = ["Favorites 2026"]
        }

        #expect(createdName.value == "Favorites 2026")
    }

    @MainActor
    @Test
    func testRenameFolderForwardsOriginalAndNormalizedEditedNames() async {
        let renamedPair = LockedBox<(oldName: String, newName: String)?>(nil)
        let store = makeStore(
            folders: { ["New Name"] },
            renameFolder: { oldName, newName in
                renamedPair.value = (oldName, newName)
            }
        )
        store.exhaustivity = .off

        await store.send(.binding(.set(\.editingFolderName, " New/Name ")))
        await store.send(.renameFolder("Old Name")) {
            $0.loadingState = .loading
        }
        await store.receive(\.renameFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone) {
            $0.loadingState = .idle
            $0.folders = ["New Name"]
        }

        #expect(renamedPair.value?.oldName == "Old Name")
        #expect(renamedPair.value?.newName == "New Name")
    }

    @MainActor
    @Test
    func testDeleteFolderForwardsNameAndRefetches() async {
        let deletedName = LockedBox<String?>(nil)
        let store = makeStore(
            folders: { deletedName.value == nil ? ["Doomed"] : [] },
            deleteFolder: { name in
                deletedName.value = name
            }
        )
        store.exhaustivity = .off

        await store.send(.deleteFolder("Doomed")) {
            $0.loadingState = .loading
        }
        await store.receive(\.deleteFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone) {
            $0.loadingState = .idle
            $0.folders = []
        }

        #expect(deletedName.value == "Doomed")
    }

    @MainActor
    @Test
    func testSetEditingFieldPrefillsAndClearsEditingName() async {
        let store = makeStore(folders: { [] })

        await store.send(.setEditingField(.renameFolder("Old Name"))) {
            $0.editingField = .renameFolder("Old Name")
            $0.editingFolderName = "Old Name"
        }
        await store.send(.setEditingField(.newFolder)) {
            $0.editingField = .newFolder
            $0.editingFolderName = ""
        }
        await store.send(.binding(.set(\.editingFolderName, "Drafted"))) {
            $0.editingFolderName = "Drafted"
        }
        await store.send(.setEditingField(nil)) {
            $0.editingField = nil
            $0.editingFolderName = ""
        }
    }

    @MainActor
    @Test
    func testSubmitEditingFieldCreatesFolderWhenNameIsValid() async {
        let createdName = LockedBox<String?>(nil)
        let store = makeStore(
            folders: { createdName.value.map({ [$0] }) ?? [] },
            createFolder: { name in
                createdName.value = name
            }
        )
        store.exhaustivity = .off

        await store.send(.setEditingField(.newFolder)) {
            $0.editingField = .newFolder
        }
        await store.send(.binding(.set(\.editingFolderName, "Favorites")))
        await store.send(.submitEditingField) {
            $0.editingField = nil
        }
        await store.receive(\.createFolder) {
            $0.loadingState = .loading
        }
        await store.receive(\.createFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone) {
            $0.loadingState = .idle
            $0.folders = ["Favorites"]
        }

        #expect(createdName.value == "Favorites")
    }

    @MainActor
    @Test
    func testSubmitEditingFieldRenamesFolderWithOriginalName() async {
        let renamedPair = LockedBox<(oldName: String, newName: String)?>(nil)
        let store = makeStore(
            folders: { renamedPair.value == nil ? ["Old Name"] : ["New Name"] },
            renameFolder: { oldName, newName in
                renamedPair.value = (oldName, newName)
            }
        )
        store.exhaustivity = .off

        await store.send(.setEditingField(.renameFolder("Old Name"))) {
            $0.editingField = .renameFolder("Old Name")
            $0.editingFolderName = "Old Name"
        }
        await store.send(.binding(.set(\.editingFolderName, "New Name")))
        await store.send(.submitEditingField) {
            $0.editingField = nil
        }
        await store.receive(\.renameFolder) {
            $0.loadingState = .loading
        }
        await store.receive(\.renameFolderDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone) {
            $0.loadingState = .idle
            $0.folders = ["New Name"]
        }

        #expect(renamedPair.value?.oldName == "Old Name")
        #expect(renamedPair.value?.newName == "New Name")
    }

    @MainActor
    @Test
    func testSubmitEditingFieldWithInvalidNameOnlyDismissesField() async {
        let store = makeStore(folders: { [] })

        await store.send(.setEditingField(.newFolder)) {
            $0.editingField = .newFolder
        }
        await store.send(.submitEditingField) {
            $0.editingField = nil
        }
    }

    @Test
    func testEditingNameValidationRejectsBlankAndNormalizedDuplicateNames() {
        var state = FolderManagerReducer.State()
        state.folders = ["Existing", "a b c"]

        state.editingFolderName = "   "
        #expect(state.isEditingNameValid == false)

        state.editingFolderName = "Existing"
        #expect(state.isEditingNameValid == false)

        state.editingFolderName = "a/b:c"
        #expect(state.isEditingNameValid == false)

        state.editingFolderName = "Fresh"
        #expect(state.isEditingNameValid)
    }

    @Test
    func testRenameValidationAllowsNormalizedCurrentFolderName() {
        var state = FolderManagerReducer.State()
        state.editingField = .renameFolder("a b c")
        state.folders = ["a b c"]
        state.editingFolderName = "a/b:c"

        #expect(state.isEditingNameValid)
    }

    @MainActor
    @Test
    func testCreateFolderFailureSetsFailedStateWithoutRefetching() async {
        let fetchCount = LockedBox(0)
        let error = AppError.fileOperationFailed("disk full")
        let store = makeStore(
            folders: {
                fetchCount.value += 1
                return []
            },
            createFolder: { _ in throw error }
        )

        await store.send(.binding(.set(\.editingFolderName, "Favorites"))) {
            $0.editingFolderName = "Favorites"
        }
        await store.send(.createFolder) {
            $0.loadingState = .loading
        }
        await store.receive(\.createFolderDone) {
            $0.loadingState = .failed(error)
        }
        #expect(fetchCount.value == 0)
    }

    @MainActor
    @Test
    func testRenameFolderFailureSetsFailedStateWithoutRefetching() async {
        let fetchCount = LockedBox(0)
        let error = AppError.fileOperationFailed("folder busy")
        let store = makeStore(
            folders: {
                fetchCount.value += 1
                return []
            },
            renameFolder: { _, _ in throw error }
        )

        await store.send(.binding(.set(\.editingFolderName, "New Name"))) {
            $0.editingFolderName = "New Name"
        }
        await store.send(.renameFolder("Old Name")) {
            $0.loadingState = .loading
        }
        await store.receive(\.renameFolderDone) {
            $0.loadingState = .failed(error)
        }
        #expect(fetchCount.value == 0)
    }

    @MainActor
    @Test
    func testDeleteFolderFailureSetsFailedStateWithoutRefetching() async {
        let fetchCount = LockedBox(0)
        let error = AppError.fileOperationFailed("permission denied")
        let store = makeStore(
            folders: {
                fetchCount.value += 1
                return []
            },
            deleteFolder: { _ in throw error }
        )

        await store.send(.deleteFolder("Doomed")) {
            $0.loadingState = .loading
        }
        await store.receive(\.deleteFolderDone) {
            $0.loadingState = .failed(error)
        }
        #expect(fetchCount.value == 0)
    }
}

// MARK: - Store Factory Helpers

private extension FolderManagerReducerTests {
    @MainActor
    func makeStore(
        folders: @escaping @Sendable () -> [String],
        createFolder: @escaping @Sendable (String) async throws -> Void
        = { _ in },
        renameFolder: @escaping @Sendable (String, String) async throws -> Void
        = { _, _ in },
        deleteFolder: @escaping @Sendable (String) async throws -> Void
        = { _ in }
    ) -> TestStoreOf<FolderManagerReducer> {
        TestStore(
            initialState: FolderManagerReducer.State(),
            reducer: FolderManagerReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = {
                    AsyncStream { continuation in continuation.finish() }
                }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in nil }
                $0.downloadClient.refreshDownloads = {}
                $0.downloadClient.enqueue = { _ in }
                $0.downloadClient.togglePause = { _ in }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
                $0.downloadClient.fetchFolders = { folders() }
                $0.downloadClient.createFolder = createFolder
                $0.downloadClient.renameFolder = renameFolder
                $0.downloadClient.deleteFolder = deleteFolder
            }
        )
    }
}
