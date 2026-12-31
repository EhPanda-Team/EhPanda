import CryptoKit
import Foundation
import XCTest

@MainActor
enum SelectionDownloadsFixture {
    static func create(named prefix: String, count: Int, pausedIndices: Set<Int> = []) throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path: "\(prefix)-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let coverURL = try XCTUnwrap(
            Bundle(for: BundleToken.self).url(forResource: "LibraryCover", withExtension: "png")
        )
        let cover = try Data(contentsOf: coverURL)
        let hash = SHA256.hash(data: cover).map({ String(format: "%02x", $0) }).joined()
        for index in 1...count {
            let gid = String(9100 + index)
            let isPaused = pausedIndices.contains(index)
            let pages: [String: String] = isPaused ? ["1": hash, "2": ""] : ["1": hash, "2": hash]
            let folder = root.appending(path: "Inbox/[\(gid)_library] Library Download \(index)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let manifest: [String: Any] = [
                "gid": gid, "host": "E-Hentai", "token": "library", "title": "Library Download \(index)",
                "category": "Image Set", "language": "English", "uploader": "Fixture Studio", "tags": [],
                "postedDate": 0, "rating": 4.5, "pages": pages
            ]
            try JSONSerialization.data(withJSONObject: manifest).write(to: folder.appending(path: "manifest.json"))
            try cover.write(to: folder.appending(path: "\(gid)_library_cover.png"))
            let pageCount = isPaused ? 1 : 2
            for page in 1...pageCount {
                try cover.write(to: folder.appending(path: "\(gid)_library_\(page).png"))
            }
        }
        return root
    }

    static func remove(_ url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            XCTFail("Unable to remove test-owned downloads: \(error)")
        }
    }
}

private final class BundleToken {}
