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
/// after launch. The delegates only forward to it (D-22).
enum AppLaunch {
    @MainActor static func makeStore() -> StoreOf<AppReducer> {
        #if DEBUG
        let configuration = UITestAutomation.prepare(environment: ProcessInfo.processInfo.environment)
        #endif
        return Store(initialState: .init(), reducer: AppReducer.init) { dependencies in
            #if DEBUG
            if let configuration, configuration.shouldUseVisualTestHost {
                UITestAutomation.configureVisualTestHost(
                    &dependencies, firstLaunch: configuration.firstLaunchPreset, appStorage: .inMemory
                )
            }
            #endif
        }
    }

    @MainActor static func finishLaunching(store: StoreOf<AppReducer>) {
        // Crash reporting starts first, so that a crash anywhere later in launch is still caught. It neither
        // waits for nor depends on the analytics choice, because crash reports are not analytics data. The
        // start rule itself refuses Debug builds, test hosts and builds without a DSN.
        CrashReporter.start()
        if !AppInfo.isTesting {
            store.send(.appDelegate(.onLaunchFinish))
        }
    }
}
