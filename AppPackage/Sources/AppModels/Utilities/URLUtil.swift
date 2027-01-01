import AppTools
public import Foundation

public struct URLUtil {
    // Fetch
    public static func searchList(host: GalleryHost, keyword: String, filter: Filter) -> URL {
        host.url.appending(queryItems: [.fSearch: keyword]).applyingFilter(filter)
    }

    public static func moreSearchList(
        host: GalleryHost,
        keyword: String,
        filter: Filter,
        cursor: String
    ) -> URL {
        host.url.appending(queryItems: [.fSearch: keyword, .next: cursor]).applyingFilter(filter)
    }

    /// Appends `next=<cursor>` to an image-search result URL, replacing any stale `next` parameter
    /// while preserving `f_shash` and all other query items verbatim.
    public static func moreImageSearchList(baseURL: URL, cursor: String) -> URL {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            return baseURL.appending(queryItems: [.next: cursor])
        }
        var queryItems = (components.queryItems ?? []).filter {
            $0.name != Defaults.URL.Component.Key.next.rawValue
        }
        queryItems.append(URLQueryItem(name: Defaults.URL.Component.Key.next.rawValue, value: cursor))
        components.queryItems = queryItems
        return components.url ?? baseURL.appending(queryItems: [.next: cursor])
    }

    public static func frontPageList(host: GalleryHost, filter: Filter) -> URL {
        host.url.applyingFilter(filter)
    }

    public static func moreFrontPageList(
        host: GalleryHost,
        filter: Filter,
        cursor: String
    ) -> URL {
        host.url.appending(queryItems: [.next: cursor]).applyingFilter(filter)
    }

    public static func popularList(host: GalleryHost, filter: Filter) -> URL {
        Defaults.URL.popular(host: host).applyingFilter(filter)
    }

    public static func watchedList(
        host: GalleryHost,
        filter: Filter,
        keyword: String = ""
    ) -> URL {
        var url = Defaults.URL.watched(host: host)
        if !keyword.isEmpty {
            url.append(queryItems: [.fSearch: keyword])
        }
        return url.applyingFilter(filter)
    }

    public static func moreWatchedList(
        host: GalleryHost,
        filter: Filter,
        cursor: String,
        keyword: String = ""
    ) -> URL {
        var url = Defaults.URL.watched(host: host).appending(queryItems: [.next: cursor])
        if !keyword.isEmpty {
            url.append(queryItems: [.fSearch: keyword])
        }
        return url.applyingFilter(filter)
    }

    public static func favoritesList(
        host: GalleryHost,
        favIndex: Int,
        keyword: String = "",
        sortOrder: FavoritesSortOrder? = nil
    ) -> URL {
        var url = Defaults.URL.favorites(host: host)
        if favIndex != -1 {
            url.append(queryItems: [.favcat: String(favIndex)])
        } else {
            url.append(queryItems: [.favcat: .all])
        }
        if !keyword.isEmpty {
            url.append(queryItems: [.fSearch: keyword])
            url.append(queryItems: [.sn: .filterOn, .st: .filterOn, .sf: .filterOn])
        }
        if let sortOrder = sortOrder {
            url.append(queryItems: [
                .inlineSet: sortOrder == .favoritedTime
                    ? .sortOrderByFavoritedTime : .sortOrderByUpdateTime
            ])
        }
        return url
    }

    public static func moreFavoritesList(
        host: GalleryHost,
        favIndex: Int,
        cursor: String,
        keyword: String = ""
    ) -> URL {
        var url = Defaults.URL.favorites(host: host).appending(queryItems: [.next: cursor])
        if favIndex != -1 {
            url.append(queryItems: [.favcat: String(favIndex)])
        } else {
            url.append(queryItems: [.favcat: .all])
        }
        if !keyword.isEmpty {
            url.append(queryItems: [.fSearch: keyword])
            url.append(queryItems: [.sn: .filterOn, .st: .filterOn, .sf: .filterOn])
        }
        return url
    }

    /// Toplists are E-Hentai's page whichever site the user browses (ExHentai answers `toplist.php` with 404),
    /// so no caller names a host.
    public static func toplistsList(catIndex: Int, pageNum: Int? = nil) -> URL {
        var url = Defaults.URL.toplist.appending(queryItems: [.topcat: String(catIndex)])
        if let pageNum = pageNum {
            url.append(queryItems: [.letterP: String(pageNum)])
        }
        return url
    }

    public static func moreToplistsList(catIndex: Int, pageNum: Int) -> URL {
        Defaults.URL.toplist
            .appending(queryItems: [.topcat: String(catIndex), .letterP: String(pageNum)])
    }

    public static func galleryDetail(url: URL) -> URL {
        url.appending(queryItems: [.showComments: .one])
    }

    public static func galleryTorrents(
        host: GalleryHost,
        gid: String,
        token: String
    ) -> URL {
        Defaults.URL.galleryTorrents(host: host).appending(queryItems: [.gid: gid, .token: token])
    }

    // Account Associated Operations
    public static func addFavorite(
        host: GalleryHost,
        gid: String,
        token: String
    ) -> URL {
        Defaults.URL.galleryPopups(host: host)
            .appending(queryItems: [.gid: gid, .token: token])
            .appending(queryItems: [.act: .addFavAct])
    }

    public static func userInfo(uid: String) -> URL {
        Defaults.URL.forum.appending(queryItems: [.showUser: uid])
    }

    // Misc
    /// Returns the active host's `/tag/` URL matching live gallery page `href` encoding (D-04).
    public static func tagPage(host: GalleryHost, rawNamespace: String, text: String) -> URL {
        let encoded = rawNamespace.isEmpty
            ? phpURLEncoded(text)
            : "\(phpURLEncoded(rawNamespace)):\(phpURLEncoded(text))"
        return URL(string: "\(host.url.absoluteString)tag/\(encoded)")
            ?? host.url.appending(path: "tag")
    }

    private static func phpURLEncoded(_ value: String) -> String {
        var result = ""
        result.reserveCapacity(value.utf8.count)
        for byte in value.utf8 {
            switch byte {
            case 0x30...0x39, 0x41...0x5A, 0x61...0x7A, 0x2D, 0x2E, 0x5F:
                result.append(Character(UnicodeScalar(byte)))
            case 0x20:
                result.append("+")
            default:
                let hex = String(byte, radix: 16, uppercase: true)
                result.append(byte < 0x10 ? "%0\(hex)" : "%\(hex)")
            }
        }
        return result
    }

    public static func detailPage(url: URL, pageNum: Int) -> URL {
        url.appending(queryItems: [.letterP: String(pageNum)])
    }

    public static func combinedPreviewURL(plainURL: URL, width: String, height: String, offset: String) -> URL {
        plainURL
            .appending(queryItems: [.ehpandaWidth: width])
            .appending(queryItems: [.ehpandaHeight: height])
            .appending(queryItems: [.ehpandaOffset: offset])
    }

    // GitHub
    public static func githubAPI(repoName: String) -> URL {
        Defaults.URL.githubAPI.appending(path: "\(repoName)/releases/latest")
    }

    /// The repository's contributors, all time, in GitHub's order (most contributions first).
    ///
    /// 100 is GitHub's largest page, and one page holds every contributor today (17), so the About page's
    /// exclusions always leave five without paging.
    public static func githubContributors(repoName: String) -> URL {
        Defaults.URL.githubAPI
            .appending(path: "\(repoName)/contributors")
            .appending(queryItems: [.perPage: "100"])
    }
}

