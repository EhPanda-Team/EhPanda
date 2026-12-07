import AppFeature
import AppModels
import CustomDump
import Observation
@testable import ReadingFeature
import SwiftUI
import UIKit
@testable import VisualSnapshotSupport
import XCTest

/// Where the vertical reader's list puts the page it positions. Resuming, the slider, tap-to-turn, autoplay and
/// the accessibility page actions all reach `AdvancedList` as a turn of the reader's page (`ReaderPosition`), so the
/// tests drive that turn (`ListPageModel`).
///
/// The rows size as the reader's image containers do: an unloaded page of no known size is the reader's own
/// `UnloadedPage` in the strip, a loaded one takes the strip frame of its image's size. The test loads pages in orders
/// it chooses instead of whichever order a network happens to deliver. In the root and presented hosts the stack
/// builds no page above the positioned one, so there the orders vary when that page and the pages below it load;
/// the hosts that build a screen above, as an accessibility client makes the stack build it, also vary the order of
/// loads above it.
///
/// Each window a case shows is put away in a teardown block, not in `defer`: putting a window away frees UIKit's
/// gesture recognizers, whose own thrown and caught error XCTest would otherwise report in place of the case's
/// (``BrowsingStepTests/testAStoppedCaretReadsTheSameOverTwoBlinks()``).
/// A case that shows one window after another also puts each away as its pass ends, so only a failure leaves a
/// window to the teardown block.
final class ReaderListPositionTests: XCTestCase {
    /// The list needs no app state, but it runs inside the host app, whose scene phase changes reach its download
    /// client at any time. Re-preparing the inert host clients for every test keeps such a change from resolving an
    /// unimplemented test dependency and failing whichever test happens to be running.
    ///
    /// The host app's scene can still be activating when the first test starts: on the iPad, in the full FeatureTests
    /// plan, the first test found no active scene after 0.18s and 0.47s (Phase 18 UAT). Each test waits for it.
    override func setUp() {
        super.setUp()
        UITestAutomation.prepareIfNeeded()
        MainActor.assumeIsolated { ReaderListHost.waitForActiveScene() }
    }

    @MainActor
    func testResumeKeepsItsPageAtTheTopWhateverOrderPagesLoad() async throws {
        // The default divider and the widest one the reading settings offer.
        for spacing: CGFloat in [0, 20] {
            var settledTopPixels = [[Int]: CGFloat?]()
            for order in [[3, 4, 5], [4, 5, 3], [5, 3, 4], [2, 4, 3, 5]] {
                let host = try ReaderListHost(resumePage: 4, spacing: spacing)
                addTeardownBlock { @MainActor in host.dismiss() }
                let step = "spacing \(spacing), order \(order)"
                try await expectAtTop(page: 4, in: host, "\(step), resumed")
                for page in order {
                    host.loads.loaded.insert(page)
                    settledTopPixels[order] = try await expectAtTop(page: 4, in: host, "\(step), \(page) loaded")
                        .map(host.pixel(of:))
                }
                host.dismiss()
            }
            expectSameTop(settledTopPixels, "spacing \(spacing)")
        }
    }

    /// The reader is presented at less than its final height (1047 of 1210 pt on the iPad, measured 2026-10-09 in
    /// a capture of the real reader) and grows to it.
    @MainActor
    func testResumeKeepsItsPageAtTheTopWhenTheReaderGrows() async throws {
        let host = try ReaderListHost(resumePage: 4, heightScale: 1047 / 1210)
        addTeardownBlock { @MainActor in host.dismiss() }
        try await expectAtTop(page: 4, in: host, "resumed")
        host.growToFullHeight()
        try await expectAtTop(page: 4, in: host, "grown")
        for page in [3, 4, 5] {
            host.loads.loaded.insert(page)
            try await expectAtTop(page: 4, in: host, "\(page) loaded")
        }
    }

    /// The reader grows while an accessibility client builds the pages above the resume page, so it builds them before
    /// and after the growth. Unloaded pages that followed the screen's height took one height each, and building the
    /// second moved the resume page off the top of the screen (measured 2026-10-11 under VoiceOver: pages built at
    /// 1210 and 1052 pt, then the resume page 189.5 pt down). An unloaded page takes its height from its width, on
    /// the pixel grid, so the pages take one height whenever they are built.
    @MainActor
    func testPagesBuiltAboveAsTheReaderGrowsTakeOneHeight() async throws {
        let host = try ReaderListHost(
            resumePage: 4, heightScale: 1047 / 1210, presentation: .buildingScreenAboveLater
        )
        addTeardownBlock { @MainActor in host.dismiss() }
        try await expectAtTop(page: 4, in: host, "resumed")
        try await expectAtTopInEveryFrame(page: 4, in: host, "page 3 built above") {
            host.buildScreenAbove(height: 1)
        }
        let beforeGrowth = try await host.settle()
        try await expectAtTopInEveryFrame(page: 4, in: host, "grown") {
            host.growToFullHeight()
        }
        try await expectAtTopInEveryFrame(page: 4, in: host, "page 2 built above") {
            host.buildScreenAbove()
        }
        let afterGrowth = try await host.settle()
        let heights = Set(
            [3, 4].map({ beforeGrowth.frames[$0]?.height }) + [2, 3, 4].map({ afterGrowth.frames[$0]?.height })
        )
        expectNoDifference(heights.count, 1, "unloaded pages take one height before and after the growth: \(heights)")
        let height = try XCTUnwrap(heights.first.flatMap(\.self))
        XCTAssertTrue(host.isOnPixelGrid(height), "the unloaded pages' height, \(height) pt, on the pixel grid")
    }

