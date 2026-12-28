public import ComposableArchitecture

/// Result of checking Apple's Declared Age Range status for the current region and platform.
public enum AgeAssuranceStatus: Equatable, Sendable {
    /// Age range signal is not required in the current region or unsupported on this platform.
    case notRequired
    /// Regulated region confirmed the user is 18 or older.
    case allowed
    /// Regulated region returned under 18 or declined sharing.
    case restricted
    /// Regulated region requires a prompt, but no presenting window or controller is ready yet.
    case pending
}

package enum AgeAssuranceResponse: Equatable, Sendable {
    case declinedSharing
    case sharing(lowerBound: Int?)
}

package enum AgeAssuranceFailure: Error, Equatable, Sendable {
    case declinedOnboarding
    case windowUnavailable
    case serviceUnavailable
}

/// Platform-neutral interface for Apple Declared Age Range verification.
public struct AgeAssuranceClient: Sendable {
    public let check: @MainActor @Sendable () async -> AgeAssuranceStatus

    public init(check: @escaping @MainActor @Sendable () async -> AgeAssuranceStatus) {
        self.check = check
    }
}

extension AgeAssuranceClient {
    package static let minimumAllowedAge = 18

    /// Evaluates Declared Age Range eligibility, required regulatory features, and age gates.
    ///
    /// Never requests an age range unless both `isEligibleForAgeFeatures` is `true` and
    /// `requiredRegulatoryFeatures` contains `.declaredAgeRangeRequired`.
    package static func evaluate(
        isVisionOS: Bool = false,
        shouldSkipPrompt: Bool = false,
        isEligibleForAgeFeatures: @Sendable () async throws -> Bool,
        requiresDeclaredAgeRange: @Sendable () async throws -> Bool,
        requestAgeRange: @Sendable () async throws -> AgeAssuranceResponse
    ) async -> AgeAssuranceStatus {
        guard !isVisionOS, !shouldSkipPrompt else {
            return .notRequired
        }
        let isEligible: Bool
        do {
            isEligible = try await isEligibleForAgeFeatures()
        } catch {
            return .notRequired
        }
        guard isEligible else {
            return .notRequired
        }
        let isRequired: Bool
        do {
            isRequired = try await requiresDeclaredAgeRange()
        } catch {
            return .notRequired
        }
        guard isRequired else {
            return .notRequired
        }
        do {
            switch try await requestAgeRange() {
            case .declinedSharing:
                return .restricted
            case .sharing(let lowerBound):
                return (lowerBound ?? 0) >= minimumAllowedAge ? .allowed : .restricted
            }
        } catch AgeAssuranceFailure.declinedOnboarding {
            return .restricted
        } catch AgeAssuranceFailure.windowUnavailable {
            return .pending
        } catch {
            return .notRequired
        }
    }
}

// MARK: API
public enum AgeAssuranceClientKey: DependencyKey {
    public static let liveValue = AgeAssuranceClient.live
    public static let previewValue = AgeAssuranceClient.noop
    public static let testValue = AgeAssuranceClient.noop
}

extension DependencyValues {
    public var ageAssuranceClient: AgeAssuranceClient {
        get { self[AgeAssuranceClientKey.self] }
        set { self[AgeAssuranceClientKey.self] = newValue }
    }
}

// MARK: Test
extension AgeAssuranceClient {
    public static let noop: Self = .init(
        check: { .notRequired }
    )

    public static let unimplemented: Self = .init(
        check: IssueReporting.unimplemented(placeholder: AgeAssuranceStatus.notRequired)
    )
}
