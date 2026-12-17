import AppModels
import Foundation
import Testing

@Suite
struct TagCopyTests {
    @Test(
        arguments: [
            ("female", "big breasts", "female:big breasts"),
            ("other", "non-h imageset", "other:non-h imageset"),
            ("character", "d.va", "character:d.va"),
            ("temp", "dandypixelmoto", "dandypixelmoto"),
            ("", "solo", "solo")
        ]
    )
    func originalNameFormatsNamespaceAndOmitsTempOrEmpty(
        rawNamespace: String,
        text: String,
        expected: String
    ) {
        #expect(GalleryTag.originalName(rawNamespace: rawNamespace, text: text) == expected)

        let content = GalleryTag.Content(
            rawNamespace: rawNamespace,
            text: text,
            isVotedUp: false,
            isVotedDown: false
        )
        #expect(content.originalName == expected)
    }

    @Test(arguments: GalleryHost.allCases)
    func tagPageEncodesNamespacesAndSpacesForHost(host: GalleryHost) {
        let base = host.url.absoluteString

        let spaced = URLUtil.tagPage(host: host, rawNamespace: "female", text: "big breasts")
        #expect(spaced.absoluteString == "\(base)tag/female:big+breasts")
        #expect(!spaced.absoluteString.contains("%3A"))

        let hyphen = URLUtil.tagPage(host: host, rawNamespace: "other", text: "non-h imageset")
        #expect(hyphen.absoluteString == "\(base)tag/other:non-h+imageset")

        let dot = URLUtil.tagPage(host: host, rawNamespace: "character", text: "d.va")
        #expect(dot.absoluteString == "\(base)tag/character:d.va")

        let temp = URLUtil.tagPage(host: host, rawNamespace: "temp", text: "dandypixelmoto")
        #expect(temp.absoluteString == "\(base)tag/temp:dandypixelmoto")

        let emptyNamespace = URLUtil.tagPage(host: host, rawNamespace: "", text: "test tag")
        #expect(emptyNamespace.absoluteString == "\(base)tag/test+tag")
        #expect(!emptyNamespace.absoluteString.hasPrefix("\(base)tag/:"))
    }

    @Test(arguments: GalleryHost.allCases)
    func tagPageEncodesSpecialCharactersAndUTF8Uppercase(host: GalleryHost) {
        let base = host.url.absoluteString

        let punctuation = URLUtil.tagPage(host: host, rawNamespace: "mixed", text: "a+b$c'd%e/f_g")
        #expect(punctuation.absoluteString == "\(base)tag/mixed:a%2Bb%24c%27d%25e%2Ff_g")
        #expect(punctuation.absoluteString.contains("/tag/mixed:"))

        let utf8 = URLUtil.tagPage(host: host, rawNamespace: "artist", text: "日本語")
        #expect(utf8.absoluteString == "\(base)tag/artist:%E6%97%A5%E6%9C%AC%E8%AA%9E")
        #expect(!utf8.absoluteString.contains("%3A"))
    }
}
