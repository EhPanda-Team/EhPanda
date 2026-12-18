import CoreGraphics
import HapticsClient

/// The dismissal swipe geometry for the active reader direction.
enum CloseSwipeMode: Equatable, Sendable {
    /// Horizontal paging modes (LTR, RTL, and dual-page spread): swipe down anywhere on uncovered page area.
    case horizontalSwipeDown
    /// Vertical mode (including forced-vertical webtoons): swipe inward from either physical screen edge.
    case verticalEdgeInward
}

/// Physical screen edge in vertical mode; never mirrored by right-to-left layout direction.
enum CloseSwipeEdge: Equatable, Sendable {
    case left
    case right
}

/// Geometric constants for the swipe-to-close bubble (unaffected by Dynamic Type).
struct CloseSwipeConfiguration: Equatable, Sendable {
    let edgeTriggerWidth: CGFloat
    let deadZone: CGFloat
    let thresholdDistance: CGFloat
    let minDiameter: CGFloat
    let maxDiameter: CGFloat
    let reshapeBucketSize: CGFloat

    init(
        edgeTriggerWidth: CGFloat = 28,
        deadZone: CGFloat = 8,
        thresholdDistance: CGFloat = 96,
        minDiameter: CGFloat = 20,
        maxDiameter: CGFloat = 56,
        reshapeBucketSize: CGFloat = 14
    ) {
        self.edgeTriggerWidth = edgeTriggerWidth
        self.deadZone = deadZone
        self.thresholdDistance = thresholdDistance
        self.minDiameter = minDiameter
        self.maxDiameter = maxDiameter
        self.reshapeBucketSize = reshapeBucketSize
    }
}

/// The five tactile events emitted during a swipe-to-close gesture (D-11).
enum CloseSwipeHaptic: Equatable, Sendable {
    case appears
    case reshapes(progress: Double)
    case reachedThreshold
    case pops
    case disappears

    var descriptor: (impact: HapticImpact, intensity: Double) {
        switch self {
        case .appears:
            return (impact: .soft, intensity: 0.4)
        case .reshapes(let progress):
            let clamped = min(max(progress, 0), 1)
            return (impact: .light, intensity: 0.25 + 0.30 * clamped)
        case .reachedThreshold:
            return (impact: .medium, intensity: 0.85)
        case .pops:
            return (impact: .heavy, intensity: 1.0)
        case .disappears:
            return (impact: .soft, intensity: 0.3)
        }
    }
}

/// Immutable visual snapshot driven by ``CloseSwipeStateMachine``.
struct CloseSwipeSnapshot: Equatable, Sendable {
    let isVisible: Bool
    let origin: CGPoint
    let edge: CloseSwipeEdge?
    let progress: Double
    let diameter: CGFloat
    let isArmed: Bool
    let pullDistance: CGFloat

    static let hidden = CloseSwipeSnapshot(
        isVisible: false,
        origin: .zero,
        edge: nil,
        progress: 0,
        diameter: 0,
        isArmed: false,
        pullDistance: 0
    )
}

/// Effects returned by each state-machine transition.
struct CloseSwipeStepResult: Equatable, Sendable {
    let haptics: [CloseSwipeHaptic]
    let shouldDismiss: Bool
    let shouldFailRecognizer: Bool

    static let none = CloseSwipeStepResult(haptics: [], shouldDismiss: false, shouldFailRecognizer: false)
}

/// Context guards checked when a close-swipe touch begins (D-07, D-08).
struct CloseSwipeGuards: Equatable, Sendable {
    let isZoomed: Bool
    let isLiveTextActive: Bool
    let isDirectTouch: Bool

    static let eligible = CloseSwipeGuards(isZoomed: false, isLiveTextActive: false, isDirectTouch: true)
}

/// Pure, deterministic state machine encoding reader swipe-to-close rules (D-06 through D-11).
struct CloseSwipeStateMachine: Equatable, Sendable {
    let configuration: CloseSwipeConfiguration
    private(set) var snapshot: CloseSwipeSnapshot = .hidden
    private(set) var isAxisLocked = false

    private var isActive = false
    private var mode: CloseSwipeMode = .horizontalSwipeDown
    private var origin: CGPoint = .zero
    private var edge: CloseSwipeEdge?
    private var lastBucket: Int?

    init(configuration: CloseSwipeConfiguration = .init()) {
        self.configuration = configuration
    }

