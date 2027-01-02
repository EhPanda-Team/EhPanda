import AgeAssuranceClient
import AppLaunchAutomationClient
import AppModels
import AppTools
public import ComposableArchitecture
import CrashReporting
import DownloadClient
public import Foundation
import LibraryClient
import Observation
import OSLogExt
import Resources
import Sharing
import SwiftUI
import UpdaterClient

private let logger = Logger(category: .init(describing: AppDelegateReducer.self))

@Reducer
struct AppDelegateReducer {
    @ObservableState
    struct State: Equatable {}

    enum Action: Equatable {
        case onLaunchFinish
        case didBecomeActive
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

            case .didBecomeActive:
                return .none
            }
        }
    }
}

// MARK: Launch

public enum MacWindowSceneID {
    public static let main = "main"
    public static let firstLaunch = "first-launch"
    public static let login = "login"
    public static let errorInfo = "error-info"
    public static let newDawn = "new-dawn"
    public static let reader = "reader"
}

public enum MacWindowTitle {
    public static var login: LocalizedStringResource { .RLocalizable.login }
    public static var error: LocalizedStringResource { .error }
    public static var newDawn: LocalizedStringResource { .newDawn }
}

public struct QuitConfirmationCopy: Equatable, Sendable {
    public let title: String
    public let message: String
    public let confirmTitle: String
    public let cancelTitle: String

    public init(title: String, message: String, confirmTitle: String, cancelTitle: String) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
    }
}

@Observable
@MainActor
final class MacUpdaterController {
    private(set) var canCheckForUpdates = false
    private let updaterClient: UpdaterClient
    private var observationTask: Task<Void, Never>?

    init(updaterClient: UpdaterClient) {
        self.updaterClient = updaterClient
        self.canCheckForUpdates = updaterClient.canCheckForUpdates()
    }

    func startObserving() {
        guard observationTask == nil else { return }
        canCheckForUpdates = updaterClient.canCheckForUpdates()
        observationTask = Task { [weak self, updaterClient] in
            for await value in updaterClient.canCheckForUpdatesStream() {
                guard !Task.isCancelled else { break }
                self?.canCheckForUpdates = value
            }
        }
    }

    func stopObserving() {
        observationTask?.cancel()
        observationTask = nil
    }

    func checkForUpdates() {
        updaterClient.checkForUpdates()
    }
}

/// The launch work every platform's application delegate shares: the store it hands the root view and the first steps
/// after launch. The app shell's delegates only forward to it, so no public declaration of this module names
/// a UIKit or AppKit application type.
@MainActor public final class AppLaunch {
    @Dependency(\.downloadClient) private var downloadClient
    let store: StoreOf<AppReducer>
    let macUpdater: MacUpdaterController

    public init() {
        // Before the first view: a `KFImage` copies the image library's default options when it is made.
        LibraryClient.installImageDecodingRules()
        #if DEBUG
        let configuration = UITestAutomation.prepare(environment: AppLaunchAutomation.launchEnvironment())
        let skipsAgeAssurance = AppInfo.isTesting || configuration != nil
        let resolvedUpdaterClient: UpdaterClient = skipsAgeAssurance
            ? .noop
            : Dependency(\.updaterClient).wrappedValue
        #else
        let skipsAgeAssurance = false
        let resolvedUpdaterClient = Dependency(\.updaterClient).wrappedValue
        #endif
        macUpdater = MacUpdaterController(updaterClient: resolvedUpdaterClient)
        var initialState = AppReducer.State()
        initialState.isAgeAssurancePending = !skipsAgeAssurance
        store = Store(initialState: initialState, reducer: AppReducer.init) { dependencies in
            if skipsAgeAssurance {
                dependencies.ageAssuranceClient = .noop
                dependencies.updaterClient = .noop
            }
            #if DEBUG
            if let configuration, configuration.shouldUseVisualTestHost {
                UITestAutomation.configureVisualTestHost(
                    &dependencies, firstLaunch: configuration.firstLaunchPreset, appStorage: .inMemory
                )
            }
            #endif
        }
    }

    public var canCheckForUpdates: Bool {
        macUpdater.canCheckForUpdates
    }

    public func checkForUpdates() {
        macUpdater.checkForUpdates()
    }

    public var isFirstLaunchComplete: Bool {
        store.firstLaunch.step == .complete
    }

    public var isAgeRestricted: Bool {
        store.isAgeRestricted
    }

    public var isAgeAssuranceBlocked: Bool {
        store.isAgeAssuranceBlocked
    }

    public var quitConfirmationCopy: QuitConfirmationCopy {
        QuitConfirmationCopy(
            title: String(localized: .quitDownloadsTitle),
            message: String(localized: .quitDownloadsMessage),
            confirmTitle: String(localized: .quitDownloadsConfirm),
            cancelTitle: String(localized: .RLocalizable.cancel)
        )
    }

    public func finishLaunching() {
        // Crash reporting starts first, so that a crash anywhere later in launch is still caught. It neither
        // waits for nor depends on the analytics choice, because crash reports are not analytics data. The
        // start rule itself refuses Debug builds, test hosts and builds without a DSN.
        CrashReporter.start()
        AirCrashReceiver.start()
        if !AppInfo.isTesting {
            #if os(macOS)
            macUpdater.startObserving()
            #endif
            store.send(.appDelegate(.onLaunchFinish))
        }
    }

    public func didBecomeActive() {
        if !AppInfo.isTesting {
            store.send(.appDelegate(.didBecomeActive))
        }
    }

    public func hasActiveDownloads() -> Bool {
        guard store.isUnlocked, store.didRunDeferredLaunch else { return false }
        return downloadClient.hasActiveDownloads()
    }

    public func pauseActiveDownloadsForQuit() async {
        guard store.isUnlocked, store.didRunDeferredLaunch else { return }
        await downloadClient.pauseActiveDownloadsForQuit()
    }

    public func flushReadingProgressForQuit() {
        store.send(.flushMacReaderSessions)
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
