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

    private static func converted(_ frame: [String: Any], names: inout [String: String]) -> [String: Any] {
        var frame = frame
        let name = frame.removeValue(forKey: "binaryName") as? String
        if let uuid = frame["binaryUUID"] as? String, let name { names[uuid] = name }
        let subFrames = frame["subFrames"] as? [[String: Any]] ?? []
        frame["subFrames"] = subFrames.map({ converted($0, names: &names) })
        return frame
    }

    private static func diagnosticReport(tree name: String, seconds: Double) throws -> Data {
        let json = try JSONSerialization.jsonObject(with: try CrashFixtures.tree(name))
        let tree = try #require(json as? [String: Any])
        var names: [String: String] = [:]
        let threads = try #require(tree["callStacks"] as? [[String: Any]]).map({ thread in
            let roots = thread["callStackRootFrames"] as? [[String: Any]] ?? []
            return [
                "threadAttributed": thread["threadAttributed"] ?? false,
                "rootFrames": roots.map({ converted($0, names: &names) })
            ]
        })
        let crash: [String: Any] = [
            "callStackTree": [
                "callStackPerThread": true,
                "callStackThreads": threads,
                "binaryInfo": names.map({ ["uuid": $0.key, "name": $0.value] })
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
        return try JSONSerialization.data(withJSONObject: [
            "timeRange": ["begin": seconds - 60, "end": seconds],
            "environment": environment,
            "crashDiagnostic": crash
        ])
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    @Test(arguments: ["crashed-second", "many-threads", "empty-image-names", "no-frames"])
    func bothSystemInterfacesGiveTheSameCrash(tree: String) throws {
        let end = Date(timeIntervalSince1970: 1_700_000_000)
        let json = try Self.diagnosticReport(tree: tree, seconds: end.timeIntervalSinceReferenceDate)
        let report = try JSONDecoder().decode(DiagnosticReport.self, from: json)
        let crash = try #require(AirCrashReports.Crash(report))
        #expect(
            crash == CrashFixtures.crash(
                try CrashFixtures.tree(tree), name: "name", message: "message", terminationReason: "reason"
            )
        )
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    @Test
    func aReportOfTheNewInterfaceIsQueuedAndItsSourceIsHeldUntilTheReportsEnd() async throws {
        let store = ScratchStore()
        let queue = AirCrashReports(
            settings: AirCrashReportSettings(
                appKey: nil,
                endpoint: nil,
                userAgent: "Example",
                bundleID: "example.app",
                folder: store.folder,
                defaults: store.defaults,
                redactingText: { $0 }
            )
        )
        let json = try Self.diagnosticReport(tree: "crashed-second", seconds: 0)
        let report = try JSONDecoder().decode(DiagnosticReport.self, from: json)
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
        try store.remove()
    }

    @Test
    func aStackTenThousandFramesDeepIsReadToTheEnd() throws {
        let depth = 10_000
        let open = #"{"binaryUUID":"00000000-0000-4000-8000-000000000001","offsetIntoBinaryTextSegment":16,"#
            + #""binaryName":"App \"quoted\"","subFrames":["#
        let json = #"{"callStacks":[{"threadAttributed":true,"callStackRootFrames":["#
            + String(repeating: open, count: depth) + String(repeating: "]}", count: depth) + "]}]}"
        let threads = try #require(AirCallStackScanner.threads(in: Data(json.utf8)))
        #expect(threads.count == 1)
        #expect(threads.first?.crashed == true)
        #expect(threads.first?.frames.count == depth)
    }
}
