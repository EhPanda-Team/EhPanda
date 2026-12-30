import Foundation
import Testing

/// Runs `operation` with a fresh plain-named `UserDefaults` suite, and removes both its persistent domain and its
/// backing `.plist` file when `operation` returns or throws.
@MainActor
func withIsolatedAppStorage<Result>(
    named prefix: String = "isolated-app-storage",
    _ operation: (UserDefaults) throws -> Result
) throws -> Result {
    let suiteName = "\(prefix)-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    defaults.removePersistentDomain(forName: suiteName)
    defer {
        removeIsolatedUserDefaultsSuite(defaults, named: suiteName)
    }
    return try operation(defaults)
}

/// Runs `operation` asynchronously with a fresh plain-named `UserDefaults` suite, and removes both its persistent
/// domain and its backing `.plist` file when `operation` returns or throws.
@MainActor
func withIsolatedAppStorage<Result>(
    named prefix: String = "isolated-app-storage",
    _ operation: (UserDefaults) async throws -> Result
) async throws -> Result {
    let suiteName = "\(prefix)-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    defaults.removePersistentDomain(forName: suiteName)
    defer {
        removeIsolatedUserDefaultsSuite(defaults, named: suiteName)
    }
    return try await operation(defaults)
}

/// Removes the persistent domain for `suiteName` on `defaults`, flushes `UserDefaults`, and deletes the backing
/// `.plist` file in `Library/Preferences` so test runs do not leave empty preference files behind.
func removeIsolatedUserDefaultsSuite(_ defaults: UserDefaults, named suiteName: String) {
    defaults.removePersistentDomain(forName: suiteName)
    defaults.synchronize()
    let preferencesURL = URL.libraryDirectory.appending(
        path: "Preferences/\(suiteName).plist",
        directoryHint: .notDirectory
    )
    do {
        try FileManager.default.removeItem(at: preferencesURL)
    } catch CocoaError.fileNoSuchFile {
        // The suite may never have flushed a backing plist to disk.
    } catch {
        // Best-effort cleanup on test teardown; ignore unexpected filesystem errors.
    }
}
