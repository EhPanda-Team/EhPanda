import Foundation
import XCTest

/// The daily live-parsing check (19-14; 19-CONTEXT D-20 to D-24). It runs only with `EHPANDA_LIVE_CHECK=1`, reads
/// every guest page in order and writes `results.json` to `EHPANDA_LIVE_CHECK_OUTPUT`. It passes whenever the
/// results were written: the reporter judges them (19-15), so no assertion here carries page-derived text.
///
/// The file is rewritten after each page (19-48), so a test process that crashes or is stopped by the time allowance
/// leaves the pages it finished: `run-live-check.sh` reads how far the run got from the file, and the file holds only
/// the fixed vocabulary of every `results.json`. Each write replaces the file whole, so a stop in the middle of a
/// write cannot leave half of one.
final class DailyLiveCheckTests: XCTestCase {
    func testLivePages() async throws {
        try LiveCheckGate.requireOptIn()
        let output = try XCTUnwrap(LiveCheckGate.outputDirectory, "EHPANDA_LIVE_CHECK_OUTPUT is not set.")
        let mode: LiveCheckMode = LiveCheckGate.mode == "hosted" ? .hosted : .local
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let file = output.appending(path: "results.json")
        var writeFailure: (any Error)?
        let results = await LiveCheckRunner().run(mode: mode) { partial in
            do {
                try partial.encoded().write(to: file, options: .atomic)
            } catch {
                writeFailure = writeFailure ?? error
            }
        }
        try results.encoded().write(to: file, options: .atomic)
        if let writeFailure { throw writeFailure }
    }
}
