import AppModels
import Foundation
import Kanna
import ParserFeature
import Testing

struct ParserImageLimitPlaceholderTests {
    @Test(arguments: [
        "https://ehgt.org/g/509.gif",
        "https://exhentai.org/img/509.gif",
        "https://ehgt.org/g/509s.gif",
        "https://exhentai.org/img/509s.gif",
        "https://ehgt.org/g/509s.gif?token=abc"
    ])
    func rejectsPlaceholderImageURLsInNormalImagePage(placeholderURL: String) throws {
        let html = """
        <html>
          <body>
            <div id="i3"><img id="img" src="\(placeholderURL)"></div>
          </body>
        </html>
        """
        let doc = try Kanna.HTML(html: html, encoding: .utf8)

        let error = #expect(throws: AppError.self) {
            try Parser.parseGalleryNormalImageURL(doc: doc, index: 1)
        }
        #expect(error == .imageLimitReached)
        #expect(Parser.parseResponseError(doc: doc) == .imageLimitReached)
    }

    @Test
    func parsesNormalCDNImageURLWithoutTriggeringImageLimit() throws {
        let normalURL = "https://cdn.example.org/h/abc123/image.jpg"
        let html = """
        <html>
          <body>
            <div id="i3"><img id="img" src="\(normalURL)"></div>
          </body>
        </html>
        """
        let doc = try Kanna.HTML(html: html, encoding: .utf8)

        let info = try Parser.parseGalleryNormalImageURL(doc: doc, index: 3)

        #expect(info.index == 3)
        #expect(info.imageURL.absoluteString == normalURL)
        #expect(Parser.parseResponseError(doc: doc) == nil)
    }
}
