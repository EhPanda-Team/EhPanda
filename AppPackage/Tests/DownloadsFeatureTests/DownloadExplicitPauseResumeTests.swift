import AppModels
import BackgroundProcessingClient
@testable import DownloadClient
import Foundation
import Testing
import TestingSupport

/// The client's explicit pause and resume (D-12). Unlike the toggle, each names its direction, so a pause can never
/// start a download and a resume can never pause one, whatever happened since the caller last read the status.
@Suite(.isolatedAppStorage)
struct DownloadExplicitPauseResumeTests: DownloadFeatureTestCase {
    @Test(arguments: StartingStatus.allCases)
    func pauseActsOnlyOnAnActiveOrQueuedDownload(_ status: StartingStatus) async throws {
        let staged = try await stage(status)
        defer { staged.tearDown() }
        let before = await staged.intent()

        switch status {
        case .active, .queued:
            try await staged.client.pause(staged.gid)

            let paused = try await staged.download()
            #expect(paused.displayStatus == .inactive)
            #expect(await staged.manager.queueStore.contains(staged.gid) == false)
            #expect(await staged.manager.testingActiveGalleryID() != staged.gid)

        case .paused, .failed, .completed, .updateAvailable:
            await #expect(throws: AppError.unknown) { try await staged.client.pause(staged.gid) }

            #expect(await staged.intent() == before)
            #expect(try await staged.download().displayStatus == status.displayStatus)
        }
        #expect(staged.spy.startCount == 0)
    }

    @Test(arguments: StartingStatus.allCases)
    func resumeActsOnlyOnAPausedOrFailedDownload(_ status: StartingStatus) async throws {
        let staged = try await stage(status)
        defer { staged.tearDown() }
        let before = await staged.intent()
        let activeGalleryID = await staged.manager.testingActiveGalleryID()

        switch status {
        case .paused, .failed:
            try await staged.client.resume(staged.gid)

            let resumed = try await staged.download()
            #expect(resumed.displayStatus == .queued)
            #expect(resumed.lastError == nil)
            // The resume makes sure the continued session runs, as the toggle does.
            #expect(staged.spy.startCount == 1)
            #expect(await staged.manager.testingHasContinuedSession())

        case .active, .queued, .completed, .updateAvailable:
            await #expect(throws: AppError.unknown) { try await staged.client.resume(staged.gid) }

            #expect(await staged.intent() == before)
            #expect(try await staged.download().displayStatus == status.displayStatus)
            #expect(staged.spy.startCount == 0)
        }
        #expect(await staged.manager.testingActiveGalleryID() == activeGalleryID)
    }

    @Test(arguments: [StartingStatus.active, .queued])
    func aPauseThatArrivesAfterTheDownloadWasPausedLeavesItPaused(_ status: StartingStatus) async throws {
        let staged = try await stage(status)
        defer { staged.tearDown() }
        try await staged.client.pause(staged.gid)
        let before = await staged.intent()

        await #expect(throws: AppError.unknown) { try await staged.client.pause(staged.gid) }

        #expect(await staged.intent() == before)
        #expect(try await staged.download().displayStatus == .inactive)
        #expect(staged.spy.startCount == 0)
    }

    /// The caller read `.inactive`, and the download took the active slot before the call arrived.
    @Test
    func aResumeThatArrivesAfterTheDownloadBecameActiveLeavesItActive() async throws {
        let staged = try await stage(.paused)
        defer { staged.tearDown() }
        await staged.manager.testingSetActiveGalleryID(staged.gid)
        let before = await staged.intent()

        await #expect(throws: AppError.unknown) { try await staged.client.resume(staged.gid) }

        #expect(await staged.intent() == before)
        #expect(try await staged.download().displayStatus == .active)
        #expect(staged.spy.startCount == 0)
    }

    /// A queued repair, redownload or update is a queued work item over an existing record, which a pause cancels
    /// the way the toggle does.
    @Test(arguments: [DownloadStartMode.initial, .repair, .redownload, .update])
    func pauseCancelsAQueuedWorkItem(_ mode: DownloadStartMode) async throws {
        let staged = try await stage(.queued)
        defer { staged.tearDown() }
        await staged.manager.stageQueuedMode(mode, gid: staged.gid)

        try await staged.client.pause(staged.gid)

        #expect(try await staged.download().displayStatus == .inactive)
        #expect(await staged.manager.queuedModes[staged.gid] == nil)
        #expect(await staged.manager.queueStore.contains(staged.gid) == false)
        #expect(staged.spy.startCount == 0)
    }

