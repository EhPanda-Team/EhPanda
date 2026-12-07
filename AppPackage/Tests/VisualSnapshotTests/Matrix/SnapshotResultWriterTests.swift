import Foundation
import Synchronization
import VisualSnapshotSupport
import XCTest

/// The files a matrix run writes: the key and path of a coordinate, its result line and pictures, and its height line.
final class SnapshotResultWriterTests: XCTestCase {
    /// Height lines go to `heights.jsonl` and never to `results.jsonl`; a coordinate keeps its first final line, and
    /// an `error` line gives way to a later measurement.
    func testHeightLinesHaveTheirOwnFileAndKeepTheFirstFinalLine() throws {
        let writer = SnapshotResultWriter(output: try Self.temporaryDirectory())
        let key = "a__en__large__portrait__iphone__light"
        func line(_ status: SnapshotHeightStatus, needed: Int?) -> SnapshotHeightLine {
            SnapshotHeightLine(key: key, status: status, neededPoints: needed, screenPoints: 912, steps: 1, reason: nil)
        }
        XCTAssertTrue(try writer.appendHeight(line(.error, needed: nil)))
        XCTAssertFalse(try writer.appendHeight(line(.error, needed: nil)))
        XCTAssertTrue(try writer.appendHeight(line(.measured, needed: 1200)))
        XCTAssertFalse(try writer.appendHeight(line(.measured, needed: 1300)))
        XCTAssertFalse(FileManager.default.fileExists(atPath: writer.resultsURL.path(percentEncoded: false)))
        let decoded = try String(contentsOf: writer.heightsURL, encoding: .utf8)
            .split(separator: "\n")
            .map({ try JSONDecoder().decode(SnapshotHeightLine.self, from: Data($0.utf8)) })
        XCTAssertEqual(decoded, [line(.error, needed: nil), line(.measured, needed: 1200)])
        let text = try String(contentsOf: writer.heightsURL, encoding: .utf8)
        XCTAssertTrue(text.contains("\"status\":\"error\""))
        XCTAssertTrue(text.contains("\"reason\":null"))
    }

    /// The same sample strings are asserted by `Scripts/visual/test_snapshot_matrix.py`.
    func testCoordinateKeyAndBaselinePathMatchTheContract() {
        struct Sample {
            let coordinate: SnapshotCoordinate
            let key: String
            let path: String

            init(_ coordinate: SnapshotCoordinate, _ key: String, _ path: String) {
                self.coordinate = coordinate
                self.key = key
                self.path = path
            }
        }
        let samples: [Sample] = [
            .init(.init(scenario: "home-populated", locale: "en", size: "large", orientation: "portrait",
                        family: "iphone", theme: "light"),
                  "home-populated__en__large__portrait__iphone__light",
                  "iphone/en/large/home-populated/portrait-light.png"),
            .init(.init(scenario: "report-form-sending", locale: "zh-Hant", size: "accessibility5",
                        orientation: "landscape", family: "ipad", theme: "dark"),
                  "report-form-sending__zh-Hant__accessibility5__landscape__ipad__dark",
                  "ipad/zh-Hant/accessibility5/report-form-sending/landscape-dark.png"),
            .init(.init(scenario: "agewall-unticked", locale: "de", size: "xSmall", orientation: "portrait",
                        family: "ipad", theme: "light"),
                  "agewall-unticked__de__xSmall__portrait__ipad__light",
                  "ipad/de/xSmall/agewall-unticked/portrait-light.png")
        ]
        for sample in samples {
            XCTAssertEqual(sample.coordinate.key, sample.key)
            XCTAssertEqual(sample.coordinate.baselinePath, sample.path)
        }
        XCTAssertEqual(samples.first?.coordinate.configuration, "en-large")
    }

