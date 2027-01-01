import AppModels
import AppTools
import CoreGraphics
import Foundation
import ImageClient
import Testing

struct ImageClientTests {
    @Test
    func servesCachedImageWithoutNetworkRequest() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://example.com/reader/cached.png"))
        let imageData = try makePNGData()
        try await cache.store(imageData, forKeys: url.imageCacheKeys)
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        try await confirmation(expectedCount: 0) { networkRequest in
            SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
                networkRequest()
                return (try makeHTTPResponse(url: url, statusCode: 200), imageData)
            }

            let asset = try await client.fetchImageAsset(url: url).get()

            #expect(asset.data == imageData)
            #expect(asset.image.cgImageValue?.width == 2)
            #expect(asset.image.cgImageValue?.height == 2)
        }
    }

    @Test
    func fetchesDecodesAndStoresCacheMissUnderPrimaryKey() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://ehgt.org/h/abc/primary-key-page/1.jpg"))
        let stableKey = try #require(url.stableImageCacheKey)
        let imageData = try makePNGData()
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        try await confirmation(expectedCount: 1) { networkRequest in
            SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
                networkRequest()
                return (try makeHTTPResponse(url: url, statusCode: 200), imageData)
            }

            let asset = try await client.fetchImageAsset(url: url).get()

            #expect(asset.data == imageData)
            #expect(asset.image.cgImageValue?.width == 2)
            #expect(asset.image.cgImageValue?.height == 2)
        }
        #expect(await cache.data(forKeys: [stableKey]) == imageData)
        #expect(await cache.data(forKeys: [url.absoluteString]) == nil)
    }

    @Test
    func surfacesHTTPFailureWithoutCachingResponse() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://example.com/reader/error.png"))
        let imageData = try makePNGData()
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 503), imageData)
        }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        let error = await #expect(throws: AppError.self) {
            try await client.fetchImageAsset(url: url).get()
        }

        #expect(error == .networkingFailed)
        #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)
    }

    @Test
    func purgesCachedPlaceholderAndRefetchesImage() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://ehgt.org/h/abc/purged-placeholder/1.jpg"))
        let placeholderData = try fixtureData(resource: "BandwidthExceeded", pathExtension: "html")
        try await cache.store(placeholderData, forKeys: url.imageCacheKeys)
        let imageData = try makePNGData()
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        try await confirmation(expectedCount: 1) { networkRequest in
            SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
                networkRequest()
                return (try makeHTTPResponse(url: url, statusCode: 200), imageData)
            }

            let asset = try await client.fetchImageAsset(url: url).get()

            #expect(asset.data == imageData)
            #expect(asset.image.cgImageValue?.width == 2)
            #expect(asset.image.cgImageValue?.height == 2)
        }
        #expect(await cache.data(forKeys: url.imageCacheKeys) == imageData)
    }

    @Test
    func rejectsNondecodableBodyWithoutCachingIt() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://example.com/reader/not-image.png"))
        let htmlData = Data("<html><body>Not an image</body></html>".utf8)
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 200), htmlData)
        }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        let error = await #expect(throws: AppError.self) {
            try await client.fetchImageAsset(url: url).get()
        }

        #expect(error == .parseFailed)
        #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)
    }

    @Test
    func rejectsLimitPlaceholderFromNetworkWithoutCachingIt() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://ehgt.org/h/abc/limit-body/1.jpg"))
        let placeholderData = try fixtureData(resource: "BandwidthExceeded", pathExtension: "html")
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 200), placeholderData)
        }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        let error = await #expect(throws: AppError.self) {
            try await client.fetchImageAsset(url: url).get()
        }

        #expect(error == .imageLimitReached)
        #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)
    }

    @Test
    func rejectsAuthenticationPlaceholderFromNetworkWithoutCachingIt() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://exhentai.org/img/kokomade.jpg"))
        let placeholderData = try fixtureData(resource: "Kokomade", pathExtension: "jpg")
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 200), placeholderData)
        }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        let error = await #expect(throws: AppError.self) {
            try await client.fetchImageAsset(url: url).get()
        }

        #expect(error == .loginRequired)
        #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)
    }

    @Test
    func cancellationStopsOwnedFetch() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://example.com/reader/hang.png"))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [HangingURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let task = Task {
            try await ImageClient.readerImageData(url: url, dataCache: cache, urlSession: session)
        }

        task.cancel()

        do {
            _ = try await task.value
            Issue.record("Expected the cancelled owned fetch to throw")
        } catch is CancellationError {
        } catch let error as URLError where error.code == .cancelled {
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test
    func cancelledReaderImageAssetFetchReturnsNil() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://example.com/reader/hang-asset.png"))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [HangingURLProtocol.self]
        let client = makeImageClient(
            dataCache: cache,
            urlSession: URLSession(configuration: configuration)
        )
        let task = Task { await client.fetchReaderImageAsset(url: url) }

        task.cancel()
        let asset = await task.value

        #expect(asset == nil)
    }

    @Test(arguments: [
        "https://ehgt.org/g/509.gif",
        "https://exhentai.org/img/509.gif",
        "https://ehgt.org/g/509s.gif",
        "https://exhentai.org/img/509s.gif"
    ])
    func readerResultRejectsLimitURLsBeforeCacheOrNetwork(rawURL: String) async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: rawURL))
        let imageData = try makePNGData()
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        try await confirmation(expectedCount: 0) { networkRequest in
            SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
                networkRequest()
                return (try makeHTTPResponse(url: url, statusCode: 200), imageData)
            }

            let result = await client.fetchReaderImageAssetResult(url: url)

            guard case .failure(let error) = result else {
                Issue.record("Expected failure for \(rawURL)")
                return
            }
            #expect(error == .imageLimitReached)
        }
        #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)
    }

    @Test
    func readerResultPreservesImageLimitReachedFor509BodyAndPurgesStaleSmallPlaceholder() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://ehgt.org/h/abc/reader-509/1.jpg"))
        let large509Data = try fixtureData(resource: "BandwidthExceeded", pathExtension: "html")
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 200), large509Data)
        }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        let largeResult = await client.fetchReaderImageAssetResult(url: url)
        guard case .failure(let largeError) = largeResult else {
            Issue.record("Expected .imageLimitReached failure for 509.gif body")
            return
        }
        #expect(largeError == .imageLimitReached)
        #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)

        let small509Data = Data(
            repeating: 0x61,
            count: ImagePlaceholderFingerprint.imageLimitReachedSmallByteCount
        )
        let smallEntry = ImagePlaceholderFingerprint.TestingEntry(
            byteCount: small509Data.count,
            sha1: ImagePlaceholderFingerprint.sha1Hex(for: small509Data),
            fingerprint: .imageLimitReached
        )
        try await ImagePlaceholderFingerprint.$testingEntries.withValue([smallEntry]) {
            SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
                (try makeHTTPResponse(url: url, statusCode: 200), small509Data)
            }

            let smallResult = await client.fetchReaderImageAssetResult(url: url)
            guard case .failure(let smallError) = smallResult else {
                Issue.record("Expected .imageLimitReached failure for 509s.gif body")
                return
            }
            #expect(smallError == .imageLimitReached)
            #expect(await cache.data(forKeys: url.imageCacheKeys) == nil)

            // Pre-populate stale 509s.gif bytes in DataCache and verify a subsequent fetch purges and recovers.
            try await cache.store(small509Data, forKeys: url.imageCacheKeys)
            let realImageData = try makePNGData()
            SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
                (try makeHTTPResponse(url: url, statusCode: 200), realImageData)
            }

            let recoveredResult = await client.fetchReaderImageAssetResult(url: url)
            let recoveredAsset = try recoveredResult.get()
            #expect(recoveredAsset.data == realImageData)
            #expect(await cache.data(forKeys: url.imageCacheKeys) == realImageData)
        }
    }

    @Test
    func readerResultMapsHTTPErrorAndMalformedBodyCleanly() async throws {
        let (cache, rootURL) = makeIsolatedDataCache()
        defer { removeTemporaryItem(at: rootURL) }
        let url = try #require(URL(string: "https://ehgt.org/h/abc/reader-errors/1.jpg"))
        let (session, sessionID) = makeStubbedSession()
        defer { SharedSessionStubURLProtocol.removeHandler(for: sessionID) }
        let client = makeImageClient(dataCache: cache, urlSession: session)

        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 500), Data())
        }
        let httpResult = await client.fetchReaderImageAssetResult(url: url)
        guard case .failure(let httpError) = httpResult else {
            Issue.record("Expected HTTP 500 failure")
            return
        }
        #expect(httpError == .networkingFailed)

        SharedSessionStubURLProtocol.setHandler(for: sessionID) { _ in
            (try makeHTTPResponse(url: url, statusCode: 200), Data("<html>not image</html>".utf8))
        }
        let parseResult = await client.fetchReaderImageAssetResult(url: url)
        guard case .failure(let parseError) = parseResult else {
            Issue.record("Expected malformed body failure")
            return
        }
        #expect(parseError == .parseFailed)
    }
}
