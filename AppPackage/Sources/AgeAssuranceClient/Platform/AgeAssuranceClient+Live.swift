import AppModels
import Foundation

#if !os(visionOS)
import DeclaredAgeRange
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
#endif

extension AgeAssuranceClient {
    package static func shouldSkipPrompt(environment: [String: String]) -> Bool {
        #if DEBUG
        if AppInfo.isTesting {
            return true
        }
        if environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            return true
        }
        if environment["EHPANDA_VISUAL_TEST_HOST"] == "1" {
            return true
        }
        if environment["EHPANDA_UITEST_STUB_NETWORK"] == "1" {
            return true
        }
        if environment["APPSHOT_SCENE"] != nil {
            return true
        }
        if environment["EHPANDA_CAPTURE_SCENE"] != nil {
            return true
        }
        return false
        #else
        _ = environment
        return false
        #endif
    }

    public static let live: Self = .init(
        check: {
            await LiveAgeAssuranceCoordinator.shared.check()
        }
    )
}

@MainActor
private final class LiveAgeAssuranceCoordinator {
    static let shared = LiveAgeAssuranceCoordinator()
    private var inFlightTask: Task<AgeAssuranceStatus, Never>?

    func check() async -> AgeAssuranceStatus {
        if let inFlightTask {
            return await inFlightTask.value
        }
        let task = Task { @MainActor in
            await performCheck()
        }
        inFlightTask = task
        let result = await task.value
        inFlightTask = nil
        return result
    }

    private func performCheck() async -> AgeAssuranceStatus {
        #if os(visionOS)
        return await AgeAssuranceClient.evaluate(
            isVisionOS: true,
            shouldSkipPrompt: false,
            isEligibleForAgeFeatures: { false },
            requiresDeclaredAgeRange: { false },
            requestAgeRange: { .declinedSharing }
        )
        #else
        if #available(iOS 26.4, macOS 26.4, *) {
            return await AgeAssuranceClient.evaluate(
                isVisionOS: false,
                shouldSkipPrompt: AgeAssuranceClient.shouldSkipPrompt(
                    environment: ProcessInfo.processInfo.environment
                ),
                isEligibleForAgeFeatures: {
                    try await AgeRangeService.shared.isEligibleForAgeFeatures
                },
                requiresDeclaredAgeRange: {
                    try await AgeRangeService.shared.requiredRegulatoryFeatures.contains(.declaredAgeRangeRequired)
                },
                requestAgeRange: {
                    try await requestLiveAgeRange()
                }
            )
        } else {
            return .notRequired
        }
        #endif
    }
}

#if !os(visionOS)
@available(iOS 26.4, macOS 26.4, *)
@MainActor
private func requestLiveAgeRange() async throws -> AgeAssuranceResponse {
    #if canImport(UIKit)
    guard let presenter = await waitForPresenter(topMostViewController) else {
        throw AgeAssuranceFailure.windowUnavailable
    }
    return try await performAgeRangeRequest {
        try await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: presenter)
    }
    #elseif canImport(AppKit)
    guard let window = await waitForPresenter(activeMacWindow) else {
        throw AgeAssuranceFailure.windowUnavailable
    }
    return try await performAgeRangeRequest {
        try await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: window)
    }
    #else
    throw AgeAssuranceFailure.serviceUnavailable
    #endif
}

@available(iOS 26.4, macOS 26.4, *)
private func performAgeRangeRequest(
    _ request: () async throws -> AgeRangeService.Response
) async throws -> AgeAssuranceResponse {
    do {
        let response = try await request()
        switch response {
        case .declinedSharing:
            return .declinedSharing
        case .sharing(let range):
            return .sharing(lowerBound: range.lowerBound)
        @unknown default:
            return .declinedSharing
        }
    } catch AgeRangeService.Error.declinedOnboarding {
        throw AgeAssuranceFailure.declinedOnboarding
    } catch {
        throw AgeAssuranceFailure.serviceUnavailable
    }
}

@MainActor
private func waitForPresenter<T>(_ resolve: @MainActor () -> T?) async -> T? {
    for attempt in 0..<10 {
        if let presenter = resolve() {
            return presenter
        }
        if attempt < 9 {
            do {
                try await Task.sleep(for: .milliseconds(50))
            } catch {
                return nil
            }
        }
    }
    return nil
}

#if canImport(UIKit)
@MainActor
private func topMostViewController() -> UIViewController? {
    let windowScenes = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
    let activeScene = windowScenes.first(where: { $0.activationState == .foregroundActive })
    let rootWindow = (activeScene ?? windowScenes.first)?
        .windows
        .first(where: \.isKeyWindow)
        ?? (activeScene ?? windowScenes.first)?.windows.first
    guard var controller = rootWindow?.rootViewController else {
        return nil
    }
    while let presented = controller.presentedViewController, !presented.isBeingDismissed {
        controller = presented
    }
    return controller
}
#elseif canImport(AppKit)
@MainActor
private func activeMacWindow() -> NSWindow? {
    NSApplication.shared.keyWindow
        ?? NSApplication.shared.mainWindow
        ?? NSApplication.shared.windows.first(where: \.isVisible)
        ?? NSApplication.shared.windows.first
}
#endif
#endif
