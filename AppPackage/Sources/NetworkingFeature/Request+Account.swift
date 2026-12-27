public import AppModels
import AppTools
public import Foundation
import Kanna
import OSLogExt
import ParserFeature

private let logger = Logger(category: .init(describing: LoginRequest.self))

// MARK: Account Ops
public struct LoginRequest: Request {
    public init(
        username: String,
        password: String,
        clearance: CloudflareClearance? = nil,
        urlSession: URLSession = .shared
    ) {
        self.username = username
        self.password = password
        self.clearance = clearance
        self.urlSession = urlSession
    }
    public let username: String
    public let password: String
    /// Proof a Cloudflare wall was solved, present only on a retry after a challenge.
    ///
    /// Nil is the ordinary case and leaves the request byte-identical to the pre-challenge one.
    public let clearance: CloudflareClearance?
    public let urlSession: URLSession

    public func response() async throws(AppError) -> HTTPURLResponse? {
        let params: [String: String] = [
            "b": "d",
            "bt": "1-1",
            "CookieDate": "1",
            "UserName": username,
            "PassWord": password,
            "ipb_login_submit": "Login!"
        ]

        // A previous sign-in response cannot authenticate a new attempt. Always contact the forum.
        var request = URLRequest(url: Defaults.URL.login, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = "POST"
        request.httpBody = params.dictString().data(using: .utf8)
        request.setURLEncodedContentType()
        // The shared jar is taken out of this POST's loop on both paths. Nothing the request needs is
        // lost: login credentials arrive on the *response* as Set-Cookie (consumed downstream by
        // `setCredentials`), never as cookies sent, and the returned `HTTPURLResponse` carries them
        // regardless of this flag. What it buys is that URLSession no longer files a *rejection*
        // page's Set-Cookie tombstones on their way past — which would otherwise clobber a working
        // session the moment a re-login was mistyped, on the one path that still allowed it.
        request.httpShouldHandleCookies = false
        if let clearance {
            // The clearance must also be the authoritative outbound cookie, so it is written as the
            // header directly rather than left for the jar to inject or overwrite. Suppressing the
            // jar keeps the clearance out of `HTTPCookieStorage.shared` too, which is the point.
            request.setValue("cf_clearance=" + clearance.cookieValue, forHTTPHeaderField: "Cookie")
            // Cloudflare binds the clearance to the exact User-Agent that earned it, so the solving
            // web view's UA is replayed verbatim — on this retried login POST only, never on the
            // app's general traffic.
            request.setValue(clearance.userAgent, forHTTPHeaderField: "User-Agent")
        }

        // One attempt only. A POST the forum received but whose response was lost on the way back is
        // indistinguishable here from one it never saw, and replaying it spends another of the
        // account's login attempts — the same budget whose exhaustion this request now parses and
        // reports. A single lost response costs the user one retry; four cost them the lockout.
        let (data, response) = try await fetch(request, in: urlSession, attempts: 1)
        let httpResponse = response as? HTTPURLResponse
        // A challenged response is Cloudflare's interstitial, not a forum page. Leave it exactly as
        // it arrived for the caller's classifier rather than trying to read a login outcome out of it.
        guard !isCloudflareChallenge(httpResponse) else { return httpResponse }
        guard let content = String(data: data, encoding: .utf8) else { return httpResponse }
        // The body was previously discarded, which left every rejection indistinguishable: a wrong
        // password, a lockout after repeated failures and a missing field are all 200s that set no
        // auth cookie, so the caller saw one undifferentiated "not logged in". Reading the page is
        // the only way to tell them apart — and throwing here also stops the failure page's
        // Set-Cookie tombstones from reaching the jar, since `setCredentials` is now the only thing
        // that files anything from this exchange and it runs on success alone.
        let siteError = Parser.parseResponseError(content: content)
        // The successful forum response also links to `bounce_login.php` to finish sign-in.
        // That site-wide marker alone cannot classify this POST. Preserve explicit errors below,
        // then require fresh authentication cookies before accepting a page carrying the marker.
        if let siteError, siteError != .loginRequired {
            // A genuine site condition — an image limit, a ban — keeps its own case and its tailored
            // recovery suggestion rather than collapsing into a login refusal.
            logger.warning("Login blocked by a site error: \(String(describing: siteError), privacy: .public)")
            throw siteError
        }
        // A returned CAPTCHA form can omit the forum's error box entirely. Detect the gate
        // independently, before the generic refusal fallback discards this actionable reason.
        if Parser.loginFormRequiresCaptcha(content: content) {
            throw AppError.loginCaptchaRequired
        }
        if let message = Parser.parseLoginErrorMessage(content: content) {
            logger.warning("Login rejected by the forum: \(message, privacy: .public)")
            // The message is carried rather than logged and dropped. It is the only part of the
            // response that separates a wrong password from a missing field from the attempt
            // lockout, and dropping it is what made every refusal arrive on screen as "unknown".
            throw AppError.loginRejected(message)
        }
        if siteError == .loginRequired {
            let headers = httpResponse?.allHeaderFields as? [String: String] ?? [:]
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: headers, for: Defaults.URL.login)
            let credentialNames = Set(cookies.filter { cookie in
                !cookie.value.isEmpty && (cookie.expiresDate.map({ $0 > Date() }) ?? true)
            }
            .map(\.name))
            guard [Defaults.Cookie.ipbMemberId, Defaults.Cookie.ipbPassHash].allSatisfy(credentialNames.contains) else {
                // A returned login form without credentials remains a refusal. Do not deliver its
                // cookie tombstones to the shared jar, where they could erase an existing session.
                throw AppError.loginRejected(nil)
            }
        }
        return httpResponse
    }
}

