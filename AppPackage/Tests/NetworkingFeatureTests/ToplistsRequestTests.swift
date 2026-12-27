import AppModels
import AppTools
import Foundation
@testable import NetworkingFeature
import Testing

/// Toplists are E-Hentai's page, so both sites' users are served from it (#493). ExHentai answers `toplist.php`
/// with 404.
@Suite
struct ToplistsRequestTests {
    @Test
    func theToplistAddressIsEHentaisAndHasTheSNIBypass() throws {
        for url in [URLUtil.toplistsList(catIndex: 15), URLUtil.moreToplistsList(catIndex: 15, pageNum: 1)] {
            let host = try #require(url.host())
            #expect(host == "e-hentai.org")
            #expect(DomainResolver.resolve(domain: host) != nil)
        }
    }

    @Test(arguments: ToplistFetch.allCases, GalleryHost.allCases)
    func theToplistIsAskedOfEHentaiAndItsGalleriesOpenOnTheSelectedSite(
        fetch: ToplistFetch, host: GalleryHost
    ) async throws {
        let (session, handle) = makeStubbedSession(
            script: StubScript([
                fetch.url(on: "e-hentai.org"): [.http(status: 200, data: Self.toplistPage)],
                fetch.url(on: "exhentai.org"): [.http(status: 404, data: Data())],
                Defaults.URL.api(host: host).absoluteString: [.http(status: 200, data: Self.metadata)]
            ])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }

        let galleries = try await fetch.galleries(host: host, session: session).get()

        #expect(handle.receivedRequests.count == 2)
        let toplistURL = try #require(URL(string: fetch.url(on: "e-hentai.org")))
        expectEquivalentURL(handle.receivedRequests.first?.url, toplistURL)
        // Titles come from the selected site's API, as for every other list.
        #expect(handle.receivedRequests.last?.url == Defaults.URL.api(host: host))
        let gallery = try #require(galleries.first)
        #expect(gallery.title == "Metadata Gallery")
        #expect(gallery.galleryURL == host.url.appending(path: "g/123/token/"))
    }

    @Test(arguments: ToplistFetch.allCases, FailedPage.all)
    func anHTTPErrorStatusFailsTheToplist(fetch: ToplistFetch, page: FailedPage) async throws {
        let (session, handle) = makeStubbedSession(
            script: StubScript([
                fetch.url(on: "e-hentai.org"): [.http(status: page.status, data: Data(page.body.utf8))]
            ])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }

        let result = await fetch.galleries(host: .ehentai, session: session)

        #expect(throws: page.error) { try result.get() }
        #expect(handle.receivedRequests.count == 1)
    }
}

enum ToplistFetch: CaseIterable {
    case firstPage
    case nextPage

    /// The toplist page as `site` would serve it.
    func url(on site: String) -> String {
        switch self {
        case .firstPage: "https://\(site)/toplist.php?tl=15"
        case .nextPage: "https://\(site)/toplist.php?tl=15&p=1"
        }
    }

    func galleries(host: GalleryHost, session: URLSession) async -> Result<[Gallery], AppError> {
        await capture { () async throws(AppError) -> [Gallery] in
            switch self {
            case .firstPage:
                try await ToplistsGalleriesRequest(host: host, catIndex: 15, urlSession: session)
                    .response().galleries
            case .nextPage:
                try await MoreToplistsGalleriesRequest(host: host, catIndex: 15, pageNum: 1, urlSession: session)
                    .response().galleries
            }
        }
    }
}

struct FailedPage: Sendable, CustomTestStringConvertible {
    let status: Int
    let body: String
    let error: AppError

    var testDescription: String { "\(status): \(error)" }

    static let all = [
        // ExHentai's answer to a page it does not have. What is missing is the list, not a gallery.
        FailedPage(
            status: 404,
            body: "<html><head><title>404 Not Found</title></head><body><h1>Not Found</h1></body></html>",
            error: .listNotFound
        ),
        FailedPage(status: 404, body: "", error: .listNotFound),
        FailedPage(status: 503, body: "<html><body></body></html>", error: .networkingFailed),
        // A cause the page names says more than the status does.
        FailedPage(
            status: 403,
            body: "<html><body>Your IP address has been temporarily banned for excessive pageloads. "
                + "The ban expires in 2 hours and 30 minutes</body></html>",
            error: .ipBanned(.hours(hours: 2, minutes: 30))
        )
    ]
}

private extension ToplistsRequestTests {
    static let metadata = Data("""
        {"gmetadata":[{"gid":123,"token":"token","title":"Metadata Gallery",
        "title_jpn":"","category":"Doujinshi","thumb":"https://example.com/api-cover.jpg",
        "posted":"1600000000","filecount":"12","rating":"4.0"}]}
        """.utf8)

    /// A toplist has no display-mode selector, and its rows link E-Hentai.
    static let toplistPage = Data(
        """
        <html><body>
        <table class='ptt'><tr><td class='ptds'>1</td><td><a>2</a></td></tr></table>
        <table><tr>
          <td class='gl2c'>
            <div><img src='https://example.com/cover.jpg'></div>
            <div>Doujinshi</div>
            <div onclick='return false'>2026-07-12 10:00</div>
            <div>12 pages</div>
            <div class='ir' style='background-position:0px'></div>
          </td>
          <td class='gl3c glname'>
            <a href='https://e-hentai.org/g/123/token/'><div class='glink'>HTML Gallery</div></a>
          </td>
        </tr></table>
        </body></html>
        """.utf8
    )
}
