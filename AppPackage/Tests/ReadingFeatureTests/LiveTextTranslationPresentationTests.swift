import CoreGraphics
import Foundation
@testable import ReadingFeature
import Testing
import TestingSupport

// Tapping a Live Text group opens the system's translation of its text. One state decides whether a translation is
// showing, so a second tap while it is showing cannot present it again (UIKit asserts on a second translate session).
@Suite(.isolatedAppStorage)
struct LiveTextTranslationPresentationTests {
    private let anchor = CGRect(x: 10, y: 20, width: 100, height: 40)

    @Test
    func aTapPresentsTheGroupsTextAnchoredAtTheGroup() {
        var presentation = LiveTextTranslationPresentation()

        let started = presentation.present("You sent me away,", anchoredAt: anchor)

        #expect(started)
        #expect(presentation.isPresented)
        #expect(presentation.text == "You sent me away,")
        #expect(presentation.anchor == anchor)
    }

    @Test
    func aSecondTapWhileItIsShowingDoesNotPresentAgain() {
        var presentation = LiveTextTranslationPresentation()
        _ = presentation.present("first", anchoredAt: anchor)
        let other = CGRect(x: 0, y: 0, width: 5, height: 5)

        let started = presentation.present("second", anchoredAt: other)

        #expect(started == false)
        #expect(presentation.isPresented)
        #expect(presentation.text == "first")
        #expect(presentation.anchor == anchor)
    }

    @Test
    func aTapAfterTheTranslationWasDismissedPresentsTheNewText() {
        var presentation = LiveTextTranslationPresentation()
        _ = presentation.present("first", anchoredAt: anchor)
        presentation.isPresented = false

        let started = presentation.present("second", anchoredAt: anchor)

        #expect(started)
        #expect(presentation.isPresented)
        #expect(presentation.text == "second")
    }

    @Test
    func emojiAreLeftOutOfTheTranslatedText() {
        var presentation = LiveTextTranslationPresentation()

        let started = presentation.present("こんにちは😀", anchoredAt: anchor)

        #expect(started)
        #expect(presentation.text == "こんにちは")
    }

    @Test
    func aGroupOfNothingButEmojiPresentsNothing() {
        var presentation = LiveTextTranslationPresentation()

        let started = presentation.present("😀😀", anchoredAt: anchor)

        #expect(started == false)
        #expect(presentation.isPresented == false)
        #expect(presentation.text.isEmpty)
    }
}
