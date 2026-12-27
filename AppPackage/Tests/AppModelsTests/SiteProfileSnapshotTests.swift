import AppModels
import Foundation
import Testing

@Suite
struct SiteProfileSnapshotTests {
    @Test
    func formFieldRoundTripsEmptyValueAndBuildsQueryItem() throws {
        let field = SiteProfileFormField(name: "vp", value: "")
        let data = try JSONEncoder().encode(field)
        let decoded = try JSONDecoder().decode(SiteProfileFormField.self, from: data)

        #expect(decoded == field)
        #expect(decoded.name == "vp")
        #expect(decoded.value == "")
        #expect(decoded.queryItem == URLQueryItem(name: "vp", value: ""))
    }

    @Test
    func snapshotForwardsProfileMetadataFromEhSetting() {
        let defaultProfile = EhProfile(value: 1, name: "Default Profile", isSelected: false)
        let ehpanda = EhProfile(value: 2, name: "EhPanda", isSelected: true)
        let setting = EhSetting.empty(ehProfiles: [defaultProfile, ehpanda])
        let snapshot = SiteProfileSnapshot(
            ehSetting: setting,
            formFields: [SiteProfileFormField(name: "uh", value: "0")]
        )

        #expect(snapshot.ehProfiles == [defaultProfile, ehpanda])
        #expect(snapshot.ehpandaProfile == ehpanda)
        #expect(snapshot.isCapableOfCreatingNewProfile == true)
        #expect(snapshot.selectedProfile == ehpanda)
    }

    @Test
    func snapshotReportsMissingEhPandaAndSelectedProfileWhenAbsent() {
        let profile = EhProfile(value: 1, name: "Default Profile", isSelected: false)
        let base = EhSetting.empty(ehProfiles: [profile])
        let setting = EhSetting(
            ehProfiles: [profile],
            isCapableOfCreatingNewProfile: false,
            capableLoadThroughHathSetting: base.capableLoadThroughHathSetting,
            capableImageResolution: base.capableImageResolution,
            capableSearchResultCount: base.capableSearchResultCount,
            capableThumbnailConfigRowCount: base.capableThumbnailConfigRowCount,
            capableThumbnailConfigSizes: base.capableThumbnailConfigSizes,
            loadThroughHathSetting: base.loadThroughHathSetting,
            hahRegion: base.hahRegion,
            imageResolution: base.imageResolution,
            imageSizeWidth: base.imageSizeWidth,
            imageSizeHeight: base.imageSizeHeight,
            galleryName: base.galleryName,
            archiverBehavior: base.archiverBehavior,
            displayMode: base.displayMode,
            searchRangeIndicatorStyle: base.searchRangeIndicatorStyle,
            enableGalleryThumbnailSelector: base.enableGalleryThumbnailSelector,
            disabledCategories: base.disabledCategories,
            favoriteCategories: base.favoriteCategories,
            favoritesSortOrder: base.favoritesSortOrder,
            ratingsColor: base.ratingsColor,
            tagFilteringThreshold: base.tagFilteringThreshold,
            tagWatchingThreshold: base.tagWatchingThreshold,
            showFilteredRemovalCount: base.showFilteredRemovalCount,
            excludedLanguages: base.excludedLanguages,
            excludedUploaders: base.excludedUploaders,
            searchResultCount: base.searchResultCount,
            thumbnailLoadTiming: base.thumbnailLoadTiming,
            thumbnailConfigSize: base.thumbnailConfigSize,
            thumbnailConfigRows: base.thumbnailConfigRows,
            coverScaleFactor: base.coverScaleFactor,
            viewportVirtualWidth: base.viewportVirtualWidth,
            commentsSortOrder: base.commentsSortOrder,
            commentVotesShowTiming: base.commentVotesShowTiming,
            tagsSortOrder: base.tagsSortOrder,
            galleryPageNumbering: base.galleryPageNumbering
        )
        let snapshot = SiteProfileSnapshot(ehSetting: setting, formFields: [])

        #expect(snapshot.ehpandaProfile == nil)
        #expect(snapshot.isCapableOfCreatingNewProfile == false)
        #expect(snapshot.selectedProfile == nil)
    }

    @Test
    func matchesCopiedSettingsAllowsReorderedFieldsAndIgnoresApply() {
        let source = [
            SiteProfileFormField(name: "uh", value: "0"),
            SiteProfileFormField(name: "vp", value: ""),
            SiteProfileFormField(name: "xn_0", value: "on"),
            SiteProfileFormField(name: "multi", value: "first"),
            SiteProfileFormField(name: "multi", value: "second"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ]
        let reorderedSnapshot = SiteProfileSnapshot(
            ehSetting: .empty,
            formFields: [
                SiteProfileFormField(name: "xn_0", value: "on"),
                SiteProfileFormField(name: "multi", value: "first"),
                SiteProfileFormField(name: "vp", value: ""),
                SiteProfileFormField(name: "uh", value: "0"),
                SiteProfileFormField(name: "multi", value: "second")
            ]
        )

        #expect(reorderedSnapshot.matchesCopiedSettings(from: source))
    }

    @Test
    func matchesCopiedSettingsRejectsMismatchesMissingExtraReorderedDuplicatesAndEmpty() {
        let source = [
            SiteProfileFormField(name: "uh", value: "0"),
            SiteProfileFormField(name: "vp", value: ""),
            SiteProfileFormField(name: "xn_9", value: "on"),
            SiteProfileFormField(name: "multi", value: "first"),
            SiteProfileFormField(name: "multi", value: "second"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ]

        let coercedEmpty = SiteProfileSnapshot(
            ehSetting: .empty,
            formFields: [
                SiteProfileFormField(name: "uh", value: "0"),
                SiteProfileFormField(name: "vp", value: "0"),
                SiteProfileFormField(name: "xn_9", value: "on"),
                SiteProfileFormField(name: "multi", value: "first"),
                SiteProfileFormField(name: "multi", value: "second")
            ]
        )
        #expect(coercedEmpty.matchesCopiedSettings(from: source) == false)

        let missingCheckbox = SiteProfileSnapshot(
            ehSetting: .empty,
            formFields: [
                SiteProfileFormField(name: "uh", value: "0"),
                SiteProfileFormField(name: "vp", value: ""),
                SiteProfileFormField(name: "multi", value: "first"),
                SiteProfileFormField(name: "multi", value: "second")
            ]
        )
        #expect(missingCheckbox.matchesCopiedSettings(from: source) == false)

        let extraField = SiteProfileSnapshot(
            ehSetting: .empty,
            formFields: source + [SiteProfileFormField(name: "extra", value: "1")]
        )
        #expect(extraField.matchesCopiedSettings(from: source) == false)

        let reorderedDuplicates = SiteProfileSnapshot(
            ehSetting: .empty,
            formFields: [
                SiteProfileFormField(name: "uh", value: "0"),
                SiteProfileFormField(name: "vp", value: ""),
                SiteProfileFormField(name: "xn_9", value: "on"),
                SiteProfileFormField(name: "multi", value: "second"),
                SiteProfileFormField(name: "multi", value: "first")
            ]
        )
        #expect(reorderedDuplicates.matchesCopiedSettings(from: source) == false)

        let populatedSnapshot = SiteProfileSnapshot(ehSetting: .empty, formFields: source)
        #expect(populatedSnapshot.matchesCopiedSettings(from: []) == false)
        #expect(
            populatedSnapshot.matchesCopiedSettings(
                from: [SiteProfileFormField(name: "apply", value: "Apply")]
            ) == false
        )
    }
}
