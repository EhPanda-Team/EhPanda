import AppTools
import Foundation
import Kingfisher

/// What Kingfisher may decode for the app: a bitmap, never a vector image.
///
/// On macOS Kingfisher decodes any bytes it does not recognize with `NSImage(data:)`, which also reads SVG and PDF.
/// A vector image has no pixels: its size comes from the file (an SVG can declare `width="1e20"`), Kingfisher's cache
/// cost reads it through `Int(_:)` and traps, and a PDF page is drawn at its declared size to measure it. On iOS and
/// visionOS `UIImage(data:)` refuses the same bytes, so a cover, preview, comment or tag image that is not a bitmap
/// gives no image there. These options give macOS the same rule, once, in `KingfisherManager.shared.defaultOptions`,
/// which every `KFImage` starts from, and they reuse the one bitmap check of `PlatformImage` (T-21-70).
///
/// The processor and the serializer have the empty identifier of Kingfisher's default processor, so no cache key
/// changes and the app's own lookups by key (`isCached`, `removeImage`, `cachedImage`) keep finding what a view cached.
enum KingfisherDecoding {
    /// The options `KingfisherManager.shared.defaultOptions` carries: none on iOS and visionOS, whose decoder already
    /// has the rule, so what they decode and cache is unchanged.
    static var options: KingfisherOptionsInfo {
        #if os(macOS)
        [.processor(BitmapOnlyImageProcessor()), .cacheSerializer(BitmapOnlyCacheSerializer())]
        #else
        []
        #endif
    }
}

/// Kingfisher's default processor, refusing an image that is not a bitmap.
struct BitmapOnlyImageProcessor: ImageProcessor {
    /// The default processor's own, so processed images keep the keys they had.
    let identifier = DefaultImageProcessor.default.identifier

    func process(item: ImageProcessItem, options: KingfisherParsedOptionsInfo) -> KFCrossPlatformImage? {
        guard let image = DefaultImageProcessor.default.process(item: item, options: options),
              PlatformImage(decoded: image) != nil else { return nil }
        return image
    }
}

/// Kingfisher's default cache serializer, refusing to read back an image that is not a bitmap.
struct BitmapOnlyCacheSerializer: CacheSerializer {
    var producesDecodableImageData: Bool { DefaultCacheSerializer.default.producesDecodableImageData }

    func data(with image: KFCrossPlatformImage, original: Data?) -> Data? {
        DefaultCacheSerializer.default.data(with: image, original: original)
    }

    func image(with data: Data, options: KingfisherParsedOptionsInfo) -> KFCrossPlatformImage? {
        guard let image = DefaultCacheSerializer.default.image(with: data, options: options),
              PlatformImage(decoded: image) != nil else { return nil }
        return image
    }
}
