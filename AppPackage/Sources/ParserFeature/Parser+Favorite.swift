public import AppModels
import Foundation
public import Kanna

extension Parser {
    /// The order the Favorites page is currently sorted by, read from the selected option of its
    /// `inline_set=fs_` select: `p` is the published (last update) time, `f` the favorited time.
    public static func parseFavoritesSortOrder(doc: any HTMLDocument) -> FavoritesSortOrder? {
        guard let select = doc.at_xpath(
            "//div [@class='searchnav']//select[contains(@onchange, 'inline_set=fs_')]"
        ), let selectedValue = select.at_xpath(".//option[@selected]")?["value"]
        else { return nil }

        switch selectedValue {
        case "p": return .lastUpdateTime
        case "f": return .favoritedTime
        default: return nil
        }
    }

    public static func parseFavoriteCategories(doc: any HTMLDocument) throws -> [Int: String] {
        var favoriteCategories = [Int: String]()

        for link in doc.xpath("//div [@id='favsel']") {
            for inputLink in link.xpath("//input") {
                guard let name = inputLink["name"],
                      let value = inputLink["value"],
                      let type = FavoritesType(rawValue: name)
                else { continue }

                favoriteCategories[type.index] = value
            }
        }

        if !favoriteCategories.isEmpty {
            return favoriteCategories
        } else {
            throw AppError.parseFailed
        }
    }

    /// Validates a `POST favorites.php` response (`ddact=fav0..fav9` or `ddact=delete`).
    ///
    /// Accepts both populated Favorites management pages (`#favform` + `#favsel`) and empty
    /// Favorites pages carrying all 10 `.fp` category boxes (`favorites.php?favcat=`). Never
    /// assumes the modified gallery appears on page 1, and rejects login walls, IP bans, error
    /// boxes, unrelated site pages, and empty HTML.
    public static func parseModifyFavoritesResponse(doc: any HTMLDocument) throws(AppError) {
        if let responseError = parseResponseError(doc: doc) {
            throw responseError
        }
        if isFavoritesLoginWall(doc: doc) {
            throw .loginRequired
        }
        if doc.at_xpath("//div[@class='d']") != nil {
            throw .parseFailed
        }

        let hasManagementForm = doc.at_xpath("//form[@id='favform']") != nil
            && doc.at_xpath("//select[@id='favsel']") != nil
        let categoryBoxes = doc.xpath(
            "//div[contains(concat(' ', normalize-space(@class), ' '), ' fp ')"
                + " and contains(@onclick, 'favorites.php?favcat=')]"
        )
        guard hasManagementForm || categoryBoxes.count == 10 else {
            throw .parseFailed
        }
    }

    /// Validates a `POST gallerypopups.php?act=addfav` completion popup response.
    ///
    /// The site answers a successful add with a popup that wraps its "Close Window" link and completion script in an
    /// empty `<form id="galpop">`, the same form element its add form uses, so a form alone says nothing. What tells
    /// the two apart is the add form's own controls: its `favcat` category radios and `favnote` note field are on the
    /// form page and never on the success page. Success is a page without them that carries the completion script
    /// (`window.close` or `window.opener`) or the "requested action has been performed" notice the site shows
    /// without JavaScript. Login walls, error pages, the re-rendered add form, unrelated site pages (with the site's
    /// navigation bar) and empty HTML are rejected.
    public static func parseAddFavoriteResponse(doc: any HTMLDocument) throws(AppError) {
        if let responseError = parseResponseError(doc: doc) {
            throw responseError
        }
        if isFavoritesLoginWall(doc: doc) {
            throw .loginRequired
        }
        if doc.at_xpath("//div[@class='d']") != nil {
            throw .parseFailed
        }
        if doc.at_xpath("//div[@id='nb']") != nil {
            throw .parseFailed
        }
        let hasAddFormControls = doc.at_xpath("//input[@name='favcat']") != nil
            || doc.at_xpath("//textarea[@name='favnote']") != nil
        if hasAddFormControls {
            throw .parseFailed
        }

        let hasCompletionScript = doc.xpath("//script").contains { script in
            guard let text = script.text else { return false }
            return text.contains("window.close") || text.contains("window.opener")
        }
        let hasPerformedNotice = doc.body?.text?.lowercased()
            .contains("the requested action has been performed") == true
        guard hasCompletionScript || hasPerformedNotice else {
            throw .parseFailed
        }
    }

    private static func isFavoritesLoginWall(doc: any HTMLDocument) -> Bool {
        if doc.at_xpath("//form[contains(@action, 'act=Login') or contains(@action, 'act=login')]") != nil
            || doc.at_xpath("//input[@name='ipb_login_submit']") != nil
            || doc.at_xpath("//a[contains(@href, 'act=Login') or contains(@href, 'act=login')]") != nil {
            return true
        }
        if let errorBoxText = doc.at_xpath("//div[@class='d']")?.text?.lowercased(),
           errorBoxText.contains("this page requires you to log on") {
            return true
        }
        if let bodyText = doc.body?.text?.trimmingCharacters(in: .whitespacesAndNewlines),
           bodyText.count <= 1024,
           bodyText.lowercased().contains("this page requires you to log on") {
            return true
        }
        return false
    }
}
