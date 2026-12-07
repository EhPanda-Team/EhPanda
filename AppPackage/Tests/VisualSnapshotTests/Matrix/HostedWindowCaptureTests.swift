import AppFeature
import CryptoKit
import Foundation
import SwiftUI
import UIKit
import VisualSnapshotSupport
import XCTest

/// The capture core on small synthetic views in the app-hosted test's real key window (19-01 Task 1): settling,
/// capturing, comparing and retrying.
///
/// Each hosted view is put away in a teardown block, not in `defer`: putting a view away frees UIKit's gesture
/// recognizers, whose own thrown and caught error XCTest would otherwise report in place of the case's
/// (``BrowsingStepTests/testAStoppedCaretReadsTheSameOverTwoBlinks()``).
final class HostedWindowCaptureTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UITestAutomation.prepareIfNeeded()
    }

    @MainActor
    func testStaticViewSettlesAfterTheStableSpan() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let hosted = HostedWindowCapture.host(Self.sample(offset: 0), in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        let result = await HostedWindowCapture.settle(window)
        guard case .settled(let samples, let seconds) = result else {
            return XCTFail("A still view did not settle")
        }
        // Settling requires both the stable span and the six-read floor, so a single slow capture on a starved runner
        // cannot short-circuit on two or three reads before Liquid Glass and bar subviews converge.
        XCTAssertGreaterThanOrEqual(samples, HostedWindowCapture.minimumReads)
        XCTAssertGreaterThanOrEqual(seconds, HostedWindowCapture.stableSpan / .seconds(1))
    }

    @MainActor
    func testASettledAttemptRecordsTheSettledReadWithoutAnExtraCapture() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let before = HostedWindowCapture.captureCalls
        let outcome = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .light, reference: nil, mode: .candidate
        )
        XCTAssertEqual(outcome.status, .recorded)
        XCTAssertGreaterThanOrEqual(outcome.settleSamples, HostedWindowCapture.minimumReads)
        XCTAssertEqual(HostedWindowCapture.captureCalls - before, outcome.settleSamples)
    }

    /// A scenario that asks for more reads settles on no fewer, even on a host that would settle a still view on
    /// two (run 42533872440's first-launch candidates).
    @MainActor
    func testAStillViewSettlesOnNoFewerThanTheMinimumReads() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let hosted = HostedWindowCapture.host(Self.sample(offset: 0), in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        for reads in [2, 6, 9] {
            guard case .settled(let samples, _) = await HostedWindowCapture.settle(window, minimumReads: reads) else {
                return XCTFail("A still view did not settle on \(reads) reads")
            }
            XCTAssertGreaterThanOrEqual(samples, reads)
        }
    }

    @MainActor
    func testChangingViewTimesOutAfterTheSampleCap() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let hosted = HostedWindowCapture.host(ChangingView(), in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        let result = await HostedWindowCapture.settle(window)
        XCTAssertEqual(result.samples, HostedWindowCapture.maximumSamples)
        guard case .timeout = result else {
            return XCTFail("A view that keeps changing settled")
        }
    }

    /// Run 42577585956: on the iPad turned to landscape, every read that rendered the window again drew the
    /// first-launch page's dimmed Liquid Glass Continue a step different from the read before (1/255 in a few to a few
    /// hundred pixels, cycling through two or three states), so a still page read as changing until the sample cap.
    /// Reading a window that has settled must not change it: a second settle matches from its first read.
    @MainActor
    func testReadingASettledGlassPageDoesNotChangeIt() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let reads = BrowsingScenarios.firstLaunchMinimumReads
        for style in [UIUserInterfaceStyle.light, .dark] {
            let hosted = HostedWindowCapture.host(BrowsingScenarios.analyticsChoice(nil), in: window, style: style)
            addTeardownBlock { @MainActor in hosted.dispose() }
            guard case .settled = await HostedWindowCapture.settle(window, minimumReads: reads) else {
                return XCTFail("The still first-launch page did not settle (style \(style.rawValue))")
            }
            let again = await HostedWindowCapture.settle(window, minimumReads: reads)
            XCTAssertEqual(again.samples, reads, "Reading the settled page changed it (style \(style.rawValue))")
            hosted.dispose()
        }
    }

    /// Two reads match when no byte moved more than one step and the bytes that moved stay within half the
    /// comparison's byte budget, so a picture taken within that of the settled read stays within the budget of a
    /// reference recorded the same way.
    func testReadsMatchWithinOneStepAndHalfTheComparisonBudget() {
        let count = 400_000
        let half = Int((1 - HostedWindowCapture.precision) * Float(count)) / 2
        XCTAssertEqual(half, 20)
        let still = [UInt8](repeating: 128, count: count)
        XCTAssertTrue(HostedWindowCapture.readsMatch(still, still))
        let stepped = Self.read(still, setting: [4: 129, 9: 127, count - 1: 129])
        XCTAssertTrue(HostedWindowCapture.readsMatch(still, stepped))
        let jumped = Self.read(still, setting: [4: 130])
        XCTAssertFalse(HostedWindowCapture.readsMatch(still, jumped), "Two steps in one byte is a change")
        let spread = Self.read(still, setting: Dictionary(uniqueKeysWithValues: (0..<half).map({ ($0 * 7, 129) })))
        XCTAssertTrue(HostedWindowCapture.readsMatch(still, spread))
        let wider = Self.read(spread, setting: [count - 2: 127])
        XCTAssertFalse(HostedWindowCapture.readsMatch(still, wider), "More bytes than half the budget is a change")
        XCTAssertFalse(HostedWindowCapture.readsMatch(still, Array(still.dropLast(4))))
    }

    /// `bytes` with the bytes at the given offsets replaced.
    private static func read(_ bytes: [UInt8], setting changes: [Int: UInt8]) -> [UInt8] {
        bytes.enumerated().map({ changes[$0.offset] ?? $0.element })
    }

    /// A view that moves one step a read never settles: every read is compared with the first read of its run, not
    /// with the read before, so steps of one cannot add up to a match.
    @MainActor
    func testAViewThatDriftsOneStepEachReadDoesNotSettle() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let hosted = HostedWindowCapture.host(DriftingView(), in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        guard case .timeout = await HostedWindowCapture.settle(window) else {
            return XCTFail("A view that drifts one step a read settled")
        }
    }

    @MainActor
    func testCaptureIsTheWindowPointSizeAtScaleOne() throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let hosted = HostedWindowCapture.host(Self.sample(offset: 0), in: window, style: .dark)
        addTeardownBlock { @MainActor in hosted.dispose() }
        let image = HostedWindowCapture.capture(window)
        XCTAssertEqual(image.scale, 1)
        let cgImage = try XCTUnwrap(image.cgImage)
        XCTAssertEqual(CGFloat(cgImage.width), window.bounds.width)
        XCTAssertEqual(CGFloat(cgImage.height), window.bounds.height)
    }

    @MainActor
    func testCompareReportsPassedChangedAndMissing() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let directory = try Self.temporaryDirectory()
        let reference = directory.appending(path: "reference.png")
        try await picture(of: Self.sample(offset: 0), in: window).write(to: reference)
        let same = try await image(of: Self.sample(offset: 0), in: window)
        XCTAssertEqual(HostedWindowCapture.compare(same, reference: reference), .passed)
        let shifted = try await image(of: Self.sample(offset: 1), in: window)
        guard case .changed(let difference) = HostedWindowCapture.compare(shifted, reference: reference) else {
            return XCTFail("A 1-point shift passed")
        }
        XCTAssertNotNil(difference)
        XCTAssertEqual(
            HostedWindowCapture.compare(same, reference: directory.appending(path: "absent.png")), .missingBaseline
        )
    }

    /// The never-record proof (T-19-01): a compare pass leaves the reference directory byte-identical.
    @MainActor
    func testComparePassLeavesTheReferenceDirectoryUnchanged() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let directory = try Self.temporaryDirectory()
        let reference = directory.appending(path: "iphone/en/large/sample/portrait-light.png")
        try FileManager.default.createDirectory(
            at: reference.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try await picture(of: Self.sample(offset: 0), in: window).write(to: reference)
        let before = try Self.fingerprint(directory)
        for offset in [0, 1] {
            let outcome = await HostedWindowCapture.captureAndCompare(
                make: { AnyView(Self.sample(offset: CGFloat(offset))) }, window: window, style: .light,
                reference: reference, mode: .compare
            )
            XCTAssertEqual(outcome.status, offset == 0 ? .passed : .changed)
        }
        let missing = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .light,
            reference: directory.appending(path: "iphone/en/large/other/portrait-light.png"), mode: .compare
        )
        XCTAssertEqual(missing.status, .missingBaseline)
        XCTAssertEqual(try Self.fingerprint(directory), before)
    }

    @MainActor
    func testRetryTurnsAVanishingDifferenceIntoAFlakyPass() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let directory = try Self.temporaryDirectory()
        let reference = directory.appending(path: "reference.png")
        try await picture(of: Self.sample(offset: 0), in: window).write(to: reference)
        var calls = 0
        let outcome = await HostedWindowCapture.captureAndCompare(
            make: {
                calls += 1
                return AnyView(Self.sample(offset: calls == 1 ? 1 : 0))
            },
            window: window, style: .light, reference: reference, mode: .compare
        )
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(outcome.status, .passed)
        XCTAssertEqual(outcome.attempts, 2)
        XCTAssertTrue(outcome.flaky)
        let steady = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 1)) }, window: window, style: .light, reference: reference,
            mode: .compare
        )
        XCTAssertEqual(steady.status, .changed)
        XCTAssertEqual(steady.attempts, 2)
        XCTAssertFalse(steady.flaky)
    }

    /// Run 42577585956: a failed user step was final on its first attempt and its reason said only `interaction`.
    @MainActor
    func testAFailedUserStepIsRetriedOnceAndNamesItsFailure() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        var steps = 0
        let recovered = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .light, reference: nil,
            mode: .candidate,
            interact: { _ in
                steps += 1
                if steps == 1 { throw AccessibilityActionDriver.Failure.notFound("menu") }
            }
        )
        XCTAssertEqual(steps, 2)
        XCTAssertEqual(recovered.status, .recorded)
        XCTAssertEqual(recovered.attempts, 2)
        XCTAssertTrue(recovered.flaky)
        let failing = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .light, reference: nil,
            mode: .candidate, interact: { _ in throw StepError() }
        )
        XCTAssertEqual(failing.status, .error)
        XCTAssertEqual(failing.attempts, 2)
        XCTAssertEqual(failing.reason, "interaction:step-error")
        // Run 43575259346: the result line kept only the second attempt's reason, and none for a picture that passed
        // on the retry, so the failures that the retry hid left no trace.
        XCTAssertEqual(recovered.firstReason, "interaction:not-found")
        XCTAssertEqual(failing.firstReason, "interaction:step-error")
        XCTAssertEqual(
            SnapshotMatrixCase.lineReason(recovered, picture: 1, of: 2),
            "attempt 1: interaction:not-found; picture 1 of 2"
        )
        XCTAssertEqual(
            SnapshotMatrixCase.lineReason(failing, picture: 2, of: 2),
            "interaction:step-error; attempt 1: interaction:step-error; picture 2 of 2"
        )
    }

    /// Run 42577585956: a timeout with nothing moving said only `settle-timeout`.
    @MainActor
    func testATimeoutWithNothingMovingNamesWhereThePixelsChanged() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let hosted = HostedWindowCapture.host(ChangingView(), in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        guard case .timeout = await HostedWindowCapture.settle(window) else {
            return XCTFail("A view that keeps changing settled")
        }
        XCTAssertNil(HostedWindowCapture.lastMotion)
        let change = try XCTUnwrap(HostedWindowCapture.lastChange)
        XCTAssertTrue(change.hasPrefix("pixels:"), change)
        XCTAssertEqual(HostedWindowCapture.changedRegion([0, 0, 0, 255, 9, 9, 9, 255], [0, 0, 0, 255, 1, 9, 9, 255],
                                                         width: 2), "pixels:1,0,1x1")
        XCTAssertNil(HostedWindowCapture.changedRegion([1, 2, 3, 4], [1, 2, 3, 4], width: 1))
    }

    @MainActor
    func testCandidateModeRecordsWithoutAReference() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let outcome = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .dark, reference: nil,
            mode: .candidate
        )
        XCTAssertEqual(outcome.status, .recorded)
        XCTAssertEqual(outcome.attempts, 1)
        XCTAssertNotNil(outcome.png.flatMap(UIImage.init(data:)))
        XCTAssertNil(outcome.firstReason)
        XCTAssertNil(SnapshotMatrixCase.lineReason(outcome, picture: 1, of: 2))
    }

    // MARK: Helpers

    @MainActor
    private static func sample(offset: CGFloat) -> some View {
        VStack(spacing: 12) {
            Text(verbatim: "Hosted capture")
                .font(.title)
            RoundedRectangle(cornerRadius: 12)
                .fill(.orange)
                .frame(width: 160, height: 80)
        }
        .padding(.top, offset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }

    @MainActor
    private func image(of view: some View, in window: UIWindow) async throws -> UIImage {
        let hosted = HostedWindowCapture.host(view, in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        guard case .settled = await HostedWindowCapture.settle(window) else { throw CaptureTestError.unsettled }
        let image = HostedWindowCapture.capture(window)
        hosted.dispose()
        return image
    }

    @MainActor
    private func picture(of view: some View, in window: UIWindow) async throws -> Data {
        HostedWindowCapture.pngData(try await image(of: view, in: window))
    }

    private static func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(component: "ehp19-capture-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Every file below `directory` with its SHA-256.
    private static func fingerprint(_ directory: URL) throws -> [String: String] {
        let root = directory.standardizedFileURL.path(percentEncoded: false)
        var result: [String: String] = [:]
        let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: [.isRegularFileKey])
        while let url = enumerator?.nextObject() as? URL {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
            let path = String(url.standardizedFileURL.path(percentEncoded: false).dropFirst(root.count))
            result[path] = SHA256.hash(data: try Data(contentsOf: url)).map({ String(format: "%02x", $0) }).joined()
        }
        return result
    }
}

private enum CaptureTestError: Error {
    case unsettled
}

private struct StepError: CaptureStepFailure {
    var reason: String { "step-error" }
}

/// A 4-point grey square on white that grows one step (1/255) darker every 200 ms: few enough bytes for any read to
/// match the one before, but two steps from a read 500 ms earlier.
///
/// The level is the time that has passed when the view is drawn, and the view asks to be drawn again after every
/// draw (as ``ChangingView`` does), so each read shows the level of its own moment. A level that a timer stepped
/// did not: a timer the main queue could not serve for a while fires once when it comes back, and a read taken
/// ahead of that fire shows the level of the read before, so two reads seconds apart on a starved host matched
/// (this case failed that way in hosted runs 43002788032 and 43023945072).
private struct DriftingView: UIViewRepresentable {
    func makeUIView(context: Context) -> DriftView { DriftView() }
    func updateUIView(_ uiView: DriftView, context: Context) {}

    final class DriftView: UIView {
        private static let stepSpan: CFTimeInterval = 0.2
        private static let levels = 141

        private let origin = CACurrentMediaTime()

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .white
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func draw(_ rect: CGRect) {
            let steps = Int((CACurrentMediaTime() - origin) / Self.stepSpan)
            let level = 200 - steps % Self.levels
            UIColor(white: CGFloat(level) / 255, alpha: 1).setFill()
            UIRectFill(CGRect(x: 40, y: 200, width: 4, height: 4))
            DispatchQueue.main.async { [weak self] in self?.setNeedsDisplay() }
        }
    }
}

/// Paints how many times it has been drawn and asks to be drawn again after every draw, so consecutive reads never
/// match on any host. The redraw request from the draw a read shows is queued on the main queue before the settle
/// loop's sleep starts, so it runs ahead of the loop's next read, which resumes on the same serial queue; that read
/// then shows a later draw (from a commit in between, or from the capture's own `afterScreenUpdates` commit). A
/// timer-driven view does not hold on a starved host: one that redrew every 50 ms went 500 ms without a redraw
/// when the app ran at background priority, and settled.
struct ChangingView: UIViewRepresentable {
    func makeUIView(context: Context) -> CountingView { CountingView() }
    func updateUIView(_ uiView: CountingView, context: Context) {}

    final class CountingView: UIView {
        private var draws = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .white
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func draw(_ rect: CGRect) {
            draws += 1
            let text = "\(draws)" as NSString
            text.draw(at: CGPoint(x: 20, y: bounds.midY - 40), withAttributes: [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .bold), .foregroundColor: UIColor.black
            ])
            DispatchQueue.main.async { [weak self] in self?.setNeedsDisplay() }
        }
    }
}