public struct IgneousRequest: Request {
    public init(
        urlSession: URLSession = .shared
    ) {
        self.urlSession = urlSession
    }
    public let urlSession: URLSession

    public func response() async throws(AppError) -> HTTPURLResponse {
        let (_, response) = try await fetch(
            URLRequest(url: Defaults.URL.exhentai),
            in: urlSession
        )
        guard let response = response as? HTTPURLResponse else {
            throw AppError.unknown
        }
        return response
    }
}

public struct VerifyEhProfileRequest: Request {
    public init(
        host: GalleryHost,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let urlSession: URLSession

    public func response() async throws(AppError) -> VerifyEhProfileResponse {
        let (data, _) = try await fetch(URLRequest(url: Defaults.URL.uConfig(host: host)), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseProfileIndex)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct EhProfileRequest: Request {
    public init(
        host: GalleryHost,
        action: EhProfileAction? = nil,
        name: String? = nil,
        set: Int? = nil,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.action = action
        self.name = name
        self.set = set
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public var action: EhProfileAction?
    public var name: String?
    public var set: Int?
    public let urlSession: URLSession

    public func response() async throws(AppError) -> EhSetting {
        var fields = [URLQueryItem]()

        if let action {
            fields.append(URLQueryItem(name: "profile_action", value: action.rawValue))
        }
        if let name {
            fields.append(URLQueryItem(name: "profile_name", value: name))
        }
        if let set {
            fields.append(URLQueryItem(name: "profile_set", value: "\(set)"))
        }

        var request = URLRequest(url: Defaults.URL.uConfig(host: host))
        request.httpMethod = "POST"
        request.httpBody = Data(fields.formURLEncodedString().utf8)
        request.setURLEncodedContentType()

        let (data, response) = try await fetch(request, in: urlSession, attempts: 1)
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseEhSetting)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct SiteProfileSnapshotRequest: Request {
    public init(
        host: GalleryHost,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let urlSession: URLSession

    public func response() async throws(AppError) -> SiteProfileSnapshot {
        let (data, response) = try await fetch(
            URLRequest(url: Defaults.URL.uConfig(host: host)),
            in: urlSession
        )
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseSiteProfileSnapshot)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct SubmitSiteProfileFormRequest: Request {
    public init(
        host: GalleryHost,
        fields: [SiteProfileFormField],
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.fields = fields
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let fields: [SiteProfileFormField]
    public let urlSession: URLSession

    public func response() async throws(AppError) -> SiteProfileSnapshot {
        var request = URLRequest(url: Defaults.URL.uConfig(host: host))
        request.httpMethod = "POST"
        request.httpBody = Data(fields.map(\.queryItem).formURLEncodedString().utf8)
        request.setURLEncodedContentType()

        let (data, response) = try await fetch(request, in: urlSession, attempts: 1)
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseSiteProfileSnapshot)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct EhSettingRequest: Request {
    public init(
        host: GalleryHost,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let urlSession: URLSession

    public func response() async throws(AppError) -> EhSetting {
        let (data, _) = try await fetch(URLRequest(url: Defaults.URL.uConfig(host: host)), in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseEhSetting)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct SubmitEhSettingChangesRequest: Request {
    public init(
        host: GalleryHost,
        ehSetting: EhSetting,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.ehSetting = ehSetting
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let ehSetting: EhSetting
    public let urlSession: URLSession

    public func response() async throws(AppError) -> EhSetting {
        let url = Defaults.URL.uConfig(host: host)
        var params: [String: String] = [
            "uh": String(ehSetting.loadThroughHathSetting.rawValue),
            "co": ehSetting.hahRegion.rawValue,
            "xr": String(ehSetting.imageResolution.rawValue),
            "rx": String(Int(ehSetting.imageSizeWidth)),
            "ry": String(Int(ehSetting.imageSizeHeight)),
            "tl": String(ehSetting.galleryName.rawValue),
            "ar": String(ehSetting.archiverBehavior.rawValue),
            "dm": String(ehSetting.displayMode.rawValue),
            "pp": String(ehSetting.searchRangeIndicatorStyle.rawValue),
            "fs": String(ehSetting.favoritesSortOrder.rawValue),
            "ru": ehSetting.ratingsColor,
            "ft": String(Int(ehSetting.tagFilteringThreshold)),
            "wt": String(Int(ehSetting.tagWatchingThreshold)),
            "tf": ehSetting.showFilteredRemovalCount ? "0" : "1",
            "xu": ehSetting.excludedUploaders,
            "rc": String(ehSetting.searchResultCount.rawValue),
            "lt": String(ehSetting.thumbnailLoadTiming.rawValue),
            "tr": String(ehSetting.thumbnailConfigRows.rawValue),
            "tp": String(Int(ehSetting.coverScaleFactor)),
            "vp": String(Int(ehSetting.viewportVirtualWidth)),
            "cs": String(ehSetting.commentsSortOrder.rawValue),
            "sc": String(ehSetting.commentVotesShowTiming.rawValue),
            "tb": String(ehSetting.tagsSortOrder.rawValue),
            "pn": String(ehSetting.galleryPageNumbering.rawValue),
            "apply": "Apply"
        ]

        if ehSetting.enableGalleryThumbnailSelector {
            params["xn_0"] = "on"
        }

        switch ehSetting.thumbnailConfigSize {
        case .auto: params["ts"] = "0"
        case .normal: params["ts"] = "1"
        case .small: params["ts"] = "2"
        default: break
        }

        // These three loops pair a static name/value table against an array parsed out of the
        // remote settings page. `zip` / `prefix` make the pairing bounds-safe: a settings page
        // that yields fewer entries than expected now submits the parameters it does have
        // instead of trapping.
        for (name, isDisabled) in zip(EhSetting.categoryNames, ehSetting.disabledCategories) {
            params["ct_\(name)"] = isDisabled ? "1" : "0"
        }
        for (slot, favoriteName) in ehSetting.favoriteCategories.prefix(10).enumerated() {
            params["favorite_\(slot)"] = favoriteName
        }
        for (languageValue, isExcluded) in zip(EhSetting.languageValues, ehSetting.excludedLanguages)
        where isExcluded {
            params["xl_\(languageValue)"] = "on"
        }

        if let useOriginalImages = ehSetting.useOriginalImages {
            params["oi"] = useOriginalImages ? "1" : "0"
        }
        if let useMultiplePageViewer = ehSetting.useMultiplePageViewer {
            params["qb"] = useMultiplePageViewer ? "1" : "0"
        }
        if let multiplePageViewerStyle = ehSetting.multiplePageViewerStyle {
            params["ms"] = String(multiplePageViewerStyle.rawValue)
        }
        if let multiplePageViewerShowThumbnailPane = ehSetting.multiplePageViewerShowThumbnailPane {
            params["mt"] = multiplePageViewerShowThumbnailPane ? "0" : "1"
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = params.dictString().data(using: .utf8)
        request.setURLEncodedContentType()

        let (data, _) = try await fetch(request, in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseEhSetting)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

private func isPositiveNumericGID(_ gid: String) -> Bool {
    !gid.isEmpty && gid.allSatisfy({ $0.isASCII && $0.isNumber })
}

public enum ModifyFavoritesAction: Equatable, Hashable, Sendable {
    case move(Int)
    case delete

    public var formValue: String {
        switch self {
        case .move(let favIndex):
            "fav\(favIndex)"
        case .delete:
            "delete"
        }
    }

    var isValid: Bool {
        switch self {
        case .move(let favIndex):
            (0...9).contains(favIndex)
        case .delete:
            true
        }
    }
}

public struct ModifyFavoritesRequest: Request {
    public init(
        host: GalleryHost,
        gids: [String],
        action: ModifyFavoritesAction,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.gids = gids
        self.action = action
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let gids: [String]
    public let action: ModifyFavoritesAction
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        guard action.isValid,
              !gids.isEmpty,
              gids.allSatisfy(isPositiveNumericGID)
        else { throw .parseFailed }

        let fields: [URLQueryItem] = [URLQueryItem(name: "ddact", value: action.formValue)]
            + gids.map({ URLQueryItem(name: "modifygids[]", value: $0) })
            + [URLQueryItem(name: "apply", value: "Apply")]

        var request = URLRequest(url: Defaults.URL.favorites(host: host))
        request.httpMethod = "POST"
        request.httpBody = Data(fields.formURLEncodedString().utf8)
        request.setURLEncodedContentType()

        let (data, response) = try await fetch(request, in: urlSession, attempts: 1)
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            try Parser.parseModifyFavoritesResponse(doc: document)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct FavorGalleryRequest: Request {
    public init(
        host: GalleryHost,
        gid: String,
        token: String,
        favIndex: Int,
        note: String = "",
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.gid = gid
        self.token = token
        self.favIndex = favIndex
        self.note = note
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let gid: String
    public let token: String
    public let favIndex: Int
    public let note: String
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        guard (0...9).contains(favIndex),
              isPositiveNumericGID(gid),
              !token.isEmpty
        else { throw .parseFailed }

        let url = URLUtil.addFavorite(host: host, gid: gid, token: token)
        let fields = [
            URLQueryItem(name: "favcat", value: "\(favIndex)"),
            URLQueryItem(name: "favnote", value: note),
            URLQueryItem(name: "apply", value: "Add to Favorites"),
            URLQueryItem(name: "update", value: "1")
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = Data(fields.formURLEncodedString().utf8)
        request.setURLEncodedContentType()

        let (data, response) = try await fetch(request, in: urlSession, attempts: 1)
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            try Parser.parseAddFavoriteResponse(doc: document)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

/// Remains publicly intact until `GalleryReducer` migrates to `FavoritesClient` in Plan 24-02.
public struct UnfavorGalleryRequest: Request {
    public init(
        host: GalleryHost,
        gid: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.gid = gid
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let gid: String
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        try await ModifyFavoritesRequest(
            host: host,
            gids: [gid],
            action: .delete,
            urlSession: urlSession
        )
        .response()
    }
}

public struct SendDownloadCommandRequest: Request {
    public init(
        archiveURL: URL,
        resolution: String,
        urlSession: URLSession = .shared
    ) {
        self.archiveURL = archiveURL
        self.resolution = resolution
        self.urlSession = urlSession
    }
    public let archiveURL: URL
    public let resolution: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> String {
        let params: [String: String] = [
            "hathdl_xres": resolution
        ]

        var request = URLRequest(url: archiveURL)
        request.httpMethod = "POST"
        request.httpBody = params.dictString().data(using: .utf8)
        request.setURLEncodedContentType()

        let (data, _) = try await fetch(request, in: urlSession)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseDownloadCommandResponse)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct RateGalleryRequest: Request {
    public init(
        host: GalleryHost,
        apiuid: Int,
        apikey: String,
        gid: Int,
        token: String,
        rating: Int,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.apiuid = apiuid
        self.apikey = apikey
        self.gid = gid
        self.token = token
        self.rating = rating
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let apiuid: Int
    public let apikey: String
    public let gid: Int
    public let token: String
    public let rating: Int
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        let params: [String: Any] = [
            "method": "rategallery",
            "apiuid": apiuid,
            "apikey": apikey,
            "gid": gid,
            "token": token,
            "rating": rating
        ]

        var request = URLRequest(url: Defaults.URL.api(host: host))
        request.httpMethod = "POST"
        request.httpBody = try encodeJSONObject(params)

        _ = try await fetch(request, in: urlSession)
    }
}

public struct CommentGalleryRequest: Request {
    public init(
        content: String,
        galleryURL: URL,
        urlSession: URLSession = .shared
    ) {
        self.content = content
        self.galleryURL = galleryURL
        self.urlSession = urlSession
    }
    public let content: String
    public let galleryURL: URL
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        // Newlines need no hand-rolled `%0A` here: `dictString()` percent-encodes each value, so a
        // pre-escaped one would come out as `%250A` and the comment would carry the literal text.
        let params: [String: String] = [
            "commenttext_new": content
        ]

        var request = URLRequest(url: galleryURL)
        request.httpMethod = "POST"
        request.httpBody = params.dictString().data(using: .utf8)
        request.setURLEncodedContentType()

        _ = try await fetch(request, in: urlSession)
    }
}

/// Fetches a comment's source for editing, as the site's own Edit link does: `geteditcomment` answers with the edit
/// form, whose text is the comment as its author typed it, BBCode included. The rendered comment has lost that markup,
/// so an edit started from it would save the comment without its formatting.
public struct EditableGalleryCommentRequest: Request {
    public init(
        host: GalleryHost,
        apiuid: Int,
        apikey: String,
        gid: Int,
        token: String,
        commentID: Int,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.apiuid = apiuid
        self.apikey = apikey
        self.gid = gid
        self.token = token
        self.commentID = commentID
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let apiuid: Int
    public let apikey: String
    public let gid: Int
    public let token: String
    public let commentID: Int
    public let urlSession: URLSession

    public func response() async throws(AppError) -> String {
        let params: [String: Any] = [
            "method": "geteditcomment",
            "apiuid": apiuid,
            "apikey": apikey,
            "gid": gid,
            "token": token,
            "comment_id": commentID
        ]

        var request = URLRequest(url: Defaults.URL.api(host: host))
        request.httpMethod = "POST"
        request.httpBody = try encodeJSONObject(params)

        let (data, _) = try await fetch(request, in: urlSession)
        do {
            return try parseResponse(data: data) {
                // A comment that cannot be edited answers `error` instead, such as another member's comment.
                guard let dictionary = try JSONSerialization.jsonObject(with: $0) as? [String: Any],
                      dictionary["error"] == nil,
                      let form = dictionary["editable_comment"] as? String
                else { throw AppError.parseFailed }
                return try Parser.parseEditableComment(html: form)
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct EditGalleryCommentRequest: Request {
    public init(
        commentID: String,
        content: String,
        galleryURL: URL,
        urlSession: URLSession = .shared
    ) {
        self.commentID = commentID
        self.content = content
        self.galleryURL = galleryURL
        self.urlSession = urlSession
    }
    public let commentID: String
    public let content: String
    public let galleryURL: URL
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        // See `CommentGalleryRequest`: `dictString()` owns the escaping, so the content goes in raw.
        let params: [String: String] = [
            "edit_comment": commentID,
            "commenttext_edit": content
        ]

        var request = URLRequest(url: galleryURL)
        request.httpMethod = "POST"
        request.httpBody = params.dictString().data(using: .utf8)
        request.setURLEncodedContentType()

        _ = try await fetch(request, in: urlSession)
    }
}

public struct VoteGalleryCommentRequest: Request {
    public init(
        host: GalleryHost,
        apiuid: Int,
        apikey: String,
        gid: Int,
        token: String,
        commentID: Int,
        commentVote: Int,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.apiuid = apiuid
        self.apikey = apikey
        self.gid = gid
        self.token = token
        self.commentID = commentID
        self.commentVote = commentVote
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let apiuid: Int
    public let apikey: String
    public let gid: Int
    public let token: String
    public let commentID: Int
    public let commentVote: Int
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleryCommentVoteResponse {
        let params: [String: Any] = [
            "method": "votecomment",
            "apiuid": apiuid,
            "apikey": apikey,
            "gid": gid,
            "token": token,
            "comment_id": commentID,
            "comment_vote": commentVote
        ]

        var request = URLRequest(url: Defaults.URL.api(host: host))
        request.httpMethod = "POST"
        request.httpBody = try encodeJSONObject(params)

        let (data, _) = try await fetch(request, in: urlSession)
        do {
            return try parseResponse(data: data) {
                guard let dictionary = try JSONSerialization.jsonObject(with: $0) as? [String: Any],
                      dictionary["error"] == nil,
                      let score = Self.integer(dictionary["comment_score"]),
                      let vote = Self.integer(dictionary["comment_vote"]),
                      (-1...1).contains(vote)
                else { throw AppError.parseFailed }
                return GalleryCommentVoteResponse(
                    commentID: Self.integer(dictionary["comment_id"]) ?? commentID,
                    score: score,
                    vote: vote
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }

    /// The API sends its numbers as JSON numbers, and tolerates them arriving as numeric strings.
    private static func integer(_ value: Any?) -> Int? {
        switch value {
        case let number as Int: number
        case let string as String: Int(string.trimmingCharacters(in: .whitespaces))
        default: nil
        }
    }
}

/// What `comment_vote` answers: the comment's new score and the signed-in user's vote on it afterwards.
public struct GalleryCommentVoteResponse: Equatable, Sendable {
    public init(commentID: Int, score: Int, vote: Int) {
        self.commentID = commentID
        self.score = score
        self.vote = vote
    }
    public let commentID: Int
    /// The comment's new score.
    public let score: Int
    /// The user's vote after the call: `1` up, `-1` down, `0` none (a repeated vote withdraws it).
    public let vote: Int
}

public struct VoteGalleryTagRequest: Request {
    public init(
        host: GalleryHost,
        apiuid: Int,
        apikey: String,
        gid: Int,
        token: String,
        tag: String,
        vote: Int,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.apiuid = apiuid
        self.apikey = apikey
        self.gid = gid
        self.token = token
        self.tag = tag
        self.vote = vote
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let apiuid: Int
    public let apikey: String
    public let gid: Int
    public let token: String
    public let tag: String
    public let vote: Int
    public let urlSession: URLSession

    public func response() async throws(AppError) {
        let params: [String: Any] = [
            "method": "taggallery",
            "apiuid": apiuid,
            "apikey": apikey,
            "gid": gid,
            "token": token,
            "tags": tag,
            "vote": vote
        ]

        var request = URLRequest(url: Defaults.URL.api(host: host))
        request.httpMethod = "POST"
        request.httpBody = try encodeJSONObject(params)

        _ = try await fetch(request, in: urlSession)
    }
}
