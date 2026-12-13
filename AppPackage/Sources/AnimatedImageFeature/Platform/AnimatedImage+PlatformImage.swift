public import AppTools
public import Foundation
import SDWebImage
public import SwiftUI

// SDWebImage declares `sd_isAnimated`, `sd_imageData()` and the animated image provider on both the UIKit and the
// AppKit image class, so one body serves every platform. The file sits in `Platform/` because it is the only place
// that reaches the image through those SDWebImage categories instead of the shared vocabulary.

extension PlatformImage {
    public var hasAnimatedFrames: Bool {
        sd_isAnimated
    }

    public var animatedSourceData: Data? {
        // Prefer the original downloaded bytes so GIF/APNG/WebP keep their source format.
        if let data = (self as? any SDAnimatedImageProvider)?.animatedImageData {
            return data
        }

        // `sd_imageData()` can preserve animated formats that SDWebImage knows how to export.
        if let data = sd_imageData(), data.animatedImagePasteboardType != nil {
            return data
        }

        guard hasAnimatedFrames else {
            return nil
        }

        // Last resort for generated animated UIImages that no longer carry source bytes.
        return sd_imageData(as: .webP, compressionQuality: 1, firstFrameOnly: false)
    }
}
