#if !os(macOS)
import Foundation
import Photos

package enum PlatformImageSaver {
    static func save(data: Data, suggestedFileName _: String?) async -> ImageSaveResult {
        await saveToPhotoLibrary(data: data)
    }

    static func saveToPhotoLibrary(data: Data, bundle: Bundle = .main) async -> ImageSaveResult {
        guard bundle.object(forInfoDictionaryKey: "NSPhotoLibraryAddUsageDescription") != nil else {
            return .failed
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }
            return .saved
        } catch {
            // The caller presents the existing save-failed notification.
            return .failed
        }
    }
}
#endif
