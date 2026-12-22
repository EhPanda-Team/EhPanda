import ComposableArchitecture
import DeviceClient
import Foundation
import OSLogExt
import Synchronization
import TelemetryDeck

private let logger = Logger(moduleName: "AnalyticsClient", category: "TelemetrySDK")

// The seam over the TelemetryDeck SDK, and the only file in the app that imports it (Phase 14 D-12).
// `AnalyticsClient` decides what may leave the app and when the SDK runs; this file only translates
// those decisions into SDK calls, so the client is tested against a recording fake instead.

/// The four SDK calls the analytics client makes.
struct TelemetrySDK: Sendable {
    struct Configuration: Sendable {
        let appID: String
        let namespace: String
        let salt: String?
        /// Evaluated by the SDK on every signal, so it must read live state (D-11).
        let defaultParameters: @Sendable () -> [String: String]
    }

    var initialize: @Sendable (Configuration) -> Void
    var terminate: @Sendable () -> Void
    var signal: @Sendable (_ name: String, _ parameters: [String: String]) -> Void
    var errorOccurred: @Sendable (
        _ id: String, _ category: AnalyticsErrorCategory, _ parameters: [String: String]
    ) -> Void
}

extension TelemetrySDK {
    /// The real SDK.
    ///
    /// It owns the orientation enricher, which overrides the SDK's own always-"Unknown" orientation
    /// parameter. The enricher is held here rather than rebuilt per signal so its cache survives between
    /// signals; see `OrientationEnricher`.
    ///
    /// The SDK's entry points are asynchronous, so every call goes through one ``TelemetryCommandQueue``:
    /// the calls reach the SDK in the order the client made them, and a `terminate` followed by an
    /// `initialize` can never overtake each other.
    ///
    /// The dependency is declared *inside* the read closure, never captured out here: this value is a
    /// `static let`, so anything resolved at its scope would freeze whatever the container held at
    /// static-init time and ignore every override applied afterwards. Reaching for `DeviceClient.live`
    /// directly would sidestep the container entirely, which Phase 5 ruled out when it made the device
    /// client `@Dependency`-only.
    static let live: Self = {
        let orientation = OrientationEnricher(read: {
            @Dependency(\.deviceClient) var deviceClient
            return deviceClient.interfaceOrientation()
        })
        let queue = TelemetryCommandQueue()

        return Self(
            initialize: { configuration in
                queue.enqueue {
                    let config = TelemetryDeck.Config(
                        appID: configuration.appID,
                        namespace: configuration.namespace,
                        salt: configuration.salt ?? ""
                    )
                    let processors = TelemetryDeck.defaultProcessors().map({ processor -> any EventProcessor in
                        processor is DefaultParametersProcessor
                            ? LiveDefaultParametersProcessor(read: configuration.defaultParameters)
                            : processor
                    }) + [OrientationProcessor(enricher: orientation)]
                    do {
                        try await TelemetryDeck.initialize(configuration: config, processors: processors)
                    } catch {
                        logger.error("TelemetryDeck did not start: \(error, privacy: .public)")
                    }
                }
            },
            terminate: {
                queue.enqueue {
                    await TelemetryDeck.terminate()
                }
            },
            signal: { name, parameters in
                queue.enqueue {
                    await TelemetryDeck.event(name, parameters: EventParameters(parameters))
                }
            },
            errorOccurred: { id, category, parameters in
                queue.enqueue {
                    await TelemetryDeck.errorOccurred(
                        id: id,
                        category: ErrorCategory(rawValue: category.rawValue),
                        parameters: EventParameters(parameters)
                    )
                }
            }
        )
    }()
}

/// Runs the SDK's asynchronous calls one after another, in the order they were enqueued.
final class TelemetryCommandQueue: Sendable {
    private let last = Mutex<Task<Void, Never>?>(nil)

    func enqueue(_ command: @escaping @Sendable () async -> Void) {
        last.withLock { last in
            let previous = last
            last = Task {
                await previous?.value
                await command()
            }
        }
    }
}

/// Evaluates the default parameters on every event, in the place of the SDK's own
/// `DefaultParametersProcessor`, which holds one snapshot taken at start.
struct LiveDefaultParametersProcessor: EventProcessor {
    let read: @Sendable () -> [String: String]

    func process(
        _ input: EventInput,
        context: EventContext,
        next: @Sendable (EventInput, EventContext) async throws -> Event
    ) async throws -> Event {
        var input = input
        var merged = EventParameters(read())
        merged.merge(input.parameters)
        input.parameters = merged
        return try await next(input, context)
    }
}

/// Puts the interface orientation under the SDK's own `TelemetryDeck.Device.orientation` key. It runs
/// last in the pipeline, so its value replaces the one the SDK's accessibility processor writes.
struct OrientationProcessor: EventProcessor {
    let enricher: OrientationEnricher

    func process(
        _ input: EventInput,
        context: EventContext,
        next: @Sendable (EventInput, EventContext) async throws -> Event
    ) async throws -> Event {
        await MainActor.run { enricher.refresh() }
        var context = context
        context.addParameters(enricher.enrich(signalType: input.name, for: nil, floatValue: input.floatValue))
        return try await next(input, context)
    }
}

#if DEBUG
extension TelemetrySDK {
    /// What the SDK itself puts under the system-version keys of ``SystemVersionParameters``, read from
    /// its public device processor. The install signal never calls this (the processor belongs to a
    /// running SDK, which Minimal must not start); `SystemVersionParametersTests` compares
    /// ``SystemVersionParameters`` with it, so an SDK change to a name or a format fails there.
    static func sdkSystemVersionParameters() async -> [String: String] {
        let processor = DeviceProcessor()
        let event: Event
        do {
            event = try await processor.process(EventInput("Probe"), context: EventContext()) { input, context in
                Event(
                    appID: "",
                    type: input.name,
                    clientUser: "",
                    sessionID: nil,
                    receivedAt: input.timestamp,
                    payload: context.metadata.payloadDictionary,
                    floatValue: nil,
                    isTestMode: false
                )
            }
        } catch {
            return [:]
        }
        return event.payload
            .filter({ SystemVersionParameters.keys.contains($0.key) })
            .mapValues({ $0.description })
    }
}
#endif
