import AnalyticsClient
import AppComponents
import AppModels
import AppTools
import BackgroundProcessingClient
import ComposableArchitecture
@testable import DownloadClient
@testable import DownloadsFeature
import Foundation
import HapticsClient
import Resources
import Testing
import TestingSupport

/// The batch actions of the downloads list (D-12 to D-14): pause, resume and delete act only on the downloads they
/// apply to, take them one after another so that no selected download is started on the way, and report once.
@Suite(.isolatedAppStorage)
struct DownloadsBatchActionTests: DownloadFeatureTestCase {
    // MARK: Pause and resume

    @MainActor
    @Test
    func pauseTakesOnlyTheActiveAndQueuedDownloadsAndTheActiveOneLast() async {
        let recorder = BatchRecorder()
        let store = makeStore(recorder: recorder)

        await store.send(.pauseDownloads(gids: Self.everyGID))
        await store.receive(\.pauseDownloadsDone)
        await store.finish()

        #expect(recorder.calls.value == ["pause 2", "pause 1"])
        #expect(recorder.haptics.value.isEmpty)
        // As the row's Pause: the active download is reported, a queued one is not.
        expectNoDifference(recorder.analytics.value, [.downloadStateChanged(.paused)])
    }

    @MainActor
    @Test
    func resumeTakesOnlyThePausedAndFailedDownloads() async {
        let recorder = BatchRecorder()
        let store = makeStore(recorder: recorder)

        await store.send(.resumeDownloads(gids: Self.everyGID))
        await store.receive(\.resumeDownloadsDone)
        await store.finish()

        #expect(recorder.calls.value == ["resume 3", "resume 4"])
        #expect(recorder.haptics.value.isEmpty)
        expectNoDifference(
            recorder.analytics.value,
            [.downloadStateChanged(.resumed), .downloadStateChanged(.retried)]
        )
    }

    @MainActor
    @Test
    func aBatchThatAppliesToNothingDoesNothing() async {
        let recorder = BatchRecorder()
        let store = makeStore(recorder: recorder)

        await store.send(.pauseDownloads(gids: ["3", "4", "5", "6"]))
        await store.send(.resumeDownloads(gids: ["1", "2", "5", "6"]))
        await store.finish()

        #expect(recorder.calls.value.isEmpty)
    }

    @MainActor
    @Test(arguments: [["2"], ["1", "2"]] as [Set<String>])
    func aRefusedPauseMakesOneToastWithTheNumberThatFailed(refused: Set<String>) async {
        let recorder = BatchRecorder()
        let store = makeStore(refusing: refused, recorder: recorder)

        await store.send(.pauseDownloads(gids: Self.everyGID))
        await store.receive(\.pauseDownloadsDone) {
            $0.toast = Self.failureToast(
                action: .pause,
                message: .downloadsPauseFailedCount(count: refused.count),
                gid: refused.count == 1 ? 2 : nil
            )
        }
        await store.finish()

        #expect(recorder.calls.value == ["pause 2", "pause 1"])
        #expect(recorder.haptics.value == [.error])
        #expect(store.state.toast?.style == .toast(icon: .error, autoHide: false))
    }

    @MainActor
    @Test(arguments: [["4"], ["3", "4"]] as [Set<String>])
    func aRefusedResumeMakesOneToastWithTheNumberThatFailed(refused: Set<String>) async {
        let recorder = BatchRecorder()
        let store = makeStore(refusing: refused, recorder: recorder)

        await store.send(.resumeDownloads(gids: Self.everyGID))
        await store.receive(\.resumeDownloadsDone) {
            $0.toast = Self.failureToast(
                action: .resume,
                message: .downloadsResumeFailedCount(count: refused.count),
                gid: refused.count == 1 ? 4 : nil
            )
        }
        await store.finish()

        #expect(recorder.calls.value == ["resume 3", "resume 4"])
        #expect(recorder.haptics.value == [.error])
    }

    @MainActor
    @Test
    func theFailureToastOpensItsDiagnostics() async {
        let store = makeStore(recorder: BatchRecorder())
        let errorInfo = ErrorInfo(error: .unknown)

        await store.send(.presentErrorInfo(errorInfo)) {
            $0.destination = .errorInfo(errorInfo)
        }
    }

    // MARK: Delete

