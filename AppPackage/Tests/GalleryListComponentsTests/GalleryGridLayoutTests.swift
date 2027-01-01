import GalleryListComponents
import SwiftUI
import Testing
import TestingSupport

@MainActor
@Suite(.isolatedAppStorage)
struct GalleryGridLayoutTests {
    struct ColumnCase: Sendable {
        let name: String
        let gridWidth: CGFloat
        let minimumCellWidth: CGFloat
        let columnSpacing: CGFloat
        let dynamicTypeSize: DynamicTypeSize
        let keepsTwoColumns: Bool?
        let expectedColumns: Int
    }

    private nonisolated static let cases: [ColumnCase] = [
        ColumnCase(
            name: "visionOS full window (1280 pt minus 24 pt side margins)",
            gridWidth: 1232,
            minimumCellWidth: 192,
            columnSpacing: 16,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 6
        ),
        ColumnCase(
            name: "visionOS full window (1280 pt minus 16 pt side margins)",
            gridWidth: 1248,
            minimumCellWidth: 192,
            columnSpacing: 16,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 6
        ),
        ColumnCase(
            name: "visionOS split detail beside 320 pt sidebar (960 pt minus 24 pt side margins)",
            gridWidth: 912,
            minimumCellWidth: 192,
            columnSpacing: 16,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 4
        ),
        ColumnCase(
            name: "visionOS split detail beside 320 pt sidebar (960 pt minus 16 pt side margins)",
            gridWidth: 928,
            minimumCellWidth: 192,
            columnSpacing: 16,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 4
        ),
        ColumnCase(
            name: "iPhone 402 pt (370 pt grid) keeps 2 columns at large",
            gridWidth: 370,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .large,
            keepsTwoColumns: true,
            expectedColumns: 2
        ),
        ColumnCase(
            name: "iPhone 402 pt drops to 1 column at accessibility1",
            gridWidth: 370,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .accessibility1,
            keepsTwoColumns: true,
            expectedColumns: 1
        ),
        ColumnCase(
            name: "iPad 402 pt (keepsTwoColumns: false) fits 1 column",
            gridWidth: 370,
            minimumCellWidth: 180,
            columnSpacing: 12,
            dynamicTypeSize: .large,
            keepsTwoColumns: false,
            expectedColumns: 1
        )
    ]

    @Test(arguments: GalleryGridLayoutTests.cases)
    func columnCountMatchesPlatformGeometry(_ testCase: ColumnCase) {
        let count = GalleryGridLayout.columnCount(
            forWidth: testCase.gridWidth,
            minimumCellWidth: testCase.minimumCellWidth,
            columnSpacing: testCase.columnSpacing,
            dynamicTypeSize: testCase.dynamicTypeSize,
            keepsTwoColumns: testCase.keepsTwoColumns
        )
        #expect(count == testCase.expectedColumns, "\(testCase.name)")
    }

    @Test
    func platformSpacingAndMinimumCellWidthConstantsMatchSpec() {
        #if os(visionOS)
        #expect(GalleryGridLayout.minimumCellWidth == 192)
        #expect(GalleryGridLayout.columnSpacing == 16)
        #expect(GalleryGridLayout.rowSpacing == 24)
        #else
        #expect(GalleryGridLayout.minimumCellWidth == 180)
        #expect(GalleryGridLayout.columnSpacing == 12)
        #expect(GalleryGridLayout.rowSpacing == 16)
        #endif

        let columns = GalleryGridLayout.columns(
            minimumCellWidth: GalleryGridLayout.minimumCellWidth,
            gridWidth: 1232,
            dynamicTypeSize: .large,
            keepsTwoColumns: false
        )
        #expect(columns.count == 1)
        #expect(columns.first?.spacing == GalleryGridLayout.columnSpacing)
        #expect(columns.first?.alignment == .top)
    }
}
