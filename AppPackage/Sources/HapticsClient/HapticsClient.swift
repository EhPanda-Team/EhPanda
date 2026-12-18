public import ComposableArchitecture

public struct HapticsClient: Sendable {
    public let generateFeedback: @MainActor @Sendable (HapticImpact) -> Void
    public let generateNotificationFeedback: @MainActor @Sendable (HapticNotification) -> Void
    public let generateImpactWithIntensity: @MainActor @Sendable (HapticImpact, Double) -> Void
    public let prepareImpact: @MainActor @Sendable (HapticImpact) -> Void

    public init(
        generateFeedback: @escaping @MainActor @Sendable (HapticImpact) -> Void,
        generateNotificationFeedback: @escaping @MainActor @Sendable (HapticNotification) -> Void,
        generateImpactWithIntensity: @escaping @MainActor @Sendable (HapticImpact, Double) -> Void = { _, _ in },
        prepareImpact: @escaping @MainActor @Sendable (HapticImpact) -> Void = { _ in }
    ) {
        self.generateFeedback = generateFeedback
        self.generateNotificationFeedback = generateNotificationFeedback
        self.generateImpactWithIntensity = generateImpactWithIntensity
        self.prepareImpact = prepareImpact
    }
}

// MARK: API
public enum HapticsClientKey: DependencyKey {
    public static let liveValue = HapticsClient.live
    public static let previewValue = HapticsClient.noop
    public static let testValue = HapticsClient.unimplemented
}

extension DependencyValues {
    public var hapticsClient: HapticsClient {
        get { self[HapticsClientKey.self] }
        set { self[HapticsClientKey.self] = newValue }
    }
}

// MARK: Test
extension HapticsClient {
    public static let noop: Self = .init(
        generateFeedback: { _ in },
        generateNotificationFeedback: { _ in },
        generateImpactWithIntensity: { _, _ in },
        prepareImpact: { _ in }
    )

    public static func placeholder<Result>() -> Result { fatalError() }

    public static let unimplemented: Self = .init(
        generateFeedback: IssueReporting.unimplemented(placeholder: placeholder()),
        generateNotificationFeedback: IssueReporting.unimplemented(placeholder: placeholder()),
        generateImpactWithIntensity: IssueReporting.unimplemented(placeholder: placeholder()),
        prepareImpact: IssueReporting.unimplemented(placeholder: placeholder())
    )
}
