#if !os(macOS)
import Foundation

package enum PlatformTorrentSaver {
    static func save(fileName _: String, data _: Data) async -> FileSaveResult {
        .failed("Unavailable")
    }
}
#endif