    @MainActor
    @Test(arguments: [
        DeleteConfirmationCase(selected: ["1"], cancelsADownload: true),
        DeleteConfirmationCase(selected: ["2"], cancelsADownload: true),
        DeleteConfirmationCase(selected: ["3"], cancelsADownload: false),
        DeleteConfirmationCase(selected: ["5"], cancelsADownload: false),
        DeleteConfirmationCase(selected: ["2", "3"], cancelsADownload: true),
        DeleteConfirmationCase(selected: ["1", "5", "6"], cancelsADownload: true),
        DeleteConfirmationCase(selected: ["3", "4", "5", "6"], cancelsADownload: false)
    ])
    func theConfirmationStatesTheCountAndWhetherADownloadIsCancelled(_ confirmation: DeleteConfirmationCase) async {
        let store = makeStore(recorder: BatchRecorder())
        let count = confirmation.selected.count

        // One download from the selection gets this dialog too, not the row's.
        await store.send(.deleteDownloadsButtonTapped(gids: confirmation.selected)) {
            $0.confirmationDialog = ConfirmationDialogState(titleVisibility: .visible) {
                TextState(localized: .deleteDownloadsCount(count: count))
            } actions: {
                ButtonState(role: .destructive, action: .confirmBatchDelete(confirmation.selected)) {
                    TextState(localized: .downloadsDeleteConfirmationAction(count: count))
                }
            } message: {
                TextState(
                    localized: confirmation.cancelsADownload
                        ? .downloadsDeleteConfirmationMessageActive(count: count)
                        : .downloadsDeleteConfirmationMessageInactive(count: count)
                )
            }
        }
    }

    @Test(arguments: [
        DeleteWordingCase(count: 1, title: "Delete Download?", action: "Delete Download"),
        DeleteWordingCase(count: 2, title: "Delete 2 Downloads?", action: "Delete 2 Downloads")
    ])
    func theConfirmationCountsInTheSingularAndThePlural(_ wording: DeleteWordingCase) {
        var title = LocalizedStringResource.deleteDownloadsCount(count: wording.count)
        var action = LocalizedStringResource.downloadsDeleteConfirmationAction(count: wording.count)
        title.locale = Locale(identifier: "en")
        action.locale = Locale(identifier: "en")

        #expect(String(localized: title) == wording.title)
        #expect(String(localized: action) == wording.action)
    }

    @MainActor
    @Test(arguments: [[], ["2"], ["1", "2", "5"]] as [Set<String>])
    func deleteTakesTheActiveDownloadLastAndKeepsTheFailedOnesSelected(refused: Set<String>) async {
        let recorder = BatchRecorder()
        let store = makeStore(selected: ["1", "2", "5"], anchor: "2", refusing: refused, recorder: recorder)
        let deletedCount = 3 - refused.count

        // "99" is not listed, so it is not passed on to the client.
        await store.send(.deleteDownloads(gids: ["1", "2", "5", "99"]))
        await store.receive(\.deleteDownloadsDone) {
            $0.selection.selectedIDs = refused
            $0.selection.anchorID = refused.contains("2") ? "2" : nil
            if !refused.isEmpty {
                $0.toast = Self.failureToast(
                    action: .RLocalizable.delete,
                    message: .downloadsDeletePartialFailed(count: refused.count),
                    gid: refused.count == 1 ? 2 : nil
                )
            }
        }
        await store.finish()

        #expect(recorder.calls.value == ["delete 2", "delete 5", "delete 1"])
        #expect(recorder.haptics.value == (refused.isEmpty ? [] : [.error]))
        expectNoDifference(
            recorder.analytics.value,
            Array(repeating: .downloadStateChanged(.deleted), count: deletedCount)
        )
    }

    // MARK: Order, with the real coordinator

    /// Why the order matters: the scheduler starts the next queued download as soon as the active one leaves.
    @Test(arguments: BatchOperation.allCases)
    func takingTheActiveDownloadAwayStartsTheNextQueuedOne(_ operation: BatchOperation) async throws {
        let staged = try await stageQueue()
        defer { staged.tearDown() }

        switch operation {
        case .pause: try await staged.client.pause(Self.active)
        case .delete: try await staged.client.delete(Self.active)
        }

        #expect(staged.gate.scheduledGIDs == [Self.active, Self.firstQueued])
        #expect(await staged.manager.testingActiveGalleryID() == Self.firstQueued)
    }

    /// The active download is listed first. The unselected queued one may start; no selected one does.
    @MainActor
    @Test(arguments: BatchOperation.allCases)
    func aBatchStartsNoSelectedDownloadOnTheWay(_ operation: BatchOperation) async throws {
        let staged = try await stageQueue()
        defer { staged.tearDown() }
        let listed = [Self.active, Self.firstQueued, Self.secondQueued, Self.unselected]
        let selected = [Self.active, Self.firstQueued, Self.secondQueued]
        let indexed = await staged.manager.indexedDownloads()
        let downloads = try listed.map({ gid in try #require(indexed.first(where: { $0.gid == gid })) })
        #expect(downloads.map(\.displayStatus) == [.active, .queued, .queued, .queued])

        let events = LockIsolated<[String]>([])
        var client = staged.client
        let pause = client.pause
        let delete = client.delete
        client.pause = { gid in
            events.withValue({ $0.append("start \(gid)") })
            try await pause(gid)
            events.withValue({ $0.append("end \(gid)") })
        }
        client.delete = { gid in
            events.withValue({ $0.append("start \(gid)") })
            try await delete(gid)
            events.withValue({ $0.append("end \(gid)") })
        }

        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = downloads
        initialState.selection.selectedIDs = Set(selected)
        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
            $0.downloadClient = client
        }

        switch operation {
        case .pause:
            await store.send(.pauseDownloads(gids: selected))
            await store.receive(\.pauseDownloadsDone)
        case .delete:
            await store.send(.deleteDownloads(gids: selected))
            await store.receive(\.deleteDownloadsDone) {
                $0.selection.selectedIDs = []
            }
        }
        await store.finish()

        // One after another: no call starts before the one before it has returned.
        #expect(events.value == [Self.firstQueued, Self.secondQueued, Self.active].flatMap({ gid in
            ["start \(gid)", "end \(gid)"]
        }))
        #expect(staged.gate.scheduledGIDs == [Self.active, Self.unselected])
        #expect(await staged.manager.testingActiveGalleryID() == Self.unselected)

        let remaining = await staged.manager.indexedDownloads()
        for gid in selected {
            let status = remaining.first(where: { $0.gid == gid })?.displayStatus
            switch operation {
            case .pause: #expect(status == .inactive)
            case .delete: #expect(status == nil)
            }
        }
    }
}

