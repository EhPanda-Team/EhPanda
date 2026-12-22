import Foundation

public nonisolated struct FeedbackReport: Equatable, Sendable {
    public static let messageLimit = 4000

    public let topics: [String]
    public let message: String
    public let details: DiagnosticDetails?

    public init(
        topics: [String] = [],
        message: String,
        details: DiagnosticDetails? = nil
    ) {
        self.topics = topics
        self.message = message
        self.details = details
    }

    public var composedMessage: String {
        let keptTopics = topics.filter({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
        guard !keptTopics.isEmpty else {
            return message
        }
        let header = "Topics: " + keptTopics.joined(separator: ", ")
        if message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return header
        }
        return "\(header)\n\n\(message)"
    }
}

public nonisolated enum FeedbackFailure: Error, Equatable, Sendable {
    case transport
    case noHTTPAnswer
    case refused(status: Int)
    case messageTooLong(length: Int)
}
