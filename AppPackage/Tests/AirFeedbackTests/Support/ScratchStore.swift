import Foundation

struct ScratchStore {
    let name = "AirFeedbackTests-\(UUID().uuidString)"

    var folder: URL {
        FileManager.default.temporaryDirectory.appending(path: name, directoryHint: .isDirectory)
    }

    var defaults: @Sendable () -> UserDefaults {
        { [name] in UserDefaults(suiteName: name) ?? .standard }
    }

    func remove() throws {
        defaults().removePersistentDomain(forName: name)
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }
}
