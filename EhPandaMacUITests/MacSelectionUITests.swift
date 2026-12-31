import AutomationIdentifiers
import CryptoKit
import XCTest

@MainActor
final class MacSelectionUITests: MacAppTestCase {
    func testFavoritesFinderSelectionMenuAndAlert() throws {
        let app = try launchStubbedApp(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "favorites",
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session"
        ])
        let window = mainWindow(in: app)

        // D-01: macOS exposes no Select or Confirm selection-mode button.
        XCTAssertFalse(window.buttons[AccessibilityIdentifiers.gallerySelectionStart].exists)
        XCTAssertFalse(window.buttons[AccessibilityIdentifiers.gallerySelectionConfirm].exists)

        let first = window.buttons[AccessibilityIdentifiers.galleryListItem(id: "1001")].firstMatch
        let second = window.buttons[AccessibilityIdentifiers.galleryListItem(id: "1002")].firstMatch
        clickWhenHittable(first, name: "First favorite")
        XCTAssertFalse(window.descendants(matching: .any)[AccessibilityIdentifiers.galleryView].firstMatch.exists)
        XCTAssertTrue(first.isSelected)

        XCUIElement.perform(withKeyModifiers: .command) {
            second.click()
        }
        XCTAssertTrue(first.isSelected)
        XCTAssertTrue(second.isSelected)

        second.rightClick()
        let removeItem = window.menuItems["Remove from Favorites"].firstMatch
        clickWhenHittable(removeItem, name: "Remove from Favorites menu item")

        let alert = window.sheets.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: Self.settleTimeout))
        XCTAssertTrue(alert.staticTexts["Remove 2 Favorites?"].exists)
        clickWhenHittable(alert.buttons["Cancel"].firstMatch, name: "Cancel remove alert")
        XCTAssertTrue(alert.waitForNonExistence(timeout: Self.settleTimeout))

        window.typeKey("a", modifierFlags: .command)
        window.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(waitForCondition { !first.isSelected && !second.isSelected })
    }

    func testDownloadsFinderSelectionMenuAndAlert() throws {
        let root = try makeDownloads()
        addTeardownBlock {
            do {
                try FileManager.default.removeItem(at: root)
            } catch {
                XCTFail("Unable to remove test-owned downloads: \(error)")
            }
        }
        let app = try launchStubbedApp(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "downloads",
            "EHPANDA_UITEST_DOWNLOAD_ROOT": root.path()
        ])
        let window = mainWindow(in: app)

        // D-01: macOS exposes no Select or Confirm selection-mode button.
        XCTAssertFalse(window.buttons[AccessibilityIdentifiers.gallerySelectionStart].exists)
        XCTAssertFalse(window.buttons[AccessibilityIdentifiers.gallerySelectionConfirm].exists)

        let first = window.buttons[AccessibilityIdentifiers.downloadGallery(gid: "9101")].firstMatch
        let second = window.buttons[AccessibilityIdentifiers.downloadGallery(gid: "9102")].firstMatch
        clickWhenHittable(first, name: "First download")
        XCTAssertTrue(first.isSelected)

        XCUIElement.perform(withKeyModifiers: .command) {
            second.click()
        }
        XCTAssertTrue(first.isSelected)
        XCTAssertTrue(second.isSelected)

        second.rightClick()
        let deleteItem = window.menuItems["Delete 2 Downloads"].firstMatch
        clickWhenHittable(deleteItem, name: "Delete 2 Downloads menu item")

        let alert = window.sheets.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: Self.settleTimeout))
        XCTAssertTrue(alert.staticTexts["Delete 2 Downloads?"].exists)
        clickWhenHittable(alert.buttons["Cancel"].firstMatch, name: "Cancel delete alert")
        XCTAssertTrue(alert.waitForNonExistence(timeout: Self.settleTimeout))

        window.typeKey("a", modifierFlags: .command)
        window.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(waitForCondition { !first.isSelected && !second.isSelected })
    }

    private func makeDownloads() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path: "MacSelectionUITest-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        // Minimal 1x1 PNG bytes so no external bundle resource is required.
        let cover = Data([
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
            0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
            0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
            0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
            0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
            0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
            0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
            0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
            0x42, 0x60, 0x82
        ])
        let hash = SHA256.hash(data: cover).map({ String(format: "%02x", $0) }).joined()
        for index in 1...2 {
            let gid = String(9100 + index)
            let folder = root.appending(path: "Inbox/[\(gid)_library] Library Download \(index)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let manifest: [String: Any] = [
                "gid": gid, "host": "E-Hentai", "token": "library",
                "title": "Library Download \(index)", "category": "Image Set", "language": "English",
                "uploader": "Fixture Studio", "tags": [], "postedDate": 0, "rating": 4.5,
                "pages": ["1": hash, "2": hash]
            ]
            try JSONSerialization.data(withJSONObject: manifest).write(to: folder.appending(path: "manifest.json"))
            try cover.write(to: folder.appending(path: "\(gid)_library_cover.png"))
            for page in 1...2 {
                try cover.write(to: folder.appending(path: "\(gid)_library_\(page).png"))
            }
        }
        return root
    }
}
