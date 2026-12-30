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
        if let suiteDefaults = UserDefaults(suiteName: name) {
            suiteDefaults.removePersistentDomain(forName: name)
            suiteDefaults.synchronize()
        }
        #if os(macOS)
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/defaults")
        process.arguments = ["delete", name]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            // Fall through to removeItem if defaults CLI cannot be launched.
        }
        #endif
        let preferencesURL = URL.libraryDirectory.appending(
            path: "Preferences/\(name).plist",
            directoryHint: .notDirectory
        )
        do {
            try FileManager.default.removeItem(at: preferencesURL)
        } catch CocoaError.fileNoSuchFile {
            // The suite may never have flushed a backing plist to disk.
        }
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    func removeBestEffort() {
        do {
            try remove()
        } catch {
            // Best-effort fallback in defer blocks; explicit `try store.remove()` checks errors on success paths.
        }
    }
}
