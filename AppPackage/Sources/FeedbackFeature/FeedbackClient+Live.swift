import AirFeedback
import AppModels
public import ComposableArchitecture
import DownloadClient
import Foundation

extension FeedbackClientKey: DependencyKey {
    public static let liveValue = FeedbackClient.live(
        appKey: AirFeedbackAccess.appKey,
        endpoint: AirFeedbackAccess.feedbackEndpoint,
        session: FeedbackSender.makeDefaultSession(),
        probe: .live
    )
}

extension FeedbackClient {
    static func live(
        appKey: String?,
        endpoint: URL?,
        session: URLSession,
        probe: DownloadEnvironmentProbe
    ) -> Self {
        let sender = FeedbackSender(
            appKey: appKey,
            endpoint: endpoint,
            userAgent: AirFeedbackAccess.userAgent,
            session: session
        )
        return Self(
            isAvailable: { sender != nil },
            details: {
                _ = probe.snapshot()
                return DiagnosticDetails.current()
            },
            send: { (draft: FeedbackDraft) async throws(FeedbackSendFailure) in
                guard let sender else { throw .notDelivered }
                _ = probe.snapshot()
                let report = FeedbackReport(
                    topics: draft.topics.map(\.sentName),
                    message: draft.note,
                    details: draft.details
                )
                do throws(FeedbackFailure) {
                    try await sender.send(report)
                } catch {
                    guard error == .transport, probe.snapshot().network == .unsatisfied else { throw .notDelivered }
                    throw .offline
                }
            }
        )
    }
}
