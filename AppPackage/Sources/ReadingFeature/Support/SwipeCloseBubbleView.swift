import AppTools
import HapticsClient
import Observation
import SFSafeSymbols
import SwiftUI

/// Optional accessibility and pop-timeline overrides used by hosted tests and previews.
struct SwipeCloseAppearanceOverrides: Equatable, Sendable {
    var reducedMotion: Bool?
    var reducedTransparency: Bool?
    var increasedContrast: Bool?
    var popElapsedMs: Double?

    static let none = SwipeCloseAppearanceOverrides()
}

/// View-owned coordinator bridging the swipe-to-close state machine, haptics, pop timer, and gesture cancellation.
@MainActor
@Observable
final class CloseSwipeController {
    private(set) var snapshot: CloseSwipeSnapshot
    private(set) var popSnapshot: CloseSwipeSnapshot?
    private(set) var popStartDate: Date?
    private(set) var isPopping = false
    private(set) var cancelToken = 0

    @ObservationIgnored
    var prefersReducedMotion = false
    @ObservationIgnored
    private var machine: CloseSwipeStateMachine
    @ObservationIgnored
    private let clock: any Clock<Duration>
    @ObservationIgnored
    private var popTask: Task<Void, Never>?
    @ObservationIgnored
    private var popHapticTask: Task<Void, Never>?
    @ObservationIgnored
    private var hapticsClient: HapticsClient?
    @ObservationIgnored
    private var onSaveProgress: (() -> Void)?
    @ObservationIgnored
    private var onDismiss: ((Bool) -> Void)?

    var isAxisLocked: Bool {
        machine.isAxisLocked
    }

    init(
        configuration: CloseSwipeConfiguration = .init(),
        initialSnapshot: CloseSwipeSnapshot = .hidden,
        clock: any Clock<Duration> = ContinuousClock()
    ) {
        self.machine = CloseSwipeStateMachine(configuration: configuration)
        self.snapshot = initialSnapshot
        self.clock = clock
    }

    isolated deinit {
        popTask?.cancel()
        popHapticTask?.cancel()
    }

    func configure(
        hapticsClient: HapticsClient,
        onSaveProgress: @escaping () -> Void = {},
        onDismiss: @escaping (_ animated: Bool) -> Void
    ) {
        self.hapticsClient = hapticsClient
        self.onSaveProgress = onSaveProgress
        self.onDismiss = onDismiss
    }

    func prepareHaptics() {
        guard let hapticsClient else { return }
        hapticsClient.prepareImpact(.soft)
        hapticsClient.prepareImpact(.light)
        hapticsClient.prepareImpact(.medium)
        hapticsClient.prepareImpact(.heavy)
    }

    @discardableResult
    func begin(
        at origin: CGPoint,
        containerWidth: CGFloat,
        mode: CloseSwipeMode,
        guards: CloseSwipeGuards
    ) -> Bool {
        guard !isPopping else { return false }
        let accepted = machine.begin(at: origin, containerWidth: containerWidth, mode: mode, guards: guards)
        if accepted {
            prepareHaptics()
            snapshot = machine.snapshot
        }
        return accepted
    }

    @discardableResult
    func update(translation: CGSize) -> Bool {
        guard !isPopping else { return true }
        let result = machine.update(translation: translation)
        emit(result.haptics)
        snapshot = machine.snapshot
        return result.shouldFailRecognizer
    }

    func end() {
        guard !isPopping else { return }
        let lastSnapshot = machine.snapshot
        let result = machine.end()
        snapshot = machine.snapshot
        if result.shouldDismiss {
            let deferPopHaptic = !prefersReducedMotion && result.haptics.contains(.pops)
            let immediateHaptics = deferPopHaptic
                ? result.haptics.filter({ $0 != .pops })
                : result.haptics
            emit(immediateHaptics)
            triggerPop(from: lastSnapshot, emitDelayedPopHaptic: deferPopHaptic)
        } else {
            emit(result.haptics)
        }
    }

    /// Cancels an active close swipe from an external trigger (e.g. pinch or zoom change) without popping.
    func cancel() {
        guard !isPopping else { return }
        let wasActive = snapshot.isVisible || machine.isAxisLocked
        machine.cancel()
        snapshot = .hidden
        if wasActive {
            cancelToken &+= 1
        }
    }

