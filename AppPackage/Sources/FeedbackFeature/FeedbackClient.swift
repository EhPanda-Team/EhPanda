public import AirFeedback
public import ComposableArchitecture

public struct FeedbackDraft: Equatable, Sendable {
    public let topics: [FeedbackTopic]
    public let note: String
    public let details: DiagnosticDetails?

    public init(topics: [FeedbackTopic], note: String, details: DiagnosticDetails?) {
        self.topics = topics
        self.note = note
        self.details = details
    }
}

public enum FeedbackSendFailure: Error, Equatable, Sendable {
    case offline
    case notDelivered
}

public struct FeedbackClient: Sendable {
    public var isAvailable: @Sendable () -> Bool
    public var details: @Sendable () -> DiagnosticDetails
    public var send: @Sendable (FeedbackDraft) async throws(FeedbackSendFailure) -> Void

    public init(
        isAvailable: @escaping @Sendable () -> Bool,
        details: @escaping @Sendable () -> DiagnosticDetails,
        send: @escaping @Sendable (FeedbackDraft) async throws(FeedbackSendFailure) -> Void
    ) {
        self.isAvailable = isAvailable
        self.details = details
        self.send = send
    }
}

// MARK: API
public enum FeedbackClientKey: TestDependencyKey {
    public static let previewValue = FeedbackClient.unimplemented
    public static let testValue = FeedbackClient.unimplemented
}

extension DependencyValues {
    public var feedbackClient: FeedbackClient {
        get { self[FeedbackClientKey.self] }
        set { self[FeedbackClientKey.self] = newValue }
    }
}

// MARK: Test
extension FeedbackClient {
    public static let unimplemented = Self(
        isAvailable: { false },
        details: IssueReporting.unimplemented(
            "FeedbackClient.details",
            placeholder: DiagnosticDetails(appVersion: "", appBuild: "", deviceModel: "", osVersion: "", locale: "")
        ),
        send: IssueReporting.unimplemented("FeedbackClient.send", throwing: FeedbackSendFailure.notDelivered)
    )
}
