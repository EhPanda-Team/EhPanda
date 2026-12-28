import Foundation
import Synchronization

#if os(macOS)
private final class ProcessInfoSleepAssertionTokenStore: Sendable {
    private let activity = Mutex<(any NSObjectProtocol)?>(nil)

    func begin() {
        activity.withLock { current in
            guard current == nil else { return }
            current = ProcessInfo.processInfo.beginActivity(
                options: [
                    .idleSystemSleepDisabled,
                    .suddenTerminationDisabled,
                    .automaticTerminationDisabled
                ],
                reason: "Active gallery downloads"
            )
        }
    }

    func end() {
        activity.withLock { current in
            guard let existing = current else { return }
            current = nil
            ProcessInfo.processInfo.endActivity(existing)
        }
    }
}

extension DownloadSleepAssertionController {
    static var live: Self {
        let store = ProcessInfoSleepAssertionTokenStore()
        return Self(
            begin: { store.begin() },
            end: { store.end() }
        )
    }
}
#else
extension DownloadSleepAssertionController {
    static let live = Self(begin: {}, end: {})
}
#endif
