#if os(iOS)
import UIKit

@MainActor
private enum ImpactGeneratorPool {
    private static var generators = [HapticImpact: UIImpactFeedbackGenerator]()

    private static func generator(for impact: HapticImpact) -> UIImpactFeedbackGenerator {
        if let existing = generators[impact] {
            return existing
        }
        let created = UIImpactFeedbackGenerator(style: impact.uiKitStyle)
        generators[impact] = created
        return created
    }

    static func prepare(_ impact: HapticImpact) {
        generator(for: impact).prepare()
    }

    static func impact(_ impact: HapticImpact, intensity: Double) {
        let clamped = min(max(intensity, 0), 1)
        generator(for: impact).impactOccurred(intensity: CGFloat(clamped))
    }
}

extension HapticsClient {
    public static let live: Self = .init(
        generateFeedback: { UIImpactFeedbackGenerator(style: $0.uiKitStyle).impactOccurred() },
        generateNotificationFeedback: { UINotificationFeedbackGenerator().notificationOccurred($0.uiKitType) },
        generateImpactWithIntensity: { ImpactGeneratorPool.impact($0, intensity: $1) },
        prepareImpact: { ImpactGeneratorPool.prepare($0) }
    )
}

private extension HapticImpact {
    var uiKitStyle: UIImpactFeedbackGenerator.FeedbackStyle {
        switch self {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        case .soft: .soft
        case .rigid: .rigid
        }
    }
}

private extension HapticNotification {
    var uiKitType: UINotificationFeedbackGenerator.FeedbackType {
        switch self {
        case .success: .success
        case .warning: .warning
        case .error: .error
        }
    }
}
#else
extension HapticsClient {
    /// macOS and visionOS have no haptic engine for these generators (D-12), so the live value
    /// is the no-op: a call site fires a haptic and nothing happens, which is the correct
    /// behavior on a device that cannot produce one.
    public static let live: Self = .noop
}
#endif
