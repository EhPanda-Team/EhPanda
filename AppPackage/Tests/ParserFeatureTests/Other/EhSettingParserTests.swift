@testable import AppFeature
import AppModels
import Foundation
import Kanna
import ParserFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct EhSettingParserTests: TestHelper {
    @Test
    func testExample() throws {
        let document = try htmlDocument(filename: .ehSetting)
        let ehSetting = try Parser.parseEhSetting(doc: document)
        testEhProfiles(ehSetting.ehProfiles)
        testCapability(ehSetting: ehSetting)
        testRemainingStuff(ehSetting: ehSetting)
    }

    @Test
    func testDisabledSearchRangeIndicator() throws {
        let normal = #"name="pp" value="0" checked="checked""#
        let disabled = #"name="pp" value="1""#
        var html = try htmlString(filename: .ehSetting)
        try #require(html.contains(normal) && html.contains(disabled))
        html = html.replacing(normal, with: #"name="pp" value="0""#)
        html = html.replacing(disabled, with: #"name="pp" value="1" checked="checked""#)
        let ehSetting = try Parser.parseEhSetting(doc: Kanna.HTML(html: html, encoding: .utf8))
        #expect(ehSetting.searchRangeIndicatorStyle == .disabled)
    }

    func testEhProfiles(_ profiles: [EhProfile]) {
        #expect(profiles.count == 4)

        let ehProfile1 = profiles[0]
        #expect(ehProfile1.value == 1)
        #expect(ehProfile1.name == "Default Profile")
        #expect(ehProfile1.isSelected == true)
        #expect(ehProfile1.isDefault == true)

        let ehProfile2 = profiles[1]
        #expect(ehProfile2.value == 2)
        #expect(ehProfile2.name == "EhPanda")
        #expect(ehProfile2.isSelected == false)
        #expect(ehProfile2.isDefault == false)
        #expect(EhSetting.verifyEhPandaProfileName(with: ehProfile2.name))

        let ehProfile3 = profiles[2]
        #expect(ehProfile3.value == 3)
        #expect(ehProfile3.name == "Mock Profile 3")
        #expect(ehProfile3.isSelected == false)
        #expect(ehProfile3.isDefault == false)

        let ehProfile4 = profiles[3]
        #expect(ehProfile4.value == 4)
        #expect(ehProfile4.name == "Mock Profile 4")
        #expect(ehProfile4.isSelected == false)
        #expect(ehProfile4.isDefault == false)
    }

    func testCapability(ehSetting: EhSetting) {
        #expect(ehSetting.capableLoadThroughHathSetting == .legacyNo)
        #expect(ehSetting.capableLoadThroughHathSettings == EhSetting.LoadThroughHathSetting.allCases)

        #expect(ehSetting.capableImageResolution == .x2560)
        #expect(ehSetting.capableImageResolutions == EhSetting.ImageResolution.allCases)

        #expect(ehSetting.capableSearchResultCount == .oneHundred)
        #expect(ehSetting.capableSearchResultCounts == [.twentyFive, .fifty, .oneHundred])

        #expect(ehSetting.capableThumbnailConfigSizes == [.auto, .small, .normal])

        #expect(ehSetting.capableThumbnailConfigRowCount == .forty)
        #expect(ehSetting.capableThumbnailConfigRowCounts == EhSetting.ThumbnailRowCount.allCases)
    }

    func testRemainingStuff(ehSetting: EhSetting) {
        #expect(ehSetting.loadThroughHathSetting == .anyClient)
        #expect(ehSetting.hahRegion == .autoDetect)
        #expect(ehSetting.literalDetectedCountry == "Taiwan")
        #expect(ehSetting.literalHahRegion == "Asia")
        #expect(ehSetting.imageResolution == .auto)
        #expect(ehSetting.imageSizeWidth == 0)
        #expect(ehSetting.imageSizeHeight == 0)
        #expect(ehSetting.galleryName == .japanese)
        #expect(ehSetting.archiverBehavior == .manualSelectManualStart)
        #expect(ehSetting.displayMode == .compact)
        #expect(ehSetting.searchRangeIndicatorStyle == .normal)
        #expect(ehSetting.disabledCategories == .init(repeating: false, count: 10))
        #expect(ehSetting.favoriteCategories == [
            "Favorites 0", "Favorites 1", "Favorites 2", "Favorites 3", "Favorites 4",
            "Favorites 5", "Favorites 6", "Favorites 7", "Favorites 8", "Favorites 9"
        ])
        #expect(ehSetting.favoritesSortOrder == .favoritedTime)
        #expect(ehSetting.ratingsColor == "")
        #expect(ehSetting.tagFilteringThreshold == 0)
        #expect(ehSetting.tagWatchingThreshold == 0)
        #expect(ehSetting.showFilteredRemovalCount == true)
        #expect(ehSetting.excludedLanguages == .init(repeating: false, count: 50))
        #expect(ehSetting.excludedUploaders == "")
        #expect(ehSetting.searchResultCount == .oneHundred)
        #expect(ehSetting.thumbnailLoadTiming == .onMouseOver)
        #expect(ehSetting.thumbnailConfigSize == .auto)
        #expect(ehSetting.thumbnailConfigRows == .four)
        #expect(ehSetting.coverScaleFactor == 100)
        #expect(ehSetting.viewportVirtualWidth == 0)
        #expect(ehSetting.commentsSortOrder == .oldest)
        #expect(ehSetting.commentVotesShowTiming == .onHoverOrClick)
        #expect(ehSetting.tagsSortOrder == .alphabetical)
        #expect(ehSetting.galleryPageNumbering == .none)
        #expect(ehSetting.useOriginalImages == false)
        #expect(ehSetting.useMultiplePageViewer == false)
        #expect(ehSetting.multiplePageViewerStyle == .alignCenterAlwaysScale)
        #expect(ehSetting.multiplePageViewerShowThumbnailPane == false)
    }

    @Test
    func parseEhSettingFormFieldsExtractsAllFiftyOneControlsFromBundledFixture() throws {
        let document = try htmlDocument(filename: .ehSetting)
        let fields = try Parser.parseEhSettingFormFields(doc: document)

        #expect(fields.count == 51)
        #expect(Array(fields.prefix(5)) == [
            SiteProfileFormField(name: "uh", value: "0"),
            SiteProfileFormField(name: "co", value: ""),
            SiteProfileFormField(name: "xr", value: "0"),
            SiteProfileFormField(name: "oi", value: "0"),
            SiteProfileFormField(name: "rx", value: "0")
        ])
        #expect(Array(fields.suffix(5)) == [
            SiteProfileFormField(name: "pn", value: "0"),
            SiteProfileFormField(name: "qb", value: "0"),
            SiteProfileFormField(name: "ms", value: "2"),
            SiteProfileFormField(name: "mt", value: "1"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ])
        #expect(fields.first(where: { $0.name == "vp" })?.value == "")
        #expect(fields.first(where: { $0.name == "xn_0" })?.value == "on")
        #expect(fields.filter({ $0.name.hasPrefix("xl_") }).isEmpty)
        #expect(fields.contains(where: { $0.name == "profile_action" }) == false)
        #expect(fields.contains(where: { $0.name == "profile_name" }) == false)
        #expect(fields.contains(where: { $0.name == "profile_set" }) == false)
    }

    @Test
    func parseEhSettingFormFieldsPreservesUnmodeledControlsAndSkipsNonSubmittableInputs() throws {
        let html = """
        <html><body>
        <form id="profile_form" method="post">
            <input type="hidden" name="profile_action" value="create" />
            <input type="hidden" name="profile_name" value="Leak" />
            <select name="profile_set"><option value="1" selected="selected">Default</option></select>
        </form>
        <form action="" method="post">
            <input type="checkbox" name="xn_9" checked="checked" />
            <input type="checkbox" name="xn_unchecked" />
            <input type="radio" name="opt_radio" value="1" />
            <input type="radio" name="opt_radio" value="2" checked="checked" />
            <input name="future_opt" value="abc" />
            <input type="text" name="disabled_empty" value="x" disabled />
            <input type="text" name="disabled_attr" value="y" disabled="disabled" />
            <select name="disabled_select" disabled="disabled"><option value="z" selected>Z</option></select>
            <textarea name="disabled_ta" disabled>ignored</textarea>
            <input type="checkbox" checked="checked" />
            <input type="text" name="" value="blank_name" />
            <input type="button" name="btn" value="Btn" />
            <input type="reset" name="rst" value="Rst" />
            <input type="image" name="img" value="Img" />
            <input type="file" name="upload" value="File" />
            <input type="submit" name="other_submit" value="Other" />
            <input type="submit" name="apply" value="Apply" />
        </form>
        </body></html>
        """
        let doc = try Kanna.HTML(html: html, encoding: .utf8)
        let fields = try Parser.parseEhSettingFormFields(doc: doc)

        #expect(fields == [
            SiteProfileFormField(name: "xn_9", value: "on"),
            SiteProfileFormField(name: "opt_radio", value: "2"),
            SiteProfileFormField(name: "future_opt", value: "abc"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ])
    }

    @Test
    func parseEhSettingFormFieldsHandlesSelectFallbackEmptySelectAndMultilineTextarea() throws {
        let html = """
        <html><body>
        <form method="post">
            <select name="co">
                <option value="">Auto</option>
                <option value="JP">Asia</option>
            </select>
            <select name="co_selected">
                <option value="">Auto</option>
                <option value="JP" selected="selected">Asia</option>
            </select>
            <select name="co_empty"></select>
            <textarea name="xu_empty"></textarea>
            <textarea name="xu">uploader_a
        uploader_b</textarea>
            <input type="submit" name="apply" value="Apply" />
        </form>
        </body></html>
        """
        let doc = try Kanna.HTML(html: html, encoding: .utf8)
        let fields = try Parser.parseEhSettingFormFields(doc: doc)

        #expect(fields == [
            SiteProfileFormField(name: "co", value: ""),
            SiteProfileFormField(name: "co_selected", value: "JP"),
            SiteProfileFormField(name: "co_empty", value: ""),
            SiteProfileFormField(name: "xu_empty", value: ""),
            SiteProfileFormField(name: "xu", value: "uploader_a\nuploader_b"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ])
    }

    @Test
    func parseEhSettingFormFieldsAppendsApplyOnceAndThrowsWhenFormMissing() throws {
        let noApplyHTML = """
        <html><body>
        <form method="post"><input type="text" name="vp" value="" /></form>
        </body></html>
        """
        let noApplyDoc = try Kanna.HTML(html: noApplyHTML, encoding: .utf8)
        let fields = try Parser.parseEhSettingFormFields(doc: noApplyDoc)
        #expect(fields == [
            SiteProfileFormField(name: "vp", value: ""),
            SiteProfileFormField(name: "apply", value: "Apply")
        ])

        let missingFormHTML = """
        <html><body>
        <form id="profile_form" method="post">
            <select name="profile_set"><option value="1" selected>Default</option></select>
        </form>
        </body></html>
        """
        let missingFormDoc = try Kanna.HTML(html: missingFormHTML, encoding: .utf8)
        #expect(throws: AppError.parseFailed) {
            try Parser.parseEhSettingFormFields(doc: missingFormDoc)
        }
    }

    @Test
    func parseSiteProfileSnapshotReturnsSnapshotAndRejectsMalformedDocument() throws {
        let document = try htmlDocument(filename: .ehSetting)
        let snapshot = try Parser.parseSiteProfileSnapshot(doc: document)
        let indexResponse = try Parser.parseProfileIndex(doc: document)

        #expect(snapshot.ehProfiles.count == 4)
        #expect(snapshot.ehpandaProfile?.value == 2)
        #expect(snapshot.selectedProfile?.value == 1)
        #expect(snapshot.isCapableOfCreatingNewProfile == true)
        #expect(snapshot.formFields.count == 51)
        #expect(indexResponse.profileValue == 2)
        #expect(indexResponse.isProfileNotFound == false)

        let loginWallDoc = try Kanna.HTML(html: "<html><body><p>Please log in</p></body></html>", encoding: .utf8)
        #expect(throws: AppError.parseFailed) {
            try Parser.parseSiteProfileSnapshot(doc: loginWallDoc)
        }
    }
}
