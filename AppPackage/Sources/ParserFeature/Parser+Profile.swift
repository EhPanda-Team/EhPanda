public import AppModels
public import Kanna

extension Parser {
    public static func parseProfileIndex(doc: any HTMLDocument) throws -> VerifyEhProfileResponse {
        var profileNotFound = true
        var profileValue: Int?

        let selector = doc.at_xpath("//select [@name='profile_set']")
        let options = selector?.xpath("//option")

        guard let options = options, options.count >= 1
        else { throw AppError.parseFailed }

        for link in options where EhSetting.verifyEhPandaProfileName(with: link.text) {
            profileNotFound = false
            profileValue = Int(link["value"] ?? "")
        }

        return .init(profileValue: profileValue, isProfileNotFound: profileNotFound)
    }

    public static func parseEhSetting(doc: any HTMLDocument) throws -> EhSetting {
        guard let profileOuter = doc.at_xpath("//div [@id='profile_outer']"),
              let form = settingsForm(in: doc) else { throw AppError.parseFailed }

        // reason: 40-field profile parser declarations are kept compact on one line.
        // swiftlint:disable line_length
        // HahRegion? below is an Optional type, not an optional-try expression.
        var ehProfiles = [EhProfile](); var isCapableOfCreatingNewProfile: Bool?; var capableLoadThroughHathSetting: EhSetting.LoadThroughHathSetting?; var capableImageResolution: EhSetting.ImageResolution?; var capableSearchResultCount: EhSetting.SearchResultCount?; var capableThumbnailConfigSizes = [EhSetting.ThumbnailSize](); var capableThumbnailConfigRowCount: EhSetting.ThumbnailRowCount?; var loadThroughHathSetting: EhSetting.LoadThroughHathSetting?; var hahRegion: EhSetting.HahRegion?; var imageResolution: EhSetting.ImageResolution?; var imageSizeWidth: Float?; var imageSizeHeight: Float?; var galleryName: EhSetting.GalleryName?; var literalDetectedCountry: String?; var literalHahRegion: String?; var archiverBehavior: EhSetting.ArchiverBehavior?; var displayMode: EhSetting.DisplayMode?; var searchRangeIndicatorStyle: EhSetting.SearchRangeIndicatorStyle?; var enableGalleryThumbnailSelector: Bool?; var disabledCategories = [Bool](); var favoriteCategories = [String](); var favoritesSortOrder: EhSetting.FavoritesSortOrder?; var ratingsColor: String?; var tagFilteringThreshold: Float?; var tagWatchingThreshold: Float?; var showFilteredRemovalCount: Bool?; var excludedLanguages = [Bool](); var excludedUploaders: String?; var searchResultCount: EhSetting.SearchResultCount?; var thumbnailLoadTiming: EhSetting.ThumbnailLoadTiming?; var thumbnailConfigSize: EhSetting.ThumbnailSize?; var thumbnailConfigRows: EhSetting.ThumbnailRowCount?; var coverScaleFactor: Float?; var viewportVirtualWidth: Float?; var commentsSortOrder: EhSetting.CommentsSortOrder?; var commentVotesShowTiming: EhSetting.CommentVotesShowTiming?; var tagsSortOrder: EhSetting.TagsSortOrder?; var galleryPageNumbers: EhSetting.GalleryPageNumbering?; var useOriginalImages: Bool?; var useMultiplePageViewer: Bool?; var multiplePageViewerStyle: EhSetting.MultiplePageViewerStyle?; var multiplePageViewerShowThumbnailPane: Bool?
        // swiftlint:enable line_length

        ehProfiles = parseSelections(node: profileOuter, name: "profile_set")
            .compactMap { option in
                guard let value = Int(option.value) else { return nil }
                return EhProfile(value: value, name: option.name, isSelected: option.isSelected)
            }

        for button in profileOuter.xpath("//input [@type='button']") {
            if button["value"] == "Create New" {
                isCapableOfCreatingNewProfile = true
                break
            } else {
                isCapableOfCreatingNewProfile = false
            }
        }

        for optouter in form.xpath("//div [@class='optouter']") {
            if optouter.at_xpath("//input [@name='uh']") != nil {
                loadThroughHathSetting = parseEnum(node: optouter, name: "uh")
                capableLoadThroughHathSetting = parseCapability(node: optouter, name: "uh")
            }
            if optouter.at_xpath("//select [@name='co']") != nil {
                hahRegion = parseSelections(node: optouter, name: "co")
                    .first(where: \.isSelected)
                    .flatMap({ EhSetting.HahRegion(rawValue: $0.value) })

                let strongTexts = optouter.xpath("//strong").compactMap(\.text)
                literalDetectedCountry = strongTexts.first
                literalHahRegion = strongTexts.dropFirst().first
            }
            if optouter.at_xpath("//input [@name='xr']") != nil {
                imageResolution = parseEnum(node: optouter, name: "xr")
                capableImageResolution = parseCapability(node: optouter, name: "xr")
            }
            if optouter.at_xpath("//input [@name='rx']") != nil {
                imageSizeWidth = Float(parseString(node: optouter, name: "rx") ?? "0")
                if imageSizeWidth == nil { imageSizeWidth = 0 }
            }
            if optouter.at_xpath("//input [@name='ry']") != nil {
                imageSizeHeight = Float(parseString(node: optouter, name: "ry") ?? "0")
                if imageSizeHeight == nil { imageSizeHeight = 0 }
            }
            if optouter.at_xpath("//input [@name='tl']") != nil {
                galleryName = parseEnum(node: optouter, name: "tl")
            }
            if optouter.at_xpath("//input [@name='ar']") != nil {
                archiverBehavior = parseEnum(node: optouter, name: "ar")
            }
            if optouter.at_xpath("//input [@name='dm']") != nil {
                displayMode = parseEnum(node: optouter, name: "dm")
            }
            if optouter.at_xpath("//input [@name='pp']") != nil {
                searchRangeIndicatorStyle = parseEnum(node: optouter, name: "pp")
            }
            if optouter.at_xpath("//input [@name='xn_0']") != nil {
                enableGalleryThumbnailSelector = parseCheckBoxBool(node: optouter, name: "xn_0")
            }
            if optouter.at_xpath("//div [@id='catsel']") != nil {
                disabledCategories = Array(0...9)
                    .map { "ct_\(EhSetting.categoryNames[$0])" }
                    .compactMap({ parseBool(node: optouter, name: $0) })
            }
            if optouter.at_xpath("//div [@id='favsel']") != nil {
                favoriteCategories = Array(0...9).map { "favorite_\($0)" }
                    .compactMap({ parseString(node: optouter, name: $0) })
            }
            if optouter.at_xpath("//input [@name='fs']") != nil {
                favoritesSortOrder = parseEnum(node: optouter, name: "fs")
            }
            if optouter.at_xpath("//input [@name='ru']") != nil {
                ratingsColor = parseString(node: optouter, name: "ru") ?? ""
            }
            if optouter.at_xpath("//input [@name='ft']") != nil {
                tagFilteringThreshold = Float(parseString(node: optouter, name: "ft") ?? "0")
                if tagFilteringThreshold == nil { tagFilteringThreshold = 0 }
            }
            if optouter.at_xpath("//input [@name='wt']") != nil {
                tagWatchingThreshold = Float(parseString(node: optouter, name: "wt") ?? "0")
                if tagWatchingThreshold == nil { tagWatchingThreshold = 0 }
            }
            if optouter.at_xpath("//input [@name='tf']") != nil {
                showFilteredRemovalCount = parseInt(node: optouter, name: "tf") == 0
            }
            if optouter.at_xpath("//div [@id='xlasel']") != nil {
                excludedLanguages = Array(0...49)
                    .map { "xl_\(EhSetting.languageValues[$0])" }
                    .compactMap({ parseCheckBoxBool(node: optouter, name: $0) })
            }
            if optouter.at_xpath("//textarea [@name='xu']") != nil {
                excludedUploaders = parseTextEditorString(node: optouter, name: "xu") ?? ""
            }
            if optouter.at_xpath("//input [@name='rc']") != nil {
                searchResultCount = parseEnum(node: optouter, name: "rc")
                capableSearchResultCount = parseCapability(node: optouter, name: "rc")
            }
            if optouter.at_xpath("//input [@name='lt']") != nil {
                thumbnailLoadTiming = parseEnum(node: optouter, name: "lt")
            }
            if optouter.at_xpath("//input [@name='ts']") != nil {
                var options = [ThumbnailSizeOption]()
                for link in optouter.xpath("//input [@name='ts']") {
                    if let valueString = link["value"], let value = Int(valueString) {
                        let isEnabled = link["disabled"] != "disabled"
                        let isSelected = link["checked"] == "checked"
                        options.append(
                            ThumbnailSizeOption(
                                value: value,
                                isEnabled: isEnabled,
                                isSelected: isSelected
                            )
                        )
                    }
                }
                let thumbnailSize: (Int) -> EhSetting.ThumbnailSize? = {
                    switch $0 {
                    case 0: .auto
                    case 1: .normal
                    case 2: .small
                    default: nil
                    }
                }
                for option in options where option.isEnabled {
                    if let size = thumbnailSize(option.value) {
                        capableThumbnailConfigSizes.append(size)
                    }
                }
                if let selectedSize = (options.first(where: \.isSelected)?.value).flatMap(thumbnailSize) {
                    thumbnailConfigSize = selectedSize
                }
            }
            if optouter.at_xpath("//input [@name='tr']") != nil {
                thumbnailConfigRows = parseEnum(node: optouter, name: "tr")
                capableThumbnailConfigRowCount = parseCapability(node: optouter, name: "tr")
            }
            if optouter.at_xpath("//input [@name='tp']") != nil {
                coverScaleFactor = Float(parseString(node: optouter, name: "tp") ?? "100")
                if coverScaleFactor == nil { coverScaleFactor = 100 }
            }
            if optouter.at_xpath("//input [@name='vp']") != nil {
                viewportVirtualWidth = Float(parseString(node: optouter, name: "vp") ?? "0")
                if viewportVirtualWidth == nil { viewportVirtualWidth = 0 }
            }
            if optouter.at_xpath("//input [@name='cs']") != nil {
                commentsSortOrder = parseEnum(node: optouter, name: "cs")
            }
            if optouter.at_xpath("//input [@name='sc']") != nil {
                commentVotesShowTiming = parseEnum(node: optouter, name: "sc")
            }
            if optouter.at_xpath("//input [@name='tb']") != nil {
                tagsSortOrder = parseEnum(node: optouter, name: "tb")
            }
            if optouter.at_xpath("//input [@name='pn']") != nil {
                galleryPageNumbers = parseEnum(node: optouter, name: "pn")
            }
            if optouter.at_xpath("//input [@name='oi']") != nil {
                useOriginalImages = parseInt(node: optouter, name: "oi") == 1
            }
            if optouter.at_xpath("//input [@name='qb']") != nil {
                useMultiplePageViewer = parseInt(node: optouter, name: "qb") == 1
            }
            if optouter.at_xpath("//input [@name='ms']") != nil {
                multiplePageViewerStyle = parseEnum(node: optouter, name: "ms")
            }
            if optouter.at_xpath("//input [@name='mt']") != nil {
                multiplePageViewerShowThumbnailPane = parseInt(node: optouter, name: "mt") == 0
            }
        }

        // reason: 40-field profile validation and initializer are kept compact.
        // swiftlint:disable line_length
        guard !ehProfiles.filter(\.isSelected).isEmpty, let isCapableOfCreatingNewProfile, let capableLoadThroughHathSetting, let capableImageResolution, let capableSearchResultCount, !capableThumbnailConfigSizes.isEmpty, let capableThumbnailConfigRowCount, let loadThroughHathSetting, let hahRegion, let imageResolution, let imageSizeWidth, let imageSizeHeight, let galleryName, let archiverBehavior, let displayMode, let searchRangeIndicatorStyle, let enableGalleryThumbnailSelector, disabledCategories.count == 10, favoriteCategories.count == 10, let favoritesSortOrder, let ratingsColor, let tagFilteringThreshold, let tagWatchingThreshold, let showFilteredRemovalCount, excludedLanguages.count == 50, let excludedUploaders, let searchResultCount, let thumbnailLoadTiming, let thumbnailConfigSize, let thumbnailConfigRows, let coverScaleFactor, let viewportVirtualWidth, let commentsSortOrder, let commentVotesShowTiming, let tagsSortOrder, let galleryPageNumbers
        else { throw AppError.parseFailed }

        return EhSetting(ehProfiles: ehProfiles.sorted(), isCapableOfCreatingNewProfile: isCapableOfCreatingNewProfile, capableLoadThroughHathSetting: capableLoadThroughHathSetting, capableImageResolution: capableImageResolution, capableSearchResultCount: capableSearchResultCount, capableThumbnailConfigRowCount: capableThumbnailConfigRowCount, capableThumbnailConfigSizes: capableThumbnailConfigSizes, loadThroughHathSetting: loadThroughHathSetting, hahRegion: hahRegion, literalDetectedCountry: literalDetectedCountry, literalHahRegion: literalHahRegion, imageResolution: imageResolution, imageSizeWidth: imageSizeWidth, imageSizeHeight: imageSizeHeight, galleryName: galleryName, archiverBehavior: archiverBehavior, displayMode: displayMode, searchRangeIndicatorStyle: searchRangeIndicatorStyle, enableGalleryThumbnailSelector: enableGalleryThumbnailSelector, disabledCategories: disabledCategories, favoriteCategories: favoriteCategories, favoritesSortOrder: favoritesSortOrder, ratingsColor: ratingsColor, tagFilteringThreshold: tagFilteringThreshold, tagWatchingThreshold: tagWatchingThreshold, showFilteredRemovalCount: showFilteredRemovalCount, excludedLanguages: excludedLanguages, excludedUploaders: excludedUploaders, searchResultCount: searchResultCount, thumbnailLoadTiming: thumbnailLoadTiming, thumbnailConfigSize: thumbnailConfigSize, thumbnailConfigRows: thumbnailConfigRows, coverScaleFactor: coverScaleFactor, viewportVirtualWidth: viewportVirtualWidth, commentsSortOrder: commentsSortOrder, commentVotesShowTiming: commentVotesShowTiming, tagsSortOrder: tagsSortOrder, galleryPageNumbering: galleryPageNumbers, useOriginalImages: useOriginalImages, useMultiplePageViewer: useMultiplePageViewer, multiplePageViewerStyle: multiplePageViewerStyle, multiplePageViewerShowThumbnailPane: multiplePageViewerShowThumbnailPane
        )
        // swiftlint:enable line_length
    }

