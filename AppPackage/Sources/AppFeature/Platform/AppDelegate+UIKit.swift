#if canImport(UIKit)
public import ComposableArchitecture
import DownloadClient
public import UIKit

public class AppDelegate: UIResponder, UIApplicationDelegate {
    let store: StoreOf<AppReducer>

    public override init() {
        store = AppLaunch.makeStore()
        super.init()
    }

    public func application(
        _ application: UIApplication, didFinishLaunchingWithOptions
            launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        AppLaunch.finishLaunching(store: store)
        return true
    }

    public func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        DownloadBackgroundSessionEvents.setCompletionHandler(
            completionHandler,
            for: identifier
        )
    }
}
#endif
