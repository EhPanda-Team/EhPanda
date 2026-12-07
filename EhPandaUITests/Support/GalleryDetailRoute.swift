import AutomationIdentifiers
import XCTest

/// A gallery's Detail screen as stages: pushed, loaded, then its content. Each stage has its own wait and its own
/// failure message, so a run that stalls says which stage stalled, as `ColdReaderRoute` does for the way to the reader.
///
/// `gallery_view` is there as soon as Detail is pushed, long before the gallery has loaded: the screen's scroll view,
/// its loading indicator and its error view all carry the identifier, and an XCUITest query enumerates the two overlays
/// even while the screen hides them from assistive technologies (`GalleryOverlayAccessibilityTests`), so that the
/// loading indicator "exists" before and after the load. A test that waited for the identifier and then gave the
/// gallery's title a few seconds measured the load, which kept Detail on "Loading…" for 6 s on a hosted runner.
/// Detail reveals its content, and with it hit testing, when the gallery has loaded (`revealed(_:)`), so the content
/// taking touches is the signal that loading ended. Measured with a gallery that answers after 8 s: the scroll view
/// reports `isHittable == false` and the loading indicator `true` until the answer, then the reverse.
@MainActor
extension XCUIApplication {
    /// The per-stage budget: the suite's wait for one transition (`requireElement`'s timeout, and each stage of
    /// `ColdReaderRoute`).
    private static let detailStageTimeout: TimeInterval = 15

    /// Waits for the Detail screen, then for its gallery to finish loading, then for `title` within `titleTimeout`,
    /// the wait a test gave it before. The content is returned even when a wait gave up, like `requireElement`, so the
    /// test goes on to its own checks.
    @discardableResult
    func requireLoadedGalleryDetail(
        title: String = UITestConstants.primaryMarkerTitle,
        titleTimeout: TimeInterval = 5,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let detail = descendants(matching: .scrollView)
            .matching(identifier: AccessibilityIdentifiers.galleryView).firstMatch
        let titleButton = buttons[title].firstMatch

        let presentedStart = Date()
        let presented = XCTContext.runActivity(named: "Detail: wait for the Detail screen") { _ in
            detail.waitForExistence(timeout: Self.detailStageTimeout)
        }
        guard presented else {
            XCTFail(
                "EhPanda did not present \(AccessibilityIdentifiers.galleryView) within "
                    + "\(Self.seconds(since: presentedStart)) s.",
                file: file, line: line
            )
            return detail
        }
        let presentedSeconds = Self.seconds(since: presentedStart)

        let loadedStart = Date()
        let loaded = XCTContext.runActivity(named: "Detail: wait for the gallery to load") { _ in
            detail.waitUntilHittable(timeout: Self.detailStageTimeout)
        }
        guard loaded else {
            XCTFail(
                "The Detail screen was presented (after \(presentedSeconds) s) but its gallery did not finish loading "
                    + "within \(Self.seconds(since: loadedStart)) s: its content never took touches. "
                    + "The title exists: \(titleButton.exists).",
                file: file, line: line
            )
            return detail
        }
        let loadedSeconds = Self.seconds(since: loadedStart)

        let titleStart = Date()
        let titleShown = XCTContext.runActivity(named: "Detail: wait for the gallery's title") { _ in
            titleButton.waitForExistence(timeout: titleTimeout)
        }
        XCTAssertTrue(
            titleShown,
            "The gallery loaded (after \(loadedSeconds) s) but its title \"\(title)\" did not render within "
                + "\(Self.seconds(since: titleStart)) s.",
            file: file, line: line
        )
        return detail
    }

    private static func seconds(since start: Date) -> String {
        String(format: "%.1f", Date().timeIntervalSince(start))
    }
}
