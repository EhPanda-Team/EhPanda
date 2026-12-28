#if canImport(UIKit)
public import SwiftUI

public struct ActivityView: View {
    private var activityItems: [Any]

    public init(activityItems: [Any]) {
        self.activityItems = activityItems
    }

    public var body: some View {
        ActivityViewRepresentable(activityItems: activityItems)
    }
}

private struct ActivityViewRepresentable: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Self.Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Self.Context) {}
}
#else
import AppKit
import AppTools
import Foundation
import ImageIO
import Resources
public import SwiftUI
import UniformTypeIdentifiers

/// Shares URLs, `Data`, `NSImage`, or `PlatformImage` items on macOS via temporary files and `ShareLink`.
public struct ActivityView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var preparedURLs: [URL]

    public init(activityItems: [Any]) {
        _preparedURLs = State(initialValue: Self.prepareShareURLs(from: activityItems))
    }

    public var body: some View {
        if preparedURLs.isEmpty {
            EmptyView()
        } else {
            VStack(spacing: 16) {
                ShareLink(items: preparedURLs)
                Button(.RLocalizable.cancel, role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(24)
        }
    }

    private static func prepareShareURLs(from items: [Any]) -> [URL] {
        items.compactMap({ prepareShareURL(from: $0) })
    }

    private static func prepareShareURL(from item: Any) -> URL? {
        if let url = item as? URL {
            return url
        }
        if let data = item as? Data {
            return writeTemporaryFile(data: data, pathExtension: detectedExtension(for: data))
        }
        if let platformImage = item as? PlatformImage {
            return writeImageToTemporaryURL(platformImage.native)
        }
        if let image = item as? NSImage {
            return writeImageToTemporaryURL(image)
        }
        return nil
    }

    private static func writeImageToTemporaryURL(_ image: NSImage) -> URL? {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
           let pngData = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:]) {
            return writeTemporaryFile(data: pngData, pathExtension: "png")
        }
        if let tiffData = image.tiffRepresentation {
            return writeTemporaryFile(data: tiffData, pathExtension: "tiff")
        }
        return nil
    }

    private static func detectedExtension(for data: Data) -> String {
        guard !data.isEmpty,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let identifier = CGImageSourceGetType(source) as String?,
              let type = UTType(identifier)
        else {
            return "bin"
        }
        if type == .jpeg {
            return "jpg"
        }
        return type.preferredFilenameExtension ?? "png"
    }

    private static func writeTemporaryFile(data: Data, pathExtension: String) -> URL? {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "EhPandaShare", directoryHint: .isDirectory)
        let fileURL = directory.appending(path: "\(UUID().uuidString).\(pathExtension)")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
            return fileURL
        } catch {
            return nil
        }
    }
}
#endif