    public static func parseEhSettingFormFields(doc: any HTMLDocument) throws -> [SiteProfileFormField] {
        guard let form = settingsForm(in: doc) else { throw AppError.parseFailed }

        var fields = [SiteProfileFormField]()
        var hasApply = false

        for element in form.xpath(".//input | .//select | .//textarea") {
            guard element["disabled"] == nil,
                  let name = element["name"],
                  !name.isEmpty
            else { continue }

            switch element.tagName?.lowercased() {
            case "input":
                let inputType = (element["type"] ?? "text").lowercased()
                switch inputType {
                case "button", "reset", "image", "file":
                    continue
                case "checkbox", "radio":
                    guard element["checked"] != nil else { continue }
                    fields.append(SiteProfileFormField(name: name, value: element["value"] ?? "on"))
                case "submit":
                    guard name == "apply" else { continue }
                    fields.append(SiteProfileFormField(name: name, value: element["value"] ?? "Apply"))
                    hasApply = true
                default:
                    fields.append(SiteProfileFormField(name: name, value: element["value"] ?? ""))
                }
            case "select":
                let options = element.xpath(".//option")
                let selected = options.first(where: { $0["selected"] != nil }) ?? options.first
                fields.append(SiteProfileFormField(name: name, value: selected?["value"] ?? ""))
            case "textarea":
                fields.append(SiteProfileFormField(name: name, value: element.text ?? ""))
            default:
                continue
            }
        }

        if !hasApply {
            fields.append(SiteProfileFormField(name: "apply", value: "Apply"))
        }

        return fields
    }

