import CoreGraphics
import Dependencies
import Foundation
@testable import ReadingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
@MainActor
struct LiveTextScanFeedbackTests {
    private struct RecognitionFailed: Error {}

    private actor RecognizerProbe {
        let starts: AsyncStream<Int>
        private let startsContinuation: AsyncStream<Int>.Continuation
        private let failingPages: Set<Int>
        private var gates = [Int: CheckedContinuation<Void, Never>]()
        private var released = Set<Int>()

        init(failing failingPages: Set<Int> = []) {
            self.failingPages = failingPages
            (starts, startsContinuation) = AsyncStream<Int>.makeStream()
        }

        func recognize(page: Int) async throws {
            startsContinuation.yield(page)
            if !released.contains(page) {
                await withCheckedContinuation { gates[page] = $0 }
            }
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

    private static func handler(probe: RecognizerProbe, enablesLiveText: Bool = true) -> LiveTextHandler {
        withDependencies {
            $0.liveTextCapture = nil
        } operation: {
            let handler = LiveTextHandler(recognizer: { _, size, _ in
                try await probe.recognize(page: Int(size.width))
                return []
            })
            handler.enablesLiveText = enablesLiveText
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

    @Test
    func isScanningTracksInFlightRecognitionAndClearsOnCompletion() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([3], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 3)

        #expect(handler.isScanning(page: 3))
        #expect(handler.isScanning(page: 4) == false)
        #expect(handler.scanningPages == [3])

        await probe.release(3)
        await handler.waitForRecognitions()

        #expect(handler.isScanning(page: 3) == false)
        #expect(handler.scanningPages.isEmpty)
    }

    @Test
    func isScanningClearsWhenRecognitionFails() async throws {
        let probe = RecognizerProbe(failing: [2])
        let handler = Self.handler(probe: probe)

        try analyze([2], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 2)
        #expect(handler.isScanning(page: 2))

        await probe.release(2)
        await handler.waitForRecognitions()

        #expect(handler.isScanning(page: 2) == false)
        #expect(handler.scanningPages.isEmpty)
    }

    @Test
    func cancelRequestsImmediatelyClearsScanningPages() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([1, 2], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 1)
        #expect(handler.scanningPages == [1, 2])

        handler.cancelRequests()

        #expect(handler.scanningPages.isEmpty)
        #expect(handler.isScanning(page: 1) == false)
        #expect(handler.isScanning(page: 2) == false)

        await probe.release(1)
        await handler.waitForRecognitions()
        #expect(handler.scanningPages.isEmpty)
    }

    @Test
    func disablingLiveTextImmediatelyClearsScanningPages() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([3], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 3)
        #expect(handler.isScanning(page: 3))

        handler.enablesLiveText = false

        #expect(handler.scanningPages.isEmpty)
        #expect(handler.isScanning(page: 3) == false)

        await probe.release(3)
        await handler.waitForRecognitions()
        #expect(handler.scanningPages.isEmpty)
    }

    @Test
    func alreadyRecognizedPageDoesNotReenterScanningState() async throws {
        let probe = RecognizerProbe()
        let handler = Self.handler(probe: probe)

        try analyze([5], with: handler)
        var starts = probe.starts.makeAsyncIterator()
        #expect(await starts.next() == 5)
        await probe.release(5)
        await handler.waitForRecognitions()

        #expect(handler.liveTextGroups[5] != nil)
        try analyze([5], with: handler)

        #expect(handler.isScanning(page: 5) == false)
        #expect(handler.scanningPages.isEmpty)
    }

    @Test
    func unloadedPagePreservesProgressBarExceptionWithoutSkeletonPrimitives() throws {
        let root = try Self.repositoryRoot()
        let unloadedPageURL = root.appending(path: "AppPackage/Sources/ReadingFeature/Support/UnloadedPage.swift")
        let source = try String(contentsOf: unloadedPageURL, encoding: .utf8)

        let forbiddenSkeletonTokens = [
            "SkeletonContainer",
            "SkeletonBlock",
            "SkeletonTextLine",
            "SkeletonCover",
            "SkeletonPill",
            "SkeletonCircle"
        ]
        for token in forbiddenSkeletonTokens {
            #expect(
                source.contains(token) == false,
                "UnloadedPage.swift must preserve the Loading-Reader-iPhone exception without \(token)."
            )
        }
        #expect(source.contains("struct UnloadedPage"))
        #expect(source.contains("struct StripPageLayout"))
    }
}

private extension LiveTextScanFeedbackTests {
    static func repositoryRoot(from filePath: String = #filePath) throws -> URL {
        var directory = URL(filePath: filePath).deletingLastPathComponent()
        let fileManager = FileManager.default
        var located: URL?

        while located == nil, directory.path(percentEncoded: false) != "/" {
            let appExists = fileManager.fileExists(
                atPath: directory.appending(path: "App").path(percentEncoded: false)
            )
            let packageExists = fileManager.fileExists(
                atPath: directory.appending(path: "AppPackage").path(percentEncoded: false)
            )
            if appExists, packageExists {
                located = directory
            } else {
                directory = directory.deletingLastPathComponent()
            }
        }

        return try #require(located, "Could not locate repository root for UnloadedPage source guard.")
    }
}
