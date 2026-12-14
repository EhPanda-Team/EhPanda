#if canImport(UIKit)
import AnimatedImageFeature
import AppTools
import UIKit

extension ClipboardClient {
    public static let live: Self = .init(
        url: {
            if UIPasteboard.general.hasURLs {
                return UIPasteboard.general.url
            } else {
                return URL(string: UIPasteboard.general.string ?? "")
            }
        },
        changeCount: {
            UIPasteboard.general.changeCount
        },
        saveText: { text in
            UIPasteboard.general.string = text
        },
        saveImage: { (image, isAnimated) in
            if isAnimated {
                DispatchQueue.global(qos: .utility).async {
                    if let data = image.animatedSourceData,
                       let pasteboardType = data.animatedImagePasteboardType {
                        UIPasteboard.general.setData(data, forPasteboardType: pasteboardType)
                    } else {
                        UIPasteboard.general.image = image.native
                    }
                }
            } else {
                UIPasteboard.general.image = image.native
            }
        },
        saveImageData: { data in
            if let pasteboardType = data.animatedImagePasteboardType {
                UIPasteboard.general.setData(data, forPasteboardType: pasteboardType)
                return true
            }
            guard let image = data.decodedImage else {
                return false
            }
            UIPasteboard.general.image = image.native
            return true
        }
    )
}
#endif
