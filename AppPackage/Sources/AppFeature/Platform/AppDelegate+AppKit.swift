#if os(macOS)
public import AppKit
public import ComposableArchitecture

/// The Mac application delegate: the same store and launch sequence as the UIKit delegate. The window, the menu and
/// the download session hand-off are wired in Phase 26 (D-13, D-22).
public class AppDelegate: NSObject, NSApplicationDelegate {
    let store: StoreOf<AppReducer>

    public override init() {
        store = MainActor.assumeIsolated { AppLaunch.makeStore() }
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { AppLaunch.finishLaunching(store: store) }
    }
}
#endif
