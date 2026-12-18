public import ComposableArchitecture

/// Hardware volume button press recognized while the reader hook is active.
public enum VolumeButtonEvent: Equatable, Sendable {
    case volumeUp
    case volumeDown
}

/// Platform-neutral interface for opt-in hardware volume button paging.
public struct VolumeButtonClient: Sendable {
    public let isAvailable: @Sendable () -> Bool
    public let events: @Sendable () -> AsyncStream<VolumeButtonEvent>

    public init(
        isAvailable: @escaping @Sendable () -> Bool,
        events: @escaping @Sendable () -> AsyncStream<VolumeButtonEvent>
    ) {
        self.isAvailable = isAvailable
        self.events = events
    }
}

// MARK: API
public enum VolumeButtonClientKey: DependencyKey {
    public static let liveValue = VolumeButtonClient.live
    public static let previewValue = VolumeButtonClient.noop
    // `ReadingSettingReducer.State.init` reads `isAvailable()` in unrelated unit and snapshot tests,
    // so report unavailable by default while keeping `events` unimplemented unless explicitly stubbed.
    public static let testValue = VolumeButtonClient(
        isAvailable: { false },
        events: VolumeButtonClient.unimplemented.events
    )
}

extension DependencyValues {
    public var volumeButtonClient: VolumeButtonClient {
        get { self[VolumeButtonClientKey.self] }
        set { self[VolumeButtonClientKey.self] = newValue }
    }
}

// MARK: Test
extension VolumeButtonClient {
    public static let noop: Self = .init(
        isAvailable: { false },
        events: {
            AsyncStream { continuation in
                continuation.finish()
            }
        }
    )

    public static let unimplemented: Self = .init(
        isAvailable: IssueReporting.unimplemented(placeholder: false),
        events: IssueReporting.unimplemented(
            placeholder: AsyncStream { continuation in
                continuation.finish()
            }
        )
    )
}
