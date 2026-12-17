import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import GalleryFeature
import SwiftUI
import Testing
import UIKit

/// VoiceOver custom action names, ordering, disabled-item omission, and copy payloads for tag chips
/// and the gallery detail header title (Phase 22, D-01 to D-09).
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryCopyAccessibilityActionsTests {
    private struct HeaderHost: View {
        @AccessibilityFocusState var readFocus: Bool

        let gallery: Gallery
        let galleryDetail: GalleryDetail
        let displayJapaneseTitle: Bool
        let copyTextAction: (String) -> Void

        var body: some View {
            HeaderSection(
                gallery: gallery,
                galleryDetail: galleryDetail,
                downloadBadge: nil,
                downloadNeedsRepair: false,
                downloadFolders: [],
                isPreparingDownload: false,
                canDownload: true,
                displayJapaneseTitle: displayJapaneseTitle,
                showFullTitle: false,
                showFullTitleAction: {},
                downloadAction: {},
                downloadToFolderAction: { _ in },
                manageFoldersAction: {},
                createDefaultFolderAction: {},
                favorAction: { _ in },
                unfavorAction: {},
                readingProgress: 0,
                isReaderOnScreen: false,
                navigateReadingAction: {},
                readButtonFocus: $readFocus,
                navigateUploaderAction: {},
                copyTextAction: copyTextAction
            )
        }
    }

    @Test
    func signedInTagWithDetailTranslationAndMyTagSetListsActionsInOrder() throws {
        let tagSet = MyTagSet(id: 1, name: "Default", isEnabled: true, color: nil, tags: [])
        let translation = TagTranslation(
            namespace: .female, key: "big breasts", value: "Translated", description: "Tag detail"
        )
        let actions = try Self.tagActionNames(
            isLoggedIn: true,
            rawNamespace: "female",
            text: "big breasts",
            translation: translation,
            myTags: MyTags(tagSets: [tagSet], selectedTagSetID: 1)
        )

        #expect(actions == [
            "Details", "Vote Up", "Vote Down", "Add to My Tags",
            "Copy Original Name", "Copy Translation", "Copy Search Link"
        ])
    }

    @Test
    func signedInTagWithoutTranslationOmitsCopyTranslation() throws {
        let actions = try Self.tagActionNames(
            isLoggedIn: true,
            rawNamespace: "female",
            text: "glasses",
            translation: nil,
            myTags: nil
        )

        #expect(actions == ["Vote Up", "Vote Down", "Copy Original Name", "Copy Search Link"])
    }

    @Test
    func signedOutTagWithoutDetailOrTranslationListsOriginalAndSearchLink() throws {
        let actions = try Self.tagActionNames(
            isLoggedIn: false,
            rawNamespace: "female",
            text: "glasses",
            translation: nil,
            myTags: nil
        )

        #expect(actions == ["Copy Original Name", "Copy Search Link"])
    }

    @Test
    func signedOutTagWithoutDetailAndWithTranslationListsAllThreeCopyActions() throws {
        let translation = TagTranslation(namespace: .female, key: "glasses", value: "眼鏡")
        let actions = try Self.tagActionNames(
            isLoggedIn: false,
            rawNamespace: "female",
            text: "glasses",
            translation: translation,
            myTags: nil
        )

        #expect(actions == ["Copy Original Name", "Copy Translation", "Copy Search Link"])
    }

    @Test
    func tagCopyActionsEmitExpectedPayloadsForStandardAndTempTags() throws {
        let standard = try Self.invokeTagCopyActions(
            rawNamespace: "female",
            text: "big breasts",
            translation: TagTranslation(namespace: .female, key: "big breasts", value: "眼鏡"),
            galleryHost: .exhentai
        )
        #expect(standard["Copy Original Name"] == "female:big breasts")
        #expect(standard["Copy Translation"] == "眼鏡")
        #expect(standard["Copy Search Link"] == "https://exhentai.org/tag/female:big+breasts")

        let temp = try Self.invokeTagCopyActions(
            rawNamespace: "temp",
            text: "dandypixelmoto",
            translation: nil,
            galleryHost: .ehentai
        )
        #expect(temp["Copy Original Name"] == "dandypixelmoto")
        #expect(temp["Copy Translation"] == nil)
        #expect(temp["Copy Search Link"] == "https://e-hentai.org/tag/temp:dandypixelmoto")
    }

    @Test
    func headerTitleWithJapaneseTitleListsBothCopyActionsAndCopiesFullOriginal() throws {
        var gallery = Gallery.preview
        gallery.title = "[Artist] Fallback | Alt"
        gallery.jpnTitle = "  日本語タイトル  "

        var detail = GalleryDetail.preview
        detail.title = "[Artist] Full Site Title | Alt [English]"
        detail.jpnTitle = "  日本語タイトル  "

        var copied: [String] = []
        let actions = try Self.headerTitleActionNames(
            gallery: gallery,
            galleryDetail: detail,
            displayJapaneseTitle: true,
            displayedTitle: "日本語タイトル",
            copyTextAction: { copied.append($0) },
            invoke: ["Copy Original Title", "Copy Japanese Title"]
        )

        #expect(actions == ["Copy Original Title", "Copy Japanese Title"])
        #expect(copied == ["[Artist] Full Site Title | Alt [English]", "日本語タイトル"])
    }

    @Test
    func headerTitleWithNilJapaneseTitleOmitsCopyJapaneseTitle() throws {
        var gallery = Gallery.preview
        gallery.jpnTitle = nil

        var detail = GalleryDetail.preview
        detail.title = "English Only Title"
        detail.jpnTitle = nil

        let actions = try Self.headerTitleActionNames(
            gallery: gallery,
            galleryDetail: detail,
            displayJapaneseTitle: false,
            displayedTitle: "English Only Title"
        )

        #expect(actions == ["Copy Original Title"])
    }

    @Test
    func headerTitleWithWhitespaceJapaneseTitleOmitsCopyJapaneseTitle() throws {
        var gallery = Gallery.preview
        gallery.jpnTitle = nil

        var detail = GalleryDetail.preview
        detail.title = "English Only Title"
        detail.jpnTitle = "  \n\t "

        let actions = try Self.headerTitleActionNames(
            gallery: gallery,
            galleryDetail: detail,
            displayJapaneseTitle: false,
            displayedTitle: "English Only Title"
        )

        #expect(actions == ["Copy Original Title"])
    }

    @Test
    func headerTitleDoesNotFallBackToStaleGalleryJapaneseTitleAfterDetailLoads() throws {
        var gallery = Gallery.preview
        gallery.jpnTitle = "古いタイトル"

        var detail = GalleryDetail.preview
        detail.title = "Loaded English Title"
        detail.jpnTitle = nil

        let actions = try Self.headerTitleActionNames(
            gallery: gallery,
            galleryDetail: detail,
            displayJapaneseTitle: false,
            displayedTitle: "Loaded English Title"
        )

        #expect(actions == ["Copy Original Title"])
    }

    @Test
    func imageOnlyMarkdownTranslationOmitsCopyTranslation() throws {
        let translation = TagTranslation(
            namespace: .female,
            key: "icon-tag",
            value: "![icon](https://example.com/icon.png)"
        )
        let actions = try Self.tagActionNames(
            isLoggedIn: false,
            rawNamespace: "female",
            text: "icon-tag",
            translation: translation,
            myTags: nil
        )

        #expect(actions == ["Details", "Copy Original Name", "Copy Search Link"])
    }

    private static func tagActionNames(
        isLoggedIn: Bool,
        rawNamespace: String,
        text: String,
        translation: TagTranslation?,
        myTags: MyTags?,
        galleryHost: GalleryHost = .ehentai
    ) throws -> [String] {
        let tag = GalleryTag(
            rawNamespace: rawNamespace,
            contents: [.init(rawNamespace: rawNamespace, text: text, isVotedUp: false, isVotedDown: false)]
        )
        return try withDependencies {
            $0.cookieClient = isLoggedIn ? .previewLoggedIn : .noop
        } operation: {
            let view = TagsSection.TagRow(
                tag: tag,
                showsImages: false,
                myTags: myTags,
                galleryHost: galleryHost,
                voteTagAction: { _, _ in },
                addToMyTagsAction: { _ in },
                editInMyTagsAction: { _ in },
                removeFromMyTagsAction: { _ in },
                navigateSearchAction: { _, _ in },
                navigateTagDetailAction: { _ in },
                translateAction: { _ in .init(text: text, translation: translation) },
                copyTextAction: { _ in }
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            return try AccessibilityElements.read(of: view, size: CGSize(width: 420, height: 200)) { elements in
                elements.flatMap({ $0.accessibilityCustomActions?.map(\.name) ?? [] })
            }
        }
    }

    private static func invokeTagCopyActions(
        rawNamespace: String,
        text: String,
        translation: TagTranslation?,
        galleryHost: GalleryHost
    ) throws -> [String: String] {
        let tag = GalleryTag(
            rawNamespace: rawNamespace,
            contents: [.init(rawNamespace: rawNamespace, text: text, isVotedUp: false, isVotedDown: false)]
        )
        var lastCopied: String?
        var results: [String: String] = [:]
        try withDependencies {
            $0.cookieClient = .noop
        } operation: {
            let view = TagsSection.TagRow(
                tag: tag,
                showsImages: false,
                myTags: nil,
                galleryHost: galleryHost,
                voteTagAction: { _, _ in },
                addToMyTagsAction: { _ in },
                editInMyTagsAction: { _ in },
                removeFromMyTagsAction: { _ in },
                navigateSearchAction: { _, _ in },
                navigateTagDetailAction: { _ in },
                translateAction: { _ in .init(text: text, translation: translation) },
                copyTextAction: { lastCopied = $0 }
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 420, height: 200)) { elements in
                let actions = elements.flatMap({ $0.accessibilityCustomActions ?? [] })
                for action in actions {
                    lastCopied = nil
                    #expect(activate(action))
                    if let lastCopied {
                        results[action.name] = lastCopied
                    }
                }
            }
        }
        return results
    }

    private static func headerTitleActionNames(
        gallery: Gallery,
        galleryDetail: GalleryDetail,
        displayJapaneseTitle: Bool,
        displayedTitle: String,
        copyTextAction: @escaping (String) -> Void = { _ in },
        invoke namesToInvoke: [String] = []
    ) throws -> [String] {
        try withDependencies {
            $0.cookieClient = .noop
        } operation: {
            let view = HeaderHost(
                gallery: gallery,
                galleryDetail: galleryDetail,
                displayJapaneseTitle: displayJapaneseTitle,
                copyTextAction: copyTextAction
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            return try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                let titleElement = try #require(
                    elements.first(where: { $0.accessibilityLabel == displayedTitle })
                )
                let actions = titleElement.accessibilityCustomActions ?? []
                for name in namesToInvoke {
                    let action = try #require(actions.first(where: { $0.name == name }))
                    #expect(activate(action))
                }
                return actions.map(\.name)
            }
        }
    }

    private static func activate(_ action: UIAccessibilityCustomAction) -> Bool {
        if let handler = action.actionHandler {
            return handler(action)
        }
        guard let target = action.target as? NSObject else { return false }
        if NSStringFromSelector(action.selector).hasSuffix(":") {
            _ = target.perform(action.selector, with: action)
        } else {
            _ = target.perform(action.selector)
        }
        return true
    }
}
