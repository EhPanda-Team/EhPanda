import AppModels
import AppTools
import Foundation
@testable import NetworkingFeature
import Testing

@Suite
struct GalleryTitlesEnrichmentTests {
    @Test
    func listGalleriesKeepTheirHTMLTagsAndGainTheMetadataTags() async throws {
        let galleries = try await Self.frontPage(list: .compactWithTags, metadata: .enrichedMetadata)
        let gallery = try #require(galleries.first)

        #expect(gallery.tags == Self.htmlTags)
        #expect(gallery.metadataTags == [
            Self.tag("female", "catgirl"),
            Self.tag("misc", "foo")
        ])
    }

    @Test
    func aTagRuleHidesAGalleryByATagOnlyTheMetadataHolds() async throws {
        let galleries = try await Self.frontPage(list: .compactWithTags, metadata: .enrichedMetadata)
        let catgirl = try #require(SiteFilterRule(kind: .tag, value: "female:catgirl"))
        let temp = try #require(SiteFilterRule(kind: .tag, value: "temp:foo"))

        #expect(SiteListFilter(rules: SiteFilterRules(rules: [catgirl]), myTags: nil).visible(galleries).isEmpty)
        #expect(SiteListFilter(rules: SiteFilterRules(rules: [temp]), myTags: nil).visible(galleries).isEmpty)
        #expect(SiteListFilter(rules: SiteFilterRules(), myTags: nil).visible(galleries) == galleries)
    }

    @Test
    func aThumbnailGalleryTakesTheMetadataUploader() async throws {
        let galleries = try await Self.frontPage(list: .thumbnail, metadata: .enrichedMetadata)
        let gallery = try #require(galleries.first)
        let rule = try #require(SiteFilterRule(kind: .uploader, value: "gdata uploader"))

        #expect(gallery.uploader == "Gdata Uploader")
        #expect(SiteListFilter(rules: SiteFilterRules(rules: [rule]), myTags: nil).visible(galleries).isEmpty)
    }

    @Test
    func anUploaderTheListGaveIsKept() async throws {
        let galleries = try await Self.frontPage(list: .compactWithTags, metadata: .enrichedMetadata)

        #expect(galleries.first?.uploader == "JnTo")
    }

    @Test
    func aGalleryWithoutMetadataKeepsItsHTMLFields() async throws {
        let galleries = try await Self.frontPage(list: .compactWithTags, metadata: .emptyMetadata)
        let gallery = try #require(galleries.first)

        #expect(gallery.title == "HTML Gallery")
        #expect(gallery.uploader == "JnTo")
        #expect(gallery.tags == Self.htmlTags)
        #expect(gallery.metadataTags == nil)
    }
}

extension GalleryTitlesEnrichmentTests {
    static let host: GalleryHost = .ehentai

    static let htmlTags = [
        GalleryTag(
            rawNamespace: "female",
            contents: [
                .init(
                    rawNamespace: "female", text: "glasses", isVotedUp: false, isVotedDown: false,
                    voteStrength: .strong
                )
            ]
        )
    ]

    static func tag(_ namespace: String, _ text: String) -> GalleryTag {
        GalleryTag(
            rawNamespace: namespace,
            contents: [.init(rawNamespace: namespace, text: text, isVotedUp: false, isVotedDown: false)]
        )
    }

    static func frontPage(list: Data, metadata: Data) async throws -> [Gallery] {
        let url = URLUtil.frontPageList(host: host, filter: Filter())
        let (session, handle) = makeStubbedSession(
            script: StubScript([
                url: [.http(status: 200, data: list)],
                Defaults.URL.api(host: host): [.http(status: 200, data: metadata)]
            ])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }
        let result = await capture { () async throws(AppError) -> GalleriesResult in
            try await FrontPageGalleriesRequest(host: host, filter: Filter(), urlSession: session).response()
        }
        return try result.get().galleries
    }
}

private extension Data {
    static let enrichedMetadata = Data("""
        {"gmetadata":[{"gid":123,"token":"token","title":"Metadata Gallery",
        "title_jpn":"","category":"Doujinshi","thumb":"https://example.com/api-cover.jpg",
        "uploader":"Gdata Uploader","tags":["female:catgirl","foo"],
        "posted":"1600000000","filecount":"12","rating":"4.0"}]}
        """.utf8)

    static let emptyMetadata = Data(#"{"gmetadata":[]}"#.utf8)

    static let compactWithTags = Data(
        """
        <html><body>
        <div id='dms'><select onchange='inline_set=dm_'>
          <option selected='selected'>Compact</option>
        </select></div>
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
            <a href='https://e-hentai.org/g/123/token/'><div class='glink'>HTML Gallery</div>
            <div><div class='gt' title='female:glasses'>glasses</div></div></a>
          </td>
          <td class='gl4c glhide'>
            <div><a href='https://e-hentai.org/uploader/JnTo'>JnTo</a></div>
          </td>
        </tr></table>
        </body></html>
        """.utf8
    )

    static let thumbnail = Data(
        """
        <html><body>
        <div id='dms'><select onchange='inline_set=dm_'>
          <option selected='selected'>Thumbnail</option>
        </select></div>
        <table class='ptt'><tr><td class='ptds'>1</td><td><a>2</a></td></tr></table>
        <div class='itg gld'>
          <div class='gl1t'>
            <a href='https://e-hentai.org/g/123/token/'><span class='glink'>HTML Gallery</span></a>
            <div class='gl3t'><img src='https://example.com/cover.jpg'></div>
            <div>Doujinshi</div>
            <div onclick='return false'>2026-07-12 10:00</div>
            <div>12 pages</div>
            <div class='ir' style='background-position:0px'></div>
            <div class='gl6t'></div>
          </div>
        </div>
        </body></html>
        """.utf8
    )
}