    public static func parseSiteProfileSnapshot(doc: any HTMLDocument) throws -> SiteProfileSnapshot {
        let ehSetting = try parseEhSetting(doc: doc)
        let formFields = try parseEhSettingFormFields(doc: doc)
        return SiteProfileSnapshot(ehSetting: ehSetting, formFields: formFields)
    }
}

// MARK: Helpers
private extension Parser {
    static func settingsForm(in doc: any HTMLDocument) -> (any XMLElement)? {
        var matchedForm: (any XMLElement)?
        for link in doc.xpath("//form [@method='post']") where link["id"] == nil {
            matchedForm = link
        }
        return matchedForm
    }

    static func parseInt(node: any XMLElement, name: String) -> Int? {
        var value: Int?
        for link in node.xpath("//input [@name='\(name)']")
        where link["checked"] == "checked" {
            value = Int(link["value"] ?? "")
        }
        return value
    }

    static func parseEnum<T: RawRepresentable>(node: any XMLElement, name: String) -> T? where T.RawValue == Int {
        guard let rawValue = parseInt(
            node: node, name: name
        ) else { return nil }
        return T(rawValue: rawValue)
    }

    static func parseString(node: any XMLElement, name: String) -> String? {
        node.at_xpath("//input [@name='\(name)']")?["value"]
    }

