public import AppModels
import AppTools
public import Foundation
import Kanna
import ParserFeature

// MARK: Fetch ListItems
public struct SearchGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        keyword: String,
        filter: Filter,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.keyword = keyword
        self.filter = filter
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let keyword: String
    public let filter: Filter
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let request = URLRequest(url: URLUtil.searchList(host: host, keyword: keyword, filter: filter))
        let (data, _) = try await fetch(request, in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct MoreSearchGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        keyword: String,
        filter: Filter,
        cursor: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.keyword = keyword
        self.filter = filter
        self.cursor = cursor
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let keyword: String
    public let filter: Filter
    /// The `next` value of the previous page's Next link (`PageNumber.nextCursor`).
    public let cursor: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let url = URLUtil.moreSearchList(host: host, keyword: keyword, filter: filter, cursor: cursor)
        let (data, _) = try await fetch(URLRequest(url: url), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct DateSeekGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        url: URL,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.url = url
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let url: URL
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let (data, _) = try await fetch(URLRequest(url: url), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct FrontPageGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        filter: Filter,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.filter = filter
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let filter: Filter
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let request = URLRequest(url: URLUtil.frontPageList(host: host, filter: filter))
        let (data, _) = try await fetch(request, in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct MoreFrontPageGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        filter: Filter,
        cursor: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.filter = filter
        self.cursor = cursor
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let filter: Filter
    /// The `next` value of the previous page's Next link (`PageNumber.nextCursor`).
    public let cursor: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let url = URLUtil.moreFrontPageList(host: host, filter: filter, cursor: cursor)
        let (data, _) = try await fetch(URLRequest(url: url), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct PopularGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        filter: Filter,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.filter = filter
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let filter: Filter
    public let urlSession: URLSession

    public func response() async throws(AppError) -> [Gallery] {
        let request = URLRequest(url: URLUtil.popularList(host: host, filter: filter))
        let (data, _) = try await fetch(request, in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return galleries
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct WatchedGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        filter: Filter,
        keyword: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.filter = filter
        self.keyword = keyword
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let filter: Filter
    public let keyword: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let request = URLRequest(url: URLUtil.watchedList(host: host, filter: filter, keyword: keyword))
        let (data, _) = try await fetch(request, in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct MoreWatchedGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        filter: Filter,
        cursor: String,
        keyword: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.filter = filter
        self.cursor = cursor
        self.keyword = keyword
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let filter: Filter
    /// The `next` value of the previous page's Next link (`PageNumber.nextCursor`).
    public let cursor: String
    public let keyword: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let url = URLUtil.moreWatchedList(
            host: host,
            filter: filter,
            cursor: cursor,
            keyword: keyword
        )
        let (data, _) = try await fetch(URLRequest(url: url), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct FavoritesGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        favIndex: Int,
        keyword: String,
        sortOrder: FavoritesSortOrder? = nil,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.favIndex = favIndex
        self.keyword = keyword
        self.sortOrder = sortOrder
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let favIndex: Int
    public let keyword: String
    public var sortOrder: FavoritesSortOrder?
    public let urlSession: URLSession

    public func response() async throws(AppError) -> FavoritesGalleriesResult {
        let url = URLUtil.favoritesList(
            host: host,
            favIndex: favIndex,
            keyword: keyword,
            sortOrder: sortOrder
        )
        let (data, _) = try await fetch(URLRequest(url: url), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                FavoritesGalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    sortOrder: Parser.parseFavoritesSortOrder(doc: $0),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct MoreFavoritesGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        favIndex: Int,
        cursor: String,
        keyword: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.favIndex = favIndex
        self.cursor = cursor
        self.keyword = keyword
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let favIndex: Int
    /// The `next` value of the previous page's Next link, `gid-timestamp` (`PageNumber.nextCursor`).
    public let cursor: String
    public let keyword: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> FavoritesGalleriesResult {
        let url = URLUtil.moreFavoritesList(
            host: host,
            favIndex: favIndex,
            cursor: cursor,
            keyword: keyword
        )
        let (data, _) = try await fetch(URLRequest(url: url), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                FavoritesGalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    sortOrder: Parser.parseFavoritesSortOrder(doc: $0),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct ToplistsGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        catIndex: Int,
        pageNum: Int? = nil,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.catIndex = catIndex
        self.pageNum = pageNum
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let catIndex: Int
    public var pageNum: Int?
    public let urlSession: URLSession

    public func response() async throws(AppError) -> (pageNumber: PageNumber, galleries: [Gallery]) {
        let url = URLUtil.toplistsList(catIndex: catIndex, pageNum: pageNum)
        let (data, response) = try await fetch(URLRequest(url: url), in: urlSession)
        try requireSuccessStatus(response, listPage: data)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                (Parser.parsePageNum(doc: $0), toplistGalleries(galleries, openingOn: host))
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct MoreToplistsGalleriesRequest: Request {
    public init(
        host: GalleryHost,
        catIndex: Int,
        pageNum: Int,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.catIndex = catIndex
        self.pageNum = pageNum
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let catIndex: Int
    public let pageNum: Int
    public let urlSession: URLSession

    public func response() async throws(AppError) -> (pageNumber: PageNumber, galleries: [Gallery]) {
        let url = URLUtil.moreToplistsList(catIndex: catIndex, pageNum: pageNum)
        let (data, response) = try await fetch(URLRequest(url: url), in: urlSession)
        try requireSuccessStatus(response, listPage: data)
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: urlSession)
            return try parseResponse(doc: document) {
                (Parser.parsePageNum(doc: $0), toplistGalleries(galleries, openingOn: host))
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

extension Request {
    /// A toplist is E-Hentai's page, so its rows link E-Hentai. They open on the site the user browses, like
    /// every other list's.
    fileprivate func toplistGalleries(_ galleries: [Gallery], openingOn host: GalleryHost) -> [Gallery] {
        galleries.map { gallery in
            var result = gallery
            result.galleryURL = gallery.galleryURL?.replaceHost(to: host.url.host(percentEncoded: false))
            return result
        }
    }
}
