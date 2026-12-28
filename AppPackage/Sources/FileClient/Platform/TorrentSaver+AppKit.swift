#if os(macOS)
import AppKit
import Foundation
import UniformTypeIdentifiers

package enum PlatformTorrentSaver {
    @MainActor
    static func save(fileName: String, data: Data) async -> FileSaveResult {
        let panel = NSSavePanel()
        let torrentType = UTType(filenameExtension: "torrent") ?? .data
        panel.allowedContentTypes = [torrentType]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.nameFieldStringValue = FileClient.sanitizedTorrentFileName(fileName)

        let response: NSApplication.ModalResponse
        if let window = NSApplication.shared.keyWindow {
            response = await panel.beginSheetModal(for: window)
        } else {
            response = await panel.begin()
        }

        guard response == .OK, let url = panel.url else {
            return .cancelled
        }

        do {
            try data.write(to: url, options: .atomic)
            return .saved
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}
#endif
