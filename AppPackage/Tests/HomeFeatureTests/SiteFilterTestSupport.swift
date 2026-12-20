import AppModels
import ComposableArchitecture
import Foundation
import GalleryClient
import NetworkingFeature
import Sharing
import Testing

enum SiteFilterFixture {
    static func gallery(
        _ title: String,
        uploader: String = "uploader",
        tags: [GalleryTag] = [],
        metadataTags: [GalleryTag]? = nil,
        rating: Float = 4,
        pageCount: Int = 20
    ) -> Gallery {
        Gallery(
            gid: UUID().uuidString, token: "", title: title, rating: rating, tags: tags,
            metadataTags: metadataTags, category: .doujinshi, uploader: uploader, pageCount: pageCount,
            postedDate: .distantPast, coverURL: nil, galleryURL: nil
        )
    }

    static func galleries(_ prefix: String, count: Int) -> [Gallery] {
        (0..<count).map({ gallery("\(prefix) \($0)") })
    }

    static func tag(_ namespace: String, _ text: String) -> GalleryTag {
        GalleryTag(
            rawNamespace: namespace,
            contents: [.init(rawNamespace: namespace, text: text, isVotedUp: false, isVotedDown: false)]
        )
    }

    static func rule(_ kind: SiteFilterRuleKind, _ value: String) throws -> SiteFilterRule {
        try #require(SiteFilterRule(kind: kind, value: value))
    }

    static func store(_ rules: [SiteFilterRule]) {
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
    }

    static func storeMyTags(hiding names: [String]) {
        let tags = names.enumerated().map { index, name in
            MyTag(id: index + 1, name: name, isWatched: false, isHidden: true, color: nil, weight: 10)
        }
        @Shared(.user) var user
        $user.withLock({ $0.myTags = MyTags(tagSets: [
            MyTagSet(id: 1, name: "Set", isEnabled: true, color: nil, tags: tags)
        ]) })
    }

    static func page(_ galleries: [Gallery], next cursor: String?) -> GalleriesResult {
        GalleriesResult(pageNumber: PageNumber(nextCursor: cursor), galleries: galleries)
    }

    static func hiddenChain(
        from first: Int, through last: Int, then final: GalleriesResult
    ) -> [String: GalleriesResult] {
        var pages = [String: GalleriesResult]()
        for index in first..<last {
            pages[String(index)] = page([gallery("hidden \(index)")], next: String(index + 1))
        }
        pages[String(last)] = final
        return pages
    }
}

extension GalleryClient {
    static func cursorPages(
        _ pages: [String: GalleriesResult], recordingInto requested: LockIsolated<[String]>
    ) -> Self {
        var client = Self.unimplemented
        let answer: @Sendable (String) throws(AppError) -> GalleriesResult = { cursor in
            requested.withValue({ $0.append(cursor) })
            guard let page = pages[cursor] else { throw AppError.notFound }
            return page
        }
        client.fetchMoreFrontPageGalleries = { _, _, cursor throws(AppError) in try answer(cursor) }
        client.fetchMoreWatchedGalleries = { _, _, cursor, _ throws(AppError) in try answer(cursor) }
        client.fetchMoreSearchGalleries = { _, _, _, cursor throws(AppError) in try answer(cursor) }
        return client
    }
}
