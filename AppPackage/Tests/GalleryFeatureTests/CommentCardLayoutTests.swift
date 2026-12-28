#if canImport(UIKit)
import AppModels
@testable import GalleryFeature
import SwiftUI
import UIKit
import XCTest

@MainActor
final class CommentCardLayoutTests: XCTestCase {
    func testShortCommentWithStackedMetadataKeepsFullRoundedBackground() throws {
        try verifyCard(author: "Comment author with a long name", text: "Short comment.", name: "stacked-short")
    }

    func testShortAuthorAndLongCommentKeepTheSameCardShape() throws {
        try verifyCard(
            author: "A", text: String(repeating: "A longer comment fills the available width. ", count: 8),
            name: "horizontal-long"
        )
    }

    /// The collapsed card (C-8) takes the comment card's size from the same metric at every Dynamic Type step, so a
    /// strip that mixes the two keeps equal cards.
    func testCollapsedCardMatchesTheCommentCardAtEverySize() throws {
        let comment = GalleryComment(
            votedUp: false, votedDown: false, votable: true, editable: false,
            score: "+1", author: "Author", contents: [.init(type: .plainText, text: "Text")],
            commentID: "card-size", commentDate: Date(timeIntervalSince1970: 1_787_409_540)
        )
        let background = Color(uiColor: .systemGray5)
        for size in DynamicTypeSize.allCases {
            let commentCard = try renderedSize(
                GalleryView.CommentCell(comment: comment, backgroundColor: background), size: size
            )
            let collapsedCard = try renderedSize(
                BlockedCommentCard(
                    commentID: comment.commentID, backgroundColor: background, showAction: {}, unblockAction: {}
                ),
                size: size
            )

            XCTAssertEqual(collapsedCard, commentCard, "\(size)")
            XCTAssertEqual(commentCard.width, CommentCardMetrics.width(for: size), "\(size)")
        }
    }

    private func renderedSize(_ view: some View, size: DynamicTypeSize) throws -> CGSize {
        let image = try drawnImage(
            view
                .environment(\.dynamicTypeSize, size)
                .environment(\.locale, Locale(identifier: "en_US")),
            scale: 1
        )
        return CGSize(width: image.width, height: image.height)
    }

    private func verifyCard(author: String, text: String, name: String) throws {
        let comment = GalleryComment(
            votedUp: false, votedDown: false, votable: true, editable: false,
            score: "+283", author: author, contents: [.init(type: .plainText, text: AttributedString(text))],
            commentID: "card-shape", commentDate: Date(timeIntervalSince1970: 1_787_409_540)
        )
        for size in [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5] {
            for scheme in [ColorScheme.light, .dark] {
                let image = try drawnImage(
                    GalleryView.CommentCell(comment: comment, backgroundColor: Color(uiColor: .systemGray5))
                        .environment(\.dynamicTypeSize, size)
                        .environment(\.colorScheme, scheme)
                        .environment(\.locale, Locale(identifier: "en_US")),
                    scale: 2
                )
                let attachment = XCTAttachment(image: UIImage(cgImage: image))
                attachment.name = "Comment card \(name) \(size) \(scheme)"
                attachment.lifetime = .keepAlways
                add(attachment)

                // The card background must reach every straight edge, even when its short text
                // and stacked header have a smaller intrinsic width than the allocated card.
                for point in [
                    CGPoint(x: 1, y: image.height / 2),
                    CGPoint(x: image.width - 2, y: image.height / 2),
                    CGPoint(x: image.width / 2, y: 1),
                    CGPoint(x: image.width / 2, y: image.height - 2)
                ] {
                    XCTAssertEqual(try alpha(image, point: point), 255, "\(name), \(size), \(scheme), \(point)")
                }
                for point in [
                    CGPoint(x: 0, y: 0), CGPoint(x: image.width - 1, y: 0),
                    CGPoint(x: 0, y: image.height - 1), CGPoint(x: image.width - 1, y: image.height - 1)
                ] {
                    XCTAssertEqual(try alpha(image, point: point), 0, "Rounded corner: \(name), \(size), \(scheme)")
                }
            }
        }
    }

    /// Draws `view` with Core Graphics into a bitmap this method owns, at `scale`, and returns it.
    ///
    /// `ImageRenderer.cgImage` is not used: it renders on the GPU and waits for it only so long. A process's first
    /// path fill first builds its GPU pipeline, and when that took 3.2 s on a busy runner, `cgImage` gave up and
    /// returned a blank image without an error. `render(rasterizationScale:)` draws before it returns, on this thread.
    private func drawnImage(_ view: some View, scale: CGFloat) throws -> CGImage {
        let renderer = ImageRenderer(content: view)
        var image: CGImage?
        renderer.render(rasterizationScale: scale) { size, draw in
            let width = Int((size.width * scale).rounded(.up))
            let height = Int((size.height * scale).rounded(.up))
            guard width > 0, height > 0, let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(
                      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                      space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  )
            else { return }
            context.scaleBy(x: scale, y: scale)
            draw(context)
            image = context.makeImage()
        }
        return try XCTUnwrap(image, "The view did not render.")
    }

    private func alpha(_ image: CGImage, point: CGPoint) throws -> UInt8 {
        let pixel = try XCTUnwrap(image.cropping(to: CGRect(origin: point, size: CGSize(width: 1, height: 1))))
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return try XCTUnwrap(context.data).load(fromByteOffset: 3, as: UInt8.self)
    }
}
#endif
