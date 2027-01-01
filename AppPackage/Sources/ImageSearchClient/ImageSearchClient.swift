public import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
public import Foundation
import NetworkingFeature

/// Reverse image search dependency client providing image preparation and Stage 1 streaming upload.
public struct ImageSearchClient: Sendable {
    public var prepareImage: @Sendable (
        _ rawData: Data,
        _ useSimilarityScan: Bool
    ) async throws(ImageSearchError) -> PreparedImageSearch

    public var upload: @Sendable (
        _ host: GalleryHost,
        _ payload: ImageSearchUploadPayload,
        _ options: ImageSearchOptions
    ) -> AsyncThrowingStream<ImageSearchUploadEvent, any Error>

    public init(
        prepareImage: @escaping @Sendable (
            _ rawData: Data,
            _ useSimilarityScan: Bool
        ) async throws(ImageSearchError) -> PreparedImageSearch,
        upload: @escaping @Sendable (
            _ host: GalleryHost,
            _ payload: ImageSearchUploadPayload,
            _ options: ImageSearchOptions
        ) -> AsyncThrowingStream<ImageSearchUploadEvent, any Error>
    ) {
        self.prepareImage = prepareImage
        self.upload = upload
    }
}

extension ImageSearchClient {
    public static let live: Self = .live(configuringUploadSessions: { _ in })

    /// Creates a live `ImageSearchClient` allowing callers (such as `DEBUG` UI test harnesses) to
    /// inject custom `URLProtocol` handlers on the ephemeral Stage 1 upload session.
    public static func live(
        configuringUploadSessions: @escaping @Sendable (URLSessionConfiguration) -> Void
    ) -> Self {
        let uploader = ImageSearchUploader {
            let configuration = ImageSearchUploader.defaultConfiguration()
            configuringUploadSessions(configuration)
            return configuration
        }
        let hostResolver = ImageSearchUploadHostResolver()
        return makeLive(
            cookiesForHost: { host in
                @Dependency(\.cookieClient) var cookieClient
                return cookieClient.sessionCookies(for: host.url)
            },
            uploader: uploader,
            hostResolver: hostResolver
        )
    }

    static func makeLive(
        cookiesForHost: @escaping @Sendable (_ host: GalleryHost) -> [HTTPCookie],
        uploader: ImageSearchUploader = ImageSearchUploader(),
        hostResolver: ImageSearchUploadHostResolver = ImageSearchUploadHostResolver()
    ) -> Self {
        Self(
            prepareImage: prepareImageOffActor,
            upload: { host, payload, options in
                let cookies = cookiesForHost(host)
                if host == .exhentai && !hasValidExHentaiAuth(in: cookies) {
                    return AsyncThrowingStream { continuation in
                        continuation.finish(throwing: ImageSearchError.loginRequired)
                    }
                }

                return AsyncThrowingStream { continuation in
                    let context = UploadContext(
                        host: host,
                        payload: payload,
                        options: options,
                        cookies: cookies,
                        uploader: uploader,
                        hostResolver: hostResolver
                    )
                    let task = Task {
                        await runUpload(context: context, continuation: continuation)
                    }
                    continuation.onTermination = { _ in
                        task.cancel()
                    }
                }
            }
        )
    }

    private struct UploadContext: Sendable {
        let host: GalleryHost
        let payload: ImageSearchUploadPayload
        let options: ImageSearchOptions
        let cookies: [HTTPCookie]
        let uploader: ImageSearchUploader
        let hostResolver: ImageSearchUploadHostResolver
    }

    @concurrent
    private static func prepareImageOffActor(
        rawData: Data,
        useSimilarityScan: Bool
    ) async throws(ImageSearchError) -> PreparedImageSearch {
        try ImageSearchPreparation.prepare(rawData: rawData, useSimilarityScan: useSimilarityScan)
    }

    private static func runUpload(
        context: UploadContext,
        continuation: AsyncThrowingStream<ImageSearchUploadEvent, any Error>.Continuation
    ) async {
        let endpointURL = await context.hostResolver.endpointURL(for: context.host)
        do {
            try await forwardUpload(
                context: context,
                endpointURL: endpointURL,
                continuation: continuation
            )
            continuation.finish()
        } catch ImageSearchError.networkFailed {
            guard !Task.isCancelled,
                  let fallbackURL = await context.hostResolver.refreshEndpointURL(for: context.host)
            else {
                if Task.isCancelled {
                    continuation.finish()
                } else {
                    continuation.finish(throwing: ImageSearchError.networkFailed)
                }
                return
            }

            do {
                try await forwardUpload(
                    context: context,
                    endpointURL: fallbackURL,
                    continuation: continuation
                )
                continuation.finish()
            } catch {
                if Task.isCancelled {
                    continuation.finish()
                } else {
                    continuation.finish(throwing: error)
                }
            }
        } catch {
            if Task.isCancelled {
                continuation.finish()
            } else {
                continuation.finish(throwing: error)
            }
        }
    }

    private static func forwardUpload(
        context: UploadContext,
        endpointURL: URL,
        continuation: AsyncThrowingStream<ImageSearchUploadEvent, any Error>.Continuation
    ) async throws {
        for try await event in context.uploader.upload(
            payload: context.payload,
            options: context.options,
            host: context.host,
            endpointURL: endpointURL,
            cookies: context.cookies
        ) {
            continuation.yield(event)
        }
    }

    private static func hasValidExHentaiAuth(in cookies: [HTTPCookie]) -> Bool {
        let values = Dictionary(
            cookies.map({ ($0.name, $0.value) }),
            uniquingKeysWith: { _, latest in latest }
        )
        guard let memberID = values[Defaults.Cookie.ipbMemberId], !memberID.isEmpty,
              let passHash = values[Defaults.Cookie.ipbPassHash], !passHash.isEmpty,
              let igneous = values[Defaults.Cookie.igneous],
              !igneous.isEmpty,
              igneous != Defaults.Cookie.mystery
        else {
            return false
        }
        return true
    }
}

// MARK: DependencyKey
public enum ImageSearchClientKey: DependencyKey {
    public static let liveValue = ImageSearchClient.live
    public static let previewValue = ImageSearchClient.noop
    public static let testValue = ImageSearchClient.unimplemented
}

extension DependencyValues {
    public var imageSearchClient: ImageSearchClient {
        get { self[ImageSearchClientKey.self] }
        set { self[ImageSearchClientKey.self] = newValue }
    }
}

// MARK: Test
extension ImageSearchClient {
    public static let noop = Self(
        prepareImage: { _, _ in
            PreparedImageSearch(
                payload: ImageSearchUploadPayload(
                    data: Data(),
                    filename: "image.jpg",
                    mimeType: "image/jpeg"
                ),
                previewData: Data()
            )
        },
        upload: { _, _, _ in
            AsyncThrowingStream { $0.finish() }
        }
    )

    public static let unimplemented = Self(
        prepareImage: IssueReporting.unimplemented(
            "ImageSearchClient.prepareImage",
            throwing: ImageSearchError.networkFailed
        ),
        upload: IssueReporting.unimplemented(
            "ImageSearchClient.upload",
            placeholder: AsyncThrowingStream { $0.finish(throwing: ImageSearchError.networkFailed) }
        )
    )
}
