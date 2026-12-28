import AppFeature

#if os(macOS)
import AppKit

/// The macOS application delegate: the same store and launch sequence as the UIKit delegate,
/// adding Dock reopen handling and quit confirmation while downloads are active.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let launch: AppLaunch

    override init() {
        launch = MainActor.assumeIsolated { AppLaunch() }
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { launch.finishLaunching() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        MainActor.assumeIsolated { launch.didBecomeActive() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            let targetID = MainActor.assumeIsolated {
                (launch.isFirstLaunchComplete && !launch.isAgeRestricted)
                    ? MacWindowSceneID.main
                    : MacWindowSceneID.firstLaunch
            }
            if let existing = sender.windows.first(where: { $0.identifier?.rawValue == targetID }) {
                existing.makeKeyAndOrderFront(nil)
                sender.activate(ignoringOtherApps: true)
                return false
            }
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { launch.flushReadingProgressForQuit() }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MainActor.assumeIsolated { launch.flushReadingProgressForQuit() }
        let hasActiveDownloads = MainActor.assumeIsolated { launch.hasActiveDownloads() }
        guard hasActiveDownloads else { return .terminateNow }

        let copy = MainActor.assumeIsolated { launch.quitConfirmationCopy }
        let alert = MainActor.assumeIsolated {
            let alert = NSAlert()
            alert.messageText = copy.title
            alert.informativeText = copy.message
            alert.alertStyle = .warning
            alert.addButton(withTitle: copy.confirmTitle)
            alert.addButton(withTitle: copy.cancelTitle)
            return alert
        }

        if let window = MainActor.assumeIsolated({
            sender.keyWindow ?? sender.mainWindow ?? sender.windows.first(where: { $0.isVisible })
        }) {
            alert.beginSheetModal(for: window) { [launch] response in
                if response == .alertFirstButtonReturn {
                    Task { @MainActor in
                        await launch.pauseActiveDownloadsForQuit()
                        sender.reply(toApplicationShouldTerminate: true)
                    }
                } else {
                    sender.reply(toApplicationShouldTerminate: false)
                }
            }
        } else {
            Task { @MainActor [launch] in
                let response = alert.runModal()
                if response == .alertFirstButtonReturn {
                    await launch.pauseActiveDownloadsForQuit()
                    sender.reply(toApplicationShouldTerminate: true)
                } else {
                    sender.reply(toApplicationShouldTerminate: false)
                }
            }
        }
        return .terminateLater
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