    /// An accessibility client, such as VoiceOver or a UI test reading the screen, makes the stack build pages
    /// around the visible ones, pages above the resume page among them (measured 2026-10-09: a capture's first
    /// accessibility query built pages 2, 3 and 6 within 87 ms). Their images then load above the resume page, so
    /// every frame drawn while a page loads is checked, not only the settled one.
    ///
    /// The host builds the pages above under a top safe-area inset off the window. The scroll view's visible region
    /// excludes that inset (measured 2026-10-10), so the list sees those pages entirely above the screen, as it sees
    /// the pages an accessibility client builds outside the scroll view's bounds.
    @MainActor
    func testResumeKeepsItsPageAtTheTopWhenBuiltPagesAboveLoad() async throws {
        var settledTopPixels = [[Int]: CGFloat?]()
        for order in [[2, 3], [3, 2]] {
            let host = try ReaderListHost(resumePage: 4, presentation: .buildingScreenAbove)
            addTeardownBlock { @MainActor in host.dismiss() }
            try await expectAtTop(page: 4, in: host, "order \(order), resumed")
            for page in order {
                settledTopPixels[order] = try await expectAtTopInEveryFrame(
                    page: 4, in: host, "order \(order), \(page) loaded"
                ) {
                    host.loads.loaded.insert(page)
                }
                .map(host.pixel(of:))
            }
            host.dismiss()
        }
        expectSameTop(settledTopPixels, "pages above")
    }

    /// An accessibility client builds the pages above once the reader has settled, at its first query of the
    /// screen, so here they are built after the resume and load afterwards. Without `AboveScreenHeightLock`, pages
    /// that changed height above the screen moved the resume page in this shape in every run, in both orders
    /// (measured 2026-10-10).
    @MainActor
    func testResumeKeepsItsPageAtTheTopWhenPagesAboveAreBuiltLate() async throws {
        for order in [[2, 3], [3, 2]] {
            let host = try ReaderListHost(resumePage: 4, presentation: .buildingScreenAboveLater)
            addTeardownBlock { @MainActor in host.dismiss() }
            try await expectAtTop(page: 4, in: host, "order \(order), resumed")
            try await expectAtTopInEveryFrame(page: 4, in: host, "order \(order), screen above built") {
                host.buildScreenAbove()
            }
            for page in order {
                try await expectAtTopInEveryFrame(page: 4, in: host, "order \(order), \(page) loaded") {
                    host.loads.loaded.insert(page)
                }
            }
            host.dismiss()
        }
    }

    /// Pages built above the resume page that never load leave it in place while it and the pages below it load,
    /// whatever their order and the divider.
    @MainActor
    func testResumeKeepsItsPageAtTheTopWhenPagesBelowLoadUnderBuiltPagesAbove() async throws {
        for spacing: CGFloat in [0, 20] {
            for order in [[4, 5, 6], [6, 5, 4], [5, 4, 6]] {
                let host = try ReaderListHost(resumePage: 4, spacing: spacing, presentation: .buildingScreenAbove)
                addTeardownBlock { @MainActor in host.dismiss() }
                let step = "spacing \(spacing), order \(order)"
                try await expectAtTop(page: 4, in: host, "\(step), resumed")
                for page in order {
                    try await expectAtTopInEveryFrame(page: 4, in: host, "\(step), \(page) loaded") {
                        host.loads.loaded.insert(page)
                    }
                }
                host.dismiss()
            }
        }
    }

    /// The reader as it is shown: presented full screen over another view, inside a navigation stack whose bar and
    /// status bar are hidden, laid out under the safe area.
    @MainActor
    func testResumeKeepsItsPageAtTheTopInThePresentedReader() async throws {
        let host = try ReaderListHost(resumePage: 4, presentation: .fullScreenCover)
        addTeardownBlock { @MainActor in host.dismiss() }
        try await expectAtTop(page: 4, in: host, "resumed")
        for page in [3, 4, 5] {
            host.loads.loaded.insert(page)
            try await expectAtTop(page: 4, in: host, "\(page) loaded")
        }
    }

    /// A resume or jump far into a long gallery lands on the heights the stack estimates for the pages it skips,
    /// with the screen above built as an accessibility client builds it. After the jump the page above reaches a
    /// fraction of a pixel into the screen (0.071 pt, measured 2026-10-10) and must still count as above it.
    @MainActor
    func testFarPositionsKeepTheirPageAtTheTop() async throws {
        for jumps in [false, true] {
            let host = try ReaderListHost(
                resumePage: jumps ? 4 : 150, pageCount: 200, presentation: .buildingScreenAbove
            )
            addTeardownBlock { @MainActor in host.dismiss() }
            let step = jumps ? "jumped" : "resumed"
            if jumps {
                try await expectAtTop(page: 4, in: host, "resumed")
                host.model.update(.new(index: 149))
            }
            try await expectAtTop(page: 150, in: host, step)
            for page in [149, 148, 150, 151] {
                host.loads.loaded.insert(page)
                try await expectAtTop(page: 150, in: host, "\(step), \(page) loaded")
            }
            host.dismiss()
        }
    }

