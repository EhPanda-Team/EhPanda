@testable import AppModels
import Foundation
import Testing

struct SiteFilterTagKeyTests {
    @Test(arguments: ["Female:Catgirl", "f:catgirl", "female：catgirl", " female : catgirl "])
    func aTagParsesToItsCanonicalKey(input: String) {
        #expect(SiteFilterTagKey.parse(input).map(\.rawValue) == .success("female:catgirl"))
    }

    @Test(arguments: ["t:foo", "mis:foo", "misc:foo", "temp:Foo"])
    func theTempAliasesParseToTemp(input: String) {
        #expect(SiteFilterTagKey.parse(input).map(\.rawValue) == .success("temp:foo"))
    }

    @Test
    func theNamespaceAbbreviationsResolve() {
        #expect(SiteFilterTagKey.parse("cos:alice").map(\.rawValue) == .success("cosplayer:alice"))
        #expect(SiteFilterTagKey.parse("m:muscle").map(\.rawValue) == .success("male:muscle"))
        #expect(SiteFilterTagKey.parse("l:english").map(\.rawValue) == .success("language:english"))
        #expect(SiteFilterTagKey.parse("location:school").map(\.rawValue) == .success("location:school"))
    }

    @Test
    func innerSpacesOfTheTagCollapseToOne() {
        #expect(SiteFilterTagKey.parse("female:sole   Female").map(\.rawValue) == .success("female:sole female"))
    }

    @Test(arguments: ["catgirl", "female:", "female:   ", ""])
    func aTagWithoutBothPartsIsIncomplete(input: String) {
        #expect(SiteFilterTagKey.parse(input) == .failure(.incomplete))
    }

    @Test(arguments: ["femal:catgirl", ":catgirl", "fem ale:catgirl"])
    func anUnknownNamespaceIsRejected(input: String) {
        #expect(SiteFilterTagKey.parse(input) == .failure(.unknownNamespace))
    }

    @Test
    func galleryAndMyTagsNamesShareTheKey() {
        #expect(SiteFilterTagKey.key(rawNamespace: "", text: "Foo") == "temp:foo")
        #expect(SiteFilterTagKey.key(rawNamespace: "misc", text: "foo") == "temp:foo")
        #expect(SiteFilterTagKey.key(rawNamespace: "female", text: "Catgirl") == "female:catgirl")
        #expect(SiteFilterTagKey.key(myTagName: "foo") == "temp:foo")
        #expect(SiteFilterTagKey.key(myTagName: "female:Catgirl") == "female:catgirl")
    }

    @Test
    func tagAndNamespaceRulesStoreTheirCanonicalValue() throws {
        #expect(try #require(SiteFilterRule(kind: .tag, value: "F:Catgirl")).value == "female:catgirl")
        #expect(try #require(SiteFilterRule(kind: .namespace, value: "female")).value == "female")
        #expect(try #require(SiteFilterRule(kind: .namespace, value: "Parody")).value == "parody")
        #expect(SiteFilterRule(kind: .namespace, value: "femal") == nil)
        #expect(SiteFilterRule(kind: .namespace, value: "f") == nil)
        #expect(SiteFilterRule(kind: .tag, value: "catgirl") == nil)
        #expect(SiteFilterRule(kind: .tag, value: "femal:catgirl") == nil)
    }

    @Test
    func aNamespaceRuleShowsTheLocalizedNamespace() throws {
        let rule = try #require(SiteFilterRule(kind: .namespace, value: "female"))
        #expect(rule.displayValue == String(localized: TagNamespace.female.value))
    }

    @Test(arguments: [
        ("tag", "Female:catgirl"), ("tag", "f:catgirl"), ("tag", "catgirl"), ("namespace", "Female"),
        ("namespace", "f")
    ])
    func decodingRejectsANonCanonicalStoredValue(kind: String, value: String) {
        let json = #"{"id": "5A0B6D3E-1B42-4C8E-9F0A-2E3D4C5B6A70", "kind": "\#(kind)", "value": "\#(value)"}"#
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(SiteFilterRule.self, from: Data(json.utf8))
        }
    }
}