// MARK: Combining (Filter)
private extension URL {
    func applyingFilter(_ filter: Filter) -> URL {
        var queryItems1 = [Defaults.URL.Component.Key: String]()
        var queryItems2 = [Defaults.URL.Component.Key: Defaults.URL.Component.Value]()

        applyingCategoryFilter(filter, queryItems1: &queryItems1)

        if !filter.advanced { return appending(queryItems: queryItems1).appending(queryItems: queryItems2) }
        queryItems2[.advSearch] = .one

        applyingBasicAdvancedFilter(filter, queryItems2: &queryItems2)
        applyingMinRatingFilter(filter, queryItems1: &queryItems1)
        applyingPageRangeFilter(filter, queryItems1: &queryItems1)
        applyingDisableFilter(filter, queryItems2: &queryItems2)

        return appending(queryItems: queryItems1).appending(queryItems: queryItems2)
    }

    func applyingCategoryFilter(
        _ filter: Filter,
        queryItems1: inout [Defaults.URL.Component.Key: String]
    ) {
        var categoryValue = 0
        categoryValue += filter.doujinshi ? AppModels.Category.doujinshi.filterValue : 0
        categoryValue += filter.manga ? AppModels.Category.manga.filterValue : 0
        categoryValue += filter.artistCG ? AppModels.Category.artistCG.filterValue : 0
        categoryValue += filter.gameCG ? AppModels.Category.gameCG.filterValue : 0
        categoryValue += filter.western ? AppModels.Category.western.filterValue : 0
        categoryValue += filter.nonH ? AppModels.Category.nonH.filterValue : 0
        categoryValue += filter.imageSet ? AppModels.Category.imageSet.filterValue : 0
        categoryValue += filter.cosplay ? AppModels.Category.cosplay.filterValue : 0
        categoryValue += filter.asianPorn ? AppModels.Category.asianPorn.filterValue : 0
        categoryValue += filter.misc ? AppModels.Category.misc.filterValue : 0
        if ![0, 1023].contains(categoryValue) {
            queryItems1[.fCats] = String(categoryValue)
        }
    }

    func applyingBasicAdvancedFilter(
        _ filter: Filter,
        queryItems2: inout [Defaults.URL.Component.Key: Defaults.URL.Component.Value]
    ) {
        if filter.onlyWithTorrents { queryItems2[.fSto] = .filterOn }
        if filter.expungedGalleries { queryItems2[.fSh] = .filterOn }
    }

    func applyingMinRatingFilter(
        _ filter: Filter,
        queryItems1: inout [Defaults.URL.Component.Key: String]
    ) {
        if filter.minRatingActivated, [2, 3, 4, 5].contains(filter.minRating) {
            queryItems1[.fSrdd] = String(filter.minRating)
        }
    }

    func applyingPageRangeFilter(
        _ filter: Filter,
        queryItems1: inout [Defaults.URL.Component.Key: String]
    ) {
        guard filter.pageRangeActivated else { return }
        let minPages = Int(filter.pageLowerBound)
        let maxPages = Int(filter.pageUpperBound)
        if let minPages, let maxPages {
            guard minPages > 0, maxPages > 0, minPages <= maxPages else { return }
            queryItems1[.fSpf] = String(minPages)
            queryItems1[.fSpt] = String(maxPages)
        } else if let minPages, minPages > 0 {
            queryItems1[.fSpf] = String(minPages)
        } else if let maxPages, maxPages > 0 {
            queryItems1[.fSpt] = String(maxPages)
        }
    }

    func applyingDisableFilter(
        _ filter: Filter,
        queryItems2: inout [Defaults.URL.Component.Key: Defaults.URL.Component.Value]
    ) {
        if filter.disableLanguage { queryItems2[.fSfl] = .filterOn }
        if filter.disableUploader { queryItems2[.fSfu] = .filterOn }
        if filter.disableTags { queryItems2[.fSft] = .filterOn }
    }
}
