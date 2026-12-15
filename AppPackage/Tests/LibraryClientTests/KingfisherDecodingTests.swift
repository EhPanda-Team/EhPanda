import AppTools
import CoreGraphics
import Foundation
import ImageIO
import Kingfisher
import LibraryClient
import Testing

// What every `KFImage` decodes: a bitmap, and nothing else (a vector file has no pixels, and on macOS Kingfisher's
// default decoder would read an SVG or a PDF page, then trap on a size a server chose or draw the page at full size).
// Each case goes through the retrieval a `KFImage` runs after a download (the default options the app installs, the
// processor, then the cache), with the bytes given by a data provider and a cache of the test's own.
struct KingfisherDecodingTests {
    /// Runs `body` with a cache of the test's own and the key its image is cached under. The cache's folder is made
    /// here and removed when `body` ends, whether it returns or throws; one that cannot be removed is a test issue.
    private static func withIsolatedCache<Value>(
        _ body: (_ cache: ImageCache, _ key: String) async throws -> Value
    ) async throws -> Value {
        let key = "kingfisher-decoding-\(UUID().uuidString)"
        let directory = FileManager.default.temporaryDirectory.appending(path: key, directoryHint: .isDirectory)
        let outcome: Result<Value, any Error>
        do {
            outcome = .success(try await body(try ImageCache(name: key, cacheDirectoryURL: directory), key))
        } catch {
            outcome = .failure(error)
        }
        do {
            try FileManager.default.removeItem(at: directory)
        } catch {
            Issue.record("the cache folder \(key) could not be removed: \(error)")
        }
        return try outcome.get()
    }

    /// The options a `KFImage` starts from, parsed: what its processor and cache serializer are.
    private static func installedOptions() -> KingfisherParsedOptionsInfo {
        LibraryClient.installImageDecodingRules()
        return KingfisherParsedOptionsInfo(KingfisherManager.shared.defaultOptions)
    }

    private static func retrieve(_ data: Data) async throws -> RetrieveImageResult {
        LibraryClient.installImageDecodingRules()
        return try await withIsolatedCache { cache, key in
            try await KingfisherManager.shared.retrieveImage(
                with: .provider(RawImageDataProvider(data: data, cacheKey: key)),
                options: KingfisherManager.shared.defaultOptions + [.targetCache(cache), .cacheMemoryOnly]
            )
        }
    }

