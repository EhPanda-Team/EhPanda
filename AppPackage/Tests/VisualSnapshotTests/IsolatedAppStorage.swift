import Foundation
import XCTest

extension XCTestCase {
    /// A fresh plain-named app-storage suite whose persistent domain and backing `.plist` file are removed when the
    /// case tears down: the XCTest counterpart of TestingSupport's `.isolatedAppStorage` trait, which this target
    /// cannot link. Not `UserDefaults.inMemory`, whose suite is file-backed and goes stale under parallel load. Each
    /// call gives a suite of its own, so a capture loop keeps one per coordinate.
    func makeIsolatedAppStorage() throws -> UserDefaults {
        let suiteName = "isolated-app-storage-\(UUID().uuidString)"
        let appStorage = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        addTeardownBlock {
            if let defaults = UserDefaults(suiteName: suiteName) {
                defaults.removePersistentDomain(forName: suiteName)
                defaults.synchronize()
            }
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
        return appStorage
    }
}
