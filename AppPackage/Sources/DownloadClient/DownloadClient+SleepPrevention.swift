import AppModels
import Foundation
import Synchronization

/// Platform seam for acquiring and releasing the process sleep/termination assertion while downloads run.
struct DownloadSleepAssertionController: Sendable {
    let begin: @Sendable () -> Void
    let end: @Sendable () -> Void
}

/// Thread-safe mirror of whether the coordinator currently has active or queued downloads, paired with
/// idempotent acquisition/release of the platform sleep assertion.
final class DownloadSleepAssertionState: Sendable {
    private struct State {
        var hasActiveDownloads = false
        var isHoldingAssertion = false
        var controller: DownloadSleepAssertionController
    }

    private let state: Mutex<State>

    init(controller: DownloadSleepAssertionController = .live) {
        self.state = Mutex(State(controller: controller))
    }

    var hasActiveDownloads: Bool {
        state.withLock({ $0.hasActiveDownloads })
    }

    #if DEBUG
    func setController(_ controller: DownloadSleepAssertionController) {
        state.withLock { current in
            current.controller = controller
            current.hasActiveDownloads = false
            current.isHoldingAssertion = false
        }
    }
    #endif

    func update(isActive: Bool) {
        enum Transition {
            case none
            case acquire(DownloadSleepAssertionController)
            case release(DownloadSleepAssertionController)
        }

        let transition = state.withLock { current -> Transition in
            current.hasActiveDownloads = isActive
            if isActive, !current.isHoldingAssertion {
                current.isHoldingAssertion = true
                return .acquire(current.controller)
            } else if !isActive, current.isHoldingAssertion {
                current.isHoldingAssertion = false
                return .release(current.controller)
            }
            return .none
        }

        switch transition {
        case .none:
            break
        case .acquire(let controller):
            controller.begin()
        case .release(let controller):
            controller.end()
        }
    }
}

// MARK: - Sleep Prevention & Quit Teardown
extension DownloadCoordinator {
    /// Non-blocking snapshot readable from the main actor during app termination without awaiting the actor.
    nonisolated public var hasActiveDownloadsSnapshot: Bool {
        sleepAssertionState.hasActiveDownloads
    }

    /// Synchronizes the platform sleep assertion and `hasActiveDownloadsSnapshot` with pending download work.
    func reconcileSleepAssertion() async {
        let isActive = await hasPendingWork()
        sleepAssertionState.update(isActive: isActive)
    }

    /// Pauses all queued and active downloads cleanly before process termination and releases the sleep assertion.
    public func pauseActiveDownloadsForQuit() async {
        let downloads = await indexedDownloads()
        let activeID = activeGalleryID
        let waitingDownloads = downloads.filter { download in
            download.gid != activeID && isSchedulableDownload(download)
        }
        // Cancel waiting items before the active run so pausing the active gallery
        // does not schedule a queued successor during quit teardown.
        for download in waitingDownloads {
            if let queuedMode = queuedModes[download.gid] {
                _ = await cancelQueuedWorkItem(download, mode: queuedMode)
            } else {
                _ = await pause(gid: download.gid)
            }
        }
        if let currentActiveID = activeGalleryID {
            _ = await pause(gid: currentActiveID)
        }
        if let danglingTask = activeTask {
            danglingTask.cancel()
            activeTask = nil
            activeGalleryID = nil
            await danglingTask.value
            await notifyObservers()
            await scheduleNextIfNeeded()
        }
        await reconcileSleepAssertion()
    }

    #if DEBUG
    func testingSetSleepAssertionController(_ controller: DownloadSleepAssertionController) {
        sleepAssertionState.setController(controller)
    }
    #endif
}
