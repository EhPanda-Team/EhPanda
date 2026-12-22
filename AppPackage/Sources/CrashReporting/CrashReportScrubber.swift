import AppModels
import Foundation
import Sentry

/// The `beforeSend` scrubber: the last thing that touches a crash report before it leaves the device.
///
/// It never drops an event. A smaller crash report is still a crash report, so every rule below
/// removes or rewrites data and none of them returns `nil`: a scrubber that dropped events on a doubt
/// would silently turn crash reporting off exactly when something unexpected is in the report.
///
/// The type is nonisolated, pure and stateless on purpose. Sentry calls `beforeSend` on its own
/// queue, and the scrubber must neither hop to the main actor nor keep state between events.
enum CrashReportScrubber {
    /// The only contexts that survive. Each was reviewed and holds device and build facts, nothing
    /// about the person. Every other context is dropped whole, because the SDK puts an uncaught
    /// `NSException`'s `userInfo` free text in a context of its own.
    static let keptContexts: Set<String> = ["app", "culture", "device", "os", "trace"]

    /// Clears or rewrites every field of `event` that could carry data about the person, and returns
    /// the same instance.
    ///
    /// The event is mutated in place, because the SDK's event model is made of reference types and
    /// hands this callback the instance it is about to send. The result is discardable for that reason.
    ///
    /// Every string the model can carry is cleaned or dropped here. What is left as it is, the SDK
    /// makes from itself or the crash's addresses: the platform, type and SDK description, the registers,
    /// the frame and image addresses and the image's identifiers. `error` is never serialized.
    ///
    /// `channel` supplies the app's own bundle identifier, because the one in the event is the signer's.
    @discardableResult
    static func scrub(_ event: Event, channel: DistributionChannel = .current) -> Event {
        event.user = nil
        event.breadcrumbs = nil
        event.request = nil
        event.tags = nil
        event.extra = nil
        event.modules = nil
        // A server name is a computer's name, which people name after themselves.
        event.serverName = nil

        scrubRelease(of: event, bundleIdentifier: channel.bundleIdentifier)
        scrubContexts(of: event, bundleIdentifier: channel.bundleIdentifier)
        scrubMessage(of: event)
        scrubExceptions(of: event)
        scrubThreads(of: event)
        scrubStacktrace(event.stacktrace)
        scrubDebugImages(of: event)
        scrubGrouping(of: event)
        return event
    }
}

// MARK: Event fields
extension CrashReportScrubber {
    /// The release a crash was stored with is the one of the version that crashed, which an update can
    /// have replaced since, so its version and build stay and only its identifier is rewritten.
    private static func scrubRelease(of event: Event, bundleIdentifier: String) {
        event.releaseName = event.releaseName.flatMap({ release in
            guard let separator = release.lastIndex(of: "@") else { return nil }
            return "\(bundleIdentifier)@\(redact(String(release[separator...].dropFirst())))"
        })
        event.dist = event.dist.map(redact)
        event.environment = event.environment.map(redact)
    }

    private static func scrubContexts(of event: Event, bundleIdentifier: String) {
        guard var contexts = event.context?.filter({ keptContexts.contains($0.key) }) else { return }
        contexts["app"]?.removeValue(forKey: "device_app_hash")
        contexts = contexts.mapValues({ context in redactStrings(in: context) })
        if contexts["app"]?["app_identifier"] != nil {
            contexts["app"]?["app_identifier"] = bundleIdentifier
        }
        event.context = contexts
    }

    private static func scrubMessage(of event: Event) {
        guard let message = event.message else { return }
        let scrubbed = SentryMessage(formatted: redact(message.formatted))
        scrubbed.message = message.message.map(redact)
        scrubbed.params = message.params.map({ params in params.map(redact) })
        event.message = scrubbed
    }

    private static func scrubExceptions(of event: Event) {
        for exception in event.exceptions ?? [] {
            exception.value = exception.value.map(redact)
            exception.type = exception.type.map(redact)
            exception.module = exception.module.map(redact)
            if let mechanism = exception.mechanism {
                scrubMechanism(mechanism)
            }
            scrubStacktrace(exception.stacktrace)
        }
    }

    private static func scrubMechanism(_ mechanism: Mechanism) {
        mechanism.type = redact(mechanism.type)
        mechanism.desc = mechanism.desc.map(redact)
        mechanism.helpLink = mechanism.helpLink.map(redact)
        // The Swift runtime's `crash_info_messages` lives here, nested, and carries free text.
        mechanism.data = mechanism.data.map({ data in redactStrings(in: data) })
        guard let meta = mechanism.meta else { return }
        meta.signal = meta.signal.map({ signal in redactStrings(in: signal) })
        meta.machException = meta.machException.map({ machException in redactStrings(in: machException) })
        if let error = meta.error {
            error.domain = redact(error.domain)
        }
    }

    private static func scrubThreads(of event: Event) {
        for thread in event.threads ?? [] {
            thread.name = thread.name.map(redact)
            scrubStacktrace(thread.stacktrace)
        }
    }

    private static func scrubStacktrace(_ stacktrace: SentryStacktrace?) {
        for frame in stacktrace?.frames ?? [] {
            frame.fileName = frame.fileName.map(redact)
            frame.function = frame.function.map(redact)
            frame.module = frame.module.map(redact)
            frame.platform = frame.platform.map(redact)
            frame.contextLine = frame.contextLine.map(redact)
            frame.preContext = frame.preContext.map({ lines in lines.map(redact) })
            frame.postContext = frame.postContext.map({ lines in lines.map(redact) })
            frame.vars = frame.vars.map({ variables in redactStrings(in: variables) })
            frame.package = frame.package.map(redactCodePath)
        }
    }

    private static func scrubDebugImages(of event: Event) {
        for image in event.debugMeta ?? [] {
            image.codeFile = image.codeFile.map(redactCodePath)
        }
    }

    private static func scrubGrouping(of event: Event) {
        event.fingerprint = event.fingerprint.map({ parts in parts.map(redact) })
        event.transaction = event.transaction.map(redact)
        event.logger = event.logger.map(redact)
    }

    /// Redacts every string at any depth of `data`, dictionary keys included.
    private static func redactStrings(in data: [String: Any]) -> [String: Any] {
        Dictionary(
            data.map({ key, value in (redact(key), redactStrings(inValue: value)) }),
            uniquingKeysWith: { first, _ in first }
        )
    }

    private static func redactStrings(inValue value: Any) -> Any {
        switch value {
        case let text as String:
            redact(text)
        case let dictionary as [String: Any]:
            redactStrings(in: dictionary)
        case let array as [Any]:
            array.map({ element in redactStrings(inValue: element) })
        case is NSNumber, is NSNull, is Date:
            value
        // The SDK sends any other value as its description, so that is what gets cleaned.
        default:
            redact(String(describing: value))
        }
    }
}
