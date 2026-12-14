import AppTools
import CoreGraphics
import Foundation
import ImageIO
import Testing
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// The neutral image vocabulary: what shared code reads and draws through `PlatformImage` on every platform.
struct PlatformImageTests {
    private static func bitmap(width: Int, height: Int) throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return try #require(context.makeImage())
    }

    /// A bitmap whose left half is red and right half blue, so a crop shows which region it took.
    private static func splitBitmap(width: Int, height: Int) throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
        context.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        context.fill(CGRect(x: width / 2, y: 0, width: width - width / 2, height: height))
        return try #require(context.makeImage())
    }

    private static func pngData(width: Int, height: Int) throws -> Data {
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try bitmap(width: width, height: height), nil)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    /// A JPEG of `width` by `height` pixels whose EXIF orientation says it is shown turned a quarter (orientation 6,
    /// "right"): the file's bitmap is `width` wide, the picture it shows is `height` wide.
    private static func rotatedJPEGData(width: Int, height: Int) throws -> Data {
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil))
        let properties = [kCGImagePropertyOrientation: 6] as CFDictionary
        CGImageDestinationAddImage(destination, try bitmap(width: width, height: height), properties)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    /// Whether the pixel at a column and row of the image's bitmap is mostly red or mostly blue (the bitmap's colour
    /// space may shift a byte by a few steps), row 0 at the top.
    private static func hue(of image: CGImage, column: Int, row: Int) throws -> String {
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let drawn = pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
            context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return context != nil
        }
        #expect(drawn)
        let start = (row * image.width + column) * 4
        let (red, blue) = (pixels[start], pixels[start + 2])
        return red > 200 && blue < 50 ? "red" : blue > 200 && red < 50 ? "blue" : "neither"
    }

    /// The alpha of the pixel at a column and row of the image's bitmap, row 0 at the top.
    private static func alpha(of image: CGImage, column: Int, row: Int) throws -> UInt8 {
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let drawn = pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
            context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return context != nil
        }
        #expect(drawn)
        return pixels[(row * image.width + column) * 4 + 3]
    }

    @Test
    func theNativeBridgeHoldsTheSameImageObject() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData(width: 8, height: 6)))
        let rebuilt = PlatformImage(native: image.native)
        #expect(rebuilt.native === image.native)
        #expect(rebuilt == image)
        #expect(rebuilt.pixelSize == CGSize(width: 8, height: 6))
    }

    @Test
    func imageDataDecodesToAnImageOfThePixelSize() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData(width: 8, height: 6)))
        #expect(image.pixelSize == CGSize(width: 8, height: 6))
    }

    @Test
    func theOrientationOfAnImageIsAppliedToItsPixelSize() throws {
        // The file holds 24 by 16 pixels and shows them turned a quarter: a reader lays the page out at 16 by 24.
        let image = try #require(PlatformImage(imageData: Self.rotatedJPEGData(width: 24, height: 16)))
        #expect(image.pixelSize == CGSize(width: 16, height: 24))
    }

    /// A one-page PDF of `width` by `height` points, made by Core Graphics.
    private static func pdfData(width: Double, height: Double) throws -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: width, height: height)
        let consumer = try #require(CGDataConsumer(data: data))
        let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
        context.beginPDFPage(nil)
        context.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        context.fill(box)
        context.endPDFPage()
        context.closePDF()
        return data as Data
    }

    private static func svgData(width: String) -> Data {
        Data("""
        <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="10">\
        <rect width="10" height="10" fill="red"/></svg>
        """.utf8)
    }

    // A reader page is a bitmap: a vector file (macOS decodes these through `NSImage(data:)`, iOS does not) has no
    // pixels to count and draws at any size it declares, so it gives no image on either platform.
    @Test(arguments: ["300", "1e20", "1e300"])
    func anSVGGivesNoImage(width: String) {
        #expect(PlatformImage(imageData: Self.svgData(width: width)) == nil)
    }

    @Test
    func aPDFPageGivesNoImage() throws {
        #expect(PlatformImage(imageData: try Self.pdfData(width: 200, height: 100)) == nil)
    }

    @Test
    func everyBitmapFormatStillDecodes() throws {
        for type in ["public.png", "public.jpeg", "com.compuserve.gif", "public.tiff", "com.microsoft.bmp"] {
            let data = NSMutableData()
            let destination = try #require(CGImageDestinationCreateWithData(data, type as CFString, 1, nil))
            CGImageDestinationAddImage(destination, try Self.bitmap(width: 20, height: 12), nil)
            #expect(CGImageDestinationFinalize(destination))
            let image = try #require(PlatformImage(imageData: data as Data), "\(type)")
            #expect(image.pixelSize == CGSize(width: 20, height: 12), "\(type)")
        }
    }

    // An image a decoder library made from a server's bytes: the native image of a vector file (macOS decodes one with
    // `NSImage(data:)`, iOS has none) is no image here either, and the one of a bitmap is.
    @Test(arguments: ["300", "1e20"])
    func aVectorImageFromADecoderIsRefused(width: String) {
        let native = PlatformImage.Native(data: Self.svgData(width: width))
        #expect(native.flatMap({ PlatformImage(decoded: $0) }) == nil)
    }

    @Test
    func aPDFPageFromADecoderIsRefused() throws {
        let native = PlatformImage.Native(data: try Self.pdfData(width: 200, height: 100))
        #expect(native.flatMap({ PlatformImage(decoded: $0) }) == nil)
    }

    @Test
    func aBitmapFromADecoderIsKept() throws {
        let native = try #require(PlatformImage.Native(data: Self.pngData(width: 8, height: 6)))
        let image = try #require(PlatformImage(decoded: native))
        #expect(image.native === native)
        #expect(image.pixelSize == CGSize(width: 8, height: 6))
    }

    @Test
    func bytesThatAreNotAnImageGiveNoImage() {
        #expect(PlatformImage(imageData: Data("not an image".utf8)) == nil)
    }

    @Test
    func theBitmapIsReadBackThroughTheNeutralMember() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData(width: 8, height: 6)))
        let bitmap = try #require(image.cgImageValue)
        #expect((bitmap.width, bitmap.height) == (8, 6))
    }

    @Test
    func anImageMadeFromABitmapKeepsItsPixels() throws {
        let image = PlatformImage(platformCGImage: try Self.bitmap(width: 5, height: 7))
        #expect(image.pixelSize == CGSize(width: 5, height: 7))
        #expect(image.cgImageValue?.width == 5)
    }

    @Test
    func aCropHasTheRequestedSize() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData(width: 20, height: 10)))
        let crop = try #require(image.cropping(size: CGSize(width: 8, height: 4), offset: CGSize(width: 2, height: 1)))
        #expect(crop.pixelSize == CGSize(width: 8, height: 4))
    }

    @Test
    func aCropOfAnImageMadeFromABitmapTakesTheRequestedRegion() throws {
        // The red half is columns 0 to 3, the blue half columns 4 to 7: a crop of columns 2 to 5 holds both.
        let image = PlatformImage(platformCGImage: try Self.splitBitmap(width: 8, height: 4))
        let crop = try #require(image.cropping(to: CGRect(x: 2, y: 1, width: 4, height: 2)))
        #expect(crop.pixelSize == CGSize(width: 4, height: 2))
        let bitmap = try #require(crop.cgImageValue)
        #expect((bitmap.width, bitmap.height) == (4, 2))
        let columns = try (0..<4).map({ try Self.hue(of: bitmap, column: $0, row: 1) })
        #expect(columns == ["red", "red", "blue", "blue"])
    }

    @Test
    func aCropOutsideTheImageGivesNoImage() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData(width: 20, height: 10)))
        #expect(image.cropping(size: CGSize(width: 4, height: 4), offset: CGSize(width: 100, height: 100)) == nil)
    }

    @Test
    func roundedCornersMakeTheCornerPixelsTransparentAndKeepTheCenter() throws {
        let image = try #require(PlatformImage(imageData: Self.pngData(width: 24, height: 24)))
        let rounded = try #require(image.withRoundedCorners(radius: 10))
        let bitmap = try #require(rounded.cgImageValue)
        #expect(rounded.pixelSize == image.pixelSize)
        for (column, row) in [(0, 0), (23, 0), (0, 23), (23, 23)] {
            #expect(try Self.alpha(of: bitmap, column: column, row: row) == 0)
        }
        #expect(try Self.alpha(of: bitmap, column: 12, row: 12) == 255)
    }

    @Test
    func roundedCornersOfAnImageMadeFromABitmapKeepItsPixels() throws {
        let image = PlatformImage(platformCGImage: try Self.bitmap(width: 24, height: 24))
        let rounded = try #require(image.withRoundedCorners(radius: 10))
        let bitmap = try #require(rounded.cgImageValue)
        #expect((bitmap.width, bitmap.height) == (24, 24))
        #expect(rounded.pixelSize == CGSize(width: 24, height: 24))
        #expect(try Self.alpha(of: bitmap, column: 0, row: 0) == 0)
        #expect(try Self.alpha(of: bitmap, column: 12, row: 12) == 255)
    }
}
