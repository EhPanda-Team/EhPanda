#if os(iOS)
import AVFoundation
import Foundation
import MediaPlayer
import ObjectiveC
import UIKit

/// Safe runtime probe for Objective-C classes and selectors without invoking unchecked symbols.
enum RuntimeSymbolResolver {
    static func hasClass(_ name: String) -> Bool {
        NSClassFromString(name) != nil
    }

    static func classResponds(_ className: String, to selectorName: String) -> Bool {
        guard let cls = NSClassFromString(className) as? NSObject.Type else {
            return false
        }
        return cls.responds(to: NSSelectorFromString(selectorName))
    }

    static func instancesRespond(_ className: String, to selectorName: String) -> Bool {
        guard let cls = NSClassFromString(className) as? NSObject.Type else {
            return false
        }
        return cls.instancesRespond(to: NSSelectorFromString(selectorName))
    }
}

/// Maps verified `_UIPhysicalButtonAction` field values to a `VolumeButtonEvent`.
///
/// Each hardware press fires two callbacks (`_stagePhase == 0` began, `_stagePhase == 2` ended).
/// Emit only on `began` (`0`) so a single press never triggers two page turns.
enum VolumeButtonActionMapper {
    static let beganStagePhase: UInt = 0
    static let volumeUpButton: UInt = 1
    static let volumeDownButton: UInt = 2

    static func event(button: UInt, stagePhase: UInt) -> VolumeButtonEvent? {
        guard stagePhase == beganStagePhase else {
            return nil
        }
        switch button {
        case volumeUpButton:
            return .volumeUp
        case volumeDownButton:
            return .volumeDown
        default:
            return nil
        }
    }
}

private struct VerifiedVolumeButtonSymbols {
    private static let interactionClassName = "_UIPhysicalButtonInteraction"
    private static let configurationClassName = "_UIPhysicalButtonConfiguration"
    private static let actionClassName = "_UIPhysicalButtonAction"

    private static let allocSelector = NSSelectorFromString("alloc")
    private static let initSelector = NSSelectorFromString("initWithConfigurations:delegate:")
    private static let volumeConfigurationsSelector = NSSelectorFromString("_volumeConfigurations")
    private static let buttonSelector = NSSelectorFromString("_button")
    private static let stagePhaseSelector = NSSelectorFromString("_stagePhase")
    private static let setHUDEnabledSelector = NSSelectorFromString("setSystemVolumeHUDEnabled:")

    private typealias AllocIMP = @convention(c) (AnyObject, Selector) -> Unmanaged<AnyObject>?
    private typealias InitIMP = @convention(c) (
        Unmanaged<AnyObject>,
        Selector,
        AnyObject,
        AnyObject?
    ) -> Unmanaged<AnyObject>?
    private typealias VolumeConfigurationsIMP = @convention(c) (AnyObject, Selector) -> Unmanaged<AnyObject>?
    private typealias UIntGetterIMP = @convention(c) (AnyObject, Selector) -> UInt
    private typealias SetHUDEnabledIMP = @convention(c) (AnyObject, Selector, Bool) -> Void

    let interactionClass: NSObject.Type
    let configurationClass: NSObject.Type
    private let allocIMP: AllocIMP
    private let initIMP: InitIMP
    private let volumeConfigurationsIMP: VolumeConfigurationsIMP

    static func resolve() -> Self? {
        guard let interactionClass = NSClassFromString(interactionClassName) as? NSObject.Type,
              let configurationClass = NSClassFromString(configurationClassName) as? NSObject.Type,
              let actionClass = NSClassFromString(actionClassName) as? NSObject.Type
        else {
            return nil
        }
        guard interactionClass.responds(to: allocSelector),
              interactionClass.instancesRespond(to: initSelector),
              configurationClass.responds(to: volumeConfigurationsSelector),
              actionClass.instancesRespond(to: buttonSelector),
              actionClass.instancesRespond(to: stagePhaseSelector),
              UIApplication.instancesRespond(to: setHUDEnabledSelector)
        else {
            return nil
        }
        guard let allocMethod = class_getClassMethod(interactionClass, allocSelector),
              let initMethod = class_getInstanceMethod(interactionClass, initSelector),
              let configsMethod = class_getClassMethod(configurationClass, volumeConfigurationsSelector)
        else {
            return nil
        }
        return Self(
            interactionClass: interactionClass,
            configurationClass: configurationClass,
            allocIMP: unsafeBitCast(method_getImplementation(allocMethod), to: AllocIMP.self),
            initIMP: unsafeBitCast(method_getImplementation(initMethod), to: InitIMP.self),
            volumeConfigurationsIMP: unsafeBitCast(
                method_getImplementation(configsMethod),
                to: VolumeConfigurationsIMP.self
            )
        )
    }

