#if !os(visionOS)
import AnimatedImageFeature
import AppModels
import AppTools
import ComposableArchitecture
import Foundation
import OSLogExt

private let logger = Logger(category: .init(describing: ReadingView.self))

extension ReadingView {
    func analyzeImageForLiveText(page: Int) {
        guard liveTextHandler.needsAnalysis(page: page) else {
            return
        }
        #if DEBUG
        guard !liveTextHandler.capturesLiveText(gid: store.gallery.gid, page: page) else {
            return
        }
        #endif
        guard let imageURL = store.displayImageURLs[page] else {
            logger.debug("analyzeImageForLiveText URL not found, page: \(page, privacy: .public)")
            return
        }
        if imageURL.isFileURL {
            analyzeLocalImage(at: imageURL, page: page)
            return
        }
        Task {
            await analyzeCachedImageData(
                cacheKeys: imageURL.imageCacheKeys,
                page: page
            )
        }
    }

    /// The downloaded page file's bytes, or nil when it cannot be read.
    ///
    /// Nil is the ordinary "nothing to scan" answer rather than a swallowed error: the caller's
    /// guard already reports an unusable local page through its own debug log, so surfacing the
    /// read error separately would duplicate that one message.
    private func localImageData(at imageURL: URL) -> Data? {
        do {
            return try Data(contentsOf: imageURL)
        } catch {
            return nil
        }
    }

    /// Runs Live Text over a downloaded page file. Animated images are skipped by design
    /// (Live Text scans still images only), so a single non-animating frame is never lifted
    /// out of an animation.
    private func analyzeLocalImage(at imageURL: URL, page: Int) {
        // Local-file loading is an optional Live Text probe; failure skips analysis without affecting reading.
        guard let data = localImageData(at: imageURL),
              !data.isAnimatedImageData,
              let image = data.decodedImage,
              let cgImage = image.cgImageValue
        else {
            logger.debug("analyzeImageForLiveText local image not found, page: \(page, privacy: .public)")
            return
        }

        liveTextHandler.analyzeImage(
            cgImage, size: image.size, page: page, recognitionLanguages:
                store.language?.codes
        )
    }

    /// Runs Live Text over a remote page's cached bytes, read from the owned `DataCache`
    /// (the reader's cache, not Kingfisher's). Animated images are skipped by design
    /// (Live Text scans still images only).
    private func analyzeCachedImageData(cacheKeys: [String], page: Int) async {
        guard let data = await dataCache.data(forKeys: cacheKeys),
              !data.isAnimatedImageData,
              let image = data.decodedImage,
              let cgImage = image.cgImageValue
        else {
            logger.debug("analyzeImageForLiveText image not found, page: \(page, privacy: .public)")
            return
        }

        liveTextHandler.analyzeImage(
            cgImage, size: image.size, page: page, recognitionLanguages:
                store.language?.codes
        )
    }
}
#endif