    /// A page kept at its height above the screen keeps it while only its bottom shows, as the screen scrolls up
    /// onto it: releasing it there could shrink it back above the screen. Once its top is on screen, it takes its
    /// own height and the pages below follow it.
    ///
    /// The scrolls are `setContentOffset` calls, which the list's position does not follow (measured 2026-10-11), so
    /// the position keeps naming page 4 and page 3 releases through its zone, never by the position naming it.
    @MainActor
    func testAPageAcrossTheTopKeepsItsHeightUntilItsTopIsOnScreen() async throws {
        let host = try ReaderListHost(resumePage: 4, presentation: .buildingScreenAbove)
        addTeardownBlock { @MainActor in host.dismiss() }
        try await expectAtTop(page: 4, in: host, "resumed")
        let scrollView = try XCTUnwrap(HostedHierarchy.verticalScrollHost(in: host.window))
        scrollView.setContentOffset(CGPoint(x: 0, y: scrollView.contentOffset.y - 200), animated: true)
        let scrolledTopPixel = try await host.settle().frames[4].map({ host.pixel(of: $0.minY) })
        XCTAssertGreaterThan(try XCTUnwrap(scrolledTopPixel), 0)
        host.loads.loaded.insert(3)
        let loaded = try await host.settle()
        expectNoDifference(
            loaded.frames[4].map({ host.pixel(of: $0.minY) }), scrolledTopPixel, "3 loaded across the top"
        )
        let pageThreeTop = try XCTUnwrap(loaded.frames[3]).minY
        scrollView.setContentOffset(CGPoint(x: 0, y: scrollView.contentOffset.y + pageThreeTop - 10), animated: true)
        expectOwnSize(page: 3, in: try await host.settle(), of: host, "page 3's top on screen")
    }

    /// A jump back to a page kept at its height above the screen puts it at the top, where it takes its own height
    /// and the pages below follow it.
    @MainActor
    func testJumpBackToAPageBuiltAboveTakesItsOwnHeightAtTheTop() async throws {
        let host = try ReaderListHost(resumePage: 4, presentation: .buildingScreenAbove)
        addTeardownBlock { @MainActor in host.dismiss() }
        try await expectAtTop(page: 4, in: host, "resumed")
        host.loads.loaded.insert(3)
        try await expectAtTop(page: 4, in: host, "3 loaded")
        host.model.update(.new(index: 2))
        try await expectAtTop(page: 3, in: host, "jumped back")
        expectOwnSize(page: 3, in: try await host.settle(), of: host, "jumped back")
    }

    /// Page 1 ends half a pixel between two rows, so the jump back to page 2 targets a top the scroll view rounds past
    /// to the row below it, and the renderer, rounding the same way, draws the page from the first row (measured
    /// 2026-10-10). Page 2, kept at its placeholder's height above the screen, landed there half a pixel above the top
    /// on the iPad and a rounding error more on the iPhone, whose offsets are thirds of a point, and the zone's
    /// earlier rounding kept it locked at that height on both (measured 2026-10-10). It takes its own height at the
    /// top whichever row its edge rounds to.
    @MainActor
    func testJumpBackToAPageWhoseTopLiesHalfAPixelBetweenRowsTakesItsOwnHeight() async throws {
        let screen = try ReaderListHost.activeScene().screen
        // The first quarter-point page height that ends half a pixel between two rows at the screen's scale, short
        // enough to keep page 3 on screen below page 2.
        let pageHeight = try XCTUnwrap(
            [500.25, 500.5, 500.75].first(where: { ($0 * screen.scale).truncatingRemainder(dividingBy: 1) == 0.5 })
        )
        let host = try ReaderListHost(
            resumePage: 1, loadedFrame: .height(pageHeight), presentation: .buildingScreenAbove
        )
        addTeardownBlock { @MainActor in host.dismiss() }
        host.loads.loaded = Set(1...host.pageCount).subtracting([2])
        try await expectAtTop(page: 1, in: host, "resumed")
        host.model.update(.new(index: 3))
        try await expectAtTop(page: 4, in: host, "jumped")
        let jumped = try await host.settle()
        let placeholderHeight = try XCTUnwrap(jumped.frames[2]).height
        host.loads.loaded.insert(2)
        let loaded = try await host.settle()
        let keptHeight = try XCTUnwrap(loaded.frames[3]).minY - XCTUnwrap(loaded.frames[2]).minY
        expectNoDifference(
            host.pixel(of: keptHeight), host.pixel(of: placeholderHeight),
            "2 loaded above, kept at its placeholder's height"
        )
        host.model.update(.new(index: 1))
        let jumpedBack = try await host.settle()
        let pageOne = try XCTUnwrap(jumpedBack.frames[1])
        let pageTwo = try XCTUnwrap(jumpedBack.frames[2])
        XCTAssertLessThanOrEqual(host.pixel(of: pageOne.maxY), 0, "jumped back, page 1 above the screen")
        XCTAssertLessThanOrEqual(host.pixel(of: pageTwo.minY), 0, "jumped back, page 2 from the first row")
        expectNoDifference(jumpedBack.pageIndex + 1, 2, "jumped back, page named")
        expectOwnSize(page: 2, in: jumpedBack, of: host, "jumped back")
    }

