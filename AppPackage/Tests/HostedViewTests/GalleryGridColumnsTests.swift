import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import GalleryListComponents
import Sharing
import SwiftUI
import Testing
import UIKit

/// The columns of the gallery grid at the widths iPhones have, and the card a cell of it lifts into.
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryGridColumnsTests {
    /// The portrait widths of the iPhones, from the narrowest the app runs on to the widest.
    private nonisolated static let widths: [CGFloat] = [375, 390, 402, 420, 440]
    private static let height: CGFloat = 800
    /// The grid's padding on each side.
    private static let padding: CGFloat = 16

    private func makeGallery(gid: String) -> Gallery {
        Gallery(
            gid: gid,
            token: "tok-\(gid)",
            title: "Sample Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 24,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    /// The frames of the grid's first two tiles, without the second when it is not laid out.
    private func tileFrames(width: CGFloat, textSize: DynamicTypeSize) throws -> [CGRect] {
        let galleries = ["6001", "6002"].map({ makeGallery(gid: $0) })
        return try withIsolatedAppStorage(named: "GalleryGridColumnsTests") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
            } operation: {
                let list = GalleryList(
                    displayMode: .grid,
                    galleries: galleries,
                    pageNumber: nil,
                    loadingState: .idle,
                    footerLoadingState: .idle
                )
                .environment(\.dynamicTypeSize, textSize)

                return try AccessibilityElements.read(
                    of: list, size: CGSize(width: width, height: Self.height)
                ) { elements in
                    galleries.compactMap { gallery in
                        let identifier = AccessibilityIdentifiers.galleryListItem(id: gallery.id)
                        return elements
                            .first(where: { AccessibilityElements.identifier(of: $0) == identifier })?
                            .accessibilityFrame
                    }
                }
            }
        }
    }

    @Test(arguments: GalleryGridColumnsTests.widths, [DynamicTypeSize.large, .xxxLarge])
    func everyIPhoneWidthShowsTwoColumnsBelowTheAccessibilitySizes(
        width: CGFloat, textSize: DynamicTypeSize
    ) throws {
        let frames = try tileFrames(width: width, textSize: textSize)

        try #require(frames.count == 2, "Both tiles of the first row must be laid out.")
        #expect(abs(frames[0].minY - frames[1].minY) < 1, "The tiles must share a row: \(frames)")
        #expect(frames[0].maxX < frames[1].minX, "The tiles must stand side by side: \(frames)")
    }

    @Test(arguments: GalleryGridColumnsTests.widths)
    func anAccessibilitySizeShowsOneColumn(width: CGFloat) throws {
        let frames = try tileFrames(width: width, textSize: .accessibility1)

        let first = try #require(frames.first)
        #expect(abs(first.width - (width - 2 * Self.padding)) < 1, "The tile must fill the row: \(first)")
    }

    /// A one-column cell of a 402 pt iPhone, and the room the system gave its preview there.
    @Test
    func theLiftedCardOfAOneColumnCellIsScaledIntoTheRoomItIsGiven() throws {
        let cell = CGSize(width: 370, height: 900)
        let room = CGSize(width: 364, height: 574)
        let card = GalleryLiftedCard(cellSize: cell) {
            VStack {
                Text(verbatim: "Top").accessibilityIdentifier("top")
                Spacer()
                Text(verbatim: "Bottom").accessibilityIdentifier("bottom")
            }
            .frame(height: cell.height)
        }
        .environment(\.dynamicTypeSize, .accessibility3)
        let controller = UIHostingController(rootView: card)

        let fitted = controller.sizeThatFits(in: room)
        #expect(fitted.width <= room.width && fitted.height <= room.height, "The card must fit: \(fitted)")
        // With room to spare it keeps the cell's own size, padded 12.
        let natural = controller.sizeThatFits(in: CGSize(width: 2_000, height: 2_000))
        #expect(abs(natural.width - 394) < 1 && abs(natural.height - 924) < 1, "Not the card's size: \(natural)")

        let window = CGRect(origin: .zero, size: room).insetBy(dx: -1, dy: -1)
        try AccessibilityElements.read(of: card.ignoresSafeArea(), size: room) { elements in
            for identifier in ["top", "bottom"] {
                let element = try #require(
                    elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier })
                )
                #expect(window.contains(element.accessibilityFrame), "\(identifier) of the card is cut off.")
            }
        }
    }
}
