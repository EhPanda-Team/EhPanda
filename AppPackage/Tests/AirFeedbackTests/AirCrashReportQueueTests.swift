@testable import AirFeedback
import Foundation
import Synchronization
import Testing

struct AirCrashReportQueueTests {
    private final class Clock: Sendable {
        private let time: Mutex<Date>

        init(_ start: Date) {
            time = Mutex(start)
        }

        var now: Date {
            time.withLock({ $0 })
        }

        func advance(by seconds: TimeInterval) {
            time.withLock({ $0 += seconds })
        }
    }

    private static let notBeforeKey = "AirCrashReports.notBefore"

    private static func reports(
        in store: ScratchStore, appKey: String? = "test-key", endpoint: String? = nil, folder: URL?,
        now: @escaping @Sendable () -> Date = { Date() },
        reportingRefusal: @escaping @Sendable (AirCrashReportRefusal) -> Void = { _ in }
    ) -> AirCrashReports {
        AirCrashReports(
            settings: AirCrashReportSettings(
                appKey: appKey,
                endpoint: endpoint.flatMap({ URL(string: $0) }),
                userAgent: "Example",
                bundleID: "example.app",
                folder: folder,
                defaults: store.defaults,
                now: now,
                redactingText: { $0 },
                reportingRefusal: reportingRefusal
            )
        )
    }

    private static func filled(
        _ ids: [String], in store: ScratchStore, appKey: String? = "test-key", endpoint: String?,
        now: @escaping @Sendable () -> Date = { Date() },
        reportingRefusal: @escaping @Sendable (AirCrashReportRefusal) -> Void = { _ in }
    ) -> AirCrashReports {
        let queue = reports(
            in: store, appKey: appKey, endpoint: endpoint, folder: store.folder, now: now,
            reportingRefusal: reportingRefusal
        )
        for id in ids {
            queue.enqueue(Data(#"{"id":"\#(id)"}"#.utf8), id: id)
        }
        return queue
    }

    private static func script(
        _ answers: [String: LoopbackServer.Answer]
    ) -> @Sendable (LoopbackServer.Request) -> LoopbackServer.Answer {
        { request in
            let text = String(bytes: request.body, encoding: .utf8) ?? ""
            for (id, answer) in answers where text.contains("\"\(id)\"") { return answer }
            return LoopbackServer.Answer(status: 500)
        }
    }

    @Test
    func theQueueKeepsTheNewestTwentyOfTwentyOneNamedByTimeAndReportID() throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let folder = store.folder.appending(path: "queue", directoryHint: .isDirectory)
        let queue = Self.reports(in: store, folder: folder)
        for index in 0...20 {
            queue.enqueue(Data("body \(index)".utf8), id: String(format: "report-%02d", index))
        }
        let files = queue.queued()
        #expect(files.count == 20)
        let names = files.map(\.lastPathComponent)
        #expect(!names.contains(where: { $0.hasSuffix("report-00.json") }))
        #expect(names.last?.hasSuffix("-report-20.json") == true)
        #expect(names == names.sorted())
        for (offset, file) in files.enumerated() {
            let name = file.lastPathComponent
            #expect(name.range(of: #"^[0-9]{15}-report-[0-9]{2}\.json$"#, options: .regularExpression) != nil)
            #expect(try Data(contentsOf: file) == Data("body \(offset + 1)".utf8))
        }
        let values = try folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }

    @Test
    func aQueueWithNoFolderWritesAndListsNothing() {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let queue = Self.reports(in: store, folder: nil)
        queue.enqueue(Data("body".utf8), id: "report-00")
        #expect(queue.queued().isEmpty)
    }

    @Test
    func theDefaultFolderKeepsItsName() throws {
        let folder = try #require(AirCrashReportSettings.defaultFolder())
        #expect(folder.lastPathComponent == "AirCrashReports")
        #if os(macOS)
        let parent = Bundle.main.bundleIdentifier ?? "AirCrash"
        #else
        let parent = "Application Support"
        #endif
        #expect(folder.deletingLastPathComponent().lastPathComponent == parent)
    }

    @Test
    func theInstallIDIsMadeOnceAndKeptUnderItsKey() throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let first = Self.reports(in: store, folder: nil).installID()
        #expect(UUID(uuidString: first) != nil)
        #expect(first == first.lowercased())
        #expect(store.defaults().string(forKey: "AirCrashReports.installID") == first)
        #expect(Self.reports(in: store, folder: nil).installID() == first)
    }