    /// A page that leaves the screen upwards keeps the height it had there, so its image loading again from the
    /// placeholder, as every reload starts, leaves the page on screen in place.
    @MainActor
    func testAPageThatLeavesUpwardsKeepsItsHeightWhileItsImageReloads() async throws {
        let host = try ReaderListHost(resumePage: 3, presentation: .buildingScreenAbove)
        addTeardownBlock { @MainActor in host.dismiss() }
        host.loads.loaded.insert(3)
        try await expectAtTop(page: 3, in: host, "3 loaded")
        host.model.update(.new(index: 3))
        try await expectAtTop(page: 4, in: host, "jumped to 4")
        try await expectAtTopInEveryFrame(page: 4, in: host, "3 reloading") {
            host.loads.loaded.remove(3)
        }
        try await expectAtTopInEveryFrame(page: 4, in: host, "3 reloaded") {
            host.loads.loaded.insert(3)
        }
    }

    /// A window resize, as Split View and Stage Manager make, changes the width of every page, the pages above the
    /// screen among them, and with it the height of every loaded page. Pages above the screen that took their new
    /// heights moved the positioned page by once or twice the change (measured 2026-10-10), so the lock keeps the
    /// pages above it at their heights, and the list positions its page again after every width change: SwiftUI's own
    /// correction alone left the scroll view's offset 464 pt past the positioned page's top once the root host started
    /// narrowed was widened again (measured 2026-10-10).
    @MainActor
    func testRepeatedWindowResizesKeepThePositionedPageAtTheTop() async throws {
        for presentation in [ReaderListHost.Presentation.root, .buildingScreenAbove] {
            for widens in [true, false] {
                let host = try ReaderListHost(resumePage: 4, presentation: presentation)
                addTeardownBlock { @MainActor in host.dismiss() }
                host.loads.loaded = Set(1...host.pageCount)
                let step = "\(presentation), \(widens ? "widened" : "narrowed")"
                try await expectAtTop(page: 4, in: host, "\(step), resumed")
                host.model.update(.new(index: 6))
                try await expectAtTop(page: 7, in: host, "\(step), jumped")
                for turn in 1...2 {
                    for change in [widens, !widens] {
                        try await expectAtTopInEveryFrame(
                            page: 7, in: host, "\(step), turn \(turn), \(change ? "wider" : "narrower")"
                        ) {
                            host.resizeWidth(widens: change)
                        }
                    }
                }
                host.dismiss()
            }
        }
    }

    /// A page takes the width the strip offers it, so the positioned unloaded page takes the new width through resizes.
    /// Sized by `containerRelativeFrame`, pages kept the old width in this host's resize, where the list positions its
    /// page again from the change (measured 2026-10-12: pages 834 pt wide in a window widened to 1210 pt or narrowed to
    /// 575 pt).
    @MainActor
    func testUnloadedPagesTakeTheNewWidthThroughResizes() async throws {
        for presentation in [ReaderListHost.Presentation.root, .buildingScreenAbove] {
            for widens in [true, false] {
                let host = try ReaderListHost(resumePage: 4, presentation: presentation)
                addTeardownBlock { @MainActor in host.dismiss() }
                let step = "\(presentation), \(widens ? "widened" : "narrowed")"
                try await expectAtTop(page: 4, in: host, "\(step), resumed")
                for change in [widens, !widens] {
                    let resize = "\(step), \(change ? "wider" : "narrower")"
                    try await expectAtTopInEveryFrame(page: 4, in: host, resize) {
                        host.resizeWidth(widens: change)
                    }
                    let width = host.window.bounds.width
                    let height = StripPageLayout.height(
                        width: width, pageSize: nil, displayScale: host.window.traitCollection.displayScale
                    )
                    let pageFour = try await host.settle().frames[4]
                    expectNoDifference(
                        pageFour.map({ CGSize(width: host.pixel(of: $0.width), height: host.pixel(of: $0.height)) }),
                        CGSize(width: host.pixel(of: width), height: host.pixel(of: height)),
                        "\(resize), page 4's size in pixels"
                    )
                }
                host.dismiss()
            }
        }
    }

    /// The page right above the positioned one keeps its height through resizes: when its image loads again, the
    /// positioned page stays at the top. A stale pass of a resize can put its top on screen and release it. Without
    /// the lock the reload moved the positioned page where the list builds the screen above (measured 2026-10-12).
    @MainActor
    func testAPageKeptAboveThroughResizesKeepsItsHeightWhenItsImageReloads() async throws {
        for presentation in [ReaderListHost.Presentation.root, .buildingScreenAbove] {
            for widens in [true, false] {
                let host = try ReaderListHost(resumePage: 4, presentation: presentation)
                addTeardownBlock { @MainActor in host.dismiss() }
                host.loads.loaded = Set(1...host.pageCount)
                let step = "\(presentation), \(widens ? "widened" : "narrowed")"
                try await expectAtTop(page: 4, in: host, "\(step), resumed")
                host.model.update(.new(index: 6))
                try await expectAtTop(page: 7, in: host, "\(step), jumped")
                for change in [widens, !widens, widens, !widens] {
                    host.resizeWidth(widens: change)
                    try await expectAtTop(page: 7, in: host, "\(step), resized")
                }
                try await expectAtTopInEveryFrame(page: 7, in: host, "\(step), 6 reloading") {
                    host.loads.loaded.remove(6)
                }
                try await expectAtTopInEveryFrame(page: 7, in: host, "\(step), 6 reloaded") {
                    host.loads.loaded.insert(6)
                }
                host.dismiss()
            }
        }
    }

