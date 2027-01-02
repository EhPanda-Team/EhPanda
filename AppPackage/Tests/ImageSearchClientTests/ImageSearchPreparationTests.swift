import AppModels
import CoreFoundation
import CoreGraphics
import Foundation
import ImageIO
@testable import ImageSearchClient
import Testing
import UniformTypeIdentifiers

@Suite
struct ImageSearchPreparationTests {
    @Test
    func similarityScanStripsMetadataAndNormalizesOrientationToNeutralJPEG() throws {
        let sourceData = try makeImageData(
            type: .jpeg,
            width: 120,
            height: 80,
            properties: [
                kCGImagePropertyOrientation: 6,
                kCGImagePropertyExifDictionary: [
                    kCGImagePropertyExifDateTimeOriginal: "2027:01:01 12:00:00",
                    kCGImagePropertyExifLensModel: "Secret Camera Lens"
                ],
                kCGImagePropertyGPSDictionary: [
                    kCGImagePropertyGPSLatitude: 35.6762,
                    kCGImagePropertyGPSLongitude: 139.6503
                ],
                kCGImagePropertyTIFFDictionary: [
                    kCGImagePropertyTIFFMake: "SecretMake",
                    kCGImagePropertyTIFFModel: "SecretModel"
                ],
                kCGImagePropertyIPTCDictionary: [
                    kCGImagePropertyIPTCObjectName: "PrivatePhotoName"
                ]
            ]
        )

        let prepared = try ImageSearchPreparation.prepare(rawData: sourceData, useSimilarityScan: true)

        #expect(prepared.payload.filename == "image.jpg")
        #expect(prepared.payload.mimeType == "image/jpeg")
        #expect(!prepared.previewData.isEmpty)

        let outputSource = try #require(CGImageSourceCreateWithData(prepared.payload.data as CFData, nil))
        #expect(CGImageSourceGetType(outputSource) as String? == UTType.jpeg.identifier)

        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(outputSource, 0, nil) as? [CFString: Any])
        assertStrippedMetadata(properties)

        if let orientation = properties[kCGImagePropertyOrientation] as? Int {
            #expect(orientation == 1)
        }

        // Source 120x80 with EXIF orientation 6 (90 deg CW) bakes into 80x120 upright pixels.
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 80)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 120)

        let previewSource = try #require(CGImageSourceCreateWithData(prepared.previewData as CFData, nil))
        let previewProps = try #require(
            CGImageSourceCopyPropertiesAtIndex(previewSource, 0, nil) as? [CFString: Any]
        )
        assertStrippedMetadata(previewProps)
    }

    @Test
    func similarityScanDownscalesOversizedImagesTo2048Pixels() throws {
        let oversized = try makeImageData(type: .png, width: 2400, height: 1600)

        let prepared = try ImageSearchPreparation.prepare(rawData: oversized, useSimilarityScan: true)
        let outputSource = try #require(CGImageSourceCreateWithData(prepared.payload.data as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(outputSource, 0, nil) as? [CFString: Any])

        let width = try #require(properties[kCGImagePropertyPixelWidth] as? Int)
        let height = try #require(properties[kCGImagePropertyPixelHeight] as? Int)
        #expect(max(width, height) == ImageSearchPreparation.similarityMaxPixelSize)
        #expect(width == 2048)
        #expect(height <= 1366)
    }

    @Test(arguments: [
        (UTType.jpeg, "image.jpg", "image/jpeg"),
        (UTType.png, "image.png", "image/png"),
        (UTType.gif, "image.gif", "image/gif")
    ])
    func exactFileModePassesCompatibleOriginalsUntouchedWithNeutralFilename(
        utType: UTType,
        expectedFilename: String,
        expectedMimeType: String
    ) throws {
        let original = try makeImageData(type: utType, width: 64, height: 48)

        let prepared = try ImageSearchPreparation.prepare(rawData: original, useSimilarityScan: false)

        #expect(prepared.payload.data == original)
        #expect(prepared.payload.filename == expectedFilename)
        #expect(prepared.payload.mimeType == expectedMimeType)
        #expect(!prepared.previewData.isEmpty)
    }

    @Test
    func exactFileModeRefusesUnsupportedFormatWithoutSilentConversion() throws {
        let tiffData = try makeImageData(type: .tiff, width: 32, height: 32)

        #expect(throws: ImageSearchError.exactFileRefused) {
            try ImageSearchPreparation.prepare(rawData: tiffData, useSimilarityScan: false)
        }
    }

    @Test
    func exactFileModeRefusesOversizedCompatibleFile() throws {
        var oversizedJPEG = try makeImageData(type: .jpeg, width: 32, height: 32)
        let extraCount = ImageSearchPreparation.maxExactFileBytes - oversizedJPEG.count + 1_024
        oversizedJPEG.append(Data(repeating: 0, count: extraCount))

        #expect(throws: ImageSearchError.exactFileRefused) {
            try ImageSearchPreparation.prepare(rawData: oversizedJPEG, useSimilarityScan: false)
        }
    }

    @Test(arguments: [true, false])
    func rejectsEmptyOrCorruptDataAsRefusedFile(useSimilarityScan: Bool) {
        #expect(throws: ImageSearchError.refusedFile) {
            try ImageSearchPreparation.prepare(rawData: Data(), useSimilarityScan: useSimilarityScan)
        }
        #expect(throws: ImageSearchError.refusedFile) {
            try ImageSearchPreparation.prepare(
                rawData: Data("not-an-image".utf8),
                useSimilarityScan: useSimilarityScan
            )
        }
    }

    private func makeImageData(
        type: UTType,
        width: Int,
        height: Int,
        properties: [CFString: Any]? = nil
    ) throws -> Data {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let context = try #require(
            CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            )
        )
        context.setFillColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1.0)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let cgImage = try #require(context.makeImage())

        let data = try #require(CFDataCreateMutable(nil, 0))
        let destination = try #require(
            CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil)
        )
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary?)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private func assertStrippedMetadata(_ properties: [CFString: Any]) {
        let allowedStructuralExifKeys: Set<String> = [
            kCGImagePropertyExifColorSpace as String,
            kCGImagePropertyExifPixelXDimension as String,
            kCGImagePropertyExifPixelYDimension as String
        ]
        if let exif = properties[kCGImagePropertyExifDictionary] as? [String: Any] {
            #expect(Set(exif.keys).isSubset(of: allowedStructuralExifKeys))
            #expect(exif[kCGImagePropertyExifDateTimeOriginal as String] == nil)
            #expect(exif[kCGImagePropertyExifLensModel as String] == nil)
            #expect(exif[kCGImagePropertyExifUserComment as String] == nil)
        }
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
        #expect(properties[kCGImagePropertyIPTCDictionary] == nil)
        if let tiff = properties[kCGImagePropertyTIFFDictionary] as? [String: Any] {
            #expect(tiff[kCGImagePropertyTIFFMake as String] == nil)
            #expect(tiff[kCGImagePropertyTIFFModel as String] == nil)
            #expect(tiff[kCGImagePropertyTIFFSoftware as String] == nil)
        }
    }
}