    @discardableResult
    mutating func begin(
        at origin: CGPoint,
        containerWidth: CGFloat,
        mode: CloseSwipeMode,
        guards: CloseSwipeGuards
    ) -> Bool {
        reset()
        guard !guards.isZoomed, !guards.isLiveTextActive, guards.isDirectTouch, containerWidth > 0 else {
            return false
        }
        switch mode {
        case .horizontalSwipeDown:
            edge = nil
        case .verticalEdgeInward:
            if origin.x <= configuration.edgeTriggerWidth {
                edge = .left
            } else if origin.x >= containerWidth - configuration.edgeTriggerWidth {
                edge = .right
            } else {
                return false
            }
        }
        isActive = true
        isAxisLocked = false
        self.mode = mode
        self.origin = origin
        return true
    }

    mutating func update(translation: CGSize) -> CloseSwipeStepResult {
        guard isActive else { return .none }

        let pullDistance: CGFloat
        let crossDistance: CGFloat
        switch mode {
        case .horizontalSwipeDown:
            pullDistance = translation.height
            crossDistance = abs(translation.width)
        case .verticalEdgeInward:
            pullDistance = edge == .right ? -translation.width : translation.width
            crossDistance = abs(translation.height)
        }

        if !isAxisLocked {
            if pullDistance <= -configuration.deadZone {
                reset()
                return CloseSwipeStepResult(haptics: [], shouldDismiss: false, shouldFailRecognizer: true)
            }
            if crossDistance >= configuration.deadZone && crossDistance > max(pullDistance, 0) {
                reset()
                return CloseSwipeStepResult(haptics: [], shouldDismiss: false, shouldFailRecognizer: true)
            }
            guard pullDistance >= configuration.deadZone else {
                return .none
            }
            isAxisLocked = true
        }

        let wasVisible = snapshot.isVisible
        let wasArmed = snapshot.isArmed
        guard pullDistance >= configuration.deadZone else {
            snapshot = .hidden
            lastBucket = nil
            let haptics: [CloseSwipeHaptic] = wasVisible ? [.disappears] : []
            return CloseSwipeStepResult(haptics: haptics, shouldDismiss: false, shouldFailRecognizer: false)
        }

        let span = max(configuration.thresholdDistance - configuration.deadZone, 1)
        let activePull = pullDistance - configuration.deadZone
        let progress = Double(min(max(activePull / span, 0), 1))
        let diameter = configuration.minDiameter
            + (configuration.maxDiameter - configuration.minDiameter) * CGFloat(progress)
        let nowArmed = pullDistance >= configuration.thresholdDistance
        let clampedActivePull = min(activePull, span)
        let bucket = configuration.reshapeBucketSize > 0
            ? Int(clampedActivePull / configuration.reshapeBucketSize)
            : 0

        snapshot = CloseSwipeSnapshot(
            isVisible: true,
            origin: origin,
            edge: edge,
            progress: progress,
            diameter: diameter,
            isArmed: nowArmed,
            pullDistance: pullDistance
        )

        var haptics = [CloseSwipeHaptic]()
        if !wasVisible {
            haptics.append(.appears)
            if nowArmed {
                haptics.append(.reachedThreshold)
            }
        } else if nowArmed && !wasArmed {
            haptics.append(.reachedThreshold)
        } else if !nowArmed, let previousBucket = lastBucket, bucket != previousBucket {
            haptics.append(.reshapes(progress: progress))
        }
        lastBucket = bucket
        return CloseSwipeStepResult(haptics: haptics, shouldDismiss: false, shouldFailRecognizer: false)
    }

    mutating func end() -> CloseSwipeStepResult {
        guard isActive else { return .none }
        let wasVisible = snapshot.isVisible
        let wasArmed = snapshot.isArmed
        reset()
        if wasArmed {
            return CloseSwipeStepResult(haptics: [.pops], shouldDismiss: true, shouldFailRecognizer: false)
        }
        if wasVisible {
            return CloseSwipeStepResult(haptics: [.disappears], shouldDismiss: false, shouldFailRecognizer: false)
        }
        return .none
    }

    @discardableResult
    mutating func cancel() -> CloseSwipeStepResult {
        reset()
        return .none
    }

    private mutating func reset() {
        isActive = false
        isAxisLocked = false
        edge = nil
        lastBucket = nil
        snapshot = .hidden
    }
}
