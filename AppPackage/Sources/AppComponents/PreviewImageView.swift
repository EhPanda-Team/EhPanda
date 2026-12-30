import AppModels
import AppTools
public import ImageIO
import Kingfisher
public import SwiftUI

public struct PreviewImageView: View {
    private let originalURL: URL?
    private let maxPixelSize: CGFloat
    private let usesCompactPlaceholder: Bool
    // Three pixels per point at the detail grid's roughly 220-point maximum preview width.
    public static let defaultMaxPixelSize: CGFloat = 660

    public init(
        originalURL: URL?,
        maxPixelSize: CGFloat = PreviewImageView.defaultMaxPixelSize,
        usesCompactPlaceholder: Bool = false
    ) {
        self.originalURL = originalURL
        self.maxPixelSize = maxPixelSize
        self.usesCompactPlaceholder = usesCompactPlaceholder
    }

    public var body: some View {
        if let originalURL, originalURL.isFileURL {
            LocalPreviewImageView(fileURL: originalURL, maxPixelSize: maxPixelSize) {
                Placeholder(
                    style: .activity(
                        ratio: Defaults.ImageSize.previewAspect,
                        isCompact: usesCompactPlaceholder
                    )
                )
            }
        } else {
            let (url, modifier) = PreviewResolver.getPreviewConfigs(originalURL: originalURL)
            KFImage.url(
                url,
                cacheKey: url?.stableImageCacheKey
                    ?? originalURL?.stableImageCacheKey
                    ?? originalURL?.absoluteString
            )
            .placeholder {
                Placeholder(
                    style: .activity(
                        ratio: Defaults.ImageSize.previewAspect,
                        isCompact: usesCompactPlaceholder
                    )
                )
            }
            .imageModifier(modifier)
            .fade(duration: 0.25)
            .resizable()
            .scaledToFit()
        }
    }
}

private struct LocalPreviewImageView<Placeholder: View>: View {
    private let fileURL: URL
    private let maxPixelSize: CGFloat
    private let placeholder: Placeholder

    @State private var thumbnail: PlatformImage?

    init(
        fileURL: URL,
        maxPixelSize: CGFloat,
        @ContentBuilder placeholder: () -> Placeholder
    ) {
        self.fileURL = fileURL
        self.maxPixelSize = maxPixelSize
        self.placeholder = placeholder()
    }

    private var cacheKey: String {
        let resourceValues: URLResourceValues?
        do {
            resourceValues = try fileURL.resourceValues(forKeys: [
                .contentModificationDateKey,
                .fileSizeKey
            ])
        } catch {
            // File metadata only invalidates the preview cache; when it is unavailable the
            // stable file path alone remains the cache key.
            resourceValues = nil
        }
        let modificationStamp = resourceValues?.contentModificationDate?
            .timeIntervalSinceReferenceDate ?? .zero
        let fileSize = resourceValues?.fileSize ?? 0
        return "\(fileURL.path(percentEncoded: false))#\(Int(maxPixelSize))#\(fileSize)#\(modificationStamp)"
    }

    var body: some View {
        Group {
            if let thumbnail {
                Image(platformImage: thumbnail)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 5))
            } else {
                placeholder
            }
        }
        // D-02 exception candidate: same shape as the reader's image loader — `.task(id:)` is used
        // for its *cancellation*, which `loadThumbnail()` relies on below (`Task.isCancelled`) so a
        // cell scrolled off screen sheds its in-flight decode instead of piling up un-sheddable
        // work during fast scrolling. This is a store-less component reused across every grid, so
        // there is no single owning reducer to move the load into, and the cache key it is keyed on
        // is derived from file metadata read here in the view.
        // reason: store-less thumbnail cell relies on .task(id:) cancellation when scrolled off screen.
        // swiftlint:disable:next lifecycle_modifiers
        .task(id: cacheKey) {
            await loadThumbnail()
        }
    }

    @MainActor
    private func loadThumbnail() async {
        if let cachedThumbnail = LocalPreviewThumbnailCache.shared.image(forKey: cacheKey) {
            thumbnail = cachedThumbnail
            return
        }

        // Decode off the main actor via `@concurrent`; awaiting it directly (instead
        // of a detached task) lets the SwiftUI `.task` cancellation propagate, so a
        // cell that scrolls off screen sheds its in-flight decode rather than piling
        // up un-sheddable work during fast scrolling.
        let generatedThumbnail = await LocalPreviewThumbnailGenerator.make(
            fileURL: fileURL,
            maxPixelSize: maxPixelSize
        )

        guard !Task.isCancelled else { return }
        if let generatedThumbnail {
            LocalPreviewThumbnailCache.shared.store(generatedThumbnail, forKey: cacheKey)
        }
        thumbnail = generatedThumbnail
    }

}

private enum LocalPreviewThumbnailGenerator {
    @concurrent
    static func make(fileURL: URL, maxPixelSize: CGFloat) async -> PlatformImage? {
        guard !Task.isCancelled,
              let imageSource = CGImageSourceCreateWithURL(fileURL as CFURL, nil) else {
            return nil
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: false,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(Int(maxPixelSize.rounded(.up)), 1)
        ]

        guard !Task.isCancelled,
              let imageRef = CGImageSourceCreateThumbnailAtIndex(
                imageSource,
                .zero,
                options as CFDictionary
              ) else {
            return nil
        }

        return PlatformImage(platformCGImage: imageRef)
    }
}

@MainActor
private final class LocalPreviewThumbnailCache {
    static let shared = LocalPreviewThumbnailCache()

    /// `NSCache` holds objects, and `PlatformImage` is a value, so each entry is boxed.
    private final class Entry {
        let image: PlatformImage

        init(_ image: PlatformImage) {
            self.image = image
        }
    }

    private let cache = NSCache<NSString, Entry>()

    func image(forKey key: String) -> PlatformImage? {
        cache.object(forKey: key as NSString)?.image
    }

    func store(_ image: PlatformImage, forKey key: String) {
        cache.setObject(Entry(image), forKey: key as NSString)
    }
}
