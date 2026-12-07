import AppComponents
import AppFeature
import Foundation
import SwiftUI
import UIKit
import VisualSnapshotSupport
import XCTest

/// A capture at a committed height taller than the screen (19-19), and the measurement of the height a page needs
/// (19-20), on small synthetic views in the app-hosted test's real key window.
final class TallWindowCaptureTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UITestAutomation.prepareIfNeeded()
    }

    // MARK: Tall window (19-19)

    /// A page committed shorter than its content fails with the height it needs, keeps its picture at the committed
    /// height, is not retried and leaves the window as it found it; committed at that need, it is recorded.
    @MainActor
    func testAPageTallerThanItsCommittedHeightFailsWithTheHeightItNeeds() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let native = window.frame
        // 1000 pt committed over 1500 pt of content on the 912 pt phone.
        let committed = native.height + 88
        let content = committed + 500
        var insets: CGFloat = 0
        var grownInsets = UIEdgeInsets.zero
        let failed = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.scrolling(content)) }, window: window, style: .light, reference: nil,
            mode: .candidate,
            interact: { window in
                let scrollView = Self.scrollViews(in: window).first
                insets = (scrollView?.adjustedContentInset.top ?? 0) + (scrollView?.adjustedContentInset.bottom ?? 0)
                grownInsets = window.safeAreaInsets
            },
            height: Self.height(committed)
        )
        let need = Int((content + insets).rounded(.up))
        // Recorded, not checked: the safe area the tall window ends up with (its top, left and right are pinned).
        let observed = XCTAttachment(string: """
            window \(native.width) x \(committed) pt, native height \(native.height) pt; \
            safeAreaInsets top \(grownInsets.top) left \(grownInsets.left) bottom \(grownInsets.bottom) \
            right \(grownInsets.right)
            """)
        observed.name = "tall-window-safe-area"
        observed.lifetime = .keepAlways
        add(observed)
        XCTAssertEqual(failed.status, .error)
        XCTAssertEqual(failed.attempts, 1)
        XCTAssertEqual(failed.reason, "page-height: needs \(need) pt, committed \(Int(committed)) pt")
        XCTAssertEqual(try Self.pixelHeight(failed.png), Int(committed))
        XCTAssertEqual(window.frame, native)
        // The size class pins are removed again.
        XCTAssertFalse(window.traitOverrides.contains(UITraitHorizontalSizeClass.self))
        XCTAssertFalse(window.traitOverrides.contains(UITraitVerticalSizeClass.self))

        let recorded = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.scrolling(content)) }, window: window, style: .light, reference: nil,
            mode: .candidate, height: Self.height(CGFloat(need))
        )
        XCTAssertEqual(recorded.status, .recorded, recorded.reason ?? "")
        XCTAssertEqual(try Self.pixelHeight(recorded.png), need)
        XCTAssertEqual(window.frame, native)
    }

    /// Compare mode compares pictures only (owner decision in 19-26: 「snapshot testing 很單純，就是比較 snapshot
    /// diffs」): a page that needs more than its committed height is compared like any other, and passes against its
    /// own picture at that height, while candidate mode fails it with the height it needs.
    @MainActor
    func testCompareModeComparesAPageThatOutgrowsItsHeightWithoutTheCheck() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let committed = window.bounds.height + 88
        let content = committed + 500
        let candidate = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.scrolling(content)) }, window: window, style: .light, reference: nil,
            mode: .candidate, height: Self.height(committed)
        )
        XCTAssertEqual(candidate.status, .error)
        XCTAssertEqual(candidate.reason?.hasPrefix("page-height: needs "), true, candidate.reason ?? "")
        let directory = try Self.temporaryDirectory()
        let reference = directory.appending(path: "outgrown.png")
        try XCTUnwrap(candidate.png).write(to: reference)
        let compared = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.scrolling(content)) }, window: window, style: .light, reference: reference,
            mode: .compare, height: Self.height(committed)
        )
        XCTAssertEqual(compared.status, .passed, compared.reason ?? "")
        XCTAssertNil(compared.reason)
    }

    /// A `.viewport` state (19-26) is taken at the screen height without the `page-height` check: the matrix gives its
    /// capture no height to check, and a page that needs more than the screen is recorded at the screen height. Every
    /// other state is checked against its committed height.
    @MainActor
    func testAViewportStateIsTakenAtTheScreenHeightWithoutTheCheck() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let screen = window.bounds.height
        let sampling = VisibleViewportSampling()
        let exempt = PageHeights.viewport(reason: "The owner kept the screen height.")
        XCTAssertNil(SnapshotMatrixCase.captureHeight(exempt, points: screen, sampling: sampling))
        XCTAssertEqual(SnapshotMatrixCase.captureHeight(.screen, points: screen, sampling: sampling)?.points, screen)
        XCTAssertEqual(
            exempt.points(family: "iphone", orientation: "portrait", size: "large", screenHeight: screen), screen
        )
        let outcome = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.scrolling(screen * 2)) }, window: window, style: .light, reference: nil,
            mode: .candidate, height: SnapshotMatrixCase.captureHeight(exempt, points: screen, sampling: sampling)
        )
        XCTAssertEqual(outcome.status, .recorded, outcome.reason ?? "")
        XCTAssertEqual(try Self.pixelHeight(outcome.png), Int(screen))
    }

    /// A height equal to the window's own is today's path: the same bytes as a call without a height.
    @MainActor
    func testACommittedHeightEqualToTheWindowTakesTheSameBytesAsNoHeight() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let plain = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .light, reference: nil,
            mode: .candidate
        )
        let sized = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.sample(offset: 0)) }, window: window, style: .light, reference: nil,
            mode: .candidate, height: Self.height(window.bounds.height)
        )
        XCTAssertEqual(plain.status, .recorded)
        XCTAssertEqual(sized.status, .recorded)
        XCTAssertNotNil(plain.png)
        XCTAssertEqual(sized.png, plain.png)
    }

    /// A scroll view the user cannot see never counts toward the need: hidden, or (nearly) transparent in itself or
    /// in an ancestor. The visible one is the control that fails.
    @MainActor
    func testAHiddenOrTransparentScrollViewNeverCountsTowardsThePageHeight() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        for concealment in OversizedScrollView.Concealment.allCases {
            let outcome = await HostedWindowCapture.captureAndCompare(
                make: { AnyView(OversizedScrollView(concealment: concealment)) }, window: window, style: .light,
                reference: nil, mode: .candidate, height: Self.height(window.bounds.height)
            )
            if concealment == .visible {
                XCTAssertEqual(outcome.status, .error)
                XCTAssertTrue(outcome.reason?.hasPrefix("page-height: needs") == true, outcome.reason ?? "")
            } else {
                XCTAssertEqual(outcome.status, .recorded, "\(concealment): \(outcome.reason ?? "")")
            }
        }
    }

    /// A committed height whose device pixels are above the render server's limit is taken in reads of the native
    /// size, settled on owned-row digests: the picture is exactly the committed height at 1x, and two captures in a row
    /// give the same bytes. The direct `drawHierarchy` path is not used after the user step.
    @MainActor
    func testAPageAboveTheRenderServerLimitIsTakenInSlicesAndRepeats() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let native = window.frame
        let committed = (RenderServerCapture.maximumSnapshotDimension / window.screen.scale).rounded(.up) + 200
        XCTAssertGreaterThan(committed * window.screen.scale, RenderServerCapture.maximumSnapshotDimension)
        var pictures: [Data] = []
        for _ in 1...2 {
            var drawsBeforeCapture = 0
            let outcome = await HostedWindowCapture.captureAndCompare(
                make: { AnyView(Self.bands(height: committed)) }, window: window, style: .light, reference: nil,
                mode: .candidate, interact: { _ in drawsBeforeCapture = HostedWindowCapture.captureCalls },
                height: Self.height(committed)
            )
            XCTAssertEqual(outcome.status, .recorded, outcome.reason ?? "")
            XCTAssertGreaterThanOrEqual(outcome.settleSamples, HostedWindowCapture.minimumReads)
            XCTAssertEqual(HostedWindowCapture.captureCalls, drawsBeforeCapture, "the direct path was used")
            XCTAssertEqual(try Self.pixelHeight(outcome.png), Int(committed))
            XCTAssertEqual(window.frame, native)
            pictures.append(try XCTUnwrap(outcome.png))
        }
        XCTAssertEqual(pictures.first, pictures.last)
    }

    /// A page at or under the limit keeps the direct `drawHierarchy` path, also in a tall window.
    @MainActor
    func testAPageUnderTheRenderServerLimitKeepsTheDirectPath() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let committed = window.bounds.height + 88
        XCTAssertLessThanOrEqual(committed * window.screen.scale, RenderServerCapture.maximumSnapshotDimension)
        var drawsBeforeCapture = 0
        let outcome = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.bands(height: committed)) }, window: window, style: .light, reference: nil,
            mode: .candidate, interact: { _ in drawsBeforeCapture = HostedWindowCapture.captureCalls },
            height: Self.height(committed)
        )
        XCTAssertEqual(outcome.status, .recorded, outcome.reason ?? "")
        XCTAssertEqual(HostedWindowCapture.captureCalls - drawsBeforeCapture, outcome.settleSamples)
        XCTAssertGreaterThan(outcome.settleSamples, 0)
        XCTAssertEqual(try Self.pixelHeight(outcome.png), Int(committed))
    }

    // MARK: Measuring mode (19-20)

    /// A scroll view with content taller than the window is measured at the need the check reports for it, in one
    /// growth step, and the window is left as it was found.
    @MainActor
    func testMeasuringAScrollViewGivesTheNeedTheCheckReports() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let native = window.frame
        let content = native.height + 588
        var insets: CGFloat = 0
        let measured = await Self.measure(Self.scrolling(content), in: window) { window in
            let scrollView = Self.scrollViews(in: window).first
            insets = (scrollView?.adjustedContentInset.top ?? 0) + (scrollView?.adjustedContentInset.bottom ?? 0)
        }
        let need = Int((content + insets).rounded(.up))
        XCTAssertEqual(measured, PageMeasurement(
            status: .measured, neededPoints: need, screenPoints: Int(native.height), steps: 1, reason: nil
        ))
        XCTAssertEqual(window.frame, native)
        XCTAssertFalse(window.traitOverrides.contains(UITraitHorizontalSizeClass.self))
        XCTAssertFalse(window.traitOverrides.contains(UITraitVerticalSizeClass.self))
        let checked = await HostedWindowCapture.captureAndCompare(
            make: { AnyView(Self.scrolling(content)) }, window: window, style: .light, reference: nil,
            mode: .candidate, height: Self.height(native.height)
        )
        XCTAssertEqual(checked.reason, "page-height: needs \(need) pt, committed \(Int(native.height)) pt")
    }

    /// A page that fits the screen is measured at the screen height, without growing the window.
    @MainActor
    func testAPageThatFitsTheScreenIsMeasuredAtTheScreenHeightInNoSteps() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let measured = await Self.measure(Self.sample(offset: 0), in: window)
        let screen = Int(window.bounds.height)
        XCTAssertEqual(measured, PageMeasurement(
            status: .measured, neededPoints: screen, screenPoints: screen, steps: 0, reason: nil
        ))
    }

    /// A scroll view that keeps its own height while the window grows cannot be covered by any window height.
    @MainActor
    func testAScrollViewThatDoesNotGrowWithTheWindowCannotBeCovered() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let view = VStack(spacing: 0) {
            ScrollView { Color.orange.frame(height: 900) }
                .frame(height: 300)
            Color.clear
        }
        var scrollViewClass = ""
        let measured = await Self.measure(view, in: window) { window in
            scrollViewClass = Self.scrollViews(in: window).first.map({ String(describing: type(of: $0)) }) ?? ""
        }
        XCTAssertFalse(scrollViewClass.isEmpty)
        XCTAssertEqual(measured.status, .cannotCover)
        XCTAssertEqual(measured.reason, "cannot-cover:\(scrollViewClass)")
        XCTAssertEqual(measured.steps, 1)
        XCTAssertEqual(window.frame.height, CGFloat(measured.screenPoints))
    }

    /// Content that grows with every window step never holds still: the measurement gives up after 12 steps.
    @MainActor
    func testContentThatGrowsWithTheWindowDoesNotConverge() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let view = ScrollView {
            Color.orange.containerRelativeFrame(.vertical) { length, _ in length + 100 }
        }
        let measured = await Self.measure(view, in: window)
        XCTAssertEqual(measured.status, .didNotConverge, measured.reason ?? "")
        XCTAssertEqual(measured.steps, HostedWindowCapture.maximumGrowthSteps)
        XCTAssertNotNil(measured.neededPoints)
        XCTAssertEqual(window.frame.height, CGFloat(measured.screenPoints))
    }

    // MARK: Helpers

    @MainActor
    private static func measure(
        _ view: some View, in window: UIWindow, interact: (@MainActor (UIWindow) async throws -> Void)? = nil
    ) async -> PageMeasurement {
        await HostedWindowCapture.measure(
            make: { AnyView(view) }, window: window, style: .light, interact: interact, freezeViewport: { _ in },
            keyboardTop: { _ in nil }, popoverSource: { _ in nil }
        )
    }

    private static func height(_ points: CGFloat) -> CaptureHeight {
        CaptureHeight(
            points: points, freezeViewport: { _ in }, keyboardTop: { _ in nil }, popoverSource: { _ in nil }
        )
    }

    @MainActor
    private static func scrolling(_ height: CGFloat) -> some View {
        ScrollView {
            Color.orange.frame(height: height)
        }
    }

    /// A page that never scrolls: rows of changing colour and text, exactly `height` points tall.
    @MainActor
    private static func bands(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<Int(height / 60), id: \.self) { row in
                Text(verbatim: "Row \(row)")
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .background(Color(hue: Double(row % 12) / 12, saturation: 0.4, brightness: 0.95))
            }
            Color.white
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }

    @MainActor
    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        var found: [UIScrollView] = []
        for subview in view.subviews {
            if let scrollView = subview as? UIScrollView {
                found.append(scrollView)
            }
            found += scrollViews(in: subview)
        }
        return found
    }

    private static func pixelHeight(_ png: Data?) throws -> Int {
        try XCTUnwrap(png.flatMap(UIImage.init(data:))?.cgImage).height
    }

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

    private static func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(component: "ehp19-capture-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

/// A scroll view with 5000 pt of content, in the hosted page, shown or concealed in one of the ways the check
/// ignores.
private struct OversizedScrollView: UIViewRepresentable {
    enum Concealment: CaseIterable {
        case visible, hidden, transparent, transparentAncestor
    }

    let concealment: Concealment

    func makeUIView(context: Context) -> UIView {
        let ancestor = UIView()
        let scrollView = UIScrollView()
        scrollView.contentSize = CGSize(width: 10, height: 5000)
        scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        ancestor.addSubview(scrollView)
        switch concealment {
        case .visible: break
        case .hidden: scrollView.isHidden = true
        case .transparent: scrollView.alpha = 0.005
        case .transparentAncestor: ancestor.alpha = 0
        }
        return ancestor
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        // The scroll view fills its container, which SwiftUI sizes after making it.
        for subview in uiView.subviews {
            subview.frame = uiView.bounds
        }
    }
}
