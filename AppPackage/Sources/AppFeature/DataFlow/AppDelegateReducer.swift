import AppModels
import AppTools
public import ComposableArchitecture
import CrashReporting
import DownloadClient
import Foundation
import LibraryClient
import OSLogExt
import Sharing
import SwiftUI

private let logger = Logger(category: .init(describing: AppDelegateReducer.self))

@Reducer
struct AppDelegateReducer {
    @ObservableState
    struct State: Equatable {}

    enum Action: Equatable {
        case onLaunchFinish
    }

    @Dependency(\.libraryClient) private var libraryClient

    var body: some Reducer<State, Action> {
        Reduce { _, action in
            switch action {
            case .onLaunchFinish:
                return .merge(
                    // Enforce the browsing-history cap once per launch (in-session upserts never trim).
                    // Runs off the launch path as a background effect — decoding + re-encoding up to
                    // 1,000 entries shouldn't block `didFinishLaunching`; nothing reads history at start.
                    .run { _ in
                        @Shared(.galleryHistory) var galleryHistory
                        $galleryHistory.withLock({ $0.pruneToHistoryCap() })
                    },
                    // The analytics SDK no longer starts here; it waits behind `AppReducer`'s first-launch gate.
                    .run(operation: { _ in libraryClient.initializeWebImage() })
                )
            }
        }
    }
}

// MARK: Launch

/// The launch work every platform's application delegate shares: the store it hands the root view and the first steps
/// after launch. The app shell's delegates only forward to it (D-22), so no public declaration of this module names
/// a UIKit or AppKit application type.
@MainActor public final class AppLaunch {
    let store: StoreOf<AppReducer>

    public init() {
        // Before the first view: a `KFImage` copies the image library's default options when it is made.
        LibraryClient.installImageDecodingRules()
        #if DEBUG
        let configuration = UITestAutomation.prepare(environment: ProcessInfo.processInfo.environment)
        #endif
        store = Store(initialState: .init(), reducer: AppReducer.init) { dependencies in
            #if DEBUG
            if let configuration, configuration.shouldUseVisualTestHost {
                UITestAutomation.configureVisualTestHost(
                    &dependencies, firstLaunch: configuration.firstLaunchPreset, appStorage: .inMemory
                )
            }
            #endif
        }
    }

    public func finishLaunching() {
        // Crash reporting starts first, so that a crash anywhere later in launch is still caught. It neither
        // waits for nor depends on the analytics choice, because crash reports are not analytics data. The
        // start rule itself refuses Debug builds, test hosts and builds without a DSN.
        CrashReporter.start()
        AirCrashReceiver.start()
        if !AppInfo.isTesting {
            store.send(.appDelegate(.onLaunchFinish))
        }
    }

    /// The system woke the app for events of a background download session: keep its completion handler until the
    /// session has delivered them.
    public static func handleEventsForBackgroundURLSession(
        _ identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        DownloadBackgroundSessionEvents.setCompletionHandler(completionHandler, for: identifier)
    }
}
