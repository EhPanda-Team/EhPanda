@testable import AirFeedback
import CryptoKit
import Foundation
import Testing

struct AirCrashReportsTests {
    private static func normalizedBodies(
        of crashes: [AirCrashReports.Crash],
        canonicalizeOSAtIndices osFallbackIndices: Set<Int> = []
    ) throws -> [String] {
        let expectedBundleID = Bundle.main.bundleIdentifier ?? ""
        let expectedLocale = Locale.current.identifier
        #if os(macOS)
        let expectedPlatform = "macOS"
        #else
        let expectedPlatform = "iOS"
        #endif

        return try CrashFixtures.bodies(of: crashes).enumerated().map { index, body in
            #expect(body.id.count == 36)
            #expect(body.json.count <= 500_000)
            var report = try #require(JSONSerialization.jsonObject(with: body.json) as? [String: Any])
            var app = try #require(report["app"] as? [String: Any])
            var device = try #require(report["device"] as? [String: Any])
            #expect(app["bundleID"] as? String == expectedBundleID)
            #expect(device["locale"] as? String == expectedLocale)
            app["bundleID"] = "BUNDLE-ID"
            device["locale"] = "LOCALE"
            if osFallbackIndices.contains(index) {
                #expect(device["os"] as? String == expectedPlatform)
                device["os"] = "THIS-PLATFORM"
            }
            report["app"] = app
            report["device"] = device
            let canonical = try JSONSerialization.data(
                withJSONObject: report, options: [.sortedKeys, .withoutEscapingSlashes]
            )
            let text = try #require(String(bytes: canonical, encoding: .utf8))
            return text.replacingOccurrences(of: body.id, with: "REPORT-ID")
        }
    }

    private static func check(_ text: String, against name: String) throws {
        let golden = try String(contentsOf: CrashFixtures.folder.appending(path: "goldens/\(name)"), encoding: .utf8)
        #expect(text == golden, "the body differs from the golden \(name)")
    }

    @Test
    func theCrashedThreadComesFirstAndAThreadWithNoFramesIsDropped() throws {
        let bodies = try Self.normalizedBodies(of: [CrashFixtures.crash(try CrashFixtures.tree("crashed-second"))])
        #expect(bodies.count == 1)
        try Self.check(bodies.joined(separator: "\n"), against: "crashed-second.json")
    }

    @Test
    func atMostSixtyFourThreadsAreKeptWithTheCrashedOneFirst() throws {
        let bodies = try Self.normalizedBodies(of: [CrashFixtures.crash(try CrashFixtures.tree("many-threads"))])
        try Self.check(bodies.joined(separator: "\n"), against: "many-threads.json")
    }

    @Test
    func theCrashedThreadKeepsTwoHundredFiftySixFramesAndTheOthersSixtyFour() throws {
        let bodies = try Self.normalizedBodies(of: [CrashFixtures.crash(try CrashFixtures.tree("long-crashed"))])
        try Self.check(bodies.joined(separator: "\n"), against: "long-crashed.json")
    }

    @Test
    func anEmptyOrMissingImageNameBecomesThreeQuestionMarks() throws {
        let crash = CrashFixtures.crash(try CrashFixtures.tree("empty-image-names"))
        let bodies = try Self.normalizedBodies(of: [crash])
        try Self.check(bodies.joined(separator: "\n"), against: "empty-image-names.json")
    }

    @Test
    func aTreeWithNoFrameAndABrokenTreeGiveNoBody() throws {
        let noFrames = CrashFixtures.crash(try CrashFixtures.tree("no-frames"))
        let broken = CrashFixtures.crash(try CrashFixtures.tree("malformed"))
        let empty = CrashFixtures.crash(Data())
        #expect(try Self.normalizedBodies(of: [noFrames, broken, empty]).isEmpty)
    }