    func makeInteraction(delegate: AnyObject) -> (any UIInteraction)? {
        guard let configurations = volumeConfigurationsIMP(
            configurationClass,
            Self.volumeConfigurationsSelector
        )?.takeUnretainedValue()
        else {
            return nil
        }
        guard let allocated = allocIMP(interactionClass, Self.allocSelector) else {
            return nil
        }
        guard let initialized = initIMP(
            allocated,
            Self.initSelector,
            configurations,
            delegate
        )?.takeRetainedValue()
        else {
            return nil
        }
        return initialized as? any UIInteraction
    }

    func button(of action: AnyObject) -> UInt? {
        readUInt(selector: Self.buttonSelector, from: action)
    }

    func stagePhase(of action: AnyObject) -> UInt? {
        readUInt(selector: Self.stagePhaseSelector, from: action)
    }

    @MainActor
    func setSystemVolumeHUDEnabled(_ enabled: Bool, on application: UIApplication) {
        guard application.responds(to: Self.setHUDEnabledSelector),
              let method = class_getInstanceMethod(type(of: application), Self.setHUDEnabledSelector)
        else {
            return
        }
        let implementation = unsafeBitCast(method_getImplementation(method), to: SetHUDEnabledIMP.self)
        implementation(application, Self.setHUDEnabledSelector, enabled)
    }

    private func readUInt(selector: Selector, from target: AnyObject) -> UInt? {
        guard let object = target as? NSObject,
              object.responds(to: selector),
              let method = class_getInstanceMethod(type(of: object), selector)
        else {
            return nil
        }
        let implementation = unsafeBitCast(method_getImplementation(method), to: UIntGetterIMP.self)
        return implementation(object, selector)
    }
}

@MainActor
private final class PhysicalButtonDelegateProxy: NSObject {
    private let onAction: (AnyObject) -> Void

    init(onAction: @escaping (AnyObject) -> Void) {
        self.onAction = onAction
        super.init()
    }

    @objc(_physicalButtonInteraction:handleAction:withActiveActions:)
    func handlePhysicalButtonAction(
        _ interaction: AnyObject,
        action: AnyObject,
        activeActions: AnyObject?
    ) {
        onAction(action)
    }
}

@MainActor
private final class VolumeButtonSession {
    private static let restoreDelay: Duration = .milliseconds(400)
    private static let nudgeStep: Float = 0.05
    private static let highVolumeThreshold: Float = 0.95

    private let continuation: AsyncStream<VolumeButtonEvent>.Continuation
    private var symbols: VerifiedVolumeButtonSymbols?
    private weak var attachedWindow: UIWindow?
    private var interaction: (any UIInteraction)?
    private var delegateProxy: PhysicalButtonDelegateProxy?
    private var volumeView: MPVolumeView?
    private weak var volumeSlider: UISlider?
    private var baselineVolume: Float = 0
    private var isAudioSessionActive = false
    private var isHUDDisabled = false
    private var isHookActive = false
    private var isInterrupted = false
    private var isTerminated = false
    private var restoreTask: Task<Void, Never>?
    private var inactiveObserver: (any NSObjectProtocol)?
    private var resumptionObserver: (any NSObjectProtocol)?

    init(continuation: AsyncStream<VolumeButtonEvent>.Continuation) {
        self.continuation = continuation
    }