    /// A page kept at its height through a window resize takes its new size once its top is on screen, and the pages
    /// below follow it.
    ///
    /// The scrolls are `setContentOffset` calls, which the list's position does not follow (measured 2026-10-11), so
    /// the position keeps naming page 7 and page 6 releases through its zone, never by the position naming it. The
    /// host builds the screen above the window, as an accessibility client makes the stack build it, so page 6 is built
    /// above page 7: with pages ending on pixel rows, as strip frames end, a root host builds no page above the page it
    /// positions.
    @MainActor
    func testAPageKeptThroughAResizeTakesItsNewSizeOnceItsTopIsOnScreen() async throws {
        for widens in [true, false] {
            let host = try ReaderListHost(resumePage: 4, presentation: .buildingScreenAbove)
            addTeardownBlock { @MainActor in host.dismiss() }
            host.loads.loaded = Set(1...host.pageCount)
            let step = widens ? "widened" : "narrowed"
            try await expectAtTop(page: 4, in: host, "\(step), resumed")
            host.model.update(.new(index: 6))
            try await expectAtTop(page: 7, in: host, "\(step), jumped")
            host.resizeWidth(widens: widens)
            let resized = try await host.settle()
            let scrollView = try XCTUnwrap(HostedHierarchy.verticalScrollHost(in: host.window))
            let pageSixTop = try XCTUnwrap(resized.frames[6]).minY
            scrollView.setContentOffset(CGPoint(x: 0, y: scrollView.contentOffset.y + pageSixTop - 10), animated: true)
            let released = try await host.settle()
            // Once released, page 6 can be taller than the screen and push page 7 past the pages the stack keeps
            // built, which leaves page 7's last frame stale, so page 7 is brought on screen before they are compared.
            let pageSixBottom = try XCTUnwrap(released.frames[6]).maxY
            scrollView.setContentOffset(
                CGPoint(x: 0, y: scrollView.contentOffset.y + pageSixBottom - 300), animated: true
            )
            expectOwnSize(page: 6, in: try await host.settle(), of: host, "\(step), page 7's top on screen")
            host.dismiss()
        }
    }

    /// Loaded pages here are landscape spreads, so a later page sits under the screen center after each jump: the
    /// jump must still name its own page.
    @MainActor
    func testJumpPutsItsPageAtTheTopAndKeepsItsPageNumber() async throws {
        let spread = try XCTUnwrap(PagePixelSize(width: 2560, height: 1280))
        let host = try ReaderListHost(resumePage: 4, loadedFrame: .image(spread))
        addTeardownBlock { @MainActor in host.dismiss() }
        host.loads.loaded = Set(1...host.pageCount)
        try await expectAtTop(page: 4, in: host, "resumed")
        host.model.update(.new(index: 9))
        try await expectAtTop(page: 10, in: host, "jumped forward")
        host.model.update(.new(index: 2))
        try await expectAtTop(page: 3, in: host, "jumped back")
    }

    @MainActor
    func testJumpKeepsItsPageAtTheTopWhateverOrderPagesLoad() async throws {
        var settledTopPixels = [[Int]: CGFloat?]()
        for order in [[9, 10, 11], [10, 11, 9], [11, 9, 10]] {
            let host = try ReaderListHost(resumePage: 4)
            addTeardownBlock { @MainActor in host.dismiss() }
            try await expectAtTop(page: 4, in: host, "order \(order), resumed")
            host.model.update(.new(index: 9))
            try await expectAtTop(page: 10, in: host, "order \(order), jumped")
            for page in order {
                host.loads.loaded.insert(page)
                settledTopPixels[order] = try await expectAtTop(page: 10, in: host, "order \(order), \(page) loaded")
                    .map(host.pixel(of:))
            }
            host.dismiss()
        }
        expectSameTop(settledTopPixels, "jump")
    }

    /// The last page cannot reach the top, so the list stops at its end with the whole page on screen, and the page
    /// stays the one jumped to.
    @MainActor
    func testJumpToTheLastPageEndsTheListAtTheScreenBottom() async throws {
        let host = try ReaderListHost(resumePage: 4)
        addTeardownBlock { @MainActor in host.dismiss() }
        host.loads.loaded = Set(1...host.pageCount)
        try await expectAtTop(page: 4, in: host, "resumed")
        host.model.update(.new(index: host.pageCount - 1))
        let layout = try await host.settle()
        let lastPage = try XCTUnwrap(layout.frames[host.pageCount])
        expectNoDifference(layout.contentOffset.map(host.pixel(of:)), layout.endOffset.map(host.pixel(of:)))
        XCTAssertGreaterThan(host.pixel(of: lastPage.minY), 0)
        XCTAssertLessThanOrEqual(host.pixel(of: lastPage.maxY), host.pixel(of: host.window.bounds.height))
        expectNoDifference(layout.pageIndex + 1, host.pageCount)
    }

