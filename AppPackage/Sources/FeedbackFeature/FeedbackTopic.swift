import Resources
import SFSafeSymbols
import SwiftUI

public enum FeedbackTopic: String, CaseIterable, Sendable {
    case crash
    case actionFailed
    case connection
    case wrongInfo
    case idea
    case other

    public var sentName: String {
        switch self {
        case .crash: "App Crashed"
        case .actionFailed: "Something Didn’t Work"
        case .connection: "Connection or Loading Issue"
        case .wrongInfo: "Wrong Information"
        case .idea: "Idea or Suggestion"
        case .other: "Other"
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .crash: .feedbackTopicCrash
        case .actionFailed: .feedbackTopicActionFailed
        case .connection: .feedbackTopicConnection
        case .wrongInfo: .feedbackTopicWrongInfo
        case .idea: .feedbackTopicIdea
        case .other: .feedbackTopicOther
        }
    }

    var symbol: SFSymbol {
        switch self {
        case .crash: .xmarkApp
        case .actionFailed: .exclamationmarkArrowTrianglehead2ClockwiseRotate90
        case .connection: .wifiExclamationmark
        case .wrongInfo: .eyeTrianglebadgeExclamationmark
        case .idea: .lightbulb
        case .other: .ellipsisBubble
        }
    }
}
