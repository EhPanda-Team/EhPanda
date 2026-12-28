#if canImport(AppKit)
import AnimatedImageFeature
import AppKit
import AppTools
import Foundation
import Synchronization

extension ClipboardClient {
    public static let live: Self = .init(
        url: {
            readClipboardURL()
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

private func readClipboardURL() -> URL? {
    let pasteboard = NSPasteboard.general
    guard pasteboard.accessBehavior != .alwaysDeny else { return nil }

    let types = pasteboard.types ?? []
    if types.contains(.URL),
       !pasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]),
       pasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: false]),
       let url = pasteboard.readObjects(
           forClasses: [NSURL.self],
           options: [.urlReadingFileURLsOnly: false]
       )?.first as? URL {
        return url
    }

    guard types.contains(.string),
          containsProbableWebURL(pasteboardName: pasteboard.name)
    else {
        return nil
    }
    return URL(string: pasteboard.string(forType: .string) ?? "")
}

private func containsProbableWebURL(pasteboardName: NSPasteboard.Name) -> Bool {
    let matched = Mutex(false)
    let semaphore = DispatchSemaphore(value: 0)
    Task.detached {
        let pasteboard = NSPasteboard(name: pasteboardName)
        do {
            let patterns = try await pasteboard.detectedPatterns(for: [\.probableWebURL, \.links])
            let hasURLPattern = patterns.contains(\.probableWebURL) || patterns.contains(\.links)
            matched.withLock({ $0 = hasURLPattern })
        } catch {
            matched.withLock({ $0 = false })
        }
        semaphore.signal()
    }
    guard semaphore.wait(timeout: .now() + .seconds(1)) == .success else {
        return false
    }
    return matched.withLock({ $0 })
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
