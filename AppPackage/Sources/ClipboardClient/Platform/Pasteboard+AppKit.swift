#if canImport(AppKit)
import AnimatedImageFeature
import AppKit
import AppTools

// Phase 26 decides when the macOS app reads the pasteboard: a programmatic read may prompt the user on macOS, so this
// value only answers the calls the shared code makes today and adds no new read of its own.
extension ClipboardClient {
    public static let live: Self = .init(
        url: {
            let pasteboard = NSPasteboard.general
            if pasteboard.canReadObject(forClasses: [NSURL.self], options: nil),
               let url = pasteboard.readObjects(forClasses: [NSURL.self], options: nil)?.first as? URL {
                return url
            }
            return URL(string: pasteboard.string(forType: .string) ?? "")
        },
        changeCount: {
            NSPasteboard.general.changeCount
        },
        saveText: { text in
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
        },
        saveImage: { (image, isAnimated) in
            if isAnimated {
                DispatchQueue.global(qos: .utility).async {
                    if let data = image.animatedSourceData,
                       let pasteboardType = data.animatedImagePasteboardType {
                        writeData(data, pasteboardType: pasteboardType)
                    } else {
                        writeImage(image)
                    }
                }
            } else {
                writeImage(image)
            }
        },
        saveImageData: { data in
            if let pasteboardType = data.animatedImagePasteboardType {
                writeData(data, pasteboardType: pasteboardType)
                return true
            }
            guard let image = data.decodedImage else {
                return false
            }
            writeImage(image)
            return true
        }
    )
}

private func writeImage(_ image: PlatformImage) {
    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()
    pasteboard.writeObjects([image.native])
}

private func writeData(_ data: Data, pasteboardType: String) {
    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()
    pasteboard.setData(data, forType: NSPasteboard.PasteboardType(pasteboardType))
}
#endif
