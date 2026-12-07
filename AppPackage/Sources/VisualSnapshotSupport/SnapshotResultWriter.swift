public import Foundation

/// One line of `results.jsonl` (19-RESEARCH §9). Reasons are fixed codes, never page text.
public struct SnapshotResultLine: Codable, Equatable, Sendable {
    public let key: String
    public let status: SnapshotStatus
    public let attempts: Int
    public let flaky: Bool
    public let seconds: Double
    public let settleSamples: Int
    public let bytes: Int
    public let sha256: String?
    public let reason: String?

    public init(
        key: String, status: SnapshotStatus, attempts: Int, flaky: Bool, seconds: Double, settleSamples: Int,
        bytes: Int, sha256: String?, reason: String?
    ) {
        self.key = key
        self.status = status
        self.attempts = attempts
        self.flaky = flaky
        self.seconds = seconds
        self.settleSamples = settleSamples
        self.bytes = bytes
        self.sha256 = sha256
        self.reason = reason
    }
}

/// How a measuring run (``SnapshotMode/measure``) ended for one coordinate.
public enum SnapshotHeightStatus: String, Codable, Sendable {
    /// The page's needed height was found: the page fitted the window of its last hosting.
    case measured
    /// No window height covers the page: its most-overflowing scroll view keeps its height while the window grows
    /// (`cannot-cover:<class>`), it avoids a keyboard that is up (`cannot-cover:keyboard`), or a popover's source lies
    /// outside the scene's bounds, which stay at the screen's size while the window is taller
    /// (`cannot-cover:popover`).
    case cannotCover = "cannot-cover"
    /// The need kept moving with the window for the whole step budget.
    case didNotConverge = "did-not-converge"
    case error
    case notApplicable
}

/// One line of `heights.jsonl` (19-20, design section 3): the page height one coordinate needs. Reasons are fixed
/// codes, never page text.
public struct SnapshotHeightLine: Codable, Equatable, Sendable {
    public let key: String
    public let status: SnapshotHeightStatus
    /// The whole-point window height that covers the page (`measured`), or the last need seen.
    public let neededPoints: Int?
    /// The window's own height, the pinned device height.
    public let screenPoints: Int?
    /// How many heights above the window's own the page was hosted at.
    public let steps: Int
    public let reason: String?

    public init(
        key: String, status: SnapshotHeightStatus, neededPoints: Int?, screenPoints: Int?, steps: Int, reason: String?
    ) {
        self.key = key
        self.status = status
        self.neededPoints = neededPoints
        self.screenPoints = screenPoints
        self.steps = steps
        self.reason = reason
    }

    private enum CodingKeys: String, CodingKey {
        case key, status, neededPoints, screenPoints, steps, reason
    }

    /// Every field is written, `null` when empty, so a reader never has to tell a missing key from an empty one.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(key, forKey: .key)
        try container.encode(status, forKey: .status)
        try container.encode(neededPoints, forKey: .neededPoints)
        try container.encode(screenPoints, forKey: .screenPoints)
        try container.encode(steps, forKey: .steps)
        try container.encode(reason, forKey: .reason)
    }
}

/// `shard.json` (19-RESEARCH §9): what ran where, and the infrastructure error class, if any.
public struct SnapshotShardRecord: Codable, Equatable, Sendable {
    public enum Infrastructure: String, Codable, Sendable {
        case crash
        case timeout
        case runnerLost = "runner-lost"
        case drift
        case baselineMismatch = "baseline-mismatch"
    }

    public let shard: String
    public let units: [String]
    public let workers: Int
    public let xcodeBuild: String
    public let runtime: String
    public let model: String
    public let runnerImage: String?
    public let started: String
    public let finished: String
    public let infra: Infrastructure?

    public init(
        shard: String, units: [String], workers: Int, xcodeBuild: String, runtime: String, model: String,
        runnerImage: String?, started: String, finished: String, infra: Infrastructure?
    ) {
        self.shard = shard
        self.units = units
        self.workers = workers
        self.xcodeBuild = xcodeBuild
        self.runtime = runtime
        self.model = model
        self.runnerImage = runnerImage
        self.started = started
        self.finished = finished
        self.infra = infra
    }

    private enum CodingKeys: String, CodingKey {
        case shard, units, workers, xcodeBuild, runtime, model, runnerImage, started, finished, infra
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(shard, forKey: .shard)
        try container.encode(units, forKey: .units)
        try container.encode(workers, forKey: .workers)
        try container.encode(xcodeBuild, forKey: .xcodeBuild)
        try container.encode(runtime, forKey: .runtime)
        try container.encode(model, forKey: .model)
        try container.encode(runnerImage, forKey: .runnerImage)
        try container.encode(started, forKey: .started)
        try container.encode(finished, forKey: .finished)
        // `null` is written explicitly: a missing key would read as an unknown shard state.
        try container.encode(infra, forKey: .infra)
    }
}