    /// Settles `host`, then expects `page` at the top of the window and named by the model, with the scroll offset
    /// on the pixel grid, and returns the page's top in points as laid out.
    @MainActor
    @discardableResult
    private func expectAtTop(
        page: Int, in host: ReaderListHost, _ step: String,
        fileID: StaticString = #fileID, filePath: StaticString = #filePath, line: UInt = #line, column: UInt = #column
    ) async throws -> CGFloat? {
        let layout = try await host.settle()
        let top = layout.frames[page]?.minY
        expectNoDifference(
            Placement(topPixel: top.map(host.pixel(of:)), page: layout.pageIndex + 1),
            Placement(topPixel: 0, page: page), step,
            fileID: fileID, filePath: filePath, line: line, column: column
        )
        if let offset = layout.contentOffset {
            let pixels = offset * host.window.traitCollection.displayScale
            expectNoDifference(
                pixels.rounded(), pixels, "\(step), scroll offset", fileID: fileID, filePath: filePath, line: line,
                column: column
            )
        }
        return top
    }

    /// Applies `change`, then expects `page` at the top as `expectAtTop` does, and also in every frame drawn from the
    /// change until the layout settles.
    @MainActor
    @discardableResult
    private func expectAtTopInEveryFrame(
        page: Int, in host: ReaderListHost, _ step: String,
        fileID: StaticString = #fileID, filePath: StaticString = #filePath, line: UInt = #line, column: UInt = #column,
        while change: () -> Void
    ) async throws -> CGFloat? {
        let frames = FrameSampler(sample: { host.windowFrame(of: page).map({ host.pixel(of: $0.minY) }) })
        frames.start()
        change()
        let top = try await expectAtTop(
            page: page, in: host, step, fileID: fileID, filePath: filePath, line: line, column: column
        )
        frames.stop()
        expectNoDifference(
            frames.drawnValues, [0], "\(step), drawn frames", fileID: fileID, filePath: filePath, line: line,
            column: column
        )
        return top
    }

    /// Expects `page` at its own size across the full width, with the next page right below it rather than below a
    /// height the list kept for it. The divider is expected to be zero.
    @MainActor
    private func expectOwnSize(
        page: Int, in layout: ListLayout, of host: ReaderListHost, _ step: String,
        fileID: StaticString = #fileID, filePath: StaticString = #filePath, line: UInt = #line, column: UInt = #column
    ) {
        expectNoDifference(
            layout.frames[page].map({ host.pixel(of: $0.width) }), host.pixel(of: host.window.bounds.width),
            "\(step), page \(page) across the full width", fileID: fileID, filePath: filePath, line: line,
            column: column
        )
        expectNoDifference(
            layout.frames[page + 1].map({ host.pixel(of: $0.minY) }),
            layout.frames[page].map({ host.pixel(of: $0.maxY) }),
            "\(step), page \(page + 1) right below page \(page)", fileID: fileID, filePath: filePath, line: line,
            column: column
        )
    }

    /// Expects the same settled top, as a pixel row, after every load order.
    private func expectSameTop(
        _ settledTopPixels: [[Int]: CGFloat?], _ step: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertEqual(Set(settledTopPixels.values).count, 1, "\(step): \(settledTopPixels)", file: file, line: line)
    }
}

/// The pixel row a page's top edge is drawn on, counted from the window's top, and the page the model names,
/// one-based like the page labels.
///
/// The scroll view moves on the pixel grid while the lazy stack lays pages out at fractional points (fractional page
/// heights, averaged estimates for the pages it has not built), so a page aligned to the top lies as laid out from
/// half a pixel above it to less than half a pixel below it, give or take a rounding error where a pixel is no binary
/// fraction of a point; `expectAtTop` checks the offset's side of that.
private struct Placement: Equatable {
    let topPixel: CGFloat?
    let page: Int
}

/// Each page's last reported frame in the window, the scroll offsets and the model's page index, sampled together.
///
/// A page reports where it lies in the list's content (`advancedListContent`), and the layout places that frame in the
/// window through the scroll view's offset at the time of the sample, as the screen draws it. Read in the window, a
/// page's frame kept the offset from before SwiftUI corrected it after a window resize, until the next layout pass
/// (measured 2026-10-12: a resumed page's top read 1611 pt down the window while the screen showed the page from its
/// top row); it read right only where the corrected offset fell between pixels and the scroll view's rounding of it
/// laid the stack out again.
private struct ListLayout: Equatable {
    let frames: [Int: CGRect]
    let contentOffset: CGFloat?
    /// The offset at which the end of the content meets the bottom of the scroll view.
    let endOffset: CGFloat?
    let pageIndex: Int

    @MainActor
    init(contentFrames: [Int: CGRect], scrollView: UIScrollView?, pageIndex: Int) {
        frames = contentFrames.compactMapValues({ scrollView?.convert($0, to: nil) })
        contentOffset = scrollView?.contentOffset.y
        endOffset = scrollView.map({ $0.contentSize.height + $0.adjustedContentInset.bottom - $0.bounds.height })
        self.pageIndex = pageIndex
    }
}

@MainActor
@Observable
private final class PageLoads {
    var loaded = Set<Int>()
    /// The frame every loaded page takes.
    let loadedFrame: LoadedPageFrame
    /// The last frame each page's content reported in the list's content (`advancedListContent`); a page the lazy
    /// stack removed keeps its last frame.
    @ObservationIgnored var frames = [Int: CGRect]()

    init(loadedFrame: LoadedPageFrame) {
        self.loadedFrame = loadedFrame
    }
}

/// The frame a loaded page takes.
private enum LoadedPageFrame {
    /// The reader's strip frame for an image of this size (`StripPageFrame`).
    case image(PagePixelSize)
    /// This height across the full width, which can end between two pixel rows, where the reader's strip frames
    /// always end on one: the list's own rounding meets such edges where the lazy stack estimates where pages lie.
    case height(CGFloat)
}

