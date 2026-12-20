import Foundation

public struct SiteListFilter: Equatable, Sendable {
    public static let inactive = SiteListFilter(rules: SiteFilterRules(), myTags: nil)

    let hiddenTagKeys: Set<String>
    let titleKeywords: [String]
    let uploaders: Set<String>
    let tagKeys: Set<String>
    let namespaces: Set<String>
    let minimumRating: Int?
    let minimumPages: Int?
    let maximumPages: Int?

    public init(rules: SiteFilterRules, myTags: MyTags?, popularFilter: Filter? = nil) {
        hiddenTagKeys = Self.hiddenTagKeys(myTags: myTags)
        var titleKeywords = [String]()
        var uploaders = Set<String>()
        var tagKeys = Set<String>()
        var namespaces = Set<String>()
        for rule in rules.rules {
            switch rule.kind {
            case .titleKeyword:
                titleKeywords.append(rule.matchKey)
            case .uploader:
                uploaders.insert(rule.matchKey)
            case .tag:
                tagKeys.insert(rule.matchKey)
            case .namespace:
                namespaces.insert(rule.matchKey)
            }
        }
        self.titleKeywords = titleKeywords
        self.uploaders = uploaders
        self.tagKeys = tagKeys
        self.namespaces = namespaces
        minimumRating = Self.minimumRating(popularFilter: popularFilter)
        let pageBounds = Self.pageBounds(popularFilter: popularFilter)
        minimumPages = pageBounds.minimum
        maximumPages = pageBounds.maximum
    }

    public var isActive: Bool {
        !hiddenTagKeys.isEmpty || !titleKeywords.isEmpty || !uploaders.isEmpty || !tagKeys.isEmpty
            || !namespaces.isEmpty || minimumRating != nil || minimumPages != nil || maximumPages != nil
    }

    public func hides(_ gallery: Gallery) -> Bool {
        let galleryTagKeys = hiddenTagKeys.isEmpty && tagKeys.isEmpty && namespaces.isEmpty
            ? [] : Self.tagKeys(of: gallery)
        if !hiddenTagKeys.isDisjoint(with: galleryTagKeys) {
            return true
        }
        if titleKeywords.contains(where: { gallery.titleMatches($0) }) {
            return true
        }
        if let uploader = gallery.uploader?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           uploaders.contains(uploader) {
            return true
        }
        if !tagKeys.isDisjoint(with: galleryTagKeys) {
            return true
        }
        if !namespaces.isEmpty, galleryTagKeys.contains(where: { namespaces.contains(Self.namespace(ofKey: $0)) }) {
            return true
        }
        return hidesByPopularCriteria(gallery)
    }

    public func visible(_ galleries: [Gallery]) -> [Gallery] {
        guard isActive else { return galleries }
        return galleries.filter({ !hides($0) })
    }

    func hidesByPopularCriteria(_ gallery: Gallery) -> Bool {
        if let minimumRating, gallery.rating < Float(minimumRating) {
            return true
        }
        if let minimumPages, gallery.pageCount < minimumPages {
            return true
        }
        if let maximumPages, gallery.pageCount > maximumPages {
            return true
        }
        return false
    }

    static func tagKeys(of gallery: Gallery) -> Set<String> {
        var keys = Set<String>()
        for tag in gallery.allTagsForFiltering {
            for content in tag.contents {
                keys.insert(SiteFilterTagKey.key(rawNamespace: tag.rawNamespace, text: content.text))
            }
        }
        return keys
    }

    static func namespace(ofKey key: String) -> String {
        key.firstIndex(of: ":").map({ String(key[..<$0]) }) ?? key
    }

    static func hiddenTagKeys(myTags: MyTags?) -> Set<String> {
        guard let myTags else { return [] }
        var keys = Set<String>()
        for tagSet in myTags.tagSets where tagSet.isEnabled {
            for tag in tagSet.tags where tag.isHidden {
                keys.insert(SiteFilterTagKey.key(myTagName: tag.name))
            }
        }
        return keys
    }

    static func minimumRating(popularFilter: Filter?) -> Int? {
        guard let popularFilter, popularFilter.advanced, popularFilter.minRatingActivated,
              (2...5).contains(popularFilter.minRating)
        else { return nil }
        return popularFilter.minRating
    }

    static func pageBounds(popularFilter: Filter?) -> (minimum: Int?, maximum: Int?) {
        guard let popularFilter, popularFilter.advanced, popularFilter.pageRangeActivated else { return (nil, nil) }
        let minimum = Int(popularFilter.pageLowerBound)
        let maximum = Int(popularFilter.pageUpperBound)
        if let minimum, let maximum {
            guard minimum > 0, maximum > 0, minimum <= maximum else { return (nil, nil) }
            return (minimum, maximum)
        } else if let minimum, minimum > 0 {
            return (minimum, nil)
        } else if let maximum, maximum > 0 {
            return (nil, maximum)
        }
        return (nil, nil)
    }
}