struct SiteListFilterTests {
    @Test
    func anUploaderRuleMatchesTheWholeNameIgnoringCase() throws {
        let filter = try Self.filter([#require(SiteFilterRule(kind: .uploader, value: "JnTo"))])
        let galleries = [
            Self.gallery(gid: "1", uploader: "jnto"),
            Self.gallery(gid: "2", uploader: "JnTo2"),
            Self.gallery(gid: "3", uploader: nil)
        ]

        #expect(filter.visible(galleries).map(\.gid) == ["2", "3"])
    }

    @Test
    func aTagRuleMatchesTheMetadataTagsTheListLacks() throws {
        let filter = try Self.filter([#require(SiteFilterRule(kind: .tag, value: "female:catgirl"))])
        let galleries = [
            Self.gallery(
                gid: "1", tags: [Self.tag("female", "glasses")], metadataTags: [Self.tag("female", "catgirl")]
            ),
            Self.gallery(gid: "2", tags: [Self.tag("female", "Catgirl")]),
            Self.gallery(gid: "3", tags: [Self.tag("female", "glasses")])
        ]

        #expect(filter.visible(galleries).map(\.gid) == ["3"])
    }

    @Test
    func aNamespaceRuleMatchesAnyTagInIt() throws {
        let filter = try Self.filter([#require(SiteFilterRule(kind: .namespace, value: "parody"))])
        let galleries = [
            Self.gallery(gid: "1", tags: [Self.tag("parody", "original")]),
            Self.gallery(gid: "2", tags: [Self.tag("female", "glasses")]),
            Self.gallery(gid: "3", metadataTags: [Self.tag("parody", "touhou project")])
        ]

        #expect(filter.visible(galleries).map(\.gid) == ["2"])
    }

    @Test
    func aTempNamespaceRuleMatchesTheMetadataMiscTags() throws {
        let filter = try Self.filter([#require(SiteFilterRule(kind: .namespace, value: "temp"))])
        let galleries = [
            Self.gallery(gid: "1", metadataTags: [Self.tag("misc", "foo")]),
            Self.gallery(gid: "2", tags: [Self.tag("female", "glasses")])
        ]

        #expect(filter.visible(galleries).map(\.gid) == ["2"])
    }

    @Test
    func hiddenTagsOfEnabledSetsHideGalleriesOnlyWhileMyTagsAreCached() throws {
        let myTags = MyTags(tagSets: [
            MyTagSet(id: 1, name: "On", isEnabled: true, color: nil, tags: [
                Self.myTag(id: 1, name: "female:catgirl", isHidden: true),
                Self.myTag(id: 2, name: "female:glasses", isHidden: false, isWatched: true),
                Self.myTag(id: 3, name: "foo", isHidden: true)
            ]),
            MyTagSet(id: 2, name: "Off", isEnabled: false, color: nil, tags: [
                Self.myTag(id: 4, name: "male:muscle", isHidden: true)
            ])
        ])
        let keyword = try #require(SiteFilterRule(kind: .titleKeyword, value: "Blocked"))
        let galleries = [
            Self.gallery(gid: "1", tags: [Self.tag("female", "catgirl")]),
            Self.gallery(gid: "2", tags: [Self.tag("female", "glasses")]),
            Self.gallery(gid: "3", metadataTags: [Self.tag("temp", "foo")]),
            Self.gallery(gid: "4", tags: [Self.tag("male", "muscle")]),
            Self.gallery(gid: "5", title: "Blocked title")
        ]

        let signedIn = SiteListFilter(rules: SiteFilterRules(rules: [keyword]), myTags: myTags)
        #expect(signedIn.visible(galleries).map(\.gid) == ["2", "4"])

        let signedOut = SiteListFilter(rules: SiteFilterRules(rules: [keyword]), myTags: nil)
        #expect(signedOut.visible(galleries).map(\.gid) == ["1", "2", "3", "4"])
    }

    @Test
    func popularMinimumRatingAppliesOnlyWhenTheSiteWouldSendIt() {
        let galleries = [Self.gallery(gid: "1", rating: 3.5), Self.gallery(gid: "2", rating: 4)]
        let rating = Filter(advanced: true, minRatingActivated: true, minRating: 4)

        #expect(Self.popular(rating).visible(galleries).map(\.gid) == ["2"])
        #expect(Self.popular(Filter(minRatingActivated: true, minRating: 4)).visible(galleries).count == 2)
        #expect(Self.popular(Filter(advanced: true, minRating: 4)).visible(galleries).count == 2)
        #expect(Self.popular(Filter(advanced: true, minRatingActivated: true, minRating: 6)).isActive == false)
        #expect(SiteListFilter(rules: SiteFilterRules(), myTags: nil).visible(galleries).count == 2)
    }

    @Test(arguments: [
        ("10", "20", ["10", "20"]),
        ("30", "20", ["9", "10", "20", "21"]),
        ("10", "", ["10", "20", "21"]),
        ("", "20", ["9", "10", "20"]),
        ("ten", "twenty", ["9", "10", "20", "21"]),
        ("0", "0", ["9", "10", "20", "21"])
    ])
    func popularPageRangeFollowsTheSiteBounds(lower: String, upper: String, visible: [String]) {
        let galleries = [9, 10, 20, 21].map({ Self.gallery(gid: String($0), pageCount: $0) })
        let filter = Filter(advanced: true, pageRangeActivated: true, pageLowerBound: lower, pageUpperBound: upper)

        #expect(Self.popular(filter).visible(galleries).map(\.gid) == visible)
    }

    @Test
    func popularPageRangeNeedsAdvancedAndActivated() {
        let galleries = [Self.gallery(gid: "9", pageCount: 9)]

        #expect(Self.popular(Filter(pageRangeActivated: true, pageLowerBound: "10")).visible(galleries).count == 1)
        #expect(Self.popular(Filter(advanced: true, pageLowerBound: "10")).visible(galleries).count == 1)
    }

    @Test
    func aGalleryWrittenWithoutMetadataTagsStillDecodesAndComparesByID() throws {
        let gallery = Self.gallery(gid: "1", metadataTags: [Self.tag("female", "catgirl")])
        var object = try #require(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(gallery)) as? [String: Any]
        )
        object["metadataTags"] = nil
        let data = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(Gallery.self, from: data)

        #expect(decoded.metadataTags == nil)
        #expect(decoded == gallery)
        #expect(decoded.allTagsForFiltering.isEmpty)
        #expect(gallery.allTagsForFiltering == [Self.tag("female", "catgirl")])
    }
}

extension SiteListFilterTests {
    static func filter(_ rules: [SiteFilterRule]) -> SiteListFilter {
        SiteListFilter(rules: SiteFilterRules(rules: rules), myTags: nil)
    }

    static func popular(_ filter: Filter) -> SiteListFilter {
        SiteListFilter(rules: SiteFilterRules(), myTags: nil, popularFilter: filter)
    }

    static func tag(_ namespace: String, _ text: String) -> GalleryTag {
        GalleryTag(
            rawNamespace: namespace,
            contents: [.init(rawNamespace: namespace, text: text, isVotedUp: false, isVotedDown: false)]
        )
    }

    static func myTag(id: Int, name: String, isHidden: Bool, isWatched: Bool = false) -> MyTag {
        MyTag(id: id, name: name, isWatched: isWatched, isHidden: isHidden, color: nil, weight: 10)
    }

    static func gallery(
        gid: String,
        title: String = "Title",
        rating: Float = 0,
        tags: [GalleryTag] = [],
        metadataTags: [GalleryTag]? = nil,
        uploader: String? = nil,
        pageCount: Int = 1
    ) -> Gallery {
        Gallery(
            gid: gid, token: "", title: title, rating: rating, tags: tags, metadataTags: metadataTags,
            category: .doujinshi, uploader: uploader, pageCount: pageCount, postedDate: .distantPast,
            coverURL: nil, galleryURL: nil
        )
    }
}

struct SiteListSkipTests {
    static let cursorPage = PageNumber(nextCursor: "100")
    static let lastCursorPage = PageNumber()

    @Test
    func anEmptySitePageIsLeftToTheNotFoundPath() {
        var skip = SiteListSkip()

        let step = skip.firstPage(rawCount: 0, visibleCount: 0, pageNumber: Self.cursorPage)
        #expect(step == .siteEmpty)
        #expect(skip == SiteListSkip())
    }

    @Test
    func aFirstPageWithVisibleGalleriesSettles() {
        var skip = SiteListSkip()
        _ = skip.firstPage(rawCount: 25, visibleCount: 0, pageNumber: Self.cursorPage)

        let step = skip.firstPage(rawCount: 25, visibleCount: 1, pageNumber: Self.cursorPage)
        #expect(step == .settled)
        #expect(skip.consecutiveHiddenPages == 0)
        #expect(skip.isCapped == false)
    }

    @Test
    func aHiddenFirstPageFetchesTheNextOrEnds() {
        var skip = SiteListSkip()
        let step = skip.firstPage(rawCount: 25, visibleCount: 0, pageNumber: Self.cursorPage)
        #expect(step == .fetchNext)
        #expect(skip.consecutiveHiddenPages == 1)

        var last = SiteListSkip()
        let lastStep = last.firstPage(rawCount: 25, visibleCount: 0, pageNumber: Self.lastCursorPage)
        #expect(lastStep == .ended)
        #expect(last.isCapped == false)
    }

    @Test
    func aPageThatAddedNothingFollowsTheCursorWithoutCounting() {
        var skip = SiteListSkip()
        let previous = PageNumber(nextCursor: "100")

        let moved = skip.nextPage(
            addedRawCount: 0, addedVisibleCount: 0, pageNumber: PageNumber(nextCursor: "75"), previous: previous
        )
        let stalled = skip.nextPage(addedRawCount: 0, addedVisibleCount: 0, pageNumber: previous, previous: previous)

        #expect(moved == .fetchNext)
        #expect(stalled == .ended)
        #expect(skip.consecutiveHiddenPages == 0)
    }

    @Test
    func hiddenCursorPagesCountUpToTheCapThenStop() {
        var skip = SiteListSkip()
        var steps = [skip.firstPage(rawCount: 25, visibleCount: 0, pageNumber: PageNumber(nextCursor: "0"))]
        for cursor in 1...5 {
            steps.append(skip.nextPage(
                addedRawCount: 25,
                addedVisibleCount: 0,
                pageNumber: PageNumber(nextCursor: String(cursor)),
                previous: PageNumber(nextCursor: String(cursor - 1))
            ))
        }

        #expect(steps == [.fetchNext, .fetchNext, .fetchNext, .fetchNext, .fetchNext, .capped])
        #expect(skip.isCapped)
        #expect(skip.consecutiveHiddenPages == SiteListSkip.maximumHiddenPages)
        #expect(SiteListSkip.maximumHiddenPages == 5)
    }

    @Test
    func hiddenIndexPagesEndWithTheList() {
        var skip = SiteListSkip()
        let first = skip.firstPage(rawCount: 50, visibleCount: 0, pageNumber: PageNumber(current: 0, maximum: 2))
        let second = skip.nextPage(
            addedRawCount: 50, addedVisibleCount: 0,
            pageNumber: PageNumber(current: 1, maximum: 2), previous: PageNumber(current: 0, maximum: 2)
        )
        let third = skip.nextPage(
            addedRawCount: 50, addedVisibleCount: 0,
            pageNumber: PageNumber(current: 2, maximum: 2), previous: PageNumber(current: 1, maximum: 2)
        )

        #expect([first, second, third] == [.fetchNext, .fetchNext, .ended])
        #expect(skip.isCapped == false)
    }

    @Test
    func aVisibleAdditionSettlesAndResets() {
        var skip = SiteListSkip()
        _ = skip.firstPage(rawCount: 25, visibleCount: 0, pageNumber: PageNumber(nextCursor: "0"))

        let step = skip.nextPage(
            addedRawCount: 25, addedVisibleCount: 2,
            pageNumber: PageNumber(nextCursor: "1"), previous: PageNumber(nextCursor: "0")
        )

        #expect(step == .settled)
        #expect(skip == SiteListSkip())
    }

    @Test
    func resetClearsTheCountAndTheCap() {
        var skip = SiteListSkip()
        _ = skip.firstPage(rawCount: 25, visibleCount: 0, pageNumber: PageNumber(nextCursor: "0"))
        for cursor in 1...5 {
            _ = skip.nextPage(
                addedRawCount: 25, addedVisibleCount: 0,
                pageNumber: PageNumber(nextCursor: String(cursor)), previous: PageNumber(nextCursor: String(cursor - 1))
            )
        }
        #expect(skip.isCapped)

        skip.reset()

        #expect(skip == SiteListSkip())
    }

    @Test
    func theFilteredEmptyKindNeedsAnIdleListWhoseGalleriesAreAllHidden() {
        #expect(Self.kind(raw: true, visible: false, idle: true, next: true) == .moreAvailable)
        #expect(Self.kind(raw: true, visible: false, idle: true, next: false) == .endOfList)
        #expect(Self.kind(raw: true, visible: false, idle: false, next: true) == nil)
        #expect(Self.kind(raw: false, visible: false, idle: true, next: true) == nil)
        #expect(Self.kind(raw: true, visible: true, idle: true, next: true) == nil)
    }

    static func kind(raw: Bool, visible: Bool, idle: Bool, next: Bool) -> FilteredEmptyKind? {
        SiteListSkip.filteredEmptyKind(
            hasRawGalleries: raw, hasVisibleGalleries: visible, isIdle: idle, hasNextPage: next
        )
    }
}