    @Test
    func acceptedAndRefusedReportsLeaveTheQueueOldestFirst() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let server = try await LoopbackServer(answer: Self.script([
            "a1": .init(status: 202), "a2": .init(status: 200), "a3": .init(status: 404)
        ]))
        defer { server.stop() }
        let queue = Self.filled(["a1", "a2", "a3"], in: store, endpoint: server.url("/v1/ingest/crashes"))
        let expectedBodies = try queue.queued().map({ try Data(contentsOf: $0) })
        await queue.sendPass()
        #expect(server.requests.map(\.body) == expectedBodies)
        for request in server.requests {
            #expect(request.method == "POST")
            #expect(request.path == "/v1/ingest/crashes")
            #expect(request.headers["authorization"] == "Bearer test-key")
            #expect(request.headers["content-type"] == "application/json")
        }
        #expect(queue.queued().isEmpty)
    }

    @Test
    func aRefusedReportIsDroppedAndItsRefusalIsReportedOnce() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let body = Data(#"{"error":true,"code":"bundle_mismatch","reason":"Not this app's bundle ID."}"#.utf8)
        let server = try await LoopbackServer(answer: Self.script(["a1": .init(status: 400, body: body)]))
        defer { server.stop() }
        let refusals = Mutex([AirCrashReportRefusal]())
        let queue = Self.filled(
            ["a1"], in: store, endpoint: server.url("/v1/ingest/crashes"),
            reportingRefusal: { refusal in refusals.withLock({ $0.append(refusal) }) }
        )
        await queue.sendPass()
        await queue.sendPass()
        #expect(server.requests.count == 1)
        #expect(queue.queued().isEmpty)
        #expect(refusals.withLock({ $0.map(\.status) }) == [400])
        #expect(refusals.withLock({ $0.map(\.code) }) == ["bundle_mismatch"])
    }

    @Test(arguments: [
        (status: 200, isRefusal: false), (status: 202, isRefusal: false), (status: 299, isRefusal: false),
        (status: 400, isRefusal: true), (status: 407, isRefusal: true), (status: 408, isRefusal: false),
        (status: 409, isRefusal: true), (status: 428, isRefusal: true), (status: 429, isRefusal: false),
        (status: 430, isRefusal: true), (status: 499, isRefusal: true), (status: 500, isRefusal: false)
    ])
    func onlyAnAnswerThatDropsAReportUnstoredIsARefusal(status: Int, isRefusal: Bool) async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let server = try await LoopbackServer(answer: Self.script(["a1": .init(status: status)]))
        defer { server.stop() }
        let refusals = Mutex([AirCrashReportRefusal]())
        let queue = Self.filled(
            ["a1"], in: store, endpoint: server.url("/v1/ingest/crashes"),
            reportingRefusal: { refusal in refusals.withLock({ $0.append(refusal) }) }
        )
        await queue.sendPass()
        #expect(server.requests.count == 1)
        #expect(refusals.withLock({ $0.map(\.status) }) == (isRefusal ? [status] : []))
    }

    @Test
    func aTimeoutAndAServerErrorKeepTheReportAndThePassGoesOn() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let server = try await LoopbackServer(
            answer: Self.script(["b1": .init(status: 408), "b2": .init(status: 500)])
        )
        defer { server.stop() }
        let queue = Self.filled(["b1", "b2"], in: store, endpoint: server.url("/v1/ingest/crashes"))
        await queue.sendPass()
        #expect(server.requests.count == 2)
        #expect(queue.queued().count == 2)
    }

    @Test
    func tooManyRequestsEndsThePassAndHoldsLaterPassesBack() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let server = try await LoopbackServer(answer: Self.script([
            "c1": .init(status: 429, headers: ["Retry-After": "5"]), "c2": .init(status: 200)
        ]))
        defer { server.stop() }
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let clock = Clock(start)
        let queue = Self.filled(
            ["c1", "c2"], in: store, endpoint: server.url("/v1/ingest/crashes"), now: { clock.now }
        )
        await queue.sendPass()
        #expect(server.requests.count == 1)
        #expect(queue.queued().count == 2)
        let notBefore = try #require(store.defaults().object(forKey: Self.notBeforeKey) as? Date)
        #expect(notBefore == start.addingTimeInterval(5))
        clock.advance(by: 4)
        await queue.sendPass()
        #expect(server.requests.count == 1)
        clock.advance(by: 1)
        await queue.sendPass()
        #expect(server.requests.count == 2)
    }

    @Test
    func aClosedPortEndsThePassAndKeepsTheReport() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let server = try await LoopbackServer(answer: Self.script([:]))
        let closed = server.url("/v1/ingest/crashes")
        server.stop()
        let queue = Self.filled(["d1"], in: store, endpoint: closed)
        await queue.sendPass()
        #expect(queue.queued().count == 1)
    }

    @Test(arguments: [nil, ""])
    func withoutAnAppKeyNothingIsPosted(appKey: String?) async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let server = try await LoopbackServer(answer: Self.script([:]))
        defer { server.stop() }
        let queue = Self.filled(["e1"], in: store, appKey: appKey, endpoint: server.url("/v1/ingest/crashes"))
        #expect(queue.settings.destination == nil)
        await queue.sendPass()
        #expect(server.requests.isEmpty)
        #expect(queue.queued().count == 1)
    }

    @Test
    func withoutAnEndpointNothingIsPosted() async throws {
        let store = ScratchStore()
        defer { store.removeBestEffort() }
        let queue = Self.filled(["f1"], in: store, endpoint: nil)
        #expect(queue.settings.destination == nil)
        await queue.sendPass()
        #expect(queue.queued().count == 1)
    }
}
