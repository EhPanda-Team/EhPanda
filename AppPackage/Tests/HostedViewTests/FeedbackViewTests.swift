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
    private static let tallSize = CGSize(width: 420, height: 2400)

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

    @Test
    func theNoteReadsItsHeaderAsItsLabel() throws {
        try Self.read(Self.page(Self.store(FeedbackReducer.State()))) { elements, _ in
            let note = try #require(Self.identified(AccessibilityIdentifiers.feedbackNote, in: elements).first)
            #expect(note.accessibilityLabel == String(localized: .feedbackNoteHeader))
        }
    }

    enum Footers: CaseIterable {
        case plain
        case counting
        case full
        case failed

        var state: FeedbackReducer.State {
            var state = FeedbackReducer.State()
            switch self {
            case .plain: break
            case .counting: state.note = String(repeating: "i", count: 3_700)
            case .full: state.note = String(repeating: "i", count: FeedbackReducer.noteLimit)
            case .failed: state.failure = .notDelivered
            }
            return state
        }
    }

    @Test(arguments: Footers.allCases)
    func theCountdownFollowsTheNoteAndTheAnonymityLineIsLast(footers: Footers) throws {
        let state = footers.state
        try Self.read(Self.page(Self.store(state)), size: Self.tallSize) { elements, _ in
            var order = [
                try #require(Self.identified(AccessibilityIdentifiers.feedbackNote, in: elements).first)
            ]
            if let remaining = state.remainingCharacters {
                let countdown = String(localized: .feedbackMessageRemaining(remaining: remaining))
                order.append(try #require(Self.labelled(countdown, in: elements).first, "No \(countdown)"))
            } else {
                #expect(elements.allSatisfy({ $0.accessibilityLabel?.hasSuffix("characters left") != true }))
            }
            let anonymity = String(localized: .feedbackAnonymousNote)
            order.append(try #require(Self.labelled(anonymity, in: elements).first))
            Self.expectDownward(order)
        }
    }

    @Test
    func aFailureSaysOfflineOrNotDelivered() {
        #expect(FeedbackFailureMessage.text(for: .offline) == .feedbackFailedOffline)
        #expect(FeedbackFailureMessage.text(for: .notDelivered) == .feedbackFailedRefused)
    }

    @Test(arguments: [FeedbackSendFailure.offline, .notDelivered])
    func aFailureIsOneElementAboveTheTopics(failure: FeedbackSendFailure) throws {
        var state = FeedbackReducer.State()
        state.failure = failure
        try Self.read(Self.page(Self.store(state))) { elements, _ in
            let messages = Self.identified(AccessibilityIdentifiers.feedbackFailure, in: elements)
            #expect(messages.count == 1)
            let message = try #require(messages.first)
            let label = try #require(message.accessibilityLabel)
            #expect(label.hasPrefix(String(localized: .feedbackFailedTitle)), "\(label)")
            #expect(label.contains(String(localized: FeedbackFailureMessage.text(for: failure))), "\(label)")
            let header = try #require(Self.labelled(String(localized: .feedbackTopicsHeader), in: elements).first)
            Self.expectDownward([message, header])
        }
    }

    @Test
    func theFormScrollsToAFailure() throws {
        var state = FeedbackReducer.State()
        state.note = Array(repeating: "line", count: 30).joined(separator: "\n")
        let store = Self.store(state)
        try HostedView.withRoot(of: Self.page(store), size: CGSize(width: 420, height: 600)) { root in
            let form = try #require(Self.views(UICollectionView.self, in: root).first)
            let end = form.contentSize.height - form.bounds.height + form.adjustedContentInset.bottom
            form.setContentOffset(CGPoint(x: 0, y: end), animated: false)
            Self.spin()
            #expect(form.contentOffset.y + form.adjustedContentInset.top > 100)

            store.send(.sendFinished(.offline))
            Self.spin()

            let scrolled = form.contentOffset.y + form.adjustedContentInset.top
            #expect(scrolled <= 40, "The form is still \(scrolled) pt from its top.")
        }
    }

    @Test
    func anEmptyNoteIsAFourLineFieldThatTakesTheTouch() throws {
        try Self.withNote("") { _, field, window in
            let line = try #require(field.font).lineHeight
            #expect(field.bounds.height >= line * 4 - 0.5, "The field is \(field.bounds.height) pt tall.")
            for index in [0, 3] {
                let inside = CGPoint(
                    x: field.bounds.midX, y: field.textContainerInset.top + line * (CGFloat(index) + 0.5)
                )
                let hit = window.hitTest(field.convert(inside, to: window), with: nil)
                #expect(hit?.isDescendant(of: field) == true, "Line \(index + 1) hits \(String(describing: hit)).")
            }
        }
    }

    @Test
    func aWordBelowTheLimitStaysOpenForConversion() throws {
        try Self.withNote("a") { store, field, window in
            Self.type(in: field, of: window)
            field.setMarkedText("かな", selectedRange: NSRange(location: 2, length: 0))
            Self.spin()
            #expect(field.markedTextRange != nil)

            field.unmarkText()
            Self.spin()

            #expect(store.state.note == "aかな")
            #expect(field.text == "aかな")
        }
    }

    @Test
    func aWordThatPassesTheLimitIsCutAndWhatStoodStays() throws {
        let before = String(repeating: "a", count: FeedbackReducer.noteLimit - 3)
        try Self.withNote(before) { store, field, window in
            Self.type(in: field, of: window)
            field.setMarkedText("あいうえお", selectedRange: NSRange(location: 5, length: 0))
            Self.spin()
            field.unmarkText()
            Self.spin()

            #expect(store.state.note == before + "あいう")
            #expect(store.state.note.utf16.count == FeedbackReducer.noteLimit)
            #expect(field.text == store.state.note)
        }
    }

    @Test
    func aFullNoteTakesNoMoreTyping() throws {
        let full = String(repeating: "a", count: FeedbackReducer.noteLimit)
        try Self.withNote(full) { store, field, window in
            Self.type(in: field, of: window)
            field.insertText("b")
            Self.spin()

            #expect(store.state.note == full)
            #expect(field.text == full)
        }
    }

    private static func store(_ state: FeedbackReducer.State) -> StoreOf<FeedbackReducer> {
        Store(initialState: state, reducer: FeedbackReducer.init) {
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

    private static func identified(_ identifier: String, in elements: [NSObject]) -> [NSObject] {
        elements.filter({
            $0.isAccessibilityElement && AccessibilityElements.identifier(of: $0) == identifier
        })
    }

    private static func labelled(_ label: String, in elements: [NSObject]) -> [NSObject] {
        elements.filter({ $0.isAccessibilityElement && $0.accessibilityLabel == label })
    }

    private static func expectDownward(_ elements: [NSObject]) {
        for (above, below) in zip(elements, elements.dropFirst()) {
            #expect(
                above.accessibilityFrame.minY < below.accessibilityFrame.minY,
                "\(above.accessibilityLabel ?? "?") is not above \(below.accessibilityLabel ?? "?")."
            )
        }
    }

    private static func withNote(
        _ note: String, _ body: (StoreOf<FeedbackReducer>, UITextView, UIWindow) throws -> Void
    ) throws {
        var state = FeedbackReducer.State()
        state.note = note
        let store = store(state)
        try HostedView.withRoot(of: page(store), size: size) { root in
            let field = try #require(views(UITextView.self, in: root).first, "The page has no text view.")
            let window = try #require(root.window)
            try body(store, field, window)
        }
    }

    private static func type(in field: UITextView, of window: UIWindow) {
        window.makeKey()
        #expect(field.becomeFirstResponder())
        spin()
        field.selectedRange = NSRange(location: field.text.utf16.count, length: 0)
    }

    private static func spin() {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
    }

    private static func rows(of topic: FeedbackTopic, in elements: [NSObject]) -> [NSObject] {
        let identifier = AccessibilityIdentifiers.feedbackTopic(topic.rawValue)
        return identified(identifier, in: elements)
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
