import AppModels
import AppTools
import CoreGraphics
import Foundation
import ImageIO
@testable import ReadingFeature
import Testing
import TestingSupport

// The size a reader page records for the image it decoded: the image's pixels as it is drawn, its orientation applied.
@Suite(.isolatedAppStorage)
struct ReaderPixelSizeTests {
    private static func jpegData(width: Int, height: Int, orientation: Int) throws -> Data {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(
            destination, try #require(context.makeImage()), [kCGImagePropertyOrientation: orientation] as CFDictionary
        )
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    @Test
    func anUprightImageGivesItsPixelSize() throws {
        let image = try #require(PlatformImage(imageData: Self.jpegData(width: 24, height: 16, orientation: 1)))
        #expect(image.readerPixelSize == PagePixelSize(width: 24, height: 16))
    }

    @Test
    func anExifRotatedImageGivesTheSizeItIsDrawnAt() throws {
        // Orientation 6 shows the file's 24 by 16 pixels turned a quarter: the page is 16 wide and 24 tall.
        let image = try #require(PlatformImage(imageData: Self.jpegData(width: 24, height: 16, orientation: 6)))
        #expect(image.readerPixelSize == PagePixelSize(width: 16, height: 24))
    }

    @Test
    func anImageMadeFromABitmapGivesTheBitmapSize() throws {
        let context = try #require(CGContext(
            data: nil, width: 9, height: 5, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let image = PlatformImage(platformCGImage: try #require(context.makeImage()))
        #expect(image.readerPixelSize == PagePixelSize(width: 9, height: 5))
    }
}