    static func parseTextEditorString(node: any XMLElement, name: String) -> String? {
        node.at_xpath("//textarea [@name='\(name)']")?.text
    }

    static func parseBool(node: any XMLElement, name: String) -> Bool? {
        switch parseString(node: node, name: name) {
        case "0": return false
        case "1": return true
        default: return nil
        }
    }

    static func parseCheckBoxBool(node: any XMLElement, name: String) -> Bool? {
        node.at_xpath("//input [@name='\(name)']")?["checked"] == "checked"
    }

    static func parseCapability<T: RawRepresentable>(node: any XMLElement, name: String) -> T? where T.RawValue == Int {
        var maxValue: Int?
        for link in node.xpath("//input [@name='\(name)']") where link["disabled"] != "disabled" {
            let value = Int(link["value"] ?? "") ?? 0
            if maxValue == nil {
                maxValue = value
            } else if maxValue ?? 0 < value {
                maxValue = value
            }
        }
        return T(rawValue: maxValue ?? 0)
    }

    static func parseSelections(node: any XMLElement, name: String) -> [SelectionOption] {
        guard let select = node.at_xpath("//select [@name='\(name)']")
        else { return [] }

        var selections = [SelectionOption]()
        for link in select.xpath("//option") {
            guard let name = link.text,
                  let value = link["value"]
            else { continue }

            selections.append(
                SelectionOption(
                    name: name,
                    value: value,
                    isSelected: link["selected"] == "selected"
                )
            )
        }

        return selections
    }
}
