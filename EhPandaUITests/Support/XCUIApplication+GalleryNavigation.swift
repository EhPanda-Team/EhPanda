import AutomationIdentifiers
import CoreGraphics
import XCTest

@MainActor
extension XCUIApplication {
    /// The bar's layout menu, whatever element type it reports.
    func galleryLayoutPicker(scope: String) -> XCUIElement {
        descendants(matching: .any)[AccessibilityIdentifiers.galleryLayout(scope: scope)].firstMatch
    }

    @discardableResult
    func requireLibraryNavigationTitle(
        _ source: String, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        let sidebar = descendants(matching: .any)[AccessibilityIdentifiers.libraryCategories].firstMatch
        let menu = descendants(matching: .any)[AccessibilityIdentifiers.libraryTitleMenu].firstMatch
        var readyNavigation: XCUIElement?
        var usesSidebar = false
        // Layout can change while the native bar appears. Choose the presentation anew on every sample, and
        // only retain it once its matching native title and controls are actually ready.
        let ready: () -> Bool = {
            let hasSidebar = sidebar.exists
            let navigation = self.navigationBars[hasSidebar ? source : "Library"]
            guard navigation.exists, navigation.staticTexts[source].isHittable else { return false }
            if hasSidebar, source == "Downloads" {
                // All Downloads has no selected folder link; its content identifies the selected source.
                let list = self.descendants(matching: .any)[AccessibilityIdentifiers.downloadsGalleryList]
                guard list.firstMatch.exists else { return false }
            } else if hasSidebar {
                let categories = sidebar.descendants(matching: .any).matching(
                    NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityIdentifiers.libraryFavoritesPrefix)
                )
                guard categories.allElementsBoundByIndex.contains(where: { $0.isSelected && $0.isHittable }) else {
                    return false
                }
            } else {
                guard menu.exists, menu.isHittable else { return false }
            }
            usesSidebar = hasSidebar
            readyNavigation = navigation
            return true
        }
        // Each sample is several snapshots of the hierarchy, 1 to 9 seconds apiece on a hosted runner: a 15-second wait
        // took one sample of a Library title that stood ready (run 4, iPhone AX5).
        // The message is built only when the wait gives up, so a passing wait costs nothing more.
        XCTAssertTrue(
            Polling.wait(ready),
            "Library's native title and selected source did not become ready. "
                + screenState(source: source, sidebar: sidebar),
            file: file, line: line
        )
        let navigation = readyNavigation ?? navigationBars[sidebar.exists ? source : "Library"]
        XCTAssertTrue(navigation.exists, file: file, line: line)
        if !usesSidebar {
            XCTAssertTrue(menu.exists, file: file, line: line)
            XCTAssertTrue(menu.isHittable, file: file, line: line)
        }
        XCTAssertTrue(navigation.staticTexts[source].isHittable, file: file, line: line)
        return navigation
    }

    /// What was on screen when a wait for the Library's title gave up: the selected tab, and which of the sidebar,
    /// the `Library` navigation bar and the source's navigation bar existed. A launch that never left its first tab
    /// then reads differently from one that reached Library and lost its title.
    private func screenState(source: String, sidebar: XCUIElement) -> String {
        let tabBar = tabBars.firstMatch
        let selectedTab: String
        if tabBar.exists {
            let selected = tabBar.buttons.allElementsBoundByIndex.first(where: { $0.isSelected })
            selectedTab = selected.map({ "\"\($0.label)\"" }) ?? "none selected"
        } else {
            selectedTab = "no tab bar"
        }
        return "Selected tab: \(selectedTab); "
            + "library-categories exists: \(sidebar.exists); "
            + "\"Library\" navigation bar exists: \(navigationBars["Library"].exists); "
            + "\"\(source)\" navigation bar exists: \(navigationBars[source].exists)."
    }

    func returnFromGalleryDetail(file: StaticString = #filePath, line: UInt = #line) {
        let detail = descendants(matching: .any)[AccessibilityIdentifiers.galleryView].firstMatch
        XCTAssertTrue(detail.waitForExistence(timeout: 10), file: file, line: line)
        let close = descendants(matching: .any)["Close"].firstMatch
        let back = descendants(matching: .any)["BackButton"].firstMatch
        if close.exists {
            close.tapWhenHittable("Close gallery detail", file: file, line: line)
        } else if back.exists {
            back.tapWhenHittable("Return from gallery detail", file: file, line: line)
        } else {
            // A native floating sheet dismisses through its surrounding dimming surface.
            let window = windows.firstMatch
            let panel = detail.frame
            let bounds = window.frame
            let origin = window.coordinate(withNormalizedOffset: .zero)
            if panel.minX > bounds.minX {
                origin.withOffset(CGVector(dx: (panel.minX - bounds.minX) / 2, dy: bounds.height / 2)).tap()
            } else if panel.minY > bounds.minY {
                origin.withOffset(CGVector(dx: bounds.width / 2, dy: (panel.minY - bounds.minY) / 2)).tap()
            } else {
                XCTFail("Gallery detail exposes neither a return control nor a floating-sheet margin.",
                        file: file, line: line)
                return
            }
        }
        XCTAssertTrue(detail.waitForNonExistence(timeout: 10), "Detail must actually close.", file: file, line: line)
    }

    func enterGallerySelectionMode(
        in navBar: XCUIElement, file: StaticString = #filePath, line: UInt = #line
    ) {
        let overflow = navBar.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
        overflow.tapWhenHittable("More", file: file, line: line)
        let start = buttons.matching(
            NSPredicate(
                format: "identifier == %@ OR label == %@",
                AccessibilityIdentifiers.gallerySelectionStart,
                "Select"
            )
        ).firstMatch
        start.tapWhenHittable("Select", file: file, line: line)
        XCTAssertTrue(
            buttons[AccessibilityIdentifiers.gallerySelectionConfirm].firstMatch.waitForExistence(timeout: 10),
            "Selection confirmation button did not appear.",
            file: file,
            line: line
        )
    }
}
