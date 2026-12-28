import CoreGraphics
import Foundation
import ImageClient
import ImageIO
import Testing
import UniformTypeIdentifiers

struct ImageSavePanelTests {
    @Test
    func detectsRealImageTypesFromBytes() throws {
        let pngData = try encodedImageData(type: .png)
        let jpegData = try encodedImageData(type: .jpeg)
        let gifData = try encodedImageData(type: .gif)
        let webpData = minimalLosslessWebPData()

        #expect(ImageExportMetadata.detectedType(for: pngData) == .png)
        #expect(ImageExportMetadata.detectedType(for: jpegData) == .jpeg)
        #expect(ImageExportMetadata.detectedType(for: gifData) == .gif)
        #expect(ImageExportMetadata.detectedType(for: webpData) == .webP)
        #expect(ImageExportMetadata.detectedType(for: Data()) == .image)
    }

    @Test
    func buildsAndSanitizesSuggestedFileNames() throws {
        let pngData = try encodedImageData(type: .png)
        let jpegData = try encodedImageData(type: .jpeg)
        let gifData = try encodedImageData(type: .gif)
        let webpData = minimalLosslessWebPData()

        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006", data: pngData) == "4217037-006.png")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006.png", data: pngData) == "4217037-006.png")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006.jpg", data: pngData) == "4217037-006.png")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006", data: jpegData) == "4217037-006.jpg")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006.jpg", data: jpegData) == "4217037-006.jpg")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006", data: webpData) == "4217037-006.webp")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "4217037-006", data: gifData) == "4217037-006.gif")
        #expect(
            ImageExportMetadata.suggestedFileName(baseName: "folder/4217037:006", data: webpData)
                == "folder-4217037-006.webp"
        )
        #expect(ImageExportMetadata.suggestedFileName(baseName: nil, data: pngData) == "image.png")
        #expect(ImageExportMetadata.suggestedFileName(baseName: "   ", data: gifData) == "image.gif")
    }

    @Test
    func noopSaveImageDataReportsFailedAndDoesNotRequirePhotosEntitlement() async throws {
        let pngData = try encodedImageData(type: .png)
        let noopResult = await ImageClient.noop.saveImageData(pngData, "4217037-006")
        #expect(noopResult == .failed)

        #if os(macOS)
        let photoLibrarySaved = await ImageClient.saveImageDataToPhotoLibrary(pngData)
        #expect(photoLibrarySaved == false)
        #endif
    }

    private func encodedImageData(type: UTType) throws -> Data {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = try #require(
            CGContext(
                data: nil,
                width: 2,
                height: 2,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        )
        let cgImage = try #require(context.makeImage())
        let mutableData = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(mutableData, type.identifier as CFString, 1, nil)
        )
        CGImageDestinationAddImage(destination, cgImage, nil)
        #expect(CGImageDestinationFinalize(destination))
        return mutableData as Data
    }

    private func minimalLosslessWebPData() -> Data {
        Data([
            0x52, 0x49, 0x46, 0x46, 0x1A, 0x00, 0x00, 0x00,
            0x57, 0x45, 0x42, 0x50, 0x56, 0x50, 0x38, 0x4C,
            0x0D, 0x00, 0x00, 0x00, 0x2F, 0x00, 0x00, 0x00,
            0x10, 0x07, 0x10, 0x11, 0x11, 0x88, 0x88, 0xFE,
            0x07, 0x00
        ])
    }
}
