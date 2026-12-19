import AppModels
import Foundation
import Kanna
import ParserFeature
import Testing
import TestingSupport

struct FavoritesResponseParserTests: TestHelper {
    private static let favoritesFixtures: [HTMLFilename] = [
        .favoritesMinimalList,
        .favoritesMinimalPlusList,
        .favoritesCompactList,
        .favoritesExtendedList,
        .favoritesThumbnailList
    ]

    // MARK: parseModifyFavoritesResponse

    @Test(arguments: favoritesFixtures)
    func modifyFavoritesAcceptsAllBundledFavoritesLayouts(_ filename: HTMLFilename) throws {
        let document = try htmlDocument(filename: filename)
        try Parser.parseModifyFavoritesResponse(doc: document)
    }

    @Test
    func modifyFavoritesAcceptsEmptyFavoritesPageWithTenCategoryBoxes() throws {
        let boxes = (0...9).map { index in
            "<div class=\"fp\" onclick=\"document.location='https://e-hentai.org/favorites.php?favcat=\(index)'\">"
                + "Favorites \(index)</div>"
        }
        .joined()
        let document = try Kanna.HTML(
            html: "<html><body><div class=\"ido\">\(boxes)<p>No favorites found.</p></div></body></html>",
            encoding: .utf8
        )

        try Parser.parseModifyFavoritesResponse(doc: document)
    }

    @Test(arguments: [
        "<html><body><img src=\"https://exhentai.org/img/kokomade.jpg\" /></body></html>",
        "<html><body><a href=\"https://e-hentai.org/bounce_login.php\">Log in</a></body></html>",
        "<html><body><form action=\"https://forums.e-hentai.org/index.php?act=Login&amp;CODE=01\">"
            + "<input name=\"ipb_login_submit\" /></form></body></html>",
        "<html><body><div class=\"d\"><p>This page requires you to log on.</p></div></body></html>"
    ])
    func modifyFavoritesRejectsLoginWalls(_ html: String) throws {
        let document = try Kanna.HTML(html: html, encoding: .utf8)

        #expect(throws: AppError.loginRequired) {
            try Parser.parseModifyFavoritesResponse(doc: document)
        }
    }

    @Test
    func modifyFavoritesRejectsIPBanPage() throws {
        let document = try htmlDocument(filename: .ipBanned)

        #expect(throws: AppError.ipBanned(.minutes(minutes: 59, seconds: 48))) {
            try Parser.parseModifyFavoritesResponse(doc: document)
        }
    }

    @Test(arguments: [
        "<html><body><div class=\"d\"><p>Invalid action.</p></div></body></html>",
        "<html><body></body></html>"
    ])
    func modifyFavoritesRejectsErrorBoxesAndEmptyHTML(_ html: String) throws {
        let document = try Kanna.HTML(html: html, encoding: .utf8)

        #expect(throws: AppError.parseFailed) {
            try Parser.parseModifyFavoritesResponse(doc: document)
        }
    }

    @Test(arguments: [HTMLFilename.frontPageExtendedList, .galleryDetail])
    func modifyFavoritesRejectsUnrelatedSitePages(_ filename: HTMLFilename) throws {
        let document = try htmlDocument(filename: filename)

        #expect(throws: AppError.parseFailed) {
            try Parser.parseModifyFavoritesResponse(doc: document)
        }
    }

    // MARK: parseAddFavoriteResponse

    @Test(arguments: [
        "<html><body><script type=\"text/javascript\">"
            + "window.opener.document.getElementById(\"favoritelink\").innerHTML = \"Favorites 2\"; "
            + "window.close();</script></body></html>",
        "<html><body><script>window.close();</script></body></html>"
    ])
    func addFavoriteAcceptsCompletionPopupScripts(_ html: String) throws {
        let document = try Kanna.HTML(html: html, encoding: .utf8)

        try Parser.parseAddFavoriteResponse(doc: document)
    }

    @Test(arguments: [
        "<html><body><form method=\"post\"><input name=\"favcat\" value=\"0\" />"
            + "<textarea name=\"favnote\"></textarea><script>window.close();</script></form></body></html>",
        "<html><body><input name=\"favcat\" value=\"1\" /><script>window.close();</script></body></html>",
        "<html><body><textarea name=\"favnote\"></textarea><script>window.close();</script></body></html>",
        "<html><body><div id=\"nb\">Nav</div><script>window.close();</script></body></html>",
        "<html><body><div class=\"d\"><p>Favorite slot full.</p></div></body></html>",
        "<html><body></body></html>"
    ])
    func addFavoriteRejectsRerenderedFormsNavChromeErrorBoxesAndEmptyHTML(_ html: String) throws {
        let document = try Kanna.HTML(html: html, encoding: .utf8)

        #expect(throws: AppError.parseFailed) {
            try Parser.parseAddFavoriteResponse(doc: document)
        }
    }

    @Test(arguments: [HTMLFilename.frontPageExtendedList, .galleryDetail])
    func addFavoriteRejectsUnrelatedSitePages(_ filename: HTMLFilename) throws {
        let document = try htmlDocument(filename: filename)

        #expect(throws: AppError.parseFailed) {
            try Parser.parseAddFavoriteResponse(doc: document)
        }
    }

    @Test(arguments: [
        "<html><body><img src=\"https://exhentai.org/img/kokomade.jpg\" /></body></html>",
        "<html><body><a href=\"https://e-hentai.org/bounce_login.php\">Log in</a></body></html>",
        "<html><body><p>This page requires you to log on.</p></body></html>"
    ])
    func addFavoriteRejectsLoginWalls(_ html: String) throws {
        let document = try Kanna.HTML(html: html, encoding: .utf8)

        #expect(throws: AppError.loginRequired) {
            try Parser.parseAddFavoriteResponse(doc: document)
        }
    }

    @Test(arguments: [
        "<html><body><p>Key missing, or incorrect key provided.</p></body></html>",
        "<html><body><p>Gallery not found.</p></body></html>"
    ])
    func addFavoriteMapsMissingGalleryResponsesToNotFound(_ html: String) throws {
        let document = try Kanna.HTML(html: html, encoding: .utf8)

        #expect(throws: AppError.notFound) {
            try Parser.parseAddFavoriteResponse(doc: document)
        }
    }
}
