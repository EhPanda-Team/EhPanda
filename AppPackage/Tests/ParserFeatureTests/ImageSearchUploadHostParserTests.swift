import AppModels
import AppTools
import Foundation
import Kanna
import ParserFeature
import Testing

@Suite
struct ImageSearchUploadHostParserTests {
    @Test
    func defaultImageLookupURLsMatchVerifiedLiveEndpoints() {
        #expect(
            GalleryHost.ehentai.defaultImageLookupURL.absoluteString
                == "https://upld.e-hentai.org/image_lookup.php"
        )
        #expect(
            GalleryHost.exhentai.defaultImageLookupURL.absoluteString
                == "https://upld.exhentai.org/upld/image_lookup.php"
        )
    }

    @Test
    func parsesEHentaiUploadHostWithTrailingSlash() throws {
        let document = try makeDocument(script: #"var ulhost = "https://upld.e-hentai.org/";"#)

        let url = Parser.parseUploadHost(doc: document, for: .ehentai)

        #expect(url?.absoluteString == "https://upld.e-hentai.org/image_lookup.php")
    }

    @Test
    func parsesExHentaiUploadHostWithTrailingSlash() throws {
        let document = try makeDocument(script: #"var ulhost = "https://upld.exhentai.org/upld/";"#)

        let url = Parser.parseUploadHost(doc: document, for: .exhentai)

        #expect(url?.absoluteString == "https://upld.exhentai.org/upld/image_lookup.php")
    }

    @Test(arguments: [
        (GalleryHost.ehentai, "https://upld.e-hentai.org", "https://upld.e-hentai.org/image_lookup.php"),
        (GalleryHost.exhentai, "https://upld.exhentai.org/upld", "https://upld.exhentai.org/upld/image_lookup.php"),
        (
            GalleryHost.exhentai,
            "https://upld.exhentai.org/upld/image_lookup.php",
            "https://upld.exhentai.org/upld/image_lookup.php"
        )
    ])
    func normalizesMissingTrailingSlashOrExistingEndpoint(
        host: GalleryHost,
        rawValue: String,
        expected: String
    ) throws {
        let document = try makeDocument(script: #"var ulhost = "\#(rawValue)";"#)

        let url = Parser.parseUploadHost(doc: document, for: host)

        #expect(url?.absoluteString == expected)
    }

    @Test(arguments: [
        (GalleryHost.ehentai, "http://upld.e-hentai.org/"),
        (GalleryHost.exhentai, "http://upld.exhentai.org/upld/"),
        (GalleryHost.ehentai, ""),
        (GalleryHost.ehentai, "   "),
        (GalleryHost.ehentai, "https://evil.example/"),
        (GalleryHost.ehentai, "https://not-e-hentai.org/"),
        (GalleryHost.ehentai, "https://upld.exhentai.org/upld/"),
        (GalleryHost.exhentai, "https://upld.e-hentai.org/"),
        (GalleryHost.ehentai, "https://e-hentai.org@evil.example/")
    ])
    func rejectsInsecureEmptyAndCrossDomainUploadHosts(
        host: GalleryHost,
        rawValue: String
    ) throws {
        let document = try makeDocument(script: #"var ulhost = "\#(rawValue)";"#)

        #expect(Parser.parseUploadHost(doc: document, for: host) == nil)
    }

    @Test
    func returnsNilWhenUploadHostScriptVariableIsAbsent() throws {
        let document = try makeDocument(script: #"var other = "https://upld.e-hentai.org/";"#)

        #expect(Parser.parseUploadHost(doc: document, for: .ehentai) == nil)
    }

    @Test
    func moreImageSearchListPreservesHashAndReplacesStaleNextCursor() throws {
        let baseURL = try #require(
            URL(
                string: "https://e-hentai.org/?f_shash=0123456789abcdef0123456789abcdef01234567"
                    + "&fs_from=image.jpg&next=100"
            )
        )

        let nextURL = URLUtil.moreImageSearchList(baseURL: baseURL, cursor: "200")
        let components = try #require(URLComponents(url: nextURL, resolvingAgainstBaseURL: false))
        let queryItems = components.queryItems ?? []

        #expect(
            queryItems.first(where: { $0.name == "f_shash" })?.value
                == "0123456789abcdef0123456789abcdef01234567"
        )
        #expect(queryItems.first(where: { $0.name == "fs_from" })?.value == "image.jpg")
        let nextItems = queryItems.filter {
            $0.name == "next"
        }
        #expect(nextItems.count == 1)
        #expect(nextItems.first?.value == "200")
    }

    private func makeDocument(script: String) throws -> any HTMLDocument {
        try Kanna.HTML(
            html: "<html><head><script>\(script)</script></head><body></body></html>",
            encoding: .utf8
        )
    }
}
