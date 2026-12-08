import AppModels
import CoreGraphics
import Dependencies
import Foundation
@testable import LiveTextTranslation
@testable import ReadingFeature
import Testing
import TestingSupport

// Live Text recognizes the loaded pages one at a time, nearest the page being read first, and never starts a page
// again while it is being recognized. Vision cannot take dozens of recognitions at once (the crash reports show 84 to
// 100 threads inside it), and a restart left the cancelled work running beside its replacement. The recognizer is
// injected here, so no test reaches Vision.
@Suite(.isolatedAppStorage)
@MainActor
struct LiveTextRecognitionQueueTests {
    private struct RecognitionFailed: Error {}

    /// A recognizer that records its calls and holds each one until the test releases its page. A page is told by the
    /// width of the size it is asked to recognize.
    private actor RecognizerProbe {
        private(set) var started = [Int]()
        private(set) var peakInFlight = 0
        private(set) var cancelled = [Int]()
        let starts: AsyncStream<Int>
        private let startsContinuation: AsyncStream<Int>.Continuation
        private let failingPages: Set<Int>
        private var inFlight = 0
        private var gates = [Int: CheckedContinuation<Void, Never>]()
        private var released = Set<Int>()

        init(failing failingPages: Set<Int> = []) {
            self.failingPages = failingPages
            (starts, startsContinuation) = AsyncStream<Int>.makeStream()
        }

        func recognize(page: Int) async throws {
            started.append(page)
            inFlight += 1
            peakInFlight = max(peakInFlight, inFlight)
            startsContinuation.yield(page)
            if !released.contains(page) {
                await withCheckedContinuation { gates[page] = $0 }
            }
            inFlight -= 1
            if Task.isCancelled { cancelled.append(page) }
            if failingPages.contains(page) { throw RecognitionFailed() }
        }

        func release(_ page: Int) {
            if let gate = gates.removeValue(forKey: page) {
                gate.resume()
            } else {
                released.insert(page)
            }
        }
    }

    private static func handler(probe: RecognizerProbe) -> LiveTextHandler {
        withDependencies {
            $0.liveTextCapture = nil
        } operation: {
            let handler = LiveTextHandler(recognizer: { _, size, _ in
                try await probe.recognize(page: Int(size.width))
                return []
            })
            // A recognized page is settled for translation once Live Text is on; it has no text to translate.
            handler.enablesLiveText = true
            return handler
        }
    }

    private static func image() throws -> CGImage {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGBitmapInfo(alpha: .premultipliedLast).rawValue
        ))
        return try #require(context.makeImage())
    }

    private func analyze(_ pages: [Int], with handler: LiveTextHandler) throws {
        let image = try Self.image()
        for page in pages {
            handler.analyzeImage(image, size: CGSize(width: page, height: 1), page: page, recognitionLanguages: nil)
        }
    }

    /// Releases every page the recognizer starts, in the order it starts them, until `count` pages have started.
    private func releaseEach(_ count: Int, of probe: RecognizerProbe) async {
        var starts = probe.starts.makeAsyncIterator()
        for _ in 0..<count {
            guard let page = await starts.next() else { return }
            await probe.release(page)
        }
    }

    // MARK: One at a time

    @Test
    func pagesLoadedAtOnceAreRecognizedOneAtATime() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)
        let pages = Array(1...12)

        try analyze(pages, with: handler)
        await releaseEach(pages.count, of: probe)
        await handler.waitForRecognitions()

        #expect(await probe.peakInFlight == 1)
        #expect(await probe.started.sorted() == pages)
        #expect(pages.allSatisfy({ handler.liveTextGroups[$0] != nil }))
        #expect(pages.allSatisfy({ !handler.needsAnalysis(page: $0) }))
    }

    @Test
    func waitingPagesAreRecognizedNearestTheReadingPageFirst() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)
        handler.translator.readingPage = 3

        try analyze([1, 2, 3, 4, 5, 6], with: handler)
        await releaseEach(6, of: probe)
        await handler.waitForRecognitions()

        // Page 1 was asked for first and started at once; the rest wait, the page after the reading page ahead of
        // the page before it at the same distance.
        #expect(await probe.started == [1, 3, 4, 2, 5, 6])
    }

    @Test
    func theOrderFollowsThePageBeingReadWhilePagesWait() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)
        handler.translator.readingPage = 1

        try analyze([1, 2, 3, 4, 5], with: handler)
        handler.translator.readingPage = 5
        await releaseEach(5, of: probe)
        await handler.waitForRecognitions()

        #expect(await probe.started == [1, 5, 4, 3, 2])
    }

    @Test
    func pagesToAnalyzeAreTheNewlyLoadedOnesNearestTheReadingPageFirst() {
        let handler = Self.handler(probe: RecognizerProbe())
        handler.translator.readingPage = 4

        #expect(handler.pagesToAnalyze(loadedBefore: [1, 2], loadedNow: [1, 2, 3, 4, 5]) == [4, 5, 3])
        #expect(handler.pagesToAnalyze(loadedBefore: [1, 2, 3], loadedNow: [1, 2, 3]).isEmpty)
        #expect(handler.pagesToAnalyze(loadedBefore: [1, 2, 3], loadedNow: [1, 2]).isEmpty)
    }

    // MARK: No restart

    @Test
    func aRequestForAPageBeingRecognizedDoesNotRestartIt() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([1], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 1)
        #expect(handler.needsAnalysis(page: 1) == false)
        // The loaded pages change again while page 1 is still being recognized.
        try analyze([1, 1], with: handler)
        await probe.release(1)
        await handler.waitForRecognitions()

        #expect(await probe.started == [1])
        #expect(await probe.cancelled.isEmpty)
        #expect(handler.liveTextGroups[1] != nil)
    }

    @Test
    func aPageWaitingIsRecognizedOnceHoweverOftenItIsAskedFor() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([1, 2, 2, 2], with: handler)
        #expect(handler.needsAnalysis(page: 2) == false)
        await releaseEach(2, of: probe)
        await handler.waitForRecognitions()

        #expect(await probe.started == [1, 2])
        #expect(await probe.cancelled.isEmpty)
    }

    @Test
    func aRecognizedPageNeedsNoMoreAnalysisAndANewPageDoes() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)
        #expect(handler.needsAnalysis(page: 1))

        try analyze([1], with: handler)
        await releaseEach(1, of: probe)
        await handler.waitForRecognitions()

        #expect(handler.needsAnalysis(page: 1) == false)
        #expect(handler.needsAnalysis(page: 2))
    }

    // MARK: Ending

    @Test
    func aFailedRecognitionLeavesTheQueueAndTheNextPageGoesOn() async throws {
        let probe = RecognizerProbe(failing: [1])
        let handler = Self.handler(probe: probe)

        try analyze([1, 2], with: handler)
        await releaseEach(2, of: probe)
        await handler.waitForRecognitions()

        #expect(await probe.started == [1, 2])
        #expect(handler.liveTextGroups[1] == nil)
        #expect(handler.liveTextGroups[2] != nil)
        #expect(handler.needsAnalysis(page: 1))
    }

    @Test
    func cancellingTheRequestsStopsTheRunningPageAndDropsTheWaitingOnes() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([1, 2, 3], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 1)
        handler.cancelRequests()
        await probe.release(1)
        await handler.waitForRecognitions()

        #expect(await probe.started == [1])
        #expect(handler.liveTextGroups.isEmpty)
        #expect(handler.needsAnalysis(page: 2))
    }
}
