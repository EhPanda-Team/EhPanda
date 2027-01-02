import AppModels
import AutomationIdentifiers
import Foundation
@testable import SearchFeature
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct ImageSearchResultsAccessibilityTests {
    private static let windowSize = CGSize(width: 420, height: 900)
    private static let tallWindowSize = CGSize(width: 420, height: 1400)

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func imageSearchHeaderHidesPreviewFromVoiceOverOmitsFilenameAndStacksAtAX5(
        dynamicTypeSize: DynamicTypeSize
    ) throws {
        let header = ImageSearchHeader(
            previewData: try makePreviewJPEG(),
            options: ImageSearchOptions(useSimilarityScan: true, onlySearchCovers: true),
            editAction: {}
        )
        .padding(.horizontal, 16)
        .environment(\.dynamicTypeSize, dynamicTypeSize)
        .environment(\.locale, Locale(identifier: "en_US"))

        let size = dynamicTypeSize.isAccessibilitySize ? Self.tallWindowSize : Self.windowSize
        try AccessibilityElements.read(of: header, size: size) { elements in
            let labels = elements.compactMap(\.accessibilityLabel)
            #expect(labels.allSatisfy {
                !$0.contains("image.jpg") && !$0.contains("IMG_")
            })
            #expect(!labels.contains(String(localized: .imageSearchSelectedPhotoAccessibility)))

            let title = try #require(
                elements.first(where: { $0.accessibilityLabel == String(localized: .imageSearchResultsTitle) })
            )
            let editButton = try #require(
                elements.first(where: {
                    AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.imageSearchEditButton
                })
            )

            #expect(editButton.accessibilityLabel == String(localized: .imageSearchNoHitsAction))
            #expect(editButton.accessibilityFrame.width >= 44)
            #expect(editButton.accessibilityFrame.height >= 44)
            #expect(editButton.accessibilityFrame.maxX <= Self.windowSize.width + 0.5)
            #expect(title.accessibilityFrame.maxX <= Self.windowSize.width + 0.5)

            if dynamicTypeSize.isAccessibilitySize {
                #expect(editButton.accessibilityFrame.minY > title.accessibilityFrame.maxY)
            }
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func noHitsViewRendersTitleDescriptionAndActionsWithoutClipping(
        dynamicTypeSize: DynamicTypeSize
    ) throws {
        let view = ImageSearchNoHitsView(
            editAction: {},
            choosePhotoAction: {}
        )
        .environment(\.dynamicTypeSize, dynamicTypeSize)
        .environment(\.locale, Locale(identifier: "en_US"))

        let size = dynamicTypeSize.isAccessibilitySize ? Self.tallWindowSize : Self.windowSize
        try AccessibilityElements.read(of: view, size: size) { elements in
            let title = try #require(
                elements.first(where: { $0.accessibilityLabel == String(localized: .imageSearchNoHitsTitle) })
            )
            let editButton = try #require(
                elements.first(where: { $0.accessibilityLabel == String(localized: .imageSearchNoHitsAction) })
            )
            let chooseButton = try #require(
                elements.first(where: { $0.accessibilityLabel == String(localized: .imageSearchChoosePhoto) })
            )

            for element in [title, editButton, chooseButton] {
                #expect(element.accessibilityFrame.height > 0)
                #expect(element.accessibilityFrame.width > 0)
                #expect(element.accessibilityFrame.maxX <= Self.windowSize.width + 0.5)
            }
        }
    }

    private func makePreviewJPEG() throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 48, height: 64))
        let image = renderer.image { context in
            UIColor.systemGreen.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 48, height: 64))
        }
        return try #require(image.jpegData(compressionQuality: 0.8))
    }
}