    @Test
    func theBodyIsTrimmedToTheCapAndTheTrimIsRepeatable() throws {
        let name = String(repeating: "n", count: 3_000)
        var opens = ""
        for index in 0..<256 {
            let uuid = String(format: "00000000-0000-4000-8000-%012X", index + 1)
            opens += #"{"binaryUUID":"\#(uuid)","offsetIntoBinaryTextSegment":\#(index * 8),"#
                + #""binaryName":"\#(name)\#(index)","subFrames":["#
        }
        let json = #"{"callStacks":[{"threadAttributed":true,"callStackRootFrames":["#
            + opens + String(repeating: "]}", count: 256) + "]}]}"
        let first = try Self.normalizedBodies(of: [CrashFixtures.crash(Data(json.utf8))])
        let second = try Self.normalizedBodies(of: [CrashFixtures.crash(Data(json.utf8))])
        #expect(first.count == 1)
        #expect(first == second)
        let body = try #require(first.first)
        let digest = SHA256.hash(data: Data(body.utf8)).map({ String(format: "%02x", $0) }).joined()
        try Self.check("\(body.utf8.count) \(digest)\n", against: "cap.sha256")
    }

    @Test
    func theExceptionTextsAreCappedAndAnEmptyOneIsNull() throws {
        let tree = try CrashFixtures.tree("crashed-second")
        let long = [
            CrashFixtures.crash(
                tree, name: String(repeating: "N", count: 300), message: String(repeating: "M", count: 2_000),
                terminationReason: String(repeating: "T", count: 600)
            ),
            CrashFixtures.crash(tree, name: "", message: "", terminationReason: ""),
            CrashFixtures.crash(
                tree, name: "NSInvalidArgumentException", message: "unrecognized selector", terminationReason: nil
            ),
            CrashFixtures.crash(tree)
        ]
        try Self.check(try Self.normalizedBodies(of: long).joined(separator: "\n"), against: "exception-texts.json")
    }

    @Test
    func theSystemNameVersionAndBuildAreReadFromMetricKitsText() throws {
        let tree = try CrashFixtures.tree("crashed-second")
        let cases: [(os: String, model: String)] = [
            ("iPhone OS 26.1 (23B85)", "iPhone18,1"), ("iPhone OS 26.1 (23B85)", "iPad16,3"),
            ("iOS 26.0", "iPhone17,1"), ("macOS 26.1 (25B78)", "Mac16,1"), ("visionOS 26.0", "RealityDevice14,1"),
            ("xrOS 2.0 (22N1)", "RealityDevice14,1"),
            ("tvOS 26.0", "AppleTV14,1"), ("watchOS 12.0 (23R1)", "Watch7,1"), ("", "iPhone18,1"),
            ("Version 26.0 (Build 23A1)", "iPhone18,1"), ("Strange OS 9 (x)", "iPhone18,1")
        ]
        let crashes = cases.map({ CrashFixtures.crash(tree, osVersion: $0.os, deviceModel: $0.model) })
        let bodies = try Self.normalizedBodies(of: crashes, canonicalizeOSAtIndices: [8, 9])
        try Self.check(bodies.joined(separator: "\n"), against: "operating-systems.json")
    }

    @Test
    func anImageNamedLikeTheRunningExecutableIsMarkedInApp() throws {
        let executable = try #require(Bundle.main.executableURL?.lastPathComponent)
        let treeJSON = #"{"callStacks":[{"threadAttributed":true,"callStackRootFrames":["#
            + #"{"binaryUUID":"00000000-0000-4000-8000-000000000001","offsetIntoBinaryTextSegment":16,"#
            + #""binaryName":"\#(executable)","subFrames":["#
            + #"{"binaryUUID":"00000000-0000-4000-8000-000000000002","offsetIntoBinaryTextSegment":32,"#
            + #""binaryName":"libsystem_c.dylib"}]}]}]}"#
        let bodies = CrashFixtures.bodies(of: [CrashFixtures.crash(Data(treeJSON.utf8))])
        let body = try #require(bodies.first)
        let report = try #require(JSONSerialization.jsonObject(with: body.json) as? [String: Any])
        let threads = try #require(report["threads"] as? [[String: Any]])
        let frames = try #require(threads.first?["frames"] as? [[String: Any]])
        #expect(frames.count == 2)
        #expect(frames[0]["image"] as? String == executable)
        #expect(frames[0]["inApp"] as? Bool == true)
        #expect(frames[1]["image"] as? String == "libsystem_c.dylib")
        #expect(frames[1]["inApp"] as? Bool == false)
    }
}
