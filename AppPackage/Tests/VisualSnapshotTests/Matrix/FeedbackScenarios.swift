import AirFeedback
import ComposableArchitecture
@testable import FeedbackFeature
@testable import SettingFeature
import SwiftUI
import UIKit
import VisualSnapshotSupport

@MainActor
enum FeedbackScenarios {
    enum FeedbackState {
        case empty
        case filled
        case note
        case detailsConfirmation
        case discardConfirmation
        case sending
        case offline
        case refused
    }

    private static var heldTap: (@MainActor () -> Void)?

    nonisolated private static let diagnosticDetails = DiagnosticDetails(
        appVersion: "1.0.0",
        appBuild: "1",
        deviceModel: "iPhone18,1",
        osVersion: "iOS 27.3",
        locale: "en_US"
    )

    nonisolated static let feedbackClient = FeedbackClient(
        isAvailable: { true },
        details: { diagnosticDetails },
        send: { _ async throws(FeedbackSendFailure) in
            do {
                try await Task.sleep(for: .seconds(3600))
            } catch {
                throw .notDelivered
            }
        }
    )

    static func about() -> AnyView {
        heldTap = nil
        return withDependencies {
            $0.feedbackClient = feedbackClient
        } operation: {
            SettingsScenarios.settings([.about(SettingsScenarios.aboutState)])
        }
    }

    static func feedback(_ kind: FeedbackState) -> AnyView {
        heldTap = nil
        return withDependencies {
            $0.feedbackClient = feedbackClient
        } operation: {
            var about = SettingsScenarios.aboutState
            about.feedback = makeFeedbackState(kind)
            var setting = SettingReducer.State()
            setting.path = StackState([.about(about)])
            let store = Store(initialState: setting, reducer: SettingReducer.init)
            if let id = store.path.ids.first {
                switch kind {
                case .detailsConfirmation:
                    heldTap = {
                        store.send(.path(.element(id: id, action: .about(.feedback(.presented(.sendTapped))))))
                    }
                case .discardConfirmation:
                    heldTap = {
                        store.send(.path(.element(id: id, action: .about(.feedback(.presented(.closeTapped))))))
                    }
                case .empty, .filled, .note, .sending, .offline, .refused:
                    break
                }
            }
            return AnyView(SettingView(store: store))
        }
    }

    static func presentHeldDialog(_ window: UIWindow) async throws {
        let tap = heldTap
        heldTap = nil
        _ = await HostedWindowCapture.settle(window)
        tap?()
        try await RevealStep.awaitDialogPlatter()(window)
    }

    private static func makeFeedbackState(_ kind: FeedbackState) -> FeedbackReducer.State {
        var state = FeedbackReducer.State()
        switch kind {
        case .empty:
            break
        case .filled:
            state.topics = [.connection, .idea]
            state.note = "The page stays blank after loading."
        case .note:
            state.topics = [.connection]
            state.note = longNote
        case .detailsConfirmation:
            state.topics = [.wrongInfo]
            state.note = "The title is wrong."
        case .discardConfirmation:
            state.topics = [.idea]
            state.note = "Please keep these words."
        case .sending:
            state.topics = [.connection]
            state.note = "The page stays blank after loading."
            state.isSending = true
        case .offline:
            state.topics = [.connection]
            state.note = "The page stays blank after loading."
            state.failure = .offline
        case .refused:
            state.topics = [.crash]
            state.note = "The app closed after tapping the item."
            state.failure = .notDelivered
        }
        return state
    }

    private static let longNote: String = {
        let unit = "Visual fixture note line\n"
        let tail = "The footer counts down from here."
        let target = 3733
        let count = (target - tail.utf16.count) / unit.utf16.count
        return String(repeating: unit, count: count) + tail
    }()
}
