import AirFeedback
import AppModels
@testable import CrashReporting
import Foundation
import Testing

@Suite
struct AirCrashReceiverTests {
    private static let inventedKey = "invented-app-key"

    private final class StartRecorder {
        private(set) var started: [AirCrashReportSettings] = []

        func record(_ settings: AirCrashReportSettings) {
            started.append(settings)
        }
    }

    @Test
    func isNotStartedWithoutAKey() {
        let recorder = StartRecorder()

        let started = AirCrashReceiver.start(appKey: nil, channel: .github, startReceiver: recorder.record)

        #expect(!started)
        #expect(recorder.started.isEmpty)
    }

    @Test
    func isStartedOnceWithAKey() {
        let recorder = StartRecorder()

        let started = AirCrashReceiver.start(
            appKey: Self.inventedKey,
            channel: .beta,
            startReceiver: recorder.record
        )

        #expect(started)
        #expect(recorder.started.map(\.appKey) == [Self.inventedKey])
        #expect(recorder.started.map(\.endpoint?.absoluteString) == ["https://apps.air.build/v1/ingest/crashes"])
        #expect(recorder.started.map(\.bundleID) == ["app.ehpanda.beta"])
    }

    @MainActor
    @Test
    func theLiveEntryNeverStartsUnderTheTestHost() {
        #expect(!AirCrashReceiver.start())
    }

    @Test(arguments: DistributionChannel.allCases)
    func reportsTheBundleIdentifierOfItsChannel(_ channel: DistributionChannel) {
        let settings = AirCrashReceiver.settings(appKey: Self.inventedKey, channel: channel)

        #expect(settings.bundleID == channel.bundleIdentifier)
    }

    @Test
    func namesTheAppToTheInbox() {
        let settings = AirCrashReceiver.settings(appKey: Self.inventedKey, channel: .github)

        #expect(settings.userAgent.description == "EhPanda")
    }

    @Test(arguments: [
        ("Could not read /var/mobile/Documents/Download/[1234567_abcdef0123] Invented Title/1.jpg", "Invented Title"),
        ("No access to group.app.ehpanda.ABCDE12345", "ABCDE12345")
    ])
    func cleansACrashTextAsTheExistingReportingDoes(_ text: String, secret: String) {
        let settings = AirCrashReceiver.settings(appKey: Self.inventedKey, channel: .github)

        let cleaned = settings.redactingText(text)

        #expect(cleaned == CrashReportScrubber.redact(text))
        #expect(!cleaned.contains(secret))
    }

    @Test
    func keepsACrashTextThatHoldsNothingToClean() {
        let text = "Index out of range at ReadingFeature/ReadingView.swift:42"
        let settings = AirCrashReceiver.settings(appKey: Self.inventedKey, channel: .github)

        let cleaned = settings.redactingText(text)

        #expect(cleaned == CrashReportScrubber.redact(text))
        #expect(cleaned == text)
    }
}