    @Test(arguments: [
        FailedResumeCase(error: .fileOperationFailed("Fixture"), completedPageCount: 0, expected: .repair),
        FailedResumeCase(error: .networkingFailed, completedPageCount: 0, expected: .initial),
        FailedResumeCase(error: .networkingFailed, completedPageCount: 1, expected: .repair)
    ])
    func aFailedDownloadResumesWithTheModeItsErrorAsksFor(_ testCase: FailedResumeCase) async throws {
        let staged = try await stage(
            .failed, completedPageCount: testCase.completedPageCount, error: testCase.error
        )
        defer { staged.tearDown() }

        try await staged.client.resume(staged.gid)

        #expect(await staged.manager.queuedModes[staged.gid] == testCase.expected)
        #expect(try await staged.download().displayStatus == .queued)
        #expect(staged.spy.startCount == 1)
    }

    @Test
    func anUnknownDownloadIsRefused() async throws {
        let staged = try await stage(.paused)
        defer { staged.tearDown() }

        await #expect(throws: AppError.notFound) { try await staged.client.pause("280299") }
        await #expect(throws: AppError.notFound) { try await staged.client.resume("280299") }

        #expect(staged.spy.startCount == 0)
    }
}

// MARK: - Staging

enum StartingStatus: CaseIterable, Sendable {
    case active
    case queued
    case paused
    case failed
    case completed
    case updateAvailable

    var displayStatus: DownloadDisplayStatus {
        switch self {
        case .active: .active
        case .queued: .queued
        case .paused: .inactive
        case .failed: .error
        case .completed: .completed
        case .updateAvailable: .updateAvailable
        }
    }

    var completedPageCount: Int {
        switch self {
        case .completed, .updateAvailable: 3
        case .active, .queued, .paused, .failed: 1
        }
    }
}

struct FailedResumeCase: Sendable {
    let error: AppError
    let completedPageCount: Int
    let expected: DownloadStartMode
}

private struct StagedDownload {
    let gid: String
    let manager: DownloadCoordinator
    let client: DownloadClient
    let spy: BackgroundProcessingClientSpy
    let control: BlockingRunnerControl
    let rootURL: URL

    func download() async throws -> DownloadedGallery {
        try #require(await client.fetchDownload(gid))
    }

    func intent() async -> DownloadQueueIntentSnapshot {
        await manager.queueIntentSnapshot(gid: gid, backgroundSessionStartCount: spy.startCount)
    }

    /// Unblocks the runner before removing the directory it may still touch.
    func tearDown() {
        control.release()
        removeTemporaryItem(at: rootURL)
    }
}

private extension DownloadExplicitPauseResumeTests {
    /// One target gallery in the given status. Unless the target is the active one, a second gallery holds the active
    /// slot, so nothing a case does can promote the target and move the status under the assertion.
    func stage(
        _ status: StartingStatus,
        completedPageCount: Int? = nil,
        error: AppError = .networkingFailed
    ) async throws -> StagedDownload {
        let target = SessionGallery(
            gid: "280201",
            title: "Target",
            pageCount: 3,
            completedPageCount: completedPageCount ?? status.completedPageCount
        )
        let blocker = SessionGallery(gid: "9280201", title: "Blocking", pageCount: 2)
        let queuedGIDs: [String] = switch status {
        case .active: [target.gid]
        case .queued: [blocker.gid, target.gid]
        case .paused, .failed, .completed, .updateAvailable: [blocker.gid]
        }
        let control = BlockingRunnerControl()
        let spy = BackgroundProcessingClientSpy()
        let fixture = try await makeQueuedCoordinator(
            galleries: [blocker, target],
            queuedGIDs: queuedGIDs,
            client: spy.client,
            taskRunner: DownloadTaskRunner(
                runScheduledDownload: { _, _ in
                    // A pause of the active download awaits its cancelled run, so the park has to end with it.
                    await withTaskCancellationHandler {
                        await control.park()
                    } onCancel: {
                        control.release()
                    }
                    return .skippedOperation
                }
            )
        )
        if status == .failed {
            await fixture.manager.testingSetDownloadError(DownloadFailure(error: error), gid: target.gid)
        }
        if status == .updateAvailable {
            await fixture.manager.testingSetUpdatedGalleryIDs([target.gid])
        }
        await fixture.manager.scheduleNextIfNeeded()
        await control.started()

        let staged = StagedDownload(
            gid: target.gid,
            manager: fixture.manager,
            client: DownloadClient.makeDownloadClient(manager: fixture.manager),
            spy: spy,
            control: control,
            rootURL: fixture.rootURL
        )
        #expect(try await staged.download().displayStatus == status.displayStatus)
        return staged
    }
}
