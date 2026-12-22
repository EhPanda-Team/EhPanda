import AutomationIdentifiers
import ComposableArchitecture
@testable import FeedbackFeature
import Foundation
import HapticsClient
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct FeedbackViewTests {
    private static let size = CGSize(width: 420, height: 1200)

    @Test
    func eachTopicIsOneButtonWithItsNameAndTheChosenOnesAreSelected() throws {
        var state = FeedbackReducer.State()
        state.topics = [.actionFailed, .connection]
        try Self.read(Self.page(Self.store(state))) { elements, _ in
            for topic in FeedbackTopic.allCases {
                let rows = Self.rows(of: topic, in: elements)
                #expect(rows.count == 1, "\(topic.rawValue) has \(rows.count) elements.")
                let row = try #require(rows.first)
                #expect(row.accessibilityLabel == String(localized: topic.title))
                #expect(row.accessibilityTraits.contains(.button))
                #expect(row.accessibilityTraits.contains(.selected) == state.topics.contains(topic))
            }
        }
    }

    @Test
    func fromAccessibility1TheSymbolSitsAboveTheName() throws {
        let beside = try Self.rowHeight(of: .other, size: .xxxLarge)
        let above = try Self.rowHeight(of: .other, size: .accessibility1)
        let line = UIFont.preferredFont(
            forTextStyle: .body,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .accessibilityMedium)
        )
        .lineHeight
        #expect(above - beside > line, "The row grew from \(beside) to \(above) pt, a line is \(line) pt.")
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func sendKeepsItsSizeWhileTheSpinnerTakesTheTitlesPlace(size: DynamicTypeSize) throws {
        let titled = try Self.buttonFrame(isSending: false, size: size)
        let spinning = try Self.buttonFrame(isSending: true, size: size)

        #expect(abs(titled.height - spinning.height) <= 0.5, "\(titled.height) pt became \(spinning.height) pt.")
        #expect(abs(titled.width - spinning.width) <= 0.5, "\(titled.width) pt became \(spinning.width) pt.")
    }

    @Test(arguments: [false, true])
    func whileSendingASpinnerShowsAndTheTopicsAndCloseAreDisabled(isSending: Bool) throws {
        var state = FeedbackReducer.State()
        state.topics = [.idea]
        state.isSending = isSending
        try Self.read(Self.page(Self.store(state))) { elements, root in
            #expect(Self.views(UIActivityIndicatorView.self, in: root).count == (isSending ? 1 : 0))
            for topic in FeedbackTopic.allCases {
                let row = try #require(Self.rows(of: topic, in: elements).first)
                #expect(row.accessibilityTraits.contains(.notEnabled) == isSending)
            }
            let close = try #require(Self.buttons(labelled: "Close", in: elements).first)
            #expect(close.accessibilityTraits.contains(.notEnabled) == isSending)
        }
    }

    private static func store(_ state: FeedbackReducer.State) -> StoreOf<FeedbackReducer> {
        Store(initialState: state) {
            FeedbackReducer()
        } withDependencies: {
            $0.hapticsClient = .noop
        }
    }

    private static func page(_ store: StoreOf<FeedbackReducer>, size: DynamicTypeSize = .large) -> some View {
        FeedbackView(store: store)
            .environment(\.dynamicTypeSize, size)
            .environment(\.locale, Locale(identifier: "en_US"))
    }

    private static func read(
        _ view: some View, size: CGSize = size, _ body: ([NSObject], UIView) throws -> Void
    ) throws {
        try AccessibilityElements.read(of: view, size: size, withRoot: body)
    }

    private static func rows(of topic: FeedbackTopic, in elements: [NSObject]) -> [NSObject] {
        let identifier = AccessibilityIdentifiers.feedbackTopic(topic.rawValue)
        return elements.filter({
            $0.isAccessibilityElement && AccessibilityElements.identifier(of: $0) == identifier
        })
    }

    private static func buttons(labelled label: String, in elements: [NSObject]) -> [NSObject] {
        elements.filter({
            $0.isAccessibilityElement && $0.accessibilityTraits.contains(.button) && $0.accessibilityLabel == label
        })
    }

    private static func rowHeight(of topic: FeedbackTopic, size: DynamicTypeSize) throws -> CGFloat {
        var height: CGFloat = 0
        try read(page(store(FeedbackReducer.State()), size: size)) { elements, _ in
            height = try #require(rows(of: topic, in: elements).first).accessibilityFrame.height
        }
        return height
    }

    private static func buttonFrame(isSending: Bool, size: DynamicTypeSize) throws -> CGRect {
        let button = FeedbackSendButton(isSending: isSending, action: {})
            .disabled(isSending)
            .environment(\.dynamicTypeSize, size)
            .environment(\.locale, Locale(identifier: "en_US"))
        var frame = CGRect.zero
        try read(button) { elements, _ in
            let element = try #require(elements.first(where: {
                $0.isAccessibilityElement && $0.accessibilityTraits.contains(.button)
            }))
            frame = element.accessibilityFrame
        }
        return frame
    }

    private static func views<Found: UIView>(_ type: Found.Type, in view: UIView) -> [Found] {
        ((view as? Found).map({ [$0] }) ?? []) + view.subviews.flatMap({ views(type, in: $0) })
    }
}
