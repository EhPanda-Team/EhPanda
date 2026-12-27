import AirFeedback
import AutomationIdentifiers
import ComposableArchitecture
@testable import FeedbackFeature
import Foundation
import HapticsClient
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime, .sceneKeyboard)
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
    func eachFailureCallsVoiceOverToItsMessageOnce() throws {
        var state = FeedbackReducer.State()
        state.note = Array(repeating: "line", count: 60).joined(separator: "\n")
        let store = Self.store(state)
        let targets = LockIsolated<[String]>([])
        let pointer = VoiceOverPointer { view in
            let elements = AccessibilityElements.elements(under: view)
            let messages = Self.identified(AccessibilityIdentifiers.feedbackFailure, in: elements)
            let label = messages.first?.accessibilityLabel ?? "no message"
            targets.withValue({ $0.append(label) })
        }
        let page = Self.page(store).environment(\.voiceOverPointer, pointer)
        try HostedView.withRoot(of: page, size: CGSize(width: 420, height: 600)) { root in
            Self.spin()
            #expect(targets.value.isEmpty)

            store.send(.sendFinished(.offline))
            Self.spin()
            #expect(targets.value.count == 1)

            let form = try #require(Self.views(UICollectionView.self, in: root).first)
            let top = form.contentOffset
            form.setContentOffset(CGPoint(x: 0, y: form.contentSize.height - form.bounds.height), animated: false)
            Self.spin()
            form.setContentOffset(top, animated: false)
            Self.spin()
            #expect(targets.value.count == 1, "Scrolling back to the message called VoiceOver again.")

            store.send(.binding(.set(\.failure, nil)))
            Self.spin()
            store.send(.sendFinished(.notDelivered))
            Self.spin()
            #expect(targets.value.count == 2)
        }
        let title = String(localized: .feedbackFailedTitle)
        #expect(targets.value.allSatisfy({ $0.hasPrefix(title) }), "\(targets.value)")
    }

    @Test(arguments: [true, false])
    func aFailureDuringTheSendingAnnouncementCallsAgainWhenItEnds(isStillFailed: Bool) throws {
        let store = Self.store(FeedbackReducer.State())
        let calls = LockIsolated(0)
        let pointer = VoiceOverPointer { _ in
            calls.withValue({ $0 += 1 })
        }
        let page = Self.page(store).environment(\.voiceOverPointer, pointer)
        let finish = {
            NotificationCenter.default.post(
                name: UIAccessibility.announcementDidFinishNotification,
                object: nil,
                userInfo: [
                    UIAccessibility.announcementStringValueUserInfoKey: String(localized: .feedbackSending)
                ]
            )
        }
        try HostedView.withRoot(of: page, size: Self.size) { _ in
            store.send(.binding(.set(\.isSending, true)))
            Self.spin()
            store.send(.sendFinished(.offline))
            Self.spin()
            #expect(calls.value == 1)

            if !isStillFailed {
                store.send(.binding(.set(\.failure, nil)))
                Self.spin()
            }
            finish()
            #expect(calls.value == (isStillFailed ? 2 : 1))
            finish()
            #expect(calls.value == (isStillFailed ? 2 : 1))
        }
    }

    @Test
    func anEmptyNoteIsAFourLineFieldThatTakesTheTouch() async throws {
        try await Self.withNote("") { _, field, window in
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
    func aWordBelowTheLimitStaysOpenForConversion() async throws {
        try await Self.withNote("a") { store, field, window in
            try await Self.type(in: field, of: window, for: store)
            field.setMarkedText("かな", selectedRange: NSRange(location: 2, length: 0))
            let isTaken = try await Self.wait(until: { store.note == "aかな" })
            #expect(isTaken)
            #expect(field.markedTextRange != nil)

            field.unmarkText()
            let isConfirmed = try await Self.wait(until: { field.markedTextRange == nil && field.text == "aかな" })
            #expect(isConfirmed)
            #expect(store.note == "aかな")
        }
    }

    @Test
    func aWordThatPassesTheLimitIsCutAndWhatStoodStays() async throws {
        let before = String(repeating: "a", count: FeedbackReducer.noteLimit - 3)
        try await Self.withNote(before) { store, field, window in
            try await Self.type(in: field, of: window, for: store)
            field.setMarkedText("あいうえお", selectedRange: NSRange(location: 5, length: 0))
            let isCut = try await Self.wait(until: { store.note == before + "あいう" && field.text == store.note })
            #expect(isCut, "The note has \(store.note.count) characters, the field \(field.text.count).")
            #expect(store.note.utf16.count == FeedbackReducer.noteLimit)

            field.unmarkText()
            let isConfirmed = try await Self.wait(until: { field.markedTextRange == nil })
            #expect(isConfirmed)
            #expect(store.note == before + "あいう")
            #expect(field.text == store.note)
        }
    }

    @Test
    func aFullNoteTakesNoMoreTyping() async throws {
        let full = String(repeating: "a", count: FeedbackReducer.noteLimit)
        try await Self.withNote(full) { store, field, window in
            try await Self.type(in: field, of: window, for: store)
            for caret in [FeedbackReducer.noteLimit, 10] {
                field.selectedRange = NSRange(location: caret, length: 0)
                for letter in ["b", "c"] {
                    field.insertText(letter)
                    let isRefused = try await Self.wait(until: { field.text == full })
                    #expect(isRefused, "The field has \(field.text.count) characters after \(letter) at \(caret).")
                    #expect(store.note == full)
                    #expect(field.selectedRange == NSRange(location: caret, length: 0))
                }
            }
        }
    }

    @Test
    func aPasteThatPassesTheLimitIsCutWhereItWasPasted() async throws {
        let before = String(repeating: "a", count: FeedbackReducer.noteLimit - 3)
        let cut = "aabcd" + before.dropFirst(2)
        try await Self.withNote(before) { store, field, window in
            try await Self.type(in: field, of: window, for: store)
            field.selectedRange = NSRange(location: 2, length: 0)
            field.insertText("bcdefg")
            let isCut = try await Self.wait(until: { store.note == cut && field.text == cut })
            #expect(isCut, "The note has \(store.note.count) characters, the field \(field.text.count).")
            #expect(field.selectedRange == NSRange(location: 5, length: 0))
        }
    }

    @Test
    func twoFullNotesInTwoWindowsStayApart() async throws {
        let first = String(repeating: "a", count: FeedbackReducer.noteLimit)
        let second = String(repeating: "o", count: FeedbackReducer.noteLimit)
        try await Self.withNote(first) { firstStore, firstField, firstWindow in
            try await Self.withNote(second) { secondStore, secondField, secondWindow in
                try await Self.type(in: secondField, of: secondWindow, for: secondStore)
                secondField.insertText("b")
                try await Self.type(in: firstField, of: firstWindow, for: firstStore)
                firstField.insertText("b")
                let isRefused = try await Self.wait(until: { firstField.text == first && secondField.text == second })
                #expect(isRefused)
                #expect(firstStore.note == first)
                #expect(secondStore.note == second)
            }
        }
    }

    @Test
    func theCaretStaysAboveSendWhileTheNoteGrows() async throws {
        let size = try HostedView.sceneSize()
        try await Self.withNote("", size: size) { store, field, window in
            try await Self.type(in: field, of: window, for: store)
            let form = try #require(Self.views(UICollectionView.self, in: window).first, "The page has no form.")
            for line in 1...40 {
                field.insertText("Line \(line)\n")
                let isStored = try await Self.wait(until: { store.note == field.text })
                #expect(isStored)
            }
            let isInView = try await Self.wait(until: { Self.caretIsInView(of: form, in: field) })
            #expect(
                isInView,
                """
                The caret is at \(Self.caret(of: field, in: form)), the form shows \(form.bounds), \
                inset \(form.adjustedContentInset), contentSize \(form.contentSize).
                """
            )

            field.insertText("\n" + String(repeating: "A pasted sentence. ", count: 100))
            let isStillInView = try await Self.wait(until: {
                store.note == field.text && Self.caretIsInView(of: form, in: field)
            })
            #expect(
                isStillInView,
                """
                The caret is at \(Self.caret(of: field, in: form)), the form shows \(form.bounds), \
                inset \(form.adjustedContentInset), contentSize \(form.contentSize).
                """
            )
        }
    }

    @Test
    func thePageReadsFromCloseDownToSend() throws {
        var state = FeedbackReducer.State()
        state.failure = .offline
        state.topics = [.idea]
        state.note = String(repeating: "i", count: 3_700)
        try Self.read(Self.page(Self.store(state)), size: Self.tallSize) { elements, _ in
            let close = try #require(Self.buttons(labelled: "Close", in: elements).first)
            let title = try #require(Self.header(.feedbackTitle, in: elements))
            #expect(close.accessibilityFrame.minX < title.accessibilityFrame.minX)

            var order = [
                title,
                try #require(Self.identified(AccessibilityIdentifiers.feedbackFailure, in: elements).first),
                try #require(Self.header(.feedbackTopicsHeader, in: elements))
            ]
            for topic in FeedbackTopic.allCases {
                order.append(try #require(Self.rows(of: topic, in: elements).first))
            }
            let remaining = try #require(state.remainingCharacters)
            order += [
                try #require(Self.header(.feedbackNoteHeader, in: elements)),
                try #require(Self.identified(AccessibilityIdentifiers.feedbackNote, in: elements).first),
                try #require(
                    Self.labelled(
                        String(localized: .feedbackMessageRemaining(remaining: remaining)), in: elements
                    )
                    .first
                ),
                try #require(Self.labelled(String(localized: .feedbackAnonymousNote), in: elements).first),
                try #require(Self.identified(AccessibilityIdentifiers.feedbackSend, in: elements).first)
            ]
            Self.expectDownward(order)
        }
    }

    enum SendState: CaseIterable {
        case empty
        case ready
        case sending

        var state: FeedbackReducer.State {
            var state = FeedbackReducer.State()
            if self != .empty {
                state.topics = [.other]
            }
            state.isSending = self == .sending
            return state
        }
    }

    @Test(arguments: SendState.allCases)
    func sendSaysWhyItIsDisabledAndThatItIsSending(state: SendState) throws {
        try Self.read(Self.page(Self.store(state.state))) { elements, _ in
            let sends = Self.identified(AccessibilityIdentifiers.feedbackSend, in: elements)
            #expect(sends.count == 1)
            let send = try #require(sends.first)
            let label: LocalizedStringResource = state == .sending ? .feedbackSending : .feedbackSend
            #expect(send.accessibilityLabel == String(localized: label))
            let hint = state == .empty ? String(localized: .feedbackSendHint) : ""
            #expect((send.accessibilityHint ?? "") == hint)
            #expect(send.accessibilityTraits.contains(.button))
            #expect(send.accessibilityTraits.contains(.notEnabled) == (state != .ready))
        }
    }

    struct CountdownChange: Sendable {
        let previous: Int?
        let current: Int?
        let announced: Int?
    }

    @Test(arguments: [
        CountdownChange(previous: nil, current: nil, announced: nil),
        CountdownChange(previous: nil, current: 200, announced: 200),
        CountdownChange(previous: nil, current: 37, announced: 37),
        CountdownChange(previous: 200, current: 199, announced: nil),
        CountdownChange(previous: 2, current: 1, announced: nil),
        CountdownChange(previous: 1, current: 0, announced: 0),
        CountdownChange(previous: 150, current: 0, announced: 0),
        CountdownChange(previous: nil, current: 0, announced: 0),
        CountdownChange(previous: 0, current: 0, announced: nil),
        CountdownChange(previous: 0, current: 1, announced: nil),
        CountdownChange(previous: 200, current: nil, announced: nil)
    ])
    func theCountdownIsAnnouncedWhenItAppearsAndAtZero(change: CountdownChange) {
        #expect(FeedbackView.announcedRemaining(from: change.previous, to: change.current) == change.announced)
    }

    @Test
    func theDeviceDetailsAreAskedFromSendByTwoEqualButtons() throws {
        var state = FeedbackReducer.State()
        state.topics = [.crash]
        try Self.expectDialog(
            from: state,
            action: .sendTapped,
            anchor: AccessibilityIdentifiers.feedbackSend,
            title: .feedbackDetailsTitle
        ) { actions in
            let sends = actions.filter({ $0.style != .cancel })
            #expect(sends.map(\.title) == [
                String(localized: .feedbackDetailsInclude), String(localized: .feedbackDetailsWordsOnly)
            ])
            #expect(sends.allSatisfy({ $0.style == .default }))
        }
    }

    @Test
    func discardingIsAskedFromCloseByADestructiveButton() throws {
        var state = FeedbackReducer.State()
        state.topics = [.crash]
        try Self.expectDialog(from: state, action: .closeTapped, anchor: nil, title: .feedbackDiscardTitle) { actions in
            let discard = actions.first(where: { $0.title == String(localized: .feedbackDiscardAction) })
            #expect(discard?.style == .destructive)
        }
    }

    @Test
    func aSwipeWithSomethingToLoseAsksWhatCloseAsks() async throws {
        var state = FeedbackReducer.State()
        state.topics = [.crash]
        try await Self.withSheet(state) { store, sheet in
            #expect(sheet.presentedViewController.isModalInPresentation)
            sheet.delegate?.presentationControllerDidAttemptToDismiss?(sheet)
            let isAsked = try await Self.wait(until: {
                sheet.presentedViewController.presentedViewController is UIAlertController
            })
            #expect(isAsked, "The swipe asked nothing.")
            let alert = sheet.presentedViewController.presentedViewController as? UIAlertController
            #expect(alert?.title == String(localized: .feedbackDiscardTitle))

            store.send(.discardDialog(.dismiss))
            store.send(.topicTapped(.crash))
            let isFree = try await Self.wait(until: { !sheet.presentedViewController.isModalInPresentation })
            #expect(isFree, "The sheet stays locked with nothing to lose.")
        }
    }

    @Test
    func aSwipeWhileSendingIsRefusedWithoutAQuestion() async throws {
        var state = FeedbackReducer.State()
        state.topics = [.crash]
        state.isSending = true
        try await Self.withSheet(state) { store, sheet in
            #expect(sheet.presentedViewController.isModalInPresentation)
            sheet.delegate?.presentationControllerDidAttemptToDismiss?(sheet)
            #expect(store.discardDialog == nil)
        }
    }

    // XCTest cannot send Escape on the iOS simulator: its keyboard has no key for it and generates no event. These
    // tests run the key command a hardware keyboard's Escape runs: the first one up the chain from whatever has the
    // keyboard, and from the topmost controller when nothing has it.
    @Test
    func escapeWithSomethingToLoseAsksWhatCloseAsks() async throws {
        var state = FeedbackReducer.State()
        state.topics = [.crash]
        let dismissals = LockIsolated(0)
        try await Self.withSheet(state, dismissals: dismissals) { _, sheet in
            try await Self.pressEscape(in: sheet)
            let isAsked = try await Self.wait(until: {
                sheet.presentedViewController.presentedViewController is UIAlertController
            })
            #expect(isAsked, "Escape asked nothing.")
            let alert = sheet.presentedViewController.presentedViewController as? UIAlertController
            #expect(alert?.title == String(localized: .feedbackDiscardTitle))
            #expect(dismissals.value == 0)
        }
    }

    @Test
    func escapeWithNothingToLoseClosesWithoutAQuestion() async throws {
        let dismissals = LockIsolated(0)
        try await Self.withSheet(FeedbackReducer.State(), dismissals: dismissals) { store, sheet in
            try await Self.pressEscape(in: sheet)
            let isClosed = try await Self.wait(until: { dismissals.value == 1 })
            #expect(isClosed, "Escape did not close the page.")
            #expect(store.discardDialog == nil)
        }
    }

    // Close and its shortcut are disabled while a report is sending, and the system's Escape closes even a locked
    // sheet, so the sheet has to answer the key itself then.
    @Test
    func escapeWhileSendingLeavesThePageOpen() async throws {
        var state = FeedbackReducer.State()
        state.topics = [.crash]
        state.isSending = true
        let dismissals = LockIsolated(0)
        try await Self.withSheet(state, dismissals: dismissals) { _, sheet in
            let page = sheet.presentedViewController
            try await Self.pressEscape(in: sheet)
            let isGone = try await Self.wait(until: { page.presentingViewController == nil }, attempts: 20)
            #expect(!isGone, "Escape closed the sheet in the middle of a send.")
            #expect(dismissals.value == 0)
        }
    }

    @Test(arguments: [false, true], [false, true])
    func keepingEverythingGivesTheNoteBackAsItWas(isTyping: Bool, isAnsweredByEscape: Bool) async throws {
        var state = FeedbackReducer.State()
        state.note = "hello"
        let dismissals = LockIsolated(0)
        try await Self.withSheet(state, dismissals: dismissals) { store, sheet in
            let page = sheet.presentedViewController
            let field = try #require(Self.views(UITextView.self, in: page.view).first, "The page has no text view.")
            if isTyping {
                try await Self.type(in: field, of: try #require(page.view.window), for: store)
                field.selectedRange = NSRange(location: 2, length: 0)
            }
            try await Self.pressEscape(in: sheet)
            let isAsked = try await Self.wait(until: {
                page.presentedViewController is UIAlertController && page.transitionCoordinator == nil
            })
            #expect(isAsked, "Escape asked nothing.")

            if isAnsweredByEscape {
                try await Self.pressEscape(in: sheet)
            } else {
                store.send(.discardDialog(.dismiss))
            }
            let isAnswered = try await Self.wait(until: {
                page.presentedViewController == nil && store.discardDialog == nil
            })
            #expect(isAnswered, "The question stayed.")

            let isBack = try await Self.wait(until: {
                field.isFirstResponder == isTyping && (store.focus == .note) == isTyping
            })
            #expect(isBack, "The note's keyboard focus is \(field.isFirstResponder), it was \(isTyping).")
            #expect(field.text == "hello")
            if isTyping {
                #expect(field.selectedRange == NSRange(location: 2, length: 0))
            }
            #expect(dismissals.value == 0)
        }
    }

    private static func pressEscape(in sheet: UISheetPresentationController) async throws {
        var found: (responder: UIResponder, command: UIKeyCommand)?
        _ = try await wait(until: {
            found = escapeRoute(from: sheet.presentedViewController)
                .lazy
                .compactMap({ responder in escapeCommand(of: responder).map({ (responder, $0) }) })
                .first
            return found != nil
        })
        let (responder, command) = try #require(found, "Nothing on the way answers Escape.")
        let action = try #require(command.action)
        let target = try #require(responder.target(forAction: action, withSender: command))
        #expect(UIApplication.shared.sendAction(action, to: target, from: command, for: nil))
    }

    private static func escapeRoute(from sheet: UIViewController) -> [UIResponder] {
        var top = sheet
        while let next = top.presentedViewController, next.presentingViewController === top {
            top = next
        }
        let focused = sheet.view.window.flatMap({ window in
            views(UIView.self, in: window).first(where: \.isFirstResponder)
        })
        guard let start = focused ?? top.viewIfLoaded else { return [] }
        return Array(sequence(first: start as UIResponder, next: \.next))
    }

    private static func escapeCommand(of responder: UIResponder) -> UIKeyCommand? {
        responder.keyCommands?.first(where: {
            $0.input == UIKeyCommand.inputEscape && $0.modifierFlags.isEmpty && !$0.attributes.contains(.disabled)
        })
    }

    private static func store(
        _ state: FeedbackReducer.State, dismissals: LockIsolated<Int> = LockIsolated(0)
    ) -> StoreOf<FeedbackReducer> {
        Store(initialState: state, reducer: FeedbackReducer.init) {
            $0.dismiss = DismissEffect {
                dismissals.withValue({ $0 += 1 })
            }
            $0.hapticsClient = .noop
            $0.feedbackClient.details = {
                DiagnosticDetails(
                    appVersion: "3.0.0",
                    appBuild: "163",
                    deviceModel: "iPhone18,4",
                    osVersion: "iOS 27.3",
                    locale: "en_US"
                )
            }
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

    private static func header(_ title: LocalizedStringResource, in elements: [NSObject]) -> NSObject? {
        labelled(String(localized: title), in: elements)
            .first(where: { $0.accessibilityTraits.contains(.header) })
    }

    private static func expectDialog(
        from state: FeedbackReducer.State,
        action: FeedbackReducer.Action,
        anchor identifier: String?,
        title: LocalizedStringResource,
        check: ([UIAlertAction]) -> Void
    ) throws {
        let store = store(state)
        let size = try HostedView.sceneSize()
        try AccessibilityElements.read(of: page(store), size: size, withRoot: { elements, root in
            let trigger = identifier.map({ identified($0, in: elements) }) ?? buttons(labelled: "Close", in: elements)
            let source = try #require(trigger.first).accessibilityFrame
            store.send(action)
            let alert = try presentedAlert(from: root)
            #expect(alert.title == String(localized: title))
            check(alert.actions)
            guard root.traitCollection.horizontalSizeClass == .regular else { return }
            let popover = try #require(alert.popoverPresentationController, "The dialog is not a popover.")
            let window = try #require(root.window)
            let anchor = try anchorFrame(of: popover, in: window)
            let middle = CGPoint(x: anchor.midX, y: anchor.midY)
            #expect(source.contains(middle), "The popover points at \(middle), outside its button, \(source).")
        })
    }

    private static func anchorFrame(of popover: UIPopoverPresentationController, in window: UIWindow) throws -> CGRect {
        if let item = popover.sourceItem, let frame = item.frame(in: window) {
            return frame
        }
        if let view = popover.sourceView {
            let rect = popover.sourceRect.isNull || popover.sourceRect.isEmpty ? view.bounds : popover.sourceRect
            return view.convert(rect, to: window)
        }
        Issue.record(
            """
            The popover has no source item or source view: \
            sourceRect=\(popover.sourceRect), \
            barButtonItem=\(String(describing: popover.barButtonItem)), \
            arrowDirection=\(popover.arrowDirection.rawValue).
            """
        )
        throw AnchorMissingError()
    }

    private struct AnchorMissingError: Error {}

    private static func presentedAlert(from root: UIView) throws -> UIAlertController {
        let deadline = Date(timeIntervalSinceNow: 5)
        while alert(presentedOver: root) == nil, Date() < deadline {
            spin()
        }
        return try #require(alert(presentedOver: root), "No alert controller was presented within 5 seconds.")
    }

    private static func alert(presentedOver root: UIView) -> UIAlertController? {
        var controller = root.window?.rootViewController
        while let presented = controller?.presentedViewController {
            if let alert = presented as? UIAlertController { return alert }
            controller = presented
        }
        return nil
    }

    private static func withSheet(
        _ state: FeedbackReducer.State,
        dismissals: LockIsolated<Int> = LockIsolated(0),
        _ body: (StoreOf<FeedbackReducer>, UISheetPresentationController) async throws -> Void
    ) async throws {
        let store = store(state, dismissals: dismissals)
        let presenter = Color.clear.sheet(isPresented: .constant(true)) {
            FeedbackSheet(store: store)
        }
        try await HostedView.withRoot(of: presenter, size: HostedView.sceneSize()) { root in
            let controller = try #require(root.window?.rootViewController)
            let isPresented = try await wait(until: {
                controller.presentedViewController?.viewIfLoaded?.window != nil
                    && controller.transitionCoordinator == nil
            })
            #expect(isPresented, "The sheet did not open.")
            let sheet = try #require(
                controller.presentedViewController?.presentationController as? UISheetPresentationController
            )
            try await body(store, sheet)
        }
    }

    private static func caret(of field: UITextView, in form: UICollectionView) -> CGRect {
        guard let end = field.selectedTextRange?.end else { return .null }
        return field.convert(field.caretRect(for: end), to: form)
    }

    private static func caretIsInView(of form: UICollectionView, in field: UITextView) -> Bool {
        form.bounds.inset(by: form.adjustedContentInset).insetBy(dx: 0, dy: -1).contains(caret(of: field, in: form))
    }

    private static func withNote(
        _ note: String,
        size: CGSize = size,
        _ body: (StoreOf<FeedbackReducer>, UITextView, UIWindow) async throws -> Void
    ) async throws {
        var state = FeedbackReducer.State()
        state.note = note
        let store = store(state)
        try await HostedView.withRoot(of: page(store), size: size) { root in
            defer { root.endEditing(true) }
            let field = try #require(views(UITextView.self, in: root).first, "The page has no text view.")
            let window = try #require(root.window)
            try await body(store, field, window)
        }
    }

    private static func type(
        in field: UITextView, of window: UIWindow, for store: StoreOf<FeedbackReducer>
    ) async throws {
        window.makeKey()
        #expect(field.becomeFirstResponder())
        let isFocused = try await wait(until: { store.focus == .note })
        #expect(isFocused)
        field.selectedRange = NSRange(location: field.text.utf16.count, length: 0)
    }

    private static func wait(until condition: () -> Bool, attempts: Int = 200) async throws -> Bool {
        for _ in 0..<attempts where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        return condition()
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
