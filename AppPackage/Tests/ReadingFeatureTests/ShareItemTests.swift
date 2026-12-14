import AppTools
import CoreGraphics
import Foundation
import ImageIO
@testable import ReadingFeature
import Testing
import TestingSupport

/// The share sheet takes what `associatedValue` returns, so it must be the platform image itself, not the
/// `PlatformImage` value that holds it.
@Suite(.isolatedAppStorage)
struct ShareItemTests {
    private static func pngData() throws -> Data {
        let context = try #require(CGContext(
            data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 0, green: 1, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        let bitmap = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, bitmap, nil)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    @Test
    func theImageItemHandsOverTheIdenticalPlatformImage() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData()))
        let shared = ReadingReducer.ShareItem.image(image).associatedValue
        let handedOver = try #require(shared as? PlatformImage.Native)
        #expect(handedOver === image.native)
        #expect(!(shared is PlatformImage))
    }

    @Test
    func theDataItemHandsOverTheSameBytes() throws {
        let data = try Self.pngData()
        let shared = ReadingReducer.ShareItem.data(data).associatedValue
        #expect(shared as? Data == data)
    }
}