    func start() {
        guard !isTerminated else { return }
        guard let resolved = VerifiedVolumeButtonSymbols.resolve() else {
            continuation.finish()
            return
        }
        symbols = resolved
        inactiveObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.didBecomeInactiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleSessionBecameInactive()
            }
        }
        resumptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.resumptionRecommendationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleResumptionRecommendation()
            }
        }
        if !activateHook() {
            continuation.finish()
        }
    }

    func stop() {
        guard !isTerminated else { return }
        isTerminated = true
        if let observer = inactiveObserver {
            NotificationCenter.default.removeObserver(observer)
            inactiveObserver = nil
        }
        if let observer = resumptionObserver {
            NotificationCenter.default.removeObserver(observer)
            resumptionObserver = nil
        }
        deactivateHook()
    }

    @discardableResult
    private func activateHook() -> Bool {
        guard !isTerminated, !isInterrupted, !isHookActive,
              let symbols,
              let window = Self.activeWindow()
        else {
            return false
        }

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.ambient, options: .mixWithOthers)
            try audioSession.setActive(true)
        } catch {
            // Audio session activation can fail during restricted system states; fail silently (D-14).
            return false
        }
        isAudioSessionActive = true
        baselineVolume = audioSession.outputVolume

        let hiddenVolumeView = MPVolumeView(frame: CGRect(x: -1_000, y: -1_000, width: 1, height: 1))
        hiddenVolumeView.alpha = 0.0001
        hiddenVolumeView.isUserInteractionEnabled = false
        hiddenVolumeView.isAccessibilityElement = false
        hiddenVolumeView.accessibilityElementsHidden = true
        window.addSubview(hiddenVolumeView)
        hiddenVolumeView.layoutIfNeeded()
        volumeView = hiddenVolumeView
        volumeSlider = Self.findVolumeSlider(in: hiddenVolumeView)

        let proxy = PhysicalButtonDelegateProxy { [weak self] action in
            self?.handleAction(action)
        }
        guard let createdInteraction = symbols.makeInteraction(delegate: proxy) else {
            deactivateHook()
            return false
        }
        window.addInteraction(createdInteraction)
        symbols.setSystemVolumeHUDEnabled(false, on: UIApplication.shared)

        attachedWindow = window
        delegateProxy = proxy
        interaction = createdInteraction
        isHUDDisabled = true
        isHookActive = true
        return true
    }

    private func deactivateHook() {
        restoreTask?.cancel()
        restoreTask = nil

        if isHUDDisabled, let symbols {
            symbols.setSystemVolumeHUDEnabled(true, on: UIApplication.shared)
            isHUDDisabled = false
        }
        if let interaction {
            attachedWindow?.removeInteraction(interaction)
            self.interaction = nil
        }
        attachedWindow = nil
        delegateProxy = nil
        volumeView?.removeFromSuperview()
        volumeView = nil
        volumeSlider = nil

        if isAudioSessionActive {
            isHookActive = false
            do {
                try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            } catch {
                // Best-effort deactivation so external audio can resume without crashing on teardown.
            }
            isAudioSessionActive = false
        }
        isHookActive = false
    }

    private func handleAction(_ action: AnyObject) {
        guard isHookActive, !isTerminated, let symbols else { return }
        guard let button = symbols.button(of: action),
              let stagePhase = symbols.stagePhase(of: action)
        else {
            return
        }
        scheduleVolumeRestore()
        if let event = VolumeButtonActionMapper.event(button: button, stagePhase: stagePhase) {
            continuation.yield(event)
        }
    }

    private func scheduleVolumeRestore() {
        restoreTask?.cancel()
        let target = baselineVolume
        restoreTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: Self.restoreDelay)
            } catch {
                return
            }
            guard let self, self.isHookActive, !self.isTerminated, !Task.isCancelled else {
                return
            }
            self.applyVolumeRestore(target: target)
        }
    }

    private func applyVolumeRestore(target: Float) {
        guard let slider = volumeSlider ?? volumeView.flatMap(Self.findVolumeSlider(in:)) else {
            return
        }
        volumeSlider = slider
        let nudge: Float = target <= Self.highVolumeThreshold
            ? min(1.0, target + Self.nudgeStep)
            : max(0.0, target - Self.nudgeStep)
        slider.setValue(nudge, animated: false)
        slider.setValue(target, animated: false)
    }

    private func handleSessionBecameInactive() {
        guard !isTerminated, isHookActive else { return }
        isInterrupted = true
        deactivateHook()
    }

    private func handleResumptionRecommendation() {
        guard !isTerminated, isInterrupted else { return }
        isInterrupted = false
        activateHook()
    }

    private static func activeWindow() -> UIWindow? {
        let keyWindow = UIApplication.shared.connectedScenes
            .filter({ $0.activationState == .foregroundActive })
            .compactMap({ $0 as? UIWindowScene })
            .last?
            .windows
            .filter(\.isKeyWindow)
            .last
        let anyWindow = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .last?
            .windows
            .last
        return keyWindow ?? anyWindow
    }

    private static func findVolumeSlider(in view: UIView) -> UISlider? {
        for subview in view.subviews {
            if let slider = subview as? UISlider {
                return slider
            }
            if let nested = findVolumeSlider(in: subview) {
                return nested
            }
        }
        return nil
    }
}

extension VolumeButtonClient {
    public static let live: Self = .init(
        isAvailable: {
            VerifiedVolumeButtonSymbols.resolve() != nil
        },
        events: {
            AsyncStream { continuation in
                guard VerifiedVolumeButtonSymbols.resolve() != nil else {
                    continuation.finish()
                    return
                }
                let sessionTask = Task { @MainActor in
                    let session = VolumeButtonSession(continuation: continuation)
                    if !Task.isCancelled {
                        session.start()
                    }
                    return session
                }
                continuation.onTermination = { _ in
                    sessionTask.cancel()
                    Task { @MainActor in
                        let session = await sessionTask.value
                        session.stop()
                    }
                }
            }
        }
    )
}
#else
extension VolumeButtonClient {
    /// macOS and visionOS do not support hardware volume-button interception (D-14).
    public static let live: Self = .noop
}
#endif