/// Sizes as the reader's image container does in the vertical reader: an unloaded page of no known size as the
/// reader's own `UnloadedPage` in the strip, a loaded one in its frame (`LoadedPageFrame`), which, as the reader's
/// image does, keeps its own size under a height the list keeps.
///
/// The frame it reports is its content's, inside the list's row: a page the list keeps at an older height reports
/// its top, which the row aligns its content to, and its content's own height.
private struct PageRow: View {
    let page: Int
    let loads: PageLoads

    var body: some View {
        content
            .onGeometryChange(
                for: CGRect.self, of: { $0.frame(in: .advancedListContent) }, action: { loads.frames[page] = $0 }
            )
    }

    @ViewBuilder private var content: some View {
        if loads.loaded.contains(page) {
            switch loads.loadedFrame {
            case .image(let pixelSize):
                Color.gray.modifier(StripPageFrame(pageSize: pixelSize))
            case .height(let height):
                Color.gray.frame(height: height)
            }
        } else {
            UnloadedPage(slot: .strip, pageSize: nil, backgroundColor: .gray) {
                EmptyView()
            }
        }
    }
}

@MainActor
@Observable
private final class CoverPresenter {
    var isPresented = false
}

/// Stands in for the reducer: holds the reader's page (`ReaderPosition`), turns it as `ReadingReducer` does for
/// `.turn(toPage:)`, and takes the list's reports as it takes `.pagerPhaseChanged` and `.pagerSettled`.
@MainActor
@Observable
final class ListPageModel {
    enum Update {
        case new(index: Int)
    }

    private(set) var position: ReaderPosition
    private let pageCount: Int

    init(page: Int, pageCount: Int) {
        position = ReaderPosition(page: page)
        self.pageCount = pageCount
    }

    /// The 0-based index of the page the reader names.
    var index: Int {
        position.displayedPage - 1
    }

    /// Turns to the page at `index`, counted from 0.
    func update(_ update: Update) {
        switch update {
        case .new(let index):
            _ = position.turn(to: index + 1, pageCount: pageCount)
        }
    }

    func phaseChanged(to motion: PagerMotion, generation: Int) {
        _ = position.pagerPhaseChanged(to: motion, generation: generation)
    }

    func settled(shown: Int?, generation: Int) {
        _ = position.pagerSettled(shown: shown, generation: generation)
    }
}

/// The reader's list as `ReadingView` builds it from the reader's page: placed on it, carrying out its commands.
private struct ModelDrivenList: View {
    let model: ListPageModel
    let pageCount: Int
    let spacing: CGFloat
    let loads: PageLoads

    var body: some View {
        AdvancedList(
            placement: model.position.placement, command: model.position.issued, data: Array(1...pageCount),
            id: \.self, spacing: spacing, gesture: TapGesture(),
            phaseChangeAction: model.phaseChanged, settleAction: model.settled
        ) { page in
            PageRow(page: page, loads: loads)
        }
    }
}

/// Presents `reader` the way the gallery detail presents the reader.
private struct PresentedReader<Reader: View>: View {
    let presenter: CoverPresenter
    let reader: Reader

    var body: some View {
        @Bindable var presenter = presenter
        Color.clear
            .fullScreenCover(isPresented: $presenter.isPresented) {
                NavigationStack {
                    VStack {
                        reader
                    }
                    .ignoresSafeArea()
                    .toolbarVisibility(.hidden, for: .navigationBar)
                    .toolbarVisibility(.hidden, for: .statusBar)
                }
            }
    }
}

@MainActor
@Observable
private final class ScreenAbove {
    var height: CGFloat

    init(height: CGFloat) {
        self.height = height
    }
}

/// Extends `list` `screenAbove.height` above its frame, under a top safe-area inset of that height.
private struct ScreenAboveBuilder<List: View>: View {
    let screenAbove: ScreenAbove
    let list: List

    var body: some View {
        list
            .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: screenAbove.height) }
            .padding(.top, -screenAbove.height)
            .ignoresSafeArea()
    }
}

/// The reader's vertical list in a full-screen window of the host app's scene, laid out under the safe area as the
/// reader lays it out.
@MainActor
private final class ReaderListHost {
    enum Presentation {
        /// The list is the window's root.
        case root
        /// The list is presented full screen inside a navigation stack, as the reader is.
        case fullScreenCover
        /// The list reaches one screen above the window, under a top safe-area inset of that height, so the lazy
        /// stack builds the pages in that screen while the window shows what the root list shows.
        case buildingScreenAbove
        /// As `buildingScreenAbove`, but the list reaches above the window only once `buildScreenAbove()` is called.
        case buildingScreenAboveLater
    }

    let pageCount: Int
    let loads: PageLoads
    let model: ListPageModel
    let window: UIWindow
    private let screenAbove: ScreenAbove
    private let previousKeyWindow: UIWindow?
    private var isDismissed = false

