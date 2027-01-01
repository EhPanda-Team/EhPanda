public import CoreGraphics
public import Foundation

public struct Defaults: Sendable {
    public struct App: Sendable {
        public static let identifier = "app.ehpanda"
        public static let repoName = "EhPanda-Team/EhPanda"
    }
    public struct ImageSize: Sendable {
        /// Shared width-to-height proportion for gallery covers, including grid tiles.
        public static let coverAspect: CGFloat = 0.707
        public static let rowAspect: CGFloat = coverAspect
        public static let headerAspect: CGFloat = coverAspect
        public static let previewAspect: CGFloat = 8/11
        public static let contentAspect: CGFloat = 7/10
        public static let webtoonMinAspect: CGFloat = 1/4
        public static let webtoonIdealAspect: CGFloat = 2/3

        public static let rowW: CGFloat = rowH * rowAspect
        public static let rowH: CGFloat = 120
        public static let headerW: CGFloat = headerH * headerAspect
        public static let headerH: CGFloat = 150
    }
    public struct Cookie: Sendable {
        public static let yay = "yay"
        public static let null = "null"
        public static let expired = "expired"
        public static let mystery = "mystery"
        public static let ignoreOffensive = "nw"
        public static let selectedProfile = "sp"
        public static let skipServer = "skipserver"

        public static let igneous = "igneous"
        public static let ipbMemberId = "ipb_member_id"
        public static let ipbPassHash = "ipb_pass_hash"
    }
    public struct DateFormat: Sendable {
        public static let greeting = "dd MMMM yyyy"
        public static let publish = "yyyy-MM-dd HH:mm"
        public static let torrent = "yyyy-MM-dd HH:mm"
        public static let comment = "dd MMMM yyyy, HH:mm"
    }
    public struct FilePath: Sendable {
        // User-visible in the Files app (`UIFileSharingEnabled` over `Documents`), hence the
        // capitalized spelling.
        //
        // Deliberately NOT migrated. v2.8.1 shipped a lowercase `logs` directory here, so an install
        // upgrading from it keeps that directory beside this one on the case-sensitive device
        // volume, holding its old `EhPanda.log` files. That is an accepted outcome (owner decision,
        // 2026-08-17): the two eras use different file names, nothing is lost, and the stale
        // directory is inert. Do not reintroduce a rename migration without revisiting that call.
        public static let logs = "Logs"
        public static let activityLogPrefix = "ehpanda"
        public static let activityLogExtension = "jsonl"
        public static let downloads = "Downloads"
        public static let downloadPages = "pages"
        public static let downloadManifest = "manifest.json"
        public static let automationDownloadFolder = "Automation"
        public static let defaultDownloadFolder = "Default"
    }
    public struct URL: Sendable {
        public static let ehentai: Foundation.URL = .init(string: "https://e-hentai.org/").forceUnwrapped
        public static let exhentai: Foundation.URL = .init(string: "https://exhentai.org/").forceUnwrapped
        public static let sexhentai: Foundation.URL = .init(string: "https://s.exhentai.org/").forceUnwrapped

        public static let torrentDownload: Foundation.URL = .init(string: "https://ehgt.org/g/t.png").forceUnwrapped
        public static let torrentDownloadInvalid: Foundation.URL = .init(
            string: "https://ehgt.org/g/td.png"
        ).forceUnwrapped

        public static let forum: Foundation.URL = .init(string: "https://forums.e-hentai.org/index.php").forceUnwrapped
        public static let login = forum.appending(queryItems: [.act: .loginAct, .code: .zeroOne])
        public static let webLogin = forum.appending(queryItems: [.act: .loginAct])

        public static let news = ehentai.appending(path: "news.php")

        public static let toplist = ehentai.appending(path: "toplist.php")

        public static let imageLookupEhentai: Foundation.URL = .init(
            string: "https://upld.e-hentai.org/image_lookup.php"
        ).forceUnwrapped
        public static let imageLookupExhentai: Foundation.URL = .init(
            string: "https://upld.exhentai.org/upld/image_lookup.php"
        ).forceUnwrapped

        // GitHub
        public static let githubAPI: Foundation.URL = .init(string: "https://api.github.com/repos/").forceUnwrapped

        // reason: nested URL query namespace uses exact 2-character E-Hentai parameter keys.
        // swiftlint:disable nesting identifier_name
        public enum Component: Sendable {
            public enum Key: String, Sendable {
                // Functional Pages
                case token = "t"
                case gid = "gid"
                case letterP = "p"
                case page = "page"
                case from = "from"
                case next = "next"
                case favcat = "favcat"
                case topcat = "tl"
                case showUser = "showuser"
                case fSearch = "f_search"
                case fShash = "f_shash"
                case tagset = "tagset"

                case code = "CODE"
                case act = "act"
                case showComments = "hc"
                case inlineSet = "inline_set"
                case skipServerIdentifier = "nl"

                // Search favorites
                case sn = "sn"
                case st = "st"
                case sf = "sf"

                // Filter
                case fCats = "f_cats"
                case advSearch = "advsearch"
                case fSto = "f_sto"
                case fSh = "f_sh"
                case fSrdd = "f_srdd"
                case fSpf = "f_spf"
                case fSpt = "f_spt"
                case fSfl = "f_sfl"
                case fSfu = "f_sfu"
                case fSft = "f_sft"

                // Custom
                case ehpandaWidth = "ehpandaWidth"
                case ehpandaHeight = "ehpandaHeight"
                case ehpandaOffset = "ehpandaOffset"

                // GitHub
                case perPage = "per_page"
            }
            public enum Value: String, Sendable {
                case one = "1"
                case all = "all"
                case zeroOne = "01"
                case filterOn = "on"
                case loginAct = "Login"
                case addFavAct = "addfav"
                case sortOrderByUpdateTime = "fs_p"
                case sortOrderByFavoritedTime = "fs_f"
            }
        }
        // swiftlint:enable nesting identifier_name
    }
}
