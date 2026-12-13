#if os(iOS)
import BackgroundTasks
import Foundation

extension ContinuedTaskScheduling {
    /// The only value that names the system scheduler, and the only code here a test cannot reach.
    static let live = Self(
        cancelAllRequests: {
            BGTaskScheduler.shared.cancelAllTaskRequests()
        },
        // Registration happens POST-LAUNCH, at the first session start.
        // `ContinuedProcessingSession.start` mints ONE identifier per process as
        // "\(bundleIdentifier).continued.\(UUID().uuidString)", under the
        // `$(PRODUCT_BUNDLE_IDENTIFIER).continued.*` wildcard declared in App/Info.plist's
        // `BGTaskSchedulerPermittedIdentifiers`; a handler is registered for it at the first
        // successful registration, and that same identifier is submitted again for every later
        // session. No concrete identifier exists before a session starts, so there is nothing to
        // register at `didFinishLaunching`, and this closure has exactly one caller.
        //
        // The constraint that binds is UNIQUENESS, not repetition: a handler can never be
        // unregistered and a second registration of one identifier kills the app. That is why the
        // store keeps its identifier rather than re-deriving one per session — re-deriving met the
        // same rule while leaving one permanent handler behind per download burst (G-15-31).
        //
        // The design is device-proven rather than merely unfalsified: 15-UAT.md test 1 reads
        // `result: pass` on physical iOS 26 hardware, with pages continuing to land well past the
        // deleted 60-second grace window — an outcome reachable only if this post-launch
        // registration was honoured and the system actually launched the task. That record covers
        // registration and launch; no device run has yet exercised a reused identifier's second
        // submission, so it must not be read as evidence for that.
        register: { identifier, launchHandler in
            BGTaskScheduler.shared.register(
                forTaskWithIdentifier: identifier,
                using: .main
            ) { task in
                guard let continuedTask = task as? BGContinuedProcessingTask else {
                    // Nothing else will ever complete a task the store refuses to hold, and an
                    // uncompleted task can get the app killed, so the stray is ended right here.
                    task.setTaskCompleted(success: false)
                    launchHandler(nil)
                    return
                }
                launchHandler(SystemContinuedTask(continuedTask))
            }
        },
        submit: { identifier, title, subtitle in
            try await submitTaskRequest(
                identifier: identifier,
                title: title,
                subtitle: subtitle
            )
        },
        cancel: { identifier in
            BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
        }
    )
}

@concurrent
private func submitTaskRequest(
    identifier: String,
    title: String,
    subtitle: String
) async throws {
    let request = BGContinuedProcessingTaskRequest(
        identifier: identifier,
        title: title,
        subtitle: subtitle
    )
    // A request the system cannot start immediately waits behind other work instead of
    // failing outright, which matters because nothing catches a lost session.
    request.strategy = .queue
    try await BGTaskScheduler.shared.submitTaskRequest(request)
}

/// Forwards ``ContinuedProcessingTasking`` straight to a system task, and does nothing else.
///
/// Every line here is untestable by construction, which is the point: this adapter and the live
/// scheduling value above are the whole of the untestable surface, and the store's lifecycle
/// logic now sits on the far side of them.
@MainActor
final class SystemContinuedTask: ContinuedProcessingTasking {
    private let task: BGContinuedProcessingTask

    init(_ task: BGContinuedProcessingTask) {
        self.task = task
    }

    var title: String {
        task.title
    }

    var progress: Progress {
        task.progress
    }

    func updateTitle(_ title: String, subtitle: String) {
        task.updateTitle(title, subtitle: subtitle)
    }

    func setTaskCompleted(success: Bool) {
        task.setTaskCompleted(success: success)
    }

    func setExpirationHandler(_ handler: @MainActor @escaping () -> Void) {
        // The wrapping literal is load-bearing rather than noise: formed here, in a main-actor
        // context, it inherits that isolation and so satisfies the system property's plain
        // function type without an isolation-losing conversion.
        task.expirationHandler = {
            handler()
        }
    }
}
#else
extension ContinuedTaskScheduling {
    /// macOS and visionOS have no continued-processing task (D-12): `register` refuses, so the
    /// session ends as unavailable and downloads take their foreground path, the same outcome a
    /// refused registration already has on iOS. Nothing is ever submitted, so there is nothing
    /// to cancel.
    static let live = Self(
        cancelAllRequests: {},
        register: { _, _ in false },
        submit: { _, _, _ in },
        cancel: { _ in }
    )
}
#endif
