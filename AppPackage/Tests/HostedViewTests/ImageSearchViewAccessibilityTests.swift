import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Foundation
import HapticsClient
import ImageSearchClient
@testable import SearchFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct ImageSearchViewAccessibilityTests {
    private static let sheetSize = CGSize(width: 420, height: 900)
    private static let tallSheetSize = CGSize(width: 420, height: 1400)

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func emptyStateRendersPickerOptionsAndDisabledSearchWithinBounds(
        dynamicTypeSize: DynamicTypeSize
    ) throws {
        try withHostedSheet(state: ImageSearchReducer.State(), size: dynamicTypeSize) { elements in
            let chooseButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchChoosePhotoButton, in: elements)
            )
            let similarityToggle = try #require(
                element(id: AccessibilityIdentifiers.imageSearchSimilarityToggle, in: elements)
            )
            let coversToggle = try #require(
                element(id: AccessibilityIdentifiers.imageSearchCoversOnlyToggle, in: elements)
            )
            let startButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchStartButton, in: elements)
            )

            assertVisibleWithinWidth([chooseButton, similarityToggle, coversToggle, startButton])
            #expect(startButton.accessibilityTraits.contains(.notEnabled))
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func photoSelectedStateRendersNeutralPreviewWithoutFilename(
        dynamicTypeSize: DynamicTypeSize
    ) throws {
        var state = ImageSearchReducer.State()
        state.previewData = try makePreviewJPEG()
        state.preparedPayload = ImageSearchUploadPayload(
            data: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            filename: "image.jpg",
            mimeType: "image/jpeg"
        )

        try withHostedSheet(state: state, size: dynamicTypeSize) { elements in
            let preview = try #require(
                element(id: AccessibilityIdentifiers.imageSearchPreviewImage, in: elements)
            )
            let changeButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchChangePhotoButton, in: elements)
            )
            let startButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchStartButton, in: elements)
            )

            #expect(preview.accessibilityLabel == String(localized: .imageSearchSelectedPhotoAccessibility))
            #expect(preview.accessibilityTraits.contains(.image))
            #expect(!startButton.accessibilityTraits.contains(.notEnabled))
            assertVisibleWithinWidth([preview, changeButton, startButton])

            let labels = elements.compactMap(\.accessibilityLabel)
            #expect(labels.allSatisfy {
                !$0.contains("image.jpg") && !$0.contains("IMG_")
            })
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func uploadingStateShowsProgressCancelAndDisablesControls(
        dynamicTypeSize: DynamicTypeSize
    ) throws {
        var state = ImageSearchReducer.State()
        state.previewData = try makePreviewJPEG()
        state.preparedPayload = ImageSearchUploadPayload(
            data: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            filename: "image.jpg",
            mimeType: "image/jpeg"
        )
        state.isUploading = true
        state.uploadProgress = 0.45

        try withHostedSheet(state: state, size: dynamicTypeSize) { elements in
            let cancelButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchCancelUploadButton, in: elements)
            )
            let changeButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchChangePhotoButton, in: elements)
            )
            let similarityToggle = try #require(
                element(id: AccessibilityIdentifiers.imageSearchSimilarityToggle, in: elements)
            )
            let coversToggle = try #require(
                element(id: AccessibilityIdentifiers.imageSearchCoversOnlyToggle, in: elements)
            )
            let expectedProgressLabel = String(
                localized: .imageSearchUploadingProgressAccessibility(percent: 45)
            )
            let progressElement = try #require(
                elements.first(where: { $0.accessibilityLabel == expectedProgressLabel })
            )

            assertVisibleWithinWidth([progressElement, cancelButton])
            #expect(!cancelButton.accessibilityTraits.contains(.notEnabled))
            #expect(changeButton.accessibilityTraits.contains(.notEnabled))
            #expect(similarityToggle.accessibilityTraits.contains(.notEnabled))
            #expect(coversToggle.accessibilityTraits.contains(.notEnabled))
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func exactFileRefusedBannerAndRecoveryButtonFitWithinWidth(
        dynamicTypeSize: DynamicTypeSize
    ) throws {
        var state = ImageSearchReducer.State(
            options: ImageSearchOptions(useSimilarityScan: false, onlySearchCovers: false)
        )
        state.previewData = try makePreviewJPEG()
        state.error = .exactFileRefused

        try withHostedSheet(state: state, size: dynamicTypeSize) { elements in
            let banner = try #require(
                element(id: AccessibilityIdentifiers.imageSearchErrorBanner, in: elements)
            )
            let recoveryButton = try #require(
                element(id: AccessibilityIdentifiers.imageSearchEnableSimilarityButton, in: elements)
            )

            assertVisibleWithinWidth([banner, recoveryButton])
        }
    }

    private func withHostedSheet(
        state: ImageSearchReducer.State,
        size dynamicTypeSize: DynamicTypeSize,
        body: ([NSObject]) throws -> Void
    ) throws {
        try withIsolatedAppStorage(named: "ImageSearchViewAccessibilityTests") { defaults in
            let store = withDependencies {
                $0.defaultAppStorage = defaults
                $0.cookieClient = .noop
                $0.hapticsClient = .noop
                $0.imageSearchClient = .noop
            } operation: {
                Store(initialState: state, reducer: ImageSearchReducer.init)
            }

            let view = ImageSearchView(store: store)
                .environment(\.dynamicTypeSize, dynamicTypeSize)
                .environment(\.locale, Locale(identifier: "en_US"))
            let windowSize = dynamicTypeSize.isAccessibilitySize ? Self.tallSheetSize : Self.sheetSize
            try AccessibilityElements.read(of: view, size: windowSize) { elements in
                try body(elements)
            }
        }
    }

    private func element(id identifier: String, in elements: [NSObject]) -> NSObject? {
        elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier })
    }

    private func assertVisibleWithinWidth(
        _ elements: [NSObject],
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        for element in elements {
            let frame = element.accessibilityFrame
            #expect(frame.height > 0, sourceLocation: sourceLocation)
            #expect(frame.width > 0, sourceLocation: sourceLocation)
            #expect(frame.maxX <= Self.sheetSize.width + 0.5, sourceLocation: sourceLocation)
        }
    }

    private func makePreviewJPEG() throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40))
        let image = renderer.image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }
        return try #require(image.jpegData(compressionQuality: 0.8))
    }
}
