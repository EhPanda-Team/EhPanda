import AppModels
import GalleryListComponents
import SwiftUI
import Testing
import TestingSupport

@MainActor
@Suite(.isolatedAppStorage)
struct GalleryListSkeletonGatingTests {
    @Test
    func showsSkeletonsOnlyWhenEmptyAndLoading() {
        #expect(GalleryListLoadingPresentation.showsSkeletons(galleriesIsEmpty: true, loadingState: .loading))
        #expect(!GalleryListLoadingPresentation.showsSkeletons(galleriesIsEmpty: false, loadingState: .loading))
        #expect(!GalleryListLoadingPresentation.showsSkeletons(galleriesIsEmpty: true, loadingState: .idle))
        #expect(!GalleryListLoadingPresentation.showsSkeletons(galleriesIsEmpty: false, loadingState: .idle))
        #expect(
            !GalleryListLoadingPresentation.showsSkeletons(
                galleriesIsEmpty: true,
                loadingState: .failed(.unknown)
            )
        )
        #expect(
            !GalleryListLoadingPresentation.showsSkeletons(
                galleriesIsEmpty: false,
                loadingState: .failed(.unknown)
            )
        )
    }

    @Test
    func openingReaderOverlayIsIndependentOfListLoadingState() {
        #expect(GalleryListLoadingPresentation.showsOpeningOverlay(isOpeningReader: true))
        #expect(!GalleryListLoadingPresentation.showsOpeningOverlay(isOpeningReader: false))

        let showsSkeletonsOnPopulatedList = GalleryListLoadingPresentation.showsSkeletons(
            galleriesIsEmpty: false,
            loadingState: .idle
        )
        #expect(!showsSkeletonsOnPopulatedList)
        #expect(GalleryListLoadingPresentation.showsOpeningOverlay(isOpeningReader: true))
    }

    struct AdaptivePlaceholderCase: Sendable {
        let name: String
        let width: CGFloat
        let minimumCellWidth: CGFloat
        let columnSpacing: CGFloat
        let dynamicTypeSize: DynamicTypeSize
        let keepsTwoColumns: Bool
        let expectedColumns: Int
        let expectedPlaceholderCount: Int
    }

    private nonisolated static let adaptiveCases: [AdaptivePlaceholderCase] = [
        AdaptivePlaceholderCase(
            name: "iPhone compact width keeps 2 columns and >= 6 balanced tiles",
            width: 370,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .large,
            keepsTwoColumns: true,
            expectedColumns: 2,
            expectedPlaceholderCount: 6
        ),
        AdaptivePlaceholderCase(
            name: "iPhone AX1 drops to 1 column and >= 6 balanced tiles",
            width: 370,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .accessibility1,
            keepsTwoColumns: true,
            expectedColumns: 1,
            expectedPlaceholderCount: 6
        ),
        AdaptivePlaceholderCase(
            name: "iPhone AX5 drops to 1 column and >= 6 balanced tiles",
            width: 370,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .accessibility5,
            keepsTwoColumns: true,
            expectedColumns: 1,
            expectedPlaceholderCount: 6
        ),
        AdaptivePlaceholderCase(
            name: "iPad portrait width fits 3 columns and 9 tiles",
            width: 720,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 3,
            expectedPlaceholderCount: 9
        ),
        AdaptivePlaceholderCase(
            name: "iPad landscape width fits 5 columns and 15 tiles",
            width: 1000,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 5,
            expectedPlaceholderCount: 15
        ),
        AdaptivePlaceholderCase(
            name: "iPad wide landscape fits 6 columns and 18 tiles",
            width: 1180,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 6,
            expectedPlaceholderCount: 18
        ),
        AdaptivePlaceholderCase(
            name: "visionOS split width fits 4 columns and 12 tiles",
            width: 912,
            minimumCellWidth: 192,
            columnSpacing: 16,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 4,
            expectedPlaceholderCount: 12
        ),
        AdaptivePlaceholderCase(
            name: "visionOS full width fits 6 columns and 18 tiles",
            width: 1232,
            minimumCellWidth: 192,
            columnSpacing: 16,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 6,
            expectedPlaceholderCount: 18
        )
    ]

    @Test(arguments: GalleryListSkeletonGatingTests.adaptiveCases)
    func adaptiveGridPlaceholderCountTracksLiveColumns(_ testCase: AdaptivePlaceholderCase) {
        let columns = GalleryGridLayout.columnCount(
            forWidth: testCase.width,
            minimumCellWidth: testCase.minimumCellWidth,
            columnSpacing: testCase.columnSpacing,
            dynamicTypeSize: testCase.dynamicTypeSize,
            keepsTwoColumns: testCase.keepsTwoColumns
        )
        let count = GalleryListSkeletonMetrics.gridPlaceholderCount(forColumnCount: columns)

        #expect(columns == testCase.expectedColumns, "\(testCase.name)")
        #expect(count == testCase.expectedPlaceholderCount, "\(testCase.name)")
        #expect(count >= 6, "\(testCase.name)")
        #expect(count <= GalleryListSkeletonMetrics.maximumGridPlaceholderCount, "\(testCase.name)")
        #expect(count.isMultiple(of: columns), "\(testCase.name)")
    }

    struct MacPlaceholderCase: Sendable {
        let width: CGFloat
        let expectedColumns: Int
        let expectedCount: Int
    }

    @Test(arguments: [
        MacPlaceholderCase(width: 580, expectedColumns: 4, expectedCount: 12),
        MacPlaceholderCase(width: 1280, expectedColumns: 9, expectedCount: 27),
        MacPlaceholderCase(width: 1500, expectedColumns: 10, expectedCount: 20)
    ])
    func macAdaptiveGridPlaceholderCountProducesBalancedRows(testCase: MacPlaceholderCase) {
        let columns = GalleryListSkeletonMetrics.macColumnCount(forWidth: testCase.width)
        let count = GalleryListSkeletonMetrics.gridPlaceholderCount(forColumnCount: columns)

        #expect(columns == testCase.expectedColumns)
        #expect(count == testCase.expectedCount)
        #expect(count >= 6)
        #expect(count <= GalleryListSkeletonMetrics.maximumGridPlaceholderCount)
        #expect(count.isMultiple(of: columns))
    }
}
