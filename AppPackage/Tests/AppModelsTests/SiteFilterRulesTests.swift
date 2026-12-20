@testable import AppModels
import ComposableArchitecture
import Foundation
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SiteFilterRulesTests {
    @Test
    func aRuleValueIsTrimmedAndItsInnerSpacesCollapsedKeepingItsCase() throws {
        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "  Foo   Bar "))

        #expect(rule.value == "Foo Bar")
        #expect(rule.matchKey == "foo bar")
        #expect(rule.displayValue == "Foo Bar")
    }

    @Test(arguments: SiteFilterRuleKind.allCases)
    func aBlankValueMakesNoRule(kind: SiteFilterRuleKind) {
        #expect(SiteFilterRule(kind: kind, value: "") == nil)
        #expect(SiteFilterRule(kind: kind, value: " \n\t ") == nil)
    }

    @Test
    func theRulesPersistUnderTheirKeyAsAVersionedObject() throws {
        @Dependency(\.defaultAppStorage) var defaults
        @Shared(.siteFilterRules) var rules
        #expect(rules == SiteFilterRules())

        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "Foo"))
        $rules.withLock({ _ = $0.insert(rule) })

        @Shared(.siteFilterRules) var reopened
        #expect(reopened.rules == [rule])

        let stored = try #require(defaults.data(forKey: "siteFilterRules"))
        let object = try #require(JSONSerialization.jsonObject(with: stored) as? [String: Any])
        #expect(object["schemaVersion"] as? Int == 1)
        #expect((object["rules"] as? [Any])?.count == 1)
    }

    @Test
    func theRulesRoundTripThroughJSON() throws {
        let rules = try SiteFilterRules(rules: [
            #require(SiteFilterRule(kind: .titleKeyword, value: "Foo")),
            #require(SiteFilterRule(kind: .uploader, value: "Bar"))
        ])

        let decoded = try JSONDecoder().decode(SiteFilterRules.self, from: JSONEncoder().encode(rules))

        #expect(decoded == rules)
    }

    @Test(arguments: [
        #"{"schemaVersion": 2, "rules": []}"#,
        SiteFilterRulesTests.stored(kind: "titleKeyword", value: "  "),
        SiteFilterRulesTests.stored(kind: "comment", value: "foo"),
        SiteFilterRulesTests.stored(kind: "uploader", value: " foo"),
        #"{"schemaVersion": 1, "rules": [{"kind": "uploader", "value": "foo"}]}"#,
        #"[]"#
    ])
    func decodingRejectsUnusableStoredRules(json: String) {
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(SiteFilterRules.self, from: Data(json.utf8))
        }
    }

    @Test
    func theSchemaHistoryIsWellFormed() {
        #expect(SiteFilterRules.hasWellFormedSchemas)
    }

    @Test
    func duplicatesIgnoreCaseWithinAKindAndSkipTheRuleBeingEdited() throws {
        let foo = try #require(SiteFilterRule(kind: .titleKeyword, value: "Foo"))
        var rules = SiteFilterRules(rules: [foo])

        #expect(rules.containsDuplicate(kind: .titleKeyword, value: "foo"))
        #expect(rules.containsDuplicate(kind: .titleKeyword, value: " FOO "))
        #expect(rules.containsDuplicate(kind: .uploader, value: "foo") == false)
        #expect(rules.containsDuplicate(kind: .titleKeyword, value: "foo", excluding: foo.id) == false)

        let lowercased = try #require(SiteFilterRule(kind: .titleKeyword, value: "foo"))
        let insertedLowercased = rules.insert(lowercased)
        #expect(insertedLowercased == false)
        #expect(rules.rules == [foo])

        let recased = try #require(SiteFilterRule(id: foo.id, kind: .titleKeyword, value: "FOO"))
        let replacedRecased = rules.replace(recased)
        #expect(replacedRecased)
        #expect(rules.rules == [recased])
    }

    @Test
    func replacingRefusesADuplicateOfAnotherRule() throws {
        let foo = try #require(SiteFilterRule(kind: .titleKeyword, value: "Foo"))
        let bar = try #require(SiteFilterRule(kind: .titleKeyword, value: "Bar"))
        var rules = SiteFilterRules(rules: [foo, bar])

        let clash = try #require(SiteFilterRule(id: bar.id, kind: .titleKeyword, value: "foo"))

        let replacedClash = rules.replace(clash)
        #expect(replacedClash == false)
        #expect(rules.rules == [foo, bar])
    }

    @Test
    func removingDeletesOnlyThatRule() throws {
        let foo = try #require(SiteFilterRule(kind: .titleKeyword, value: "Foo"))
        let bar = try #require(SiteFilterRule(kind: .uploader, value: "Bar"))
        var rules = SiteFilterRules(rules: [foo, bar])

        rules.remove(id: foo.id)

        #expect(rules.rules == [bar])
    }

    @Test
    func displaySortingIsAlphabeticalWithTheKindBreakingTies() throws {
        let uploader = try #require(SiteFilterRule(kind: .uploader, value: "foo"))
        let keyword = try #require(SiteFilterRule(kind: .titleKeyword, value: "foo"))
        let apple = try #require(SiteFilterRule(kind: .uploader, value: "apple"))
        let rules = SiteFilterRules(rules: [uploader, keyword, apple])

        #expect(rules.sortedForDisplay() == [apple, keyword, uploader])
    }

    @Test
    func aTitleKeywordHidesEitherTitleInAnyCaseAndKeepsTheOrder() throws {
        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "Foo"))
        let filter = SiteListFilter(rules: SiteFilterRules(rules: [rule]), myTags: nil)
        let galleries = [
            Self.gallery(gid: "1", title: "A FOOBAR story"),
            Self.gallery(gid: "2", title: "Plain"),
            Self.gallery(gid: "3", title: "Other", jpnTitle: "foo の本"),
            Self.gallery(gid: "4", title: "Also plain")
        ]

        #expect(filter.isActive)
        #expect(filter.visible(galleries).map(\.gid) == ["2", "4"])
    }

    @Test
    func theInactiveFilterKeepsEveryGallery() {
        let galleries = [Self.gallery(gid: "1", title: "Foo"), Self.gallery(gid: "2", title: "Bar")]

        #expect(SiteListFilter.inactive.isActive == false)
        #expect(SiteListFilter.inactive.visible(galleries) == galleries)
    }
}

extension SiteFilterRulesTests {
    static func stored(kind: String, value: String) -> String {
        let rule = #"{"id": "5A0B6D3E-1B42-4C8E-9F0A-2E3D4C5B6A70", "kind": "\#(kind)", "value": "\#(value)"}"#
        return #"{"schemaVersion": 1, "rules": [\#(rule)]}"#
    }

    static func gallery(gid: String, title: String, jpnTitle: String? = nil) -> Gallery {
        Gallery(
            gid: gid, token: "", title: title, jpnTitle: jpnTitle, rating: 0, tags: [], category: .doujinshi,
            pageCount: 1, postedDate: .distantPast, coverURL: nil, galleryURL: nil
        )
    }
}
