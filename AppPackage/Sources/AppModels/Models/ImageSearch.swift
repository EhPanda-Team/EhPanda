import AppTools
public import CasePaths
public import Foundation

/// Options configuring a site File Search (`image_lookup.php`) upload.
public struct ImageSearchOptions: Equatable, Hashable, Sendable {
    public var useSimilarityScan: Bool
    public var onlySearchCovers: Bool

    public init(
        useSimilarityScan: Bool = true,
        onlySearchCovers: Bool = false
    ) {
        self.useSimilarityScan = useSimilarityScan
        self.onlySearchCovers = onlySearchCovers
    }
}

/// Prepared image payload for multipart upload using a neutral filename (`image.<ext>`).
public struct ImageSearchUploadPayload: Equatable, Sendable {
    public let data: Data
    public let filename: String
    public let mimeType: String

    public init(
        data: Data,
        filename: String,
        mimeType: String
    ) {
        self.data = data
        self.filename = filename
        self.mimeType = mimeType
    }
}

/// Determinate Stage 1 upload stream events.
public enum ImageSearchUploadEvent: Equatable, Sendable {
    case progress(Double)
    case completed(URL)
}

/// Typed errors classified during Stage 1 upload and `ulhost` resolution.
public enum ImageSearchError: Error, Equatable, Hashable, Sendable {
    case rateLimited
    case refusedFile
    case exactFileRefused
    case networkFailed
    case loginRequired
    case ipBanned(BanInterval)
    case cloudflareChallengeFailed
}

/// Stage 2 image search result source passed to `SearchReducer`.
public struct ImageSearchSource: Equatable, Hashable, Sendable {
    public let resultURL: URL
    public let options: ImageSearchOptions

    public init(
        resultURL: URL,
        options: ImageSearchOptions = .init()
    ) {
        self.resultURL = resultURL
        self.options = options
    }
}

/// Distinguishes keyword searches from reverse image searches in `SearchReducer`.
@CasePathable
public enum SearchSource: Equatable, Hashable, Sendable {
    case keyword(String)
    case image(ImageSearchSource)
}

extension GalleryHost {
    /// Default per-host `image_lookup.php` endpoint verified against live site markup.
    public var defaultImageLookupURL: URL {
        switch self {
        case .ehentai:
            Defaults.URL.imageLookupEhentai
        case .exhentai:
            Defaults.URL.imageLookupExhentai
        }
    }
}