// MARK: - Cases

struct DeleteConfirmationCase: Sendable {
    let selected: [String]
    let cancelsADownload: Bool
}

struct DeleteWordingCase: Sendable {
    let count: Int
    let title: String
    let action: String
}

enum BatchOperation: CaseIterable, Sendable {
    case pause
    case delete
}

// MARK: - Fixtures

private struct BatchRecorder: Sendable {
    let calls = LockedBox<[String]>([])
    let haptics = LockedBox<[HapticNotification]>([])
    let analytics = LockIsolated<[AnalyticsSignal]>([])
}

private struct StagedQueue {
    let manager: DownloadCoordinator
    let client: DownloadClient
    let gate: QueueRunGate
    let rootURL: URL

    /// Ends the parked run before removing the directory it belongs to.
    func tearDown() {
        gate.stop()
        removeTemporaryItem(at: rootURL)
    }
}

private extension DownloadsBatchActionTests {
    static let active = "280301"
    static let firstQueued = "280302"
    static let secondQueued = "280303"
    static let unselected = "280304"

    /// The gids of `everyStatus`.
    static let everyGID = ["1", "2", "3", "4", "5", "6"]

    /// One download in each status, the active one listed first.
    var everyStatus: [DownloadedGallery] {
        let statuses: [DownloadFixtureStatus] = [
            .downloading, .queued, .paused, .failed, .completed, .updateAvailable
        ]
        return zip(Self.everyGID, statuses).map({ gid, status in
            sampleDownload(gid: gid, title: "Batch \(gid)", status: status)
        })
    }

    /// A store over `everyStatus` whose client records each call and refuses the gids in `refusing`.
    @MainActor
    func makeStore(
        selected: Set<String> = Set(DownloadsBatchActionTests.everyGID),
        anchor: String? = nil,
        refusing: Set<String> = [],
        recorder: BatchRecorder
    ) -> TestStoreOf<DownloadsReducer> {
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = everyStatus
        initialState.selection = GallerySelection(selectedIDs: selected, anchorID: anchor)

        @Sendable func perform(_ verb: String, _ gid: String) throws {
            recorder.calls.value.append("\(verb) \(gid)")
            guard !refusing.contains(gid) else { throw AppError.unknown }
        }

        return TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            var analyticsClient = AnalyticsClient.noop
            analyticsClient.send = { signal in recorder.analytics.withValue({ $0.append(signal) }) }
            $0.analyticsClient = analyticsClient
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { recorder.haptics.value.append($0) }
            )
            $0.downloadClient = DownloadClient()
            $0.downloadClient.pause = { try perform("pause", $0) }
            $0.downloadClient.resume = { try perform("resume", $0) }
            $0.downloadClient.delete = { try perform("delete", $0) }
        }
    }

    /// The one toast a batch makes for refusals of `.unknown`; `gid` is stated when a single download failed.
    static func failureToast(
        action: LocalizedStringResource,
        message: LocalizedStringResource,
        gid: Int?
    ) -> AppAlertState<Never> {
        var context: Context = [
            .action: AnyHashableBox(String(localized: action)),
            .reason: AnyHashableBox(AppError.unknown.alertText)
        ]
        if let gid {
            context[.gid] = AnyHashableBox(gid)
        }
        var toast = AppAlertState<Never>.error(ErrorInfo(error: .unknown, context: context))
        toast.message = TextState(localized: message)
        return toast
    }

    /// One active download and three queued ones on the real coordinator, each run parked until cancelled.
    func stageQueue() async throws -> StagedQueue {
        let galleries = [Self.active, Self.firstQueued, Self.secondQueued, Self.unselected].map({ gid in
            SessionGallery(gid: gid, title: "Queued \(gid)", pageCount: 2)
        })
        let gate = QueueRunGate()
        let fixture = try await makeQueuedCoordinator(
            galleries: galleries,
            client: .noop,
            taskRunner: gate.taskRunner
        )
        await fixture.manager.scheduleNextIfNeeded()
        #expect(gate.scheduledGIDs == [Self.active])

        return StagedQueue(
            manager: fixture.manager,
            client: DownloadClient.makeDownloadClient(manager: fixture.manager),
            gate: gate,
            rootURL: fixture.rootURL
        )
    }
}
