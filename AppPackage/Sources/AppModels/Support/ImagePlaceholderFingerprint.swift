import CryptoKit
public import Foundation

/// A known E-H asset placeholder that decodes as a valid image but is *not* page
/// content: the ExHentai "kokomade" login wall and the H@H `509` bandwidth notice.
///
/// Both the download pipeline and the reader's owned fetch must reject these
/// identically — a placeholder that slips through poisons the shared image cache
/// for its full expiry window and can be displayed or exported as if it were the
/// real page. Centralising the fingerprints keeps the two paths in lockstep.
public enum ImagePlaceholderFingerprint: Sendable {
    case loginRequired
    case imageLimitReached

    public var error: AppError {
        switch self {
        case .loginRequired: .loginRequired
        case .imageLimitReached: .imageLimitReached
        }
    }

    package struct TestingEntry: Sendable {
        package let byteCount: Int
        package let sha1: String
        package let fingerprint: ImagePlaceholderFingerprint

        package init(byteCount: Int, sha1: String, fingerprint: ImagePlaceholderFingerprint) {
            self.byteCount = byteCount
            self.sha1 = sha1
            self.fingerprint = fingerprint
        }
    }

    @TaskLocal
    package static var testingEntries = [TestingEntry]()

    public static let loginRequiredByteCount = 144_844
    public static let loginRequiredSHA1 = "e48ed350e902a51581246d2a764fa7827e8e6988"
    public static let imageLimitReachedByteCount = 28_658
    public static let imageLimitReachedSHA1 = "f54b887b017694dc25eb1a1404f71981885f8ed9"
    public static let imageLimitReachedSmallByteCount = 1_009
    public static let imageLimitReachedSmallSHA1 = "6a0379fb64e30cc810f1ef368f586d714beddb04"

    public static let imageLimitReachedByteCounts: Set<Int> = [
        imageLimitReachedByteCount,
        imageLimitReachedSmallByteCount
    ]
    public static let candidateByteCounts: Set<Int> = [
        loginRequiredByteCount,
        imageLimitReachedByteCount,
        imageLimitReachedSmallByteCount
    ]
    public static let imageLimitReachedURLSuffixes = [
        "exhentai.org/img/509.gif",
        "ehgt.org/g/509.gif",
        "exhentai.org/img/509s.gif",
        "ehgt.org/g/509s.gif"
    ]

    public static func matchesCandidateByteCount(_ byteCount: Int) -> Bool {
        candidateByteCounts.contains(byteCount)
    }

    public static func matchesImageLimitByteCount(_ byteCount: Int) -> Bool {
        imageLimitReachedByteCounts.contains(byteCount)
    }

    public static func isImageLimitReachedURL(_ url: URL) -> Bool {
        if let host = url.host(percentEncoded: false)?.lowercased() {
            let path = url.path(percentEncoded: false).lowercased()
            return matchesHostAndPath("\(host)\(path)")
        }
        return isImageLimitReachedURLString(url.absoluteString)
    }

    public static func isImageLimitReachedURLString(_ rawValue: String) -> Bool {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let withoutQueryOrFragment: String
        if let cutoff = trimmed.firstIndex(where: { $0 == "?" || $0 == "#" }) {
            withoutQueryOrFragment = String(trimmed[..<cutoff])
        } else {
            withoutQueryOrFragment = trimmed
        }
        if let url = URL(string: withoutQueryOrFragment),
           let host = url.host(percentEncoded: false)?.lowercased() {
            let path = url.path(percentEncoded: false).lowercased()
            return matchesHostAndPath("\(host)\(path)")
        }
        let normalized = withoutQueryOrFragment.lowercased()
        return imageLimitReachedURLSuffixes.contains { suffix in
            normalized == suffix
                || normalized.hasSuffix("/\(suffix)")
                || normalized.hasSuffix(".\(suffix)")
        }
    }

    private static func matchesHostAndPath(_ hostAndPath: String) -> Bool {
        imageLimitReachedURLSuffixes.contains { suffix in
            hostAndPath == suffix || hostAndPath.hasSuffix(".\(suffix)")
        }
    }

    /// Returns the matching placeholder when `data` is byte-for-byte one of the
    /// known fixtures (exact length plus SHA-1), otherwise `nil`. The length gate
    /// makes the common, non-placeholder case cost one comparison.
    public static func match(_ data: Data) -> Self? {
        if matches(data, byteCount: loginRequiredByteCount, sha1: loginRequiredSHA1) {
            return .loginRequired
        }
        if matches(data, byteCount: imageLimitReachedByteCount, sha1: imageLimitReachedSHA1) {
            return .imageLimitReached
        }
        if matches(data, byteCount: imageLimitReachedSmallByteCount, sha1: imageLimitReachedSmallSHA1) {
            return .imageLimitReached
        }
        for entry in testingEntries where matches(data, byteCount: entry.byteCount, sha1: entry.sha1) {
            return entry.fingerprint
        }
        return nil
    }

    private static func matches(_ data: Data, byteCount: Int, sha1: String) -> Bool {
        guard data.count == byteCount else { return false }
        return sha1Hex(for: data) == sha1
    }

    public static func sha1Hex(for data: Data) -> String {
        Insecure.SHA1.hash(data: data)
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