    func testResultWriterAppendsOneLinePerCoordinate() throws {
        let writer = SnapshotResultWriter(output: try Self.temporaryDirectory())
        let line = SnapshotResultLine(
            key: "a__en__large__portrait__iphone__light", status: .passed, attempts: 1, flaky: false, seconds: 1.2,
            settleSamples: 7, bytes: 10, sha256: "00", reason: nil
        )
        try writer.append(line)
        try writer.append(SnapshotResultLine(
            key: "b__en__large__portrait__iphone__light", status: .notApplicable, attempts: 0, flaky: false,
            seconds: 0, settleSamples: 0, bytes: 0, sha256: nil, reason: "width-compact"
        ))
        let lines = try writer.lines()
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines.first, line)
        let text = try String(contentsOf: writer.resultsURL, encoding: .utf8)
        XCTAssertTrue(text.contains("\"status\":\"notApplicable\""))
        XCTAssertTrue(text.contains("\"status\":\"passed\""))
    }

    func testRecordedKeysPassOverALineCutShort() throws {
        let writer = SnapshotResultWriter(output: try Self.temporaryDirectory())
        XCTAssertEqual(try writer.recordedKeys(), [])
        try writer.append(SnapshotResultLine(
            key: "a__en__large__portrait__iphone__light", status: .passed, attempts: 1, flaky: false, seconds: 1.2,
            settleSamples: 7, bytes: 10, sha256: "00", reason: nil
        ))
        let handle = try FileHandle(forWritingTo: writer.resultsURL)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("{\"key\":\"b__en".utf8))
        try handle.close()
        XCTAssertEqual(try writer.recordedKeys(), ["a__en__large__portrait__iphone__light"])
    }

    func testResultWriterKeepsTheFirstLineOfACoordinateAndItsPictures() throws {
        // Run 43298876957, s15: runners XCTest had given up woke and wrote coordinates their replacements had written.
        let writer = SnapshotResultWriter(output: try Self.temporaryDirectory())
        let key = "a__en__large__portrait__iphone__light", path = "iphone/en/large/a/portrait-light.png"
        func line(_ sha: String) -> SnapshotResultLine {
            SnapshotResultLine(
                key: key, status: .recorded, attempts: 1, flaky: false, seconds: 1, settleSamples: 2, bytes: 1,
                sha256: sha, reason: nil
            )
        }
        let first = SnapshotPicture(Data([1]), kind: nil, relativePath: path)
        XCTAssertTrue(try writer.append(line("01"), pictures: [first]))
        XCTAssertFalse(try writer.append(line("02"), pictures: [
            SnapshotPicture(Data([2]), kind: nil, relativePath: path),
            SnapshotPicture(Data([2]), kind: "first-actual", relativePath: path)
        ]))
        XCTAssertEqual(try writer.lines(), [line("01")])
        XCTAssertEqual(try Data(contentsOf: writer.output.appending(path: path)), Data([1]))
        let firstActual = writer.output.appending(path: "first-actual").appending(path: path)
        XCTAssertFalse(FileManager.default.fileExists(atPath: firstActual.path(percentEncoded: false)))
    }

    func testTwoWritersOfOneCoordinateKeepOneLineAndItsPicture() throws {
        // Two processes (a stalled runner and its replacement) write the same coordinate at once: one line is kept,
        // and the picture on disk is the one that line names.
        let output = try Self.temporaryDirectory()
        for round in 0..<20 {
            let key = "a\(round)__en__large__portrait__iphone__light"
            let path = "iphone/en/large/a\(round)/portrait-light.png"
            let accepted = Mutex<[Int]>([])
            DispatchQueue.concurrentPerform(iterations: 2) { writerIndex in
                // Each writer opens the results file itself, as each process does.
                let writer = SnapshotResultWriter(output: output)
                let byte = UInt8(writerIndex + 1)
                do {
                    let wrote = try writer.append(
                        Self.recordedLine(key, sha: String(format: "%02x", byte)),
                        pictures: [SnapshotPicture(Data(repeating: byte, count: 4096), kind: nil, relativePath: path)]
                    )
                    if wrote {
                        accepted.withLock({ $0.append(writerIndex) })
                    }
                } catch {
                    XCTFail("round \(round), writer \(writerIndex): \(error)")
                }
            }
            let writer = SnapshotResultWriter(output: output)
            let lines = try writer.lines().filter({ $0.key == key })
            XCTAssertEqual(accepted.withLock({ $0.count }), 1, "round \(round)")
            XCTAssertEqual(lines.count, 1, "round \(round)")
            let picture = try Data(contentsOf: output.appending(path: path))
            XCTAssertEqual(lines.first?.sha256, picture.first.map({ String(format: "%02x", $0) }), "round \(round)")
        }
        XCTAssertEqual(try Self.stagedFiles(in: output), [])
    }

    func testACaptureAfterAFailedOneIsWrittenAndThenKept() throws {
        let writer = SnapshotResultWriter(output: try Self.temporaryDirectory())
        let key = "a__en__large__portrait__iphone__light", path = "iphone/en/large/a/portrait-light.png"
        let failure = SnapshotResultLine(
            key: key, status: .error, attempts: 2, flaky: false, seconds: 1, settleSamples: 0, bytes: 1,
            sha256: nil, reason: "interaction"
        )
        let timeout = SnapshotResultLine(
            key: key, status: .timeout, attempts: 2, flaky: false, seconds: 1, settleSamples: 0, bytes: 0,
            sha256: nil, reason: "settle"
        )
        let failurePicture = SnapshotPicture(Data([9]), kind: "actual", relativePath: path)
        XCTAssertTrue(try writer.append(failure, pictures: [failurePicture]))
        // A second failure adds nothing: the coordinate still waits for a capture.
        XCTAssertFalse(try writer.append(timeout))
        XCTAssertTrue(try writer.append(
            Self.recordedLine(key, sha: "01"), pictures: [SnapshotPicture(Data([1]), kind: nil, relativePath: path)]
        ))
        XCTAssertFalse(try writer.append(
            Self.recordedLine(key, sha: "02"), pictures: [SnapshotPicture(Data([2]), kind: nil, relativePath: path)]
        ))
        XCTAssertFalse(try writer.append(timeout))
        XCTAssertEqual(try writer.lines(), [failure, Self.recordedLine(key, sha: "01")])
        XCTAssertEqual(try Data(contentsOf: writer.output.appending(path: path)), Data([1]))
        XCTAssertEqual(try Data(contentsOf: writer.output.appending(path: "actual").appending(path: path)), Data([9]))
    }

    func testAPictureThatCannotBeStagedLeavesNoLineAndNoPicture() throws {
        let output = try Self.temporaryDirectory()
        let writer = SnapshotResultWriter(output: output)
        let key = "a__en__large__portrait__iphone__light", path = "iphone/en/large/a/portrait-light.png"
        // A file where the second picture's folder must go: staging it fails after the first picture was staged.
        try Data().write(to: output.appending(path: "difference"))
        XCTAssertThrowsError(try writer.append(Self.recordedLine(key, sha: "01"), pictures: [
            SnapshotPicture(Data([1]), kind: nil, relativePath: path),
            SnapshotPicture(Data([1]), kind: "difference", relativePath: path)
        ]))
        XCTAssertEqual(try writer.lines(), [])
        XCTAssertFalse(FileManager.default.fileExists(atPath: output.appending(path: path).path(percentEncoded: false)))
        XCTAssertEqual(try Self.stagedFiles(in: output), [])
        // The coordinate is still open: its re-run writes it.
        XCTAssertTrue(try writer.append(
            Self.recordedLine(key, sha: "02"), pictures: [SnapshotPicture(Data([2]), kind: nil, relativePath: path)]
        ))
        XCTAssertEqual(try Data(contentsOf: output.appending(path: path)), Data([2]))
    }

    func testAPictureThatCannotBeMovedIntoPlaceLeavesNoLine() throws {
        let output = try Self.temporaryDirectory()
        let writer = SnapshotResultWriter(output: output)
        let key = "a__en__large__portrait__iphone__light", path = "iphone/en/large/a/portrait-light.png"
        // A folder that is not empty where the second picture must go: moving it into place fails under the lock.
        let blocked = output.appending(path: "actual").appending(path: path, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: blocked, withIntermediateDirectories: true)
        try Data([0]).write(to: blocked.appending(path: "keep"))
        XCTAssertThrowsError(try writer.append(Self.recordedLine(key, sha: "01"), pictures: [
            SnapshotPicture(Data([1]), kind: nil, relativePath: path),
            SnapshotPicture(Data([1]), kind: "actual", relativePath: path)
        ]))
        XCTAssertEqual(try writer.lines(), [])
        XCTAssertEqual(try Self.stagedFiles(in: output), [])
        // The picture moved before the failure is replaced by the coordinate's re-run.
        XCTAssertTrue(try writer.append(
            Self.recordedLine(key, sha: "02"), pictures: [SnapshotPicture(Data([2]), kind: nil, relativePath: path)]
        ))
        XCTAssertEqual(try writer.lines(), [Self.recordedLine(key, sha: "02")])
        XCTAssertEqual(try Data(contentsOf: output.appending(path: path)), Data([2]))
    }

    func testAWriterGivesUpOnALockHeldTooLong() throws {
        // A frozen holder must not hang the runner that replaced it.
        let output = try Self.temporaryDirectory()
        let writer = SnapshotResultWriter(output: output, lockTimeout: .milliseconds(200))
        try writer.append(Self.recordedLine("b__en__large__portrait__iphone__light", sha: "00"))
        let holder = open(writer.resultsURL.path(percentEncoded: false), O_RDONLY)
        XCTAssertGreaterThanOrEqual(holder, 0)
        defer { close(holder) }
        XCTAssertEqual(flock(holder, LOCK_EX), 0)
        let key = "a__en__large__portrait__iphone__light", path = "iphone/en/large/a/portrait-light.png"
        XCTAssertThrowsError(try writer.append(
            Self.recordedLine(key, sha: "01"), pictures: [SnapshotPicture(Data([1]), kind: nil, relativePath: path)]
        )) { error in
            XCTAssertEqual(error as? SnapshotResultWriterError, .lockTimedOut)
        }
        flock(holder, LOCK_UN)
        XCTAssertEqual(try writer.recordedKeys(), ["b__en__large__portrait__iphone__light"])
        XCTAssertFalse(FileManager.default.fileExists(atPath: output.appending(path: path).path(percentEncoded: false)))
        XCTAssertEqual(try Self.stagedFiles(in: output), [])
    }

    // MARK: Helpers

    private static func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(component: "ehp19-capture-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func recordedLine(_ key: String, sha: String) -> SnapshotResultLine {
        SnapshotResultLine(
            key: key, status: .recorded, attempts: 1, flaky: false, seconds: 1, settleSamples: 2, bytes: 1,
            sha256: sha, reason: nil
        )
    }

    /// The files left in the writer's staging folder (empty once every append has finished).
    private static func stagedFiles(in output: URL) throws -> [String] {
        let staging = output.appending(path: ".staging", directoryHint: .isDirectory)
        guard let walker = FileManager.default.enumerator(at: staging, includingPropertiesForKeys: nil) else {
            return []
        }
        return walker.compactMap({ $0 as? URL }).filter({ !$0.hasDirectoryPath }).map(\.lastPathComponent)
    }
}