/// A picture written with its result line: `kind` is the subdirectory (`actual`, `difference`, …) or `nil` for the
/// output root, and `relativePath` the coordinate's baseline path.
public struct SnapshotPicture: Sendable {
    public let data: Data
    public let kind: String?
    public let relativePath: String

    public init(_ data: Data, kind: String?, relativePath: String) {
        self.data = data
        self.kind = kind
        self.relativePath = relativePath
    }
}

/// Appends result lines to `<output>/results.jsonl` and writes the run's pictures under `<output>`.
///
/// Several simulator clones of one run share the output directory, so each line is one `write` to a descriptor
/// opened with `O_APPEND` under an exclusive `flock`: lines from different processes never interleave.
///
/// Each coordinate keeps its first final line, and only that line's pictures. A hosted runner froze for 25 minutes
/// (run 43298876957, shard s15): XCTest gave the stalled runners up, started new ones on the same clones and ran
/// their classes again, and the old runners woke and went on with the same classes. Both wrote each coordinate, the
/// aggregate kept the first line and the disk kept the last picture, and 34 lines named pictures whose digest and
/// size were not the ones on disk. A failed capture's line (`error`, `timeout`) is provisional: a later capture of
/// the coordinate is written after it, and the readers in `Scripts/visual/snapshot_results.py` count a recorded line
/// over a failed one.
///
/// The pictures are written to a staging directory first, outside the lock; under the lock the writer only reads
/// the lines, moves the staged pictures into place and appends the line, so a writer holds the lock briefly. A
/// holder that froze (as above) is waited for up to `lockTimeout`, then the append fails instead of hanging.
public struct SnapshotResultWriter: Sendable {
    public let output: URL
    /// How long ``append(_:pictures:)`` waits for another process's lock before it fails.
    public let lockTimeout: Duration

    public init(output: URL, lockTimeout: Duration = .seconds(120)) {
        self.output = output
        self.lockTimeout = lockTimeout
    }

    public var resultsURL: URL {
        output.appending(path: "results.jsonl")
    }

    /// The measuring mode's lines (19-20). A measuring run writes this file and never ``resultsURL``.
    public var heightsURL: URL {
        output.appending(path: "heights.jsonl")
    }

    /// Where pictures wait to be moved into place: below the output, so the move is a rename on one volume. A
    /// staged picture ends in `.partial`, so one a killed process left behind is never read as a picture.
    var stagingURL: URL {
        output.appending(path: ".staging", directoryHint: .isDirectory)
    }

    /// Whether a line of `status` is a failed capture that a later capture of its coordinate may follow.
    public static func isProvisional(_ status: SnapshotStatus) -> Bool {
        status == .error || status == .timeout
    }

