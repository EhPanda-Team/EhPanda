public import AppModels
import CoreFoundation
import CoreGraphics
public import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Transient, memory-only image payload and small preview data prepared for File Search.
public struct PreparedImageSearch: Equatable, Sendable {
    public let payload: ImageSearchUploadPayload
    public let previewData: Data

    public init(
        payload: ImageSearchUploadPayload,
        previewData: Data
    ) {
        self.payload = payload
        self.previewData = previewData
    }
}

/// Platform-neutral image normalization, EXIF/GPS/TIFF/IPTC stripping, and exact-file validation.
public enum ImageSearchPreparation: Sendable {
    public static let maxExactFileBytes = 10 * 1024 * 1024
    public static let similarityMaxPixelSize = 2048
    public static let previewMaxPixelSize = 400

    private struct ExactFileFormat: Sendable {
        let filename: String
        let mimeType: String
    }

    public static func prepare(
        rawData: Data,
        useSimilarityScan: Bool
    ) throws(ImageSearchError) -> PreparedImageSearch {
        guard !rawData.isEmpty,
              let source = CGImageSourceCreateWithData(rawData as CFData, nil),
              CGImageSourceGetCount(source) > 0
        else {
            throw .refusedFile
        }

        if useSimilarityScan {
            let uploadData = try encodeStrippedJPEG(
                from: source,
                maxPixelSize: similarityMaxPixelSize,
                quality: 0.85
            )
            let previewData = try encodeStrippedJPEG(
                from: source,
                maxPixelSize: previewMaxPixelSize,
                quality: 0.8
            )
            return PreparedImageSearch(
                payload: ImageSearchUploadPayload(
                    data: uploadData,
                    filename: "image.jpg",
                    mimeType: "image/jpeg"
                ),
                previewData: previewData
            )
        }

        guard let typeIdentifier = CGImageSourceGetType(source) as String?,
              let utType = UTType(typeIdentifier),
              let format = exactFileFormat(for: utType),
              rawData.count <= maxExactFileBytes
        else {
            throw .exactFileRefused
        }

        let previewData = try encodeStrippedJPEG(
            from: source,
            maxPixelSize: previewMaxPixelSize,
            quality: 0.8
        )
        return PreparedImageSearch(
            payload: ImageSearchUploadPayload(
                data: rawData,
                filename: format.filename,
                mimeType: format.mimeType
            ),
            previewData: previewData
        )
    }

    private static func encodeStrippedJPEG(
        from source: CGImageSource,
        maxPixelSize: Int,
        quality: Double
    ) throws(ImageSearchError) -> Data {
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            thumbnailOptions as CFDictionary
        ) else {
            throw .refusedFile
        }

        guard let destinationData = CFDataCreateMutable(nil, 0),
              let destination = CGImageDestinationCreateWithData(
                  destinationData,
                  UTType.jpeg.identifier as CFString,
                  1,
                  nil
              )
        else {
            throw .refusedFile
        }

        let nullMetadata: Any = kCFNull as Any
        let destinationProperties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
            kCGImagePropertyOrientation: 1,
            kCGImagePropertyExifDictionary: nullMetadata,
            kCGImagePropertyGPSDictionary: nullMetadata,
            kCGImagePropertyTIFFDictionary: nullMetadata,
            kCGImagePropertyIPTCDictionary: nullMetadata
        ]
        CGImageDestinationAddImage(destination, cgImage, destinationProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw .refusedFile
        }
        return destinationData as Data
    }

    private static func exactFileFormat(for utType: UTType) -> ExactFileFormat? {
        if utType.conforms(to: .jpeg) {
            return ExactFileFormat(filename: "image.jpg", mimeType: "image/jpeg")
        }
        if utType.conforms(to: .png) {
            return ExactFileFormat(filename: "image.png", mimeType: "image/png")
        }
        if utType.conforms(to: .gif) {
            return ExactFileFormat(filename: "image.gif", mimeType: "image/gif")
        }
        if utType.conforms(to: .webP) {
            return ExactFileFormat(filename: "image.webp", mimeType: "image/webp")
        }
        return nil
    }
}
