import AppComponents
import AppModels
import ComposableArchitecture
import Foundation

extension AppError {
    /// The toast a refused or failed download action renders (WR-04, WR-05, DEF-15-05).
    ///
    /// **Four action families share it, which is why it is named for none of them.** The inspector's
    /// `retryPagesDone` and `toggleDownloadPauseDone`, and the list's `toggleDownloadPauseDone` and
    /// `performQueueOperationDone`, all answer a tap the download client refused, and the user's
    /// question is the same one on all four: the screen did not move, why. The mapping is therefore
    /// stated over `AppError` as a whole rather than over the kinds one caller happens to raise, and
    /// it lives in its own file rather than inside one consumer, so a further family can adopt it
    /// without re-deriving anything.
    ///
    /// **`.fileOperationFailed` is rendered by its payload alone, deliberately.** That is the kind
    /// `retryPages` uses to carry a sentence naming which of its refusals happened — the pages you
    /// selected are not this gallery's — and `alertText` would prefix its own generic "local file
    /// operation failed" line ahead of that specific one, burying the part that answers the user's
    /// question. Every other kind keeps `alertText`, which is the app's own wording for it: an
    /// absent gallery is genuinely `.notFound`, and saying so is the whole reason the inadmissible
    /// selection stopped being `.notFound` too. `togglePause` and `performQueueOperation` raise no
    /// file-shaped refusal today — their only exits are `.notFound` and `.unknown`, so they reach the
    /// fallback on both — but the payload arm is the contract they inherit, and a pause case pins it
    /// against this rename.
    ///
    /// `alertText` is empty for two kinds that carry no user-facing sentence (`.noUpdates`,
    /// `.webImageFailed`); neither is reachable from any of the four routes, but a toast whose
    /// message is blank reports nothing, which is the defect this mapping exists to close.
    /// `localizedDescription` has a case for every kind and is never empty, so the fallback cannot
    /// degenerate.
    var actionFailureToast: AppAlertState<Never> {
        if case .fileOperationFailed(let message) = self, !message.isEmpty {
            return .error(caption: message)
        }
        return .error(caption: alertText.isEmpty ? localizedDescription : alertText)
    }
}

extension AppAlertState where Action == Never {
    /// The one toast of a batch that was refused in part or in whole (D-13): persistent, `message` says how
    /// many downloads failed, and a tap opens the diagnostics of the first refusal. The gallery ID is part of
    /// them only when a single download failed.
    static func batchFailure(
        _ failures: [DownloadsReducer.BatchFailure],
        action: LocalizedStringResource,
        message: LocalizedStringResource
    ) -> Self? {
        guard let first = failures.first else { return nil }
        let reason = first.error.alertText.isEmpty ? first.error.localizedDescription : first.error.alertText
        var context: Context = [
            .action: AnyHashableBox(String(localized: action)),
            .reason: AnyHashableBox(reason)
        ]
        if failures.count == 1, let gid = Int(first.gid) {
            context[.gid] = AnyHashableBox(gid)
        }
        var toast = Self.error(ErrorInfo(error: first.error, context: context))
        toast.message = TextState(localized: message)
        return toast
    }
}