    /// Cancels an in-flight pop and dismisses immediately without animation when the scene leaves `.active`.
    func cancelPopForInactiveScene() {
        guard isPopping else { return }
        popHapticTask?.cancel()
        popHapticTask = nil
        popTask?.cancel()
        popTask = nil
        popSnapshot = nil
        popStartDate = nil
        isPopping = false
        onDismiss?(false)
    }

    /// Cancels an active close swipe when the gesture recognizer itself is cancelled or fails.
    func cancelFromRecognizer() {
        guard !isPopping else { return }
        machine.cancel()
        snapshot = .hidden
    }

    private func emit(_ haptics: [CloseSwipeHaptic]) {
        guard let hapticsClient else { return }
        for haptic in haptics {
            let descriptor = haptic.descriptor
            hapticsClient.generateImpactWithIntensity(descriptor.impact, descriptor.intensity)
        }
    }

    private func triggerPop(from lastSnapshot: CloseSwipeSnapshot, emitDelayedPopHaptic: Bool) {
        popSnapshot = lastSnapshot
        popStartDate = Date()
        isPopping = true
        // Save progress immediately at 0 ms before sleeping for the rupture animation.
        onSaveProgress?()
        popHapticTask?.cancel()
        popTask?.cancel()
        let sleepClock = clock
        if emitDelayedPopHaptic {
            let delayMs = Int(SwipeClosePopMath.hapticDelayMs)
            popHapticTask = Task { [weak self] in
                do {
                    try await sleepClock.sleep(for: .milliseconds(delayMs))
                } catch {
                    return
                }
                guard let self, self.isPopping else { return }
                self.emit([.pops])
            }
        }
        let durationMs = prefersReducedMotion
            ? Int(SwipeClosePopMath.reducedMotionDurationMs)
            : Int(SwipeClosePopMath.totalDurationMs)
        popTask = Task { [weak self] in
            do {
                try await sleepClock.sleep(for: .milliseconds(durationMs))
            } catch {
                return
            }
            guard let self, self.isPopping else { return }
            self.popHapticTask?.cancel()
            self.popHapticTask = nil
            self.popTask = nil
            self.popSnapshot = nil
            self.popStartDate = nil
            self.isPopping = false
            self.onDismiss?(true)
        }
    }
}

