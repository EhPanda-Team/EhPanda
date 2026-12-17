import AppTools
public import Foundation
public import SwiftUI

public struct GalleryState: Codable, Sendable {
    public static let empty = GalleryState(gid: "")
    public static let preview = GalleryState(gid: "")

    public let gid: String
    public var tags = [GalleryTag]()
    public var previewURLs = [Int: URL]()
    public var previewConfig: PreviewConfig?
    public var comments = [GalleryComment]()
    public var imageURLs = [Int: URL]()
    public var originalImageURLs = [Int: URL]()
    public var thumbnailURLs = [Int: URL]()

    public init(
        gid: String,
        tags: [GalleryTag] = [GalleryTag](),
        previewURLs: [Int: URL] = [Int: URL](),
        previewConfig: PreviewConfig? = nil,
        comments: [GalleryComment] = [GalleryComment](),
        imageURLs: [Int: URL] = [Int: URL](),
        originalImageURLs: [Int: URL] = [Int: URL](),
        thumbnailURLs: [Int: URL] = [Int: URL]()
    ) {
        self.gid = gid
        self.tags = tags
        self.previewURLs = previewURLs
        self.previewConfig = previewConfig
        self.comments = comments
        self.imageURLs = imageURLs
        self.originalImageURLs = originalImageURLs
        self.thumbnailURLs = thumbnailURLs
    }
}
extension GalleryState: CustomStringConvertible {
    public var description: String {
        let params = String(
            describing: [
                "gid": gid,
                "tagsCount": tags.count,
                "previewURLsCount": previewURLs.count,
                "previewConfig": String(describing: previewConfig),
                "commentsCount": comments.count,
                "imageURLsCount": imageURLs.count,
                "originalImageURLsCount": originalImageURLs.count,
                "thumbnailURLsCount": thumbnailURLs.count
            ]
            as [String: Any]
        )
        return "GalleryState(\(params))"
    }
}

public struct GalleryTag: Codable, Equatable, Hashable, Identifiable, Sendable {
    public init(
        rawNamespace: String,
        contents: [Content]
    ) {
        self.rawNamespace = rawNamespace
        self.contents = contents
    }
    /// The site exposes weighted-vote tiers, not the exact vote total or voter count.
    public enum VoteStrength: String, Codable, Sendable {
        case weak
        case active
        case strong
    }

    public struct Content: Codable, Equatable, Hashable, Identifiable, Sendable {
        public init(
            rawNamespace: String,
            text: String,
            isVotedUp: Bool,
            isVotedDown: Bool,
            backgroundColor: Color? = nil,
            voteStrength: VoteStrength? = nil
        ) {
            self.rawNamespace = rawNamespace
            self.text = text
            self.isVotedUp = isVotedUp
            self.isVotedDown = isVotedDown
            self.backgroundColor = backgroundColor
            self.voteStrength = voteStrength
        }
        public var id: String { rawNamespace + text }
        public var firstLetterCapitalizedText: String {
            text.firstLetterCapitalized
        }
        public func voteKeyword(tag: GalleryTag) -> String {
            let namespace = tag.namespace?.abbreviation ?? tag.namespace?.rawValue ?? tag.rawNamespace.lowercased()
            return tag.namespace == .temp ? text : [namespace, text].joined(separator: ":")
        }
        public func serachKeyword(tag: GalleryTag) -> String {
            GalleryTag.searchKeyword(rawNamespace: tag.rawNamespace, text: text)
        }
        /// The full `namespace:name` string (bare `name` for temporary or empty namespaces) for copying (D-02).
        public var originalName: String {
            GalleryTag.originalName(rawNamespace: rawNamespace, text: text)
        }

        public let rawNamespace: String
        public let text: String
        public let isVotedUp: Bool
        public let isVotedDown: Bool
        /// The tag's colour on a list page, which stands in for its My Tags colour until the cache has loaded.
        public let backgroundColor: Color?
        /// Nil preserves old cached records without inventing a vote strength.
        public let voteStrength: VoteStrength?
    }

    public var id: String { rawNamespace }
    public var namespace: TagNamespace? {
        .init(rawValue: rawNamespace)
    }

    /// The search a tap on a tag in Detail makes: `namespace:tag$`, the namespace abbreviated where the site has an
    /// abbreviation, the tag quoted when it holds a space, and a temp tag without its namespace. My Tags' Show
    /// Galleries makes the same search (J-1 of quick 261126-wzj).
    public static func searchKeyword(rawNamespace: String, text: String) -> String {
        let tagNamespace = TagNamespace(rawValue: rawNamespace)
        let keyword = text.contains(" ") ? "\"\(text)$\"" : "\(text)$"
        let namespace = tagNamespace?.abbreviation ?? tagNamespace?.rawValue ?? rawNamespace.lowercased()
        return tagNamespace == .temp ? keyword : [namespace, keyword].joined(separator: ":")
    }

    /// Returns `namespace:name` for standard namespaces and bare `name` for temporary or empty namespaces (D-02).
    public static func originalName(rawNamespace: String, text: String) -> String {
        let tagNamespace = TagNamespace(rawValue: rawNamespace)
        return (tagNamespace == .temp || rawNamespace.isEmpty) ? text : "\(rawNamespace):\(text)"
    }

    public let rawNamespace: String
    public let contents: [Content]
}

public enum PreviewConfig: Codable, Equatable, Sendable {
    case normal(rows: Int)
    case large(rows: Int)
}

extension PreviewConfig {
    public var batchSize: Int {
        switch self {
        case .normal(let rows):
            return 10 * rows
        case .large(let rows):
            return 5 * rows
        }
    }

    public func pageNumber(index: Int) -> Int {
        max(index - 1, 0) / batchSize
    }
    public func batchRange(index: Int) -> ClosedRange<Int> {
        let lowerBound = pageNumber(index: index) * batchSize + 1
        let upperBound = lowerBound + batchSize - 1
        return lowerBound...upperBound
    }
}
