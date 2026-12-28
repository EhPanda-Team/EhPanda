#if os(macOS)
import AppKit
import Foundation
import UniformTypeIdentifiers

package enum PlatformImageSaver {
    @MainActor
    static func save(data: Data, suggestedFileName: String?) async -> ImageSaveResult {
        let detectedType = ImageExportMetadata.detectedType(for: data)
        let fileName = ImageExportMetadata.suggestedFileName(
            baseName: suggestedFileName,
            data: data
        )

        let panel = NSSavePanel()
        panel.allowedContentTypes = [detectedType]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.nameFieldStringValue = fileName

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
            return .failed
        }
    }

    static func saveToPhotoLibrary(data _: Data, bundle _: Bundle = .main) async -> ImageSaveResult {
        .failed
    }
}
#endif
