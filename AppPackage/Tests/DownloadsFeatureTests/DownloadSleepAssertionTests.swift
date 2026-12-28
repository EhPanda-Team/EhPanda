import AppModels
@testable import DownloadClient
import Foundation
import Synchronization
import Testing
import TestingSupport

private final class SleepAssertionSpy: Sendable {
    private struct State {
        var beginCount = 0
        var endCount = 0
    }

    private let state = Mutex(State())

    var beginCount: Int {
        state.withLock({ $0.beginCount })
    }

    var endCount: Int {
        state.withLock({ $0.endCount })
    }

    var controller: DownloadSleepAssertionController {
        DownloadSleepAssertionController(
            begin: { [self] in
                state.withLock({ $0.beginCount += 1 })
            },
            end: { [self] in
                state.withLock({ $0.endCount += 1 })
            }
        )
    }
}

@Suite(.isolatedAppStorage)
struct DownloadSleepAssertionTests: DownloadFeatureTestCase {
    @Test
    func assertionIsAcquiredOnceAcrossRepeatedSchedulingTicks() async throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { removeTemporaryItem(at: rootURL) }

        let gate = QueueRunGate()
        defer { gate.stop() }
        let spy = SleepAssertionSpy()
        let storage = DownloadStore(rootURL: rootURL, fileManager: .default)
        try storage.ensureRootDirectory()
        let manager = DownloadCoordinator(
            storage: storage,
            urlSession: .shared,
            taskRunner: gate.taskRunner
        )
        await manager.testingSetSleepAssertionController(spy.controller)
        let client = DownloadClient.makeDownloadClient(manager: manager)

        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 0)
        #expect(spy.endCount == 0)

        let gid1 = "260201"
        let gid2 = "260202"
        try writeSleepManifestFolder(storage: storage, gid: gid1, title: "Sleep One", pageCount: 2)
        try writeSleepManifestFolder(storage: storage, gid: gid2, title: "Sleep Two", pageCount: 2)
        await manager.reloadDownloadIndex()
        await manager.testingSetQueuedGalleryIDs([gid1, gid2])

        await manager.scheduleNextIfNeeded()
        #expect(client.hasActiveDownloads() == true)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 0)

        // Repeated scheduling ticks while active must not acquire duplicate assertions.
        await manager.scheduleNextIfNeeded()
        await manager.scheduleNextIfNeeded()
        #expect(client.hasActiveDownloads() == true)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 0)

        await client.pauseActiveDownloadsForQuit()
        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 1)
    }

    @Test
    func assertionTransitionsAcrossPauseResumeAndDelete() async throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { removeTemporaryItem(at: rootURL) }

        let gate = QueueRunGate()
        defer { gate.stop() }
        let spy = SleepAssertionSpy()
        let storage = DownloadStore(rootURL: rootURL, fileManager: .default)
        try storage.ensureRootDirectory()
        let manager = DownloadCoordinator(
            storage: storage,
            urlSession: .shared,
            taskRunner: gate.taskRunner
        )
        await manager.testingSetSleepAssertionController(spy.controller)
        let client = DownloadClient.makeDownloadClient(manager: manager)

        let gid = "260203"
        try writeSleepManifestFolder(storage: storage, gid: gid, title: "Pause Resume", pageCount: 2)
        await manager.reloadDownloadIndex()
        await manager.testingSetQueuedGalleryIDs([gid])

        await manager.scheduleNextIfNeeded()
        #expect(client.hasActiveDownloads() == true)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 0)

        _ = await manager.pause(gid: gid)
        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 1)

        _ = await manager.resume(gid: gid)
        #expect(client.hasActiveDownloads() == true)
        #expect(spy.beginCount == 2)
        #expect(spy.endCount == 1)

        _ = await manager.delete(gid: gid)
        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 2)
        #expect(spy.endCount == 2)
    }

    @Test
    func assertionReleasesOnFailureAndCompletion() async throws {
        let sessionID = UUID().uuidString
        let rootURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { removeTemporaryItem(at: rootURL) }

        let spy = SleepAssertionSpy()
        let (storage, manager) = makeStubbedDownloadCoordinator(
            rootURL: rootURL,
            sessionID: sessionID
        )
        await manager.testingSetSleepAssertionController(spy.controller)
        let client = DownloadClient.makeDownloadClient(manager: manager)
        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            throw URLError(.notConnectedToInternet)
        }
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }

        let failingGID = "260204"
        try writeSleepManifestFolder(storage: storage, gid: failingGID, title: "Failure Case", pageCount: 2)
        await manager.reloadDownloadIndex()
        _ = await manager.resume(gid: failingGID)

        if let activeTask = await manager.activeTask {
            try await waitForTaskValue(
                activeTask,
                timeout: .seconds(10),
                description: "the failing download task to finish"
            )
        }
        // Wait for deferred task cleanup to converge `scheduleNextIfNeeded()`.
        var deadline = ProgressDeadline(.seconds(5))
        while client.hasActiveDownloads() && deadline.hasTimeLeft() {
            await sleepIgnoringCancellation(for: .milliseconds(10))
        }

        let failedDownload = await manager.fetchDownload(gid: failingGID)
        #expect(failedDownload?.displayStatus == .error)
        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 1)

        let completedGID = "260205"
        try writeSleepManifestFolder(
            storage: storage,
            gid: completedGID,
            title: "Completed Case",
            pageCount: 2,
            completedPageCount: 2
        )
        await manager.reloadDownloadIndex()
        await manager.testingSetActiveGalleryID(completedGID)
        await manager.testingSetQueuedGalleryIDs([completedGID])
        await manager.reconcileSleepAssertion()
        #expect(client.hasActiveDownloads() == true)
        #expect(spy.beginCount == 2)

        await manager.settleCompletedDownload(gid: completedGID)
        await manager.finishActiveTaskIfOwned(gid: completedGID, generation: nil, schedulesNext: true)
        var completionDeadline = ProgressDeadline(.seconds(5))
        while client.hasActiveDownloads() && completionDeadline.hasTimeLeft() {
            await sleepIgnoringCancellation(for: .milliseconds(10))
        }
        let completedDownload = await manager.fetchDownload(gid: completedGID)
        #expect(completedDownload?.displayStatus == .completed)
        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 2)
        #expect(spy.endCount == 2)
    }

    @Test
    func pauseActiveDownloadsForQuitStopsWaitingAndActiveWithoutSchedulingNext() async throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { removeTemporaryItem(at: rootURL) }

        let gate = QueueRunGate()
        defer { gate.stop() }
        let spy = SleepAssertionSpy()
        let storage = DownloadStore(rootURL: rootURL, fileManager: .default)
        try storage.ensureRootDirectory()
        let manager = DownloadCoordinator(
            storage: storage,
            urlSession: .shared,
            taskRunner: gate.taskRunner
        )
        await manager.testingSetSleepAssertionController(spy.controller)
        let client = DownloadClient.makeDownloadClient(manager: manager)

        let gid1 = "260206"
        let gid2 = "260207"
        let gid3 = "260208"
        try writeSleepManifestFolder(storage: storage, gid: gid1, title: "Quit Active", pageCount: 2)
        try writeSleepManifestFolder(storage: storage, gid: gid2, title: "Quit Queued Initial", pageCount: 2)
        try writeSleepManifestFolder(
            storage: storage,
            gid: gid3,
            title: "Quit Queued Redownload",
            pageCount: 2,
            completedPageCount: 2
        )
        await manager.reloadDownloadIndex()
        await manager.stageQueuedMode(.redownload, gid: gid3)
        await manager.testingSetQueuedGalleryIDs([gid1, gid2, gid3])

        await manager.scheduleNextIfNeeded()
        #expect(gate.scheduledGIDs == [gid1])
        #expect(client.hasActiveDownloads() == true)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 0)

        await client.pauseActiveDownloadsForQuit()
        #expect(gate.scheduledGIDs == [gid1])
        #expect(client.hasActiveDownloads() == false)
        #expect(spy.beginCount == 1)
        #expect(spy.endCount == 1)

        let first = await manager.fetchDownload(gid: gid1)
        let second = await manager.fetchDownload(gid: gid2)
        let third = await manager.fetchDownload(gid: gid3)
        #expect(first?.displayStatus == .inactive)
        #expect(second?.displayStatus == .inactive)
        #expect(third?.displayStatus == .completed)
    }
}

private extension DownloadSleepAssertionTests {
    func writeSleepManifestFolder(
        storage: DownloadStore,
        gid: String,
        title: String,
        pageCount: Int,
        completedPageCount: Int = 0
    ) throws {
        try storage.ensureRootDirectory()
        let folderURL = storage.folderURL(relativePath: "Folder/[\(gid)_token] \(title)")
        try FileManager.default.createDirectory(
            at: folderURL,
            withIntermediateDirectories: true
        )
        var manifest = try sampleManifest(gid: gid, title: title, pageCount: pageCount)
        if completedPageCount > 0 {
            var pages = manifest.pages
            for index in 1...min(completedPageCount, pageCount) {
                pages[index] = "hash-\(index)"
            }
            manifest.pages = pages
        }
        try storage.writeManifest(manifest, folderURL: folderURL)
    }
}