    /// `loadedFrame` is the frame of every loaded page, a portrait page of 1280 by 1791 pixels by default.
    /// `heightScale` presents the window at that share of the screen's height; `growToFullHeight()` grows it.
    init(
        resumePage: Int, pageCount: Int = 20, spacing: CGFloat = 0, loadedFrame: LoadedPageFrame? = nil,
        heightScale: CGFloat = 1, presentation: Presentation = .root
    ) throws {
        let scene = try Self.activeScene()
        let portraitPage = try XCTUnwrap(PagePixelSize(width: 1280, height: 1791))
        let loads = PageLoads(loadedFrame: loadedFrame ?? .image(portraitPage))
        let model = ListPageModel(page: resumePage, pageCount: pageCount)
        let screen = scene.screen.bounds
        let screenAbove = ScreenAbove(height: presentation == .buildingScreenAbove ? screen.height : 0)
        self.pageCount = pageCount
        self.loads = loads
        self.model = model
        self.screenAbove = screenAbove
        previousKeyWindow = scene.windows.first(where: \.isKeyWindow)
        window = UIWindow(windowScene: scene)
        let list = ModelDrivenList(model: model, pageCount: pageCount, spacing: spacing, loads: loads)
        let presenter = CoverPresenter()
        window.rootViewController = switch presentation {
        case .root:
            UIHostingController(rootView: AnyView(list.ignoresSafeArea()))
        case .fullScreenCover:
            UIHostingController(rootView: AnyView(PresentedReader(presenter: presenter, reader: list)))
        case .buildingScreenAbove, .buildingScreenAboveLater:
            UIHostingController(rootView: AnyView(ScreenAboveBuilder(screenAbove: screenAbove, list: list)))
        }
        window.frame = CGRect(x: 0, y: 0, width: screen.width, height: (screen.height * heightScale).rounded())
        window.makeKeyAndVisible()
        presenter.isPresented = presentation == .fullScreenCover
    }

    /// The host app's foreground scene, which the window is shown in.
    static func activeScene() throws -> UIWindowScene {
        try XCTUnwrap(activeSceneIfAny())
    }

    /// Runs the main run loop until the host app has a foreground scene, for at most `timeout` seconds.
    static func waitForActiveScene(timeout: TimeInterval = 10) {
        let deadline = Date(timeIntervalSinceNow: timeout)
        while activeSceneIfAny() == nil, Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
    }

    private static func activeSceneIfAny() -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
    }

    /// The pixel row `points` falls on at the window's display scale, half a pixel between two rows going to the row
    /// below it as the scroll view and the renderer round it.
    func pixel(of points: CGFloat) -> CGFloat {
        (points * window.traitCollection.displayScale + 0.5).rounded(.down)
    }

    /// Whether `points` is a whole number of pixels at the window's display scale. A thousandth of a pixel covers the
    /// binary representation of a third of a point.
    func isOnPixelGrid(_ points: CGFloat) -> Bool {
        let pixels = points * window.traitCollection.displayScale
        return abs(pixels - pixels.rounded()) < 0.001
    }

    /// Extends the list `height` above the window, a screen's height by default, so the stack builds the pages there.
    func buildScreenAbove(height: CGFloat? = nil) {
        screenAbove.height = height ?? window.windowScene?.screen.bounds.height ?? 0
    }

    func growToFullHeight() {
        window.frame = window.windowScene?.screen.bounds ?? window.frame
    }

    /// Changes the window's width by the screen's height over its width, as turning portrait to landscape changes it,
    /// or by the inverse, keeping its height.
    func resizeWidth(widens: Bool) {
        let screen = window.windowScene?.screen.bounds.size ?? window.bounds.size
        let ratio = widens ? screen.height / screen.width : screen.width / screen.height
        window.frame.size.width = (window.frame.width * ratio).rounded()
    }

    /// The frame `page` last reported, in the window at the scroll view's current offset (see `ListLayout`).
    func windowFrame(of page: Int) -> CGRect? {
        loads.frames[page].flatMap({ HostedHierarchy.verticalScrollHost(in: window)?.convert($0, to: nil) })
    }

    /// Samples the layout until it holds still for the settlement's stable span, so a page that moves only once
    /// a load lays out is caught rather than read before it moves.
    func settle() async throws -> ListLayout {
        try await RenderSettlement.settle(
            clock: ContinuousClock(), failure: .renderDidNotSettle, key: { $0 }, nextFrame: {}
        ) { _ in
            ListLayout(
                contentFrames: loads.frames,
                scrollView: HostedHierarchy.verticalScrollHost(in: window),
                pageIndex: model.index
            )
        }
        .value
    }

    /// Puts the window away; a second call does nothing.
    func dismiss() {
        guard !isDismissed else { return }
        isDismissed = true
        window.rootViewController?.dismiss(animated: false)
        window.isHidden = true
        window.rootViewController = nil
        previousKeyWindow?.makeKey()
    }
}

/// Samples a value once per display frame, before the frame is drawn, so each sample sees the layout the previous
/// frame drew. Passing is strong evidence that no frame showed another value; a sampler cannot prove the frames it
/// did not see.
@MainActor
private final class FrameSampler: NSObject {
    private let sample: () -> CGFloat?
    private var link: CADisplayLink?
    private var samples = [CGFloat?]()

    /// The sampled values in the order the frames showed them, each run of identical samples once.
    var drawnValues: [CGFloat?] {
        samples.reduce(into: [CGFloat?]()) { values, value in
            if values.last != value {
                values.append(value)
            }
        }
    }

    init(sample: @escaping () -> CGFloat?) {
        self.sample = sample
    }

    func start() {
        let link = CADisplayLink(target: self, selector: #selector(sampleFrame))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func sampleFrame() {
        samples.append(sample())
    }
}