/// Non-interactive, accessibility-hidden liquid bubble overlay rendered during reader swipe-to-close (D-10).
struct SwipeCloseBubbleView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.colorScheme) private var colorScheme

    let controller: CloseSwipeController
    var overrides: SwipeCloseAppearanceOverrides = .none

    @State private var containerSize: CGSize = .zero

    // High-contrast solid armed accent fallback (#669d34 light, #4f7f22 dark).
    private static let highContrastAccent = Color(
        light: Color(red: 102 / 255, green: 157 / 255, blue: 52 / 255),
        dark: Color(red: 79 / 255, green: 127 / 255, blue: 34 / 255)
    )

    private var isReducedMotion: Bool {
        overrides.reducedMotion ?? reduceMotion
    }

    private var usesOpaqueFallback: Bool {
        let increasedContrast = overrides.increasedContrast ?? (colorSchemeContrast == .increased)
        let reducedTransparency = overrides.reducedTransparency ?? reduceTransparency
        return increasedContrast || reducedTransparency
    }

    private var armedGlassTint: Color {
        colorScheme == .dark ? Self.highContrastAccent : .accentColor
    }

    var body: some View {
        let activeSnapshot = controller.popSnapshot ?? controller.snapshot
        ZStack(alignment: .topLeading) {
            Color.clear
            if activeSnapshot.isVisible, activeSnapshot.diameter > 0, containerSize.width > 0 {
                bubble(for: activeSnapshot)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Physical coordinates ensure RTL layout direction never mirrors left/right edge bubbles.
        .environment(\.layoutDirection, .leftToRight)
        .onGeometryChange(for: CGSize.self, of: \.size) { size in
            containerSize = size
        }
        .onChange(of: isReducedMotion, initial: true) { _, newValue in
            controller.prefersReducedMotion = newValue
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func bubble(for snapshot: CloseSwipeSnapshot) -> some View {
        if let overrideMs = overrides.popElapsedMs {
            popBubble(for: snapshot, elapsedMs: overrideMs)
        } else if controller.isPopping, let startDate = controller.popStartDate {
            TimelineView(.animation) { timeline in
                let elapsedMs = max(0, timeline.date.timeIntervalSince(startDate) * 1000)
                popBubble(for: snapshot, elapsedMs: elapsedMs)
            }
        } else {
            trackingBubble(for: snapshot)
        }
    }

    private func trackingBubble(for snapshot: CloseSwipeSnapshot) -> some View {
        let diameter = snapshot.diameter
        let progress = CGFloat(snapshot.progress)
        return Group {
            if isReducedMotion {
                reducedMotionBubble(for: snapshot, diameter: diameter)
            } else if let edge = snapshot.edge {
                verticalEdgeBubble(for: snapshot, edge: edge, progress: progress, diameter: diameter)
            } else {
                horizontalFloatingBubble(for: snapshot, progress: progress, diameter: diameter)
            }
        }
        .animation(
            isReducedMotion ? nil : .interactiveSpring(response: 0.18, dampingFraction: 0.78),
            value: snapshot.isArmed
        )
    }

    @ViewBuilder
    private func popBubble(for snapshot: CloseSwipeSnapshot, elapsedMs: Double) -> some View {
        if isReducedMotion {
            let fade = 1 - SwipeClosePopMath.clamp(
                elapsedMs / SwipeClosePopMath.reducedMotionDurationMs,
                min: 0,
                max: 1
            )
            if fade > 0.001 {
                reducedMotionBubble(for: snapshot, diameter: snapshot.diameter)
                    .opacity(fade)
            }
        } else if elapsedMs < SwipeClosePopMath.totalDurationMs {
            let center = bulbCenter(for: snapshot)
            let xmarkScale = SwipeClosePopMath.xmarkScale(at: elapsedMs)
            ZStack(alignment: .topLeading) {
                SwipeClosePopCanvas(
                    snapshot: snapshot,
                    containerSize: containerSize,
                    bulbCenter: center,
                    elapsedMs: elapsedMs,
                    colorScheme: colorScheme,
                    usesOpaqueFallback: usesOpaqueFallback
                )
                if xmarkScale > 0.001 {
                    xmark(for: snapshot, diameter: snapshot.diameter)
                        .scaleEffect(xmarkScale)
                        .position(x: center.x, y: center.y)
                }
            }
            .frame(width: containerSize.width, height: containerSize.height)
        }
    }

    private func bulbCenter(for snapshot: CloseSwipeSnapshot) -> CGPoint {
        let diameter = snapshot.diameter
        let radius = diameter / 2
        let progress = CGFloat(snapshot.progress)
        if let edge = snapshot.edge {
            let inwardReach = 12 + 44 * progress
            let centerX = edge == .left ? inwardReach : containerSize.width - inwardReach
            let centerY = clampedY(snapshot.origin.y, margin: diameter)
            return CGPoint(x: centerX, y: centerY)
        }
        let stretch = 8 + 26 * progress
        let shapeHeight = diameter + stretch
        let centerX = clampedX(snapshot.origin.x, margin: radius + 12)
        let shapeCenterY = clampedY(snapshot.origin.y + shapeHeight / 2, margin: shapeHeight / 2 + 12)
        return CGPoint(x: centerX, y: shapeCenterY + (shapeHeight / 2 - radius))
    }

    private func reducedMotionBubble(for snapshot: CloseSwipeSnapshot, diameter: CGFloat) -> some View {
        let radius = diameter / 2
        let centerX: CGFloat
        let centerY: CGFloat
        switch snapshot.edge {
        case .left:
            centerX = radius + 12
            centerY = clampedY(snapshot.origin.y, margin: diameter)
        case .right:
            centerX = max(containerSize.width - radius - 12, radius)
            centerY = clampedY(snapshot.origin.y, margin: diameter)
        case nil:
            centerX = clampedX(snapshot.origin.x, margin: radius + 12)
            centerY = clampedY(snapshot.origin.y + radius, margin: radius + 12)
        }
        return styledCircle(isArmed: snapshot.isArmed)
            .frame(width: diameter, height: diameter)
            .overlay { xmark(for: snapshot, diameter: diameter) }
            .position(x: centerX, y: centerY)
    }

    private func verticalEdgeBubble(
        for snapshot: CloseSwipeSnapshot,
        edge: CloseSwipeEdge,
        progress: CGFloat,
        diameter: CGFloat
    ) -> some View {
        let radius = diameter / 2
        let inwardReach = 12 + 44 * progress
        let shapeWidth = inwardReach + radius
        let shapeHeight = max(diameter * 2.2, 60)
        let shape = VerticalEdgeBubbleShape(edge: edge, progress: progress, diameter: diameter)
        let centerX = edge == .left ? shapeWidth / 2 : containerSize.width - shapeWidth / 2
        let centerY = clampedY(snapshot.origin.y, margin: diameter)
        let xmarkOffsetX = edge == .left ? (shapeWidth / 2 - radius) : -(shapeWidth / 2 - radius)

        return styledShape(shape, isArmed: snapshot.isArmed)
            .frame(width: shapeWidth, height: shapeHeight)
            .overlay {
                xmark(for: snapshot, diameter: diameter)
                    .offset(x: xmarkOffsetX)
            }
            .position(x: centerX, y: centerY)
    }

    private func horizontalFloatingBubble(
        for snapshot: CloseSwipeSnapshot,
        progress: CGFloat,
        diameter: CGFloat
    ) -> some View {
        let radius = diameter / 2
        let stretch = 8 + 26 * progress
        let shapeHeight = diameter + stretch
        let shape = HorizontalFloatingBubbleShape(progress: progress, diameter: diameter)
        let centerX = clampedX(snapshot.origin.x, margin: radius + 12)
        let centerY = clampedY(snapshot.origin.y + shapeHeight / 2, margin: shapeHeight / 2 + 12)
        let xmarkOffsetY = shapeHeight / 2 - radius

        return styledShape(shape, isArmed: snapshot.isArmed)
            .frame(width: diameter, height: shapeHeight)
            .overlay {
                xmark(for: snapshot, diameter: diameter)
                    .offset(y: xmarkOffsetY)
            }
            .position(x: centerX, y: centerY)
    }

    @ViewBuilder
    private func styledCircle(isArmed: Bool) -> some View {
        if usesOpaqueFallback {
            if isArmed {
                Circle().fill(Self.highContrastAccent)
            } else {
                Circle()
                    .fill(Color(system: .secondaryBackground))
                    .overlay {
                        Circle().stroke(Color(system: .separator), lineWidth: 1)
                    }
            }
        } else if isArmed {
            Color.clear
                .platformGlassEffect(.regular.tint(armedGlassTint), in: .circle)
                .shadow(color: shadowColor(isArmed: true), radius: 10, y: 2)
        } else {
            Color.clear
                .platformGlassEffect(.regular, in: .circle)
                .shadow(color: shadowColor(isArmed: false), radius: 8, y: 2)
        }
    }

    @ViewBuilder
    private func styledShape<S: Shape>(_ shape: S, isArmed: Bool) -> some View {
        if usesOpaqueFallback {
            if isArmed {
                shape.fill(Self.highContrastAccent)
            } else {
                shape
                    .fill(Color(system: .secondaryBackground))
                    .overlay {
                        shape.stroke(Color(system: .separator), lineWidth: 1)
                    }
            }
        } else if isArmed {
            Color.clear
                .platformGlassEffect(.regular.tint(armedGlassTint), in: shape)
                .shadow(color: shadowColor(isArmed: true), radius: 10, y: 2)
        } else {
            Color.clear
                .platformGlassEffect(.regular, in: shape)
                .shadow(color: shadowColor(isArmed: false), radius: 8, y: 2)
        }
    }

    private func shadowColor(isArmed: Bool) -> Color {
        let baseOpacity = colorScheme == .dark ? 0.30 : 0.16
        return Color.black.opacity(isArmed ? baseOpacity + 0.06 : baseOpacity)
    }

    private func xmark(for snapshot: CloseSwipeSnapshot, diameter: CGFloat) -> some View {
        // Intentionally geometric (not scaled with Dynamic Type) per D-10.
        let xmarkSize = max(10, min(18 * (diameter / 56), diameter * 0.45))
        let xmarkOpacity = min(max(snapshot.progress / 0.2, 0), 1)
        return Image(systemSymbol: .xmark)
            .font(.system(size: xmarkSize, weight: .semibold))
            .foregroundStyle(snapshot.isArmed ? Color.white : Color.primary)
            .opacity(xmarkOpacity)
    }

    private func clampedX(_ value: CGFloat, margin: CGFloat) -> CGFloat {
        guard containerSize.width > margin * 2 else { return containerSize.width / 2 }
        return min(max(value, margin), containerSize.width - margin)
    }

    private func clampedY(_ value: CGFloat, margin: CGFloat) -> CGFloat {
        guard containerSize.height > margin * 2 else { return containerSize.height / 2 }
        return min(max(value, margin), containerSize.height - margin)
    }
}

/// Edge-attached liquid teardrop anchored flush against the physical left or right screen edge.
struct VerticalEdgeBubbleShape: Shape {
    let edge: CloseSwipeEdge
    var progress: CGFloat
    var diameter: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(progress, diameter) }
        set {
            progress = newValue.first
            diameter = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let radius = min(diameter / 2, rect.width / 2, rect.height / 2)
        let midY = rect.midY
        let centerX = rect.width - radius
        let neckHalf = min(rect.height / 2, radius * (1.15 + 0.55 * progress))
        let neckPinchX = max(centerX - radius * 1.15, rect.width * 0.28)
        let topTangent = CGPoint(x: centerX - radius * 0.25, y: midY - radius)
        let bottomTangent = CGPoint(x: centerX - radius * 0.25, y: midY + radius)

        var path = Path()
        path.move(to: CGPoint(x: 0, y: midY - neckHalf))
        path.addCurve(
            to: topTangent,
            control1: CGPoint(x: 0, y: midY - neckHalf * 0.45),
            control2: CGPoint(x: neckPinchX, y: midY - radius)
        )
        path.addArc(
            center: CGPoint(x: centerX, y: midY),
            radius: radius,
            startAngle: .degrees(-104),
            endAngle: .degrees(104),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: 0, y: midY + neckHalf),
            control1: CGPoint(x: neckPinchX, y: bottomTangent.y),
            control2: CGPoint(x: 0, y: midY + neckHalf * 0.45)
        )
        path.closeSubpath()

        if edge == .right {
            let mirror = CGAffineTransform(translationX: rect.width, y: 0).scaledBy(x: -1, y: 1)
            return path.applying(mirror)
        }
        return path
    }
}

/// Floating rounded teardrop blob emerging from the finger origin and extending downward without horizontal drift.
struct HorizontalFloatingBubbleShape: Shape {
    var progress: CGFloat
    var diameter: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(progress, diameter) }
        set {
            progress = newValue.first
            diameter = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let radius = min(diameter / 2, rect.width / 2, rect.height / 2)
        let midX = rect.midX
        let centerY = rect.height - radius
        let apexRadius = max(4, radius * (0.48 - 0.16 * progress))
        let apexCenterY = apexRadius
        let waistY = apexCenterY + (centerY - apexCenterY) * 0.52

        var path = Path()
        path.addArc(
            center: CGPoint(x: midX, y: apexCenterY),
            radius: apexRadius,
            startAngle: .degrees(-180),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: midX + radius, y: centerY),
            control1: CGPoint(x: midX + apexRadius, y: waistY),
            control2: CGPoint(x: midX + radius, y: centerY - radius * 0.55)
        )
        path.addArc(
            center: CGPoint(x: midX, y: centerY),
            radius: radius,
            startAngle: .degrees(0),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: midX - apexRadius, y: apexCenterY),
            control1: CGPoint(x: midX - radius, y: centerY - radius * 0.55),
            control2: CGPoint(x: midX - apexRadius, y: waistY)
        )
        path.closeSubpath()
        return path
    }
}