    /// Writes `pictures`, then `line`, unless `line.key` already has a final line (or `line` is itself provisional
    /// and the key has any line); returns whether it wrote them.
    ///
    /// The pictures go into place before the line: a process killed between the two leaves pictures without a
    /// line, which the coordinate's next capture replaces, never a line without its pictures. A picture that cannot
    /// be staged leaves nothing behind.
    @discardableResult
    public func append(_ line: SnapshotResultLine, pictures: [SnapshotPicture] = []) throws -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try append(
            encoder.encode(line),
            LineTarget(
                file: resultsURL, key: line.key, isProvisional: Self.isProvisional(line.status),
                isProvisionalStatus: { SnapshotStatus(rawValue: $0).map(Self.isProvisional) ?? false }
            ),
            pictures: pictures
        )
    }

    /// Appends `line` to `heights.jsonl` under the same discipline as ``append(_:pictures:)``: one `write` to a
    /// descriptor opened with `O_APPEND` under an exclusive `flock`, and each coordinate keeps its first final line.
    /// An `error` line is provisional, so a later measurement of the coordinate follows it. Returns whether it wrote
    /// the line. The measuring mode writes no picture and no result line.
    @discardableResult
    public func appendHeight(_ line: SnapshotHeightLine) throws -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try append(
            encoder.encode(line),
            LineTarget(
                file: heightsURL, key: line.key, isProvisional: line.status == .error,
                isProvisionalStatus: { $0 == SnapshotHeightStatus.error.rawValue }
            ),
            pictures: []
        )
    }

    /// The file a line is appended to and how its coordinate's earlier lines read.
    private struct LineTarget {
        let file: URL
        let key: String
        /// Whether the new line is itself provisional.
        let isProvisional: Bool
        /// Whether an earlier line of this status is provisional.
        let isProvisionalStatus: @Sendable (String) -> Bool
    }

    private func append(_ encoded: Data, _ target: LineTarget, pictures: [SnapshotPicture]) throws -> Bool {
        let manager = FileManager.default
        try manager.createDirectory(at: output, withIntermediateDirectories: true)
        var data = encoded
        data.append(0x0A)

        let staging = stagingURL.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { Self.removeStaging(staging) }
        var staged: [(file: URL, destination: URL)] = []
        if !pictures.isEmpty {
            try manager.createDirectory(at: staging, withIntermediateDirectories: true)
        }
        for (index, picture) in pictures.enumerated() {
            let destination = pictureURL(kind: picture.kind, relativePath: picture.relativePath)
            try manager.createDirectory(
                at: destination.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            let file = staging.appending(path: "\(index).partial")
            try picture.data.write(to: file)
            staged.append((file, destination))
        }

        let descriptor = open(target.file.path(percentEncoded: false), O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard descriptor >= 0 else { throw SnapshotResultWriterError.open(errno) }
        defer { close(descriptor) }
        try lock(descriptor)
        defer { flock(descriptor, LOCK_UN) }
        switch try keyStates(in: target)[target.key] {
        case .final?:
            return false
        case .provisional? where target.isProvisional:
            return false
        case .provisional?, nil:
            break
        }
        for (file, destination) in staged {
            guard rename(file.path(percentEncoded: false), destination.path(percentEncoded: false)) == 0 else {
                throw SnapshotResultWriterError.move(errno)
            }
        }
        let written = data.withUnsafeBytes { buffer in
            write(descriptor, buffer.baseAddress, buffer.count)
        }
        guard written == data.count else { throw SnapshotResultWriterError.write(errno) }
        return true
    }

    /// Takes the exclusive lock on `descriptor`, trying again while another process holds it, up to `lockTimeout`.
    private func lock(_ descriptor: Int32) throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: lockTimeout)
        while flock(descriptor, LOCK_EX | LOCK_NB) != 0 {
            let error = errno
            guard error == EWOULDBLOCK || error == EINTR else { throw SnapshotResultWriterError.lock(error) }
            guard clock.now < deadline else { throw SnapshotResultWriterError.lockTimedOut }
            usleep(20_000)
        }
    }

    private enum KeyState {
        case provisional
        case final
    }

    /// Each written key's state: final once it has a line that is not provisional.
    private func keyStates(in target: LineTarget) throws -> [String: KeyState] {
        var states: [String: KeyState] = [:]
        for (key, status) in try readKeys(in: target.file) where states[key] != .final {
            let provisional = status.map(target.isProvisionalStatus) ?? false
            states[key] = provisional ? .provisional : .final
        }
        return states
    }

    private func pictureURL(kind: String?, relativePath: String) -> URL {
        let base = kind.map({ output.appending(path: $0, directoryHint: .isDirectory) }) ?? output
        return base.appending(path: relativePath)
    }

    /// Writes `data` at `relativePath` below the output, or below one of its subdirectories (`actual`,
    /// `difference`). Candidates go to the output root, so a candidate directory is laid out as a baseline slice.
    @discardableResult
    public func writePicture(_ data: Data, kind: String?, relativePath: String) throws -> URL {
        let url = pictureURL(kind: kind, relativePath: relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
        return url
    }

    public func writeShard(_ record: SnapshotShardRecord) throws {
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(record).write(to: output.appending(path: "shard.json"), options: .atomic)
    }

    /// The keys of every line written so far. A line that does not read as a result (a clone killed mid-write) is
    /// passed over: the caller only asks whether a coordinate already has its line.
    public func recordedKeys() throws -> Set<String> {
        Set(try readKeys(in: resultsURL).map(\.key))
    }

    /// Each line's key and status in `file`, in the order written; lines that do not read as a result are passed over.
    private func readKeys(in file: URL) throws -> [(key: String, status: String?)] {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return [] }
        let text = try String(contentsOf: file, encoding: .utf8)
        var keys: [(key: String, status: String?)] = []
        for line in text.split(separator: "\n") {
            let object: Any
            do {
                object = try JSONSerialization.jsonObject(with: Data(line.utf8))
            } catch {
                continue
            }
            if let fields = object as? [String: Any], let key = fields["key"] as? String {
                keys.append((key, fields["status"] as? String))
            }
        }
        return keys
    }

    /// Removes one append's staging folder: empty once its pictures moved into place, or holding the pictures of an
    /// append that stopped early. A folder that cannot be removed only leaves `.partial` files, which nothing reads.
    private static func removeStaging(_ staging: URL) {
        guard FileManager.default.fileExists(atPath: staging.path(percentEncoded: false)) else { return }
        do {
            try FileManager.default.removeItem(at: staging)
        } catch {
            return
        }
    }

    /// Reads every line written so far.
    public func lines() throws -> [SnapshotResultLine] {
        guard FileManager.default.fileExists(atPath: resultsURL.path(percentEncoded: false)) else { return [] }
        let decoder = JSONDecoder()
        return try String(contentsOf: resultsURL, encoding: .utf8)
            .split(separator: "\n")
            .map({ try decoder.decode(SnapshotResultLine.self, from: Data($0.utf8)) })
    }
}

public enum SnapshotResultWriterError: Error, Equatable {
    case open(Int32)
    case lock(Int32)
    /// Another process held the results file's lock for longer than `lockTimeout`.
    case lockTimedOut
    case move(Int32)
    case write(Int32)
}