    private static func encoded(_ type: String, width: Int, height: Int, frames: Int = 1, orientation: Int = 1) throws
        -> Data {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, type as CFString, frames, nil))
        for _ in 0..<frames {
            CGImageDestinationAddImage(destination, image, [kCGImagePropertyOrientation: orientation] as CFDictionary)
        }
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private static func svgData(width: String) -> Data {
        Data("""
        <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="10">\
        <rect width="10" height="10" fill="red"/></svg>
        """.utf8)
    }

    private static func pdfData(width: Double, height: Double) throws -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: width, height: height)
        let consumer = try #require(CGDataConsumer(data: data))
        let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
        context.beginPDFPage(nil)
        context.fill(box)
        context.endPDFPage()
        context.closePDF()
        return data as Data
    }

    // A 1 by 1 lossless WebP.
    private static let webPData = Data(base64Encoded: "UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==")

    @Test(arguments: ["300", "1e20", "1e300"])
    func anSVGIsNoImage(width: String) async {
        await #expect(throws: KingfisherError.self) { try await Self.retrieve(Self.svgData(width: width)) }
    }

    @Test
    func aPDFPageIsNoImage() async throws {
        let data = try Self.pdfData(width: 2000, height: 1000)
        await #expect(throws: KingfisherError.self) { try await Self.retrieve(data) }
    }

    @Test(arguments: ["public.png", "public.jpeg", "public.tiff", "com.microsoft.bmp", "com.compuserve.gif"])
    func aBitmapStillLoadsAtItsPixelSize(type: String) async throws {
        let result = try await Self.retrieve(Self.encoded(type, width: 20, height: 12))
        let image = try #require(PlatformImage(decoded: result.image))
        #expect(image.pixelSize == CGSize(width: 20, height: 12))
    }

    @Test
    func anAnimatedGIFStillLoads() async throws {
        let result = try await Self.retrieve(Self.encoded("com.compuserve.gif", width: 20, height: 12, frames: 3))
        #expect(PlatformImage(decoded: result.image) != nil)
    }

    @Test
    func aWebPStillLoads() async throws {
        let data = try #require(Self.webPData)
        let result = try await Self.retrieve(data)
        #expect(try #require(PlatformImage(decoded: result.image)).pixelSize == CGSize(width: 1, height: 1))
    }

    @Test
    func anImageTurnedByItsOrientationLoadsAtTheSizeItIsShownAt() async throws {
        // Orientation 6 shows the file's 24 by 16 pixels turned a quarter: 16 wide and 24 tall.
        let result = try await Self.retrieve(Self.encoded("public.jpeg", width: 24, height: 16, orientation: 6))
        let image = try #require(PlatformImage(decoded: result.image))
        #expect(image.pixelSize == CGSize(width: 16, height: 24))
    }

    // The processor and the cache serializer are the app's own, read from the options a view starts from, so a vector
    // file fails here as a nil, not as a crash in the cache cost (which the retrieval tests above would hit).
    @Test(arguments: ["300", "1e20"])
    func theInstalledProcessorRefusesAnSVG(width: String) {
        let options = Self.installedOptions()
        #expect(options.processor.process(item: .data(Self.svgData(width: width)), options: options) == nil)
    }

    @Test
    func theInstalledProcessorRefusesAPDFPageAndKeepsABitmap() throws {
        let options = Self.installedOptions()
        let pdf = try Self.pdfData(width: 200, height: 100)
        #expect(options.processor.process(item: .data(pdf), options: options) == nil)
        let png = try Self.encoded("public.png", width: 20, height: 12)
        #expect(options.processor.process(item: .data(png), options: options) != nil)
    }

    @Test(arguments: ["300", "1e20"])
    func theInstalledCacheSerializerRefusesAnSVGItReadsBack(width: String) {
        let options = Self.installedOptions()
        #expect(options.cacheSerializer.image(with: Self.svgData(width: width), options: options) == nil)
    }

    @Test
    func theInstalledCacheSerializerRefusesAPDFPageAndKeepsABitmap() throws {
        let options = Self.installedOptions()
        let pdf = try Self.pdfData(width: 200, height: 100)
        #expect(options.cacheSerializer.image(with: pdf, options: options) == nil)
        let png = try Self.encoded("public.png", width: 20, height: 12)
        #expect(options.cacheSerializer.image(with: png, options: options) != nil)
    }

    // A vector file already on disk under the plain key (cached by a build that had no rule) is not served.
    @Test
    func aVectorFileAlreadyOnDiskIsNotServed() async throws {
        LibraryClient.installImageDecodingRules()
        let png = try Self.encoded("public.png", width: 20, height: 12)
        try await Self.withIsolatedCache { cache, key in
            try cache.diskStorage.store(value: Self.svgData(width: "300"), forKey: key)
            let outcome = await Result<RetrieveImageResult, any Error> {
                try await KingfisherManager.shared.retrieveImage(
                    with: .provider(RawImageDataProvider(data: png, cacheKey: key)),
                    options: KingfisherManager.shared.defaultOptions + [.targetCache(cache)]
                )
            }
            if case .success(let result) = outcome {
                Issue.record("a vector file on disk was served (\(result.cacheType))")
            }
        }
    }

    @Test
    func aBitmapAlreadyOnDiskIsServed() async throws {
        LibraryClient.installImageDecodingRules()
        let png = try Self.encoded("public.png", width: 20, height: 12)
        try await Self.withIsolatedCache { cache, key in
            try cache.diskStorage.store(value: png, forKey: key)
            let result = try await KingfisherManager.shared.retrieveImage(
                with: .provider(RawImageDataProvider(data: Self.svgData(width: "300"), cacheKey: key)),
                options: KingfisherManager.shared.defaultOptions + [.targetCache(cache)]
            )
            #expect(result.cacheType == .disk)
        }
    }

    // The app looks images up by their plain key (`isCached`, `removeImage`, `cachedImage`), so the processor has the
    // default processor's identifier: Kingfisher appends any other to the key it caches under.
    @Test
    func theProcessorHasTheDefaultProcessorsIdentifier() {
        let options = Self.installedOptions()
        #expect(options.processor.identifier == DefaultImageProcessor.default.identifier)
        #expect(options.processor.identifier.isEmpty)
    }

    @Test
    func aCachedImageIsFoundByItsPlainKey() async throws {
        LibraryClient.installImageDecodingRules()
        let png = try Self.encoded("public.png", width: 20, height: 12)
        try await Self.withIsolatedCache { cache, key in
            _ = try await KingfisherManager.shared.retrieveImage(
                with: .provider(RawImageDataProvider(data: png, cacheKey: key)),
                options: KingfisherManager.shared.defaultOptions + [.targetCache(cache), .waitForCache]
            )
            #expect(cache.isCached(forKey: key))
            #expect(cache.retrieveImageInMemoryCache(forKey: key) != nil)
            #expect(cache.diskStorage.isCached(forKey: key))
        }
    }
}

extension Result where Failure == any Error {
    fileprivate init(_ body: () async throws -> Success) async {
        do { self = .success(try await body()) } catch { self = .failure(error) }
    }
}
