@testable import AppFeature
import DownloadClient
import Foundation
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
@MainActor
struct AppLaunchTests {
    @Test
    func backgroundSessionHandlerRunsOnceForItsIdentifier() {
        let identifier = UUID().uuidString
        var calls = 0

        AppLaunch.handleEventsForBackgroundURLSession(identifier) { calls += 1 }
        #expect(calls == 0)

        DownloadBackgroundSessionEvents.finishEvents(for: identifier)
        #expect(calls == 1)

        DownloadBackgroundSessionEvents.finishEvents(for: identifier)
        #expect(calls == 1)
    }

    @Test
    func backgroundSessionHandlerDoesNotRunForAnotherIdentifier() {
        let identifier = UUID().uuidString
        let other = UUID().uuidString
        var calls = 0

        AppLaunch.handleEventsForBackgroundURLSession(identifier) { calls += 1 }
        DownloadBackgroundSessionEvents.finishEvents(for: other)
        DownloadBackgroundSessionEvents.finishEvents(for: nil)
        #expect(calls == 0)

        DownloadBackgroundSessionEvents.finishEvents(for: identifier)
        #expect(calls == 1)
    }
}
