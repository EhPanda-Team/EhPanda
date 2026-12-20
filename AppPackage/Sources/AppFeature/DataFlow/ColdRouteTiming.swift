import ComposableArchitecture
import GalleryFeature
import HomeFeature
import OSLogExt
import SettingFeature

private let logger = Logger(category: "ColdRouteTiming")

/// Logs the stages of a gallery link's route to the reader, each with the log's own timestamp, so a slow route reads
/// as a list of intervals: the app's first frame, the link received, its reverse fetch, the Detail screen presented,
/// the Detail fetch, the reader presented, and the Home fetch that runs beside them.
///
/// The lines carry no link, title or identifier and change no state, and they are written at `notice` level so the
/// system log keeps them for a later `log show`. The reducer sits before the one that handles the actions, so the
/// state it reads is the state before the action.
struct ColdRouteTimingReducer: Reducer {
    typealias State = AppReducer.State
    typealias Action = AppReducer.Action

    func reduce(into state: inout State, action: Action) -> Effect<Action> {
        if let stage = Self.stage(of: action, firstFrame: state.windowSizeClasses == nil) {
            logger.notice("Route timing: \(stage, privacy: .public)")
        }
        return .none
    }

    /// The stage an action marks, in a fixed phrase: nothing of the link, title or identifier.
    private static func stage(of action: Action, firstFrame: Bool) -> String? {
        if firstFrame, action.is(\.windowSizeClassesChanged) {
            return "the root view reported its window for the first time (first frame)."
        } else if action.is(\.appDelegate.onLaunchFinish) {
            return "the app finished launching."
        } else if action.is(\.setting.loadUserSettings) {
            return "settings load started."
        } else if action.is(\.setting.loadUserSettingsDone) {
            return "settings load done."
        } else if action.is(\.openURL) {
            return "the app was asked to open a link."
        } else if action.is(\.presentation.handleDeepLink) {
            return "handleDeepLink received."
        } else if action.is(\.presentation.fetchGallery) {
            return "reverse fetch started."
        } else if let result = action[case: \.presentation.fetchGalleryDone] {
            return "reverse fetch done, \(outcome(of: result.result))."
        } else if action.is(\.presentation.gallery.presented.onPresented) {
            return "Detail presented."
        } else if action.is(\.presentation.gallery.presented.gallery.fetchGalleryDetail) {
            return "Detail fetch started."
        } else if let result = action[case: \.presentation.gallery.presented.gallery.fetchGalleryDetailDone] {
            return "Detail fetch done, \(outcome(of: result))."
        } else if action.is(\.presentation.gallery.presented.gallery.presentReading) {
            return "presentReading."
        } else if action.is(\.home.fetchFrontPageGalleries) {
            return "Home front page fetch started."
        } else if let result = action[case: \.home.fetchFrontPageGalleriesDone] {
            return "Home front page fetch done, \(outcome(of: result))."
        }
        return nil
    }

    private static func outcome<Success, Failure: Error>(of result: Result<Success, Failure>) -> String {
        switch result {
        case .success: "success"
        case .failure: "failure"
        }
    }
}
