import AppFeature

#if os(macOS)
import AppKit

/// The macOS application delegate: the same store and launch sequence as the UIKit delegate. The window, the menu and
/// the download session hand-off are wired in Phase 26 (D-13, D-22).
final class AppDelegate: NSObject, NSApplicationDelegate {
    let launch: AppLaunch

    override init() {
        launch = MainActor.assumeIsolated { AppLaunch() }
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { launch.finishLaunching() }
    }
}
#else
import UIKit

final class AppDelegate: UIResponder, UIApplicationDelegate {
    let launch: AppLaunch

    override init() {
        launch = AppLaunch()
        super.init()
    }

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        launch.finishLaunching()
        return true
    }

    func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        AppLaunch.handleEventsForBackgroundURLSession(identifier, completionHandler: completionHandler)
    }
}
#endif
