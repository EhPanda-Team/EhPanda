@testable import AirFeedback
import Foundation
import MetricKit
import Synchronization
import Testing

struct AirCrashReportSourcesTests {
    private final class Source: Sendable {
        private let released: @Sendable () -> Void

        init(released: @escaping @Sendable () -> Void) {
            self.released = released
        }

        deinit {
            released()
        }
    }

    private static func uuid(_ index: Int) -> String {
        String(format: "00000000-0000-4000-8000-%012d", index)
    }

    private static func frame(
        _ index: Int, hasUUID: Bool = true, subFrames: [[String: Any]] = []
    ) -> [String: Any] {
        var frame: [String: Any] = ["offsetIntoBinaryTextSegment": index, "subFrames": subFrames]
        if hasUUID { frame["binaryUUID"] = uuid(index) }
        return frame
    }

    private static func diagnosticReport(endingAt seconds: Double) throws -> DiagnosticReport {
        let branch = frame(3, subFrames: [frame(4)])
        let unidentified = frame(5, hasUUID: false, subFrames: [frame(6)])
        let crash: [String: Any] = [
            "callStackTree": [
                "callStackPerThread": true,
                "callStackThreads": [
                    ["rootFrames": [frame(1)]],
                    [
                        "threadAttributed": true,
                        "rootFrames": [frame(2, subFrames: [branch, unidentified]), frame(7)]
                    ]
                ],
                "binaryInfo": [1, 2, 4].map({ ["uuid": uuid($0), "name": "Image\($0)"] })
            ],
            "exceptionType": 1,
            "exceptionCode": 2,
            "signal": 11,
            "terminationReason": "reason",
            "exceptionReason": [
                "composedMessage": "message", "formatString": "", "arguments": [], "exceptionType": "",
                "className": "", "exceptionName": "name"
            ]
        ]
        let environment: [String: Any] = [
            "regionFormat": "US",
            "osVersion": ["platform": "iPhone OS", "number": "26.1", "buildNumber": "23B85"],
            "deviceType": "iPhone18,1", "platformArchitecture": "arm64e", "lowPowerModeEnabled": false,
            "isTestFlightApp": false, "applicationVersion": "1.2.3", "applicationBuildVersion": "45",
            "bundleIdentifier": "example.app", "signpostData": [], "states": []
        ]
        let json = try JSONSerialization.data(withJSONObject: [
            "timeRange": ["begin": seconds - 60, "end": seconds],
            "environment": environment,
            "crashDiagnostic": crash
        ])
        return try JSONDecoder().decode(DiagnosticReport.self, from: json)
    }

    private static func thread(crashed: Bool, _ frames: [(String, Int)]) throws -> AirCrashReports.StackThread {
        AirCrashReports.StackThread(
            crashed: crashed,
            frames: try frames.map({ image, index in
                AirCrashReports.StackFrame(
                    image: image, uuid: try #require(UUID(uuidString: uuid(index))), offset: UInt64(index)
                )
            })
        )
    }

    @Test
    func aReportGivesItsFieldsAndTheFramesOfEachThreadParentsFirst() throws {
        let end = Date(timeIntervalSince1970: 1_700_000_000)
        let report = try Self.diagnosticReport(endingAt: end.timeIntervalSinceReferenceDate)
        let crash = try #require(AirCrashReports.Crash(report))
        let threads = [
            try Self.thread(crashed: false, [("Image1", 1)]),
            try Self.thread(crashed: true, [("Image2", 2), ("", 3), ("Image4", 4), ("", 6), ("", 7)])
        ]
        #expect(
            crash == CrashFixtures.crash(threads, name: "name", message: "message", terminationReason: "reason")
        )
    }

    @Test
    func aReportIsQueuedAndItsSourceIsHeldUntilTheReportsEnd() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let queue = AirCrashReports(
            settings: AirCrashReportSettings(
                appKey: nil,
                endpoint: nil,
                userAgent: "Example",
                bundleID: "example.app",
                folder: store.folder,
                defaults: store.defaults,
                redactingText: { $0 },
                reportingRefusal: { _ in }
            )
        )
        let report = try Self.diagnosticReport(endingAt: 0)
        let isReleased = Mutex(false)
        let (reports, continuation) = AsyncStream.makeStream(of: DiagnosticReport.self)
        let receiving = Task {
            await queue.receive(reports, heldBy: Source(released: { isReleased.withLock({ $0 = true }) }))
        }
        continuation.yield(report)
        for _ in 0 ..< 500 where queue.queued().isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        let isReleasedWhileWaiting = isReleased.withLock({ $0 })
        continuation.finish()
        await receiving.value
        let isReleasedAfterwards = isReleased.withLock({ $0 })
        #expect(queue.queued().count == 1)
        #expect(!isReleasedWhileWaiting)
        #expect(isReleasedAfterwards)
    }
}
