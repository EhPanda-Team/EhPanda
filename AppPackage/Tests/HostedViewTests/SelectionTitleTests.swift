import AppModels
import Foundation
@testable import GalleryListComponents
import Resources
import SwiftUI
import Testing
import UIKit

/// The count in the middle of the selection bar: in words where they fit, else a bare number, and the same of the two
/// from one chosen gallery to all of them.
@MainActor
@Suite(.accessibilityRuntime)
struct SelectionTitleTests {
    enum Form: Sendable {
        case words
        case number
    }

    struct WidthCase: Sendable {
        let language: String
        let width: CGFloat
        let form: Form
        /// Where an iPad differs: its bar leaves a narrow window a little more room in the middle.
        var padForm: Form?
    }

    /// The widths of an iPhone mini, of the two usual iPhones and of the narrowest full screen iPad. The forms are what
    /// fits there with 24 galleries loaded (measured on iOS 27.3).
    nonisolated private static let widthCases = [
        WidthCase(language: "en", width: 375, form: .number, padForm: .words),
        WidthCase(language: "en", width: 390, form: .words),
        WidthCase(language: "en", width: 402, form: .words),
        WidthCase(language: "en", width: 744, form: .words),
        WidthCase(language: "de", width: 375, form: .number),
        WidthCase(language: "de", width: 390, form: .number),
        WidthCase(language: "de", width: 402, form: .number),
        WidthCase(language: "de", width: 744, form: .words),
        WidthCase(language: "ja", width: 375, form: .number),
        WidthCase(language: "ja", width: 390, form: .number),
        WidthCase(language: "ja", width: 402, form: .number),
        WidthCase(language: "ja", width: 744, form: .words),
        WidthCase(language: "ko", width: 375, form: .words),
        WidthCase(language: "ko", width: 390, form: .words),
        WidthCase(language: "ko", width: 402, form: .words),
        WidthCase(language: "zh-Hans", width: 375, form: .words),
        WidthCase(language: "zh-Hans", width: 390, form: .words),
        WidthCase(language: "zh-Hans", width: 402, form: .words),
        WidthCase(language: "zh-Hant", width: 375, form: .words),
        WidthCase(language: "zh-Hant", width: 390, form: .words),
        WidthCase(language: "zh-Hant", width: 402, form: .words)
    ]

    @MainActor
    @Observable
    final class Choice {
        var selected = 1
        var loaded = 24
        var pageWidth: CGFloat

        init(pageWidth: CGFloat) {
            self.pageWidth = pageWidth
        }
    }

    private struct Page: View {
        let choice: Choice

        var body: some View {
            NavigationStack {
                Color.clear
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        SelectionBarContent(
                            selectedCount: choice.selected,
                            loadedCount: choice.loaded,
                            pageWidth: choice.pageWidth,
                            areAllSelected: choice.selected == choice.loaded,
                            layout: .constant(.row),
                            toggleSelectAll: {},
                            confirm: {}
                        )
                    }
            }
        }
    }

    /// The count as VoiceOver reads it, and where the title is.
    private struct Title {
        let form: Form
        let frame: CGRect
    }

    /// Reads the title once the bar has taken in the last change.
    private func title(
        of choice: Choice, in window: UIWindow, language: String, sourceLocation: SourceLocation = #_sourceLocation
    ) throws -> Title {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
        var words = LocalizedStringResource.RLocalizable.selectionCount(count: choice.selected)
        words.locale = Locale(identifier: language)
        let spoken = String(localized: words)
        let element = try #require(
            AccessibilityElements.elements(under: window).first(where: { $0.accessibilityLabel == spoken }),
            "Nothing in the bar is read as \(spoken).",
            sourceLocation: sourceLocation
        )
        let frame = window.convert(element.accessibilityFrame, from: window.screen.coordinateSpace)
        let font = Font.headline.monospacedDigit()
        func width(_ text: String) -> CGFloat {
            UIHostingController(rootView: Text(verbatim: text).font(font))
                .sizeThatFits(in: CGSize(width: 1_000, height: 100)).width
        }
        let number = width(choice.selected.formatted(.number.locale(Locale(identifier: language))))
        // Neither form is ever cut or squeezed: at this text size it has its own width or more.
        let isNumber = frame.width < width(spoken) - 0.5
        #expect(
            frame.width >= (isNumber ? number : width(spoken)) - 0.5,
            "\(spoken) has \(frame.width) pt.",
            sourceLocation: sourceLocation
        )
        #expect(!isNumber || frame.width < number + 1, "\(spoken) is cut to \(frame.width) pt.",
                sourceLocation: sourceLocation)
        return Title(form: isNumber ? .number : .words, frame: frame)
    }

    @Test(arguments: widthCases)
    func theCountKeepsItsFormFromOneChosenGalleryToAll(testCase: WidthCase) throws {
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let expected = (isPad ? testCase.padForm : nil) ?? testCase.form
        let choice = Choice(pageWidth: testCase.width)
        let host = Page(choice: choice).environment(\.locale, Locale(identifier: testCase.language))
        try HostedView.withRoot(of: host, size: CGSize(width: testCase.width, height: 700)) { root in
            let window = try #require(root.window)
            var centres: [CGFloat] = []
            for selected in 1...choice.loaded {
                choice.selected = selected
                let title = try title(of: choice, in: window, language: testCase.language)
                #expect(
                    title.form == expected, "\(testCase.language) at \(testCase.width) pt: \(selected) chosen"
                )
                // With all chosen the leading control has its other name, and the system may move the middle.
                if selected < choice.loaded {
                    centres.append(title.frame.midX)
                }
            }
            let lowest = try #require(centres.min())
            let highest = try #require(centres.max())
            #expect(
                highest - lowest < 1,
                "\(testCase.language) at \(testCase.width) pt: the title moves while galleries are chosen: \(centres)"
            )
        }
    }

    @Test
    func theFormIsChosenAgainWhenTheLoadedGalleriesChange() throws {
        let choice = Choice(pageWidth: 390)
        try HostedView.withRoot(of: Page(choice: choice), size: CGSize(width: 390, height: 700)) { root in
            let window = try #require(root.window)
            #expect(try title(of: choice, in: window, language: "en").form == .words)

            // `100,000 Selected` would not fit, so one chosen gallery is already a number.
            choice.loaded = 100_000
            #expect(try title(of: choice, in: window, language: "en").form == .number)

            choice.loaded = 24
            #expect(try title(of: choice, in: window, language: "en").form == .words)
        }
    }

    @Test
    func theFormIsChosenAgainWhenThePageWidthChanges() throws {
        let choice = Choice(pageWidth: 375)
        let host = Page(choice: choice).environment(\.locale, Locale(identifier: "de"))
        try HostedView.withRoot(of: host, size: CGSize(width: choice.pageWidth, height: 700)) { root in
            let window = try #require(root.window)
            #expect(try title(of: choice, in: window, language: "de").form == .number)

            for (width, form) in [(744, Form.words), (375, Form.number)] as [(CGFloat, Form)] {
                choice.pageWidth = width
                window.frame.size.width = width
                window.layoutIfNeeded()
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
                #expect(try title(of: choice, in: window, language: "de").form == form, "\(width) pt wide")
            }
        }
    }

    @Test
    func theFormIsChosenAgainWhenTheTextSizeChanges() throws {
        let choice = Choice(pageWidth: 402)
        try HostedView.withRoot(of: Page(choice: choice), size: CGSize(width: 402, height: 700)) { root in
            let window = try #require(root.window)
            #expect(try title(of: choice, in: window, language: "en").form == .words)

            window.traitOverrides.preferredContentSizeCategory = .extraExtraExtraLarge
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
            for selected in 1...choice.loaded {
                choice.selected = selected
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
                let element = try #require(
                    AccessibilityElements.elements(under: window)
                        .first(where: { $0.accessibilityLabel == "\(selected) Selected" })
                )
                // The words are wider than 100 pt at this size.
                #expect(element.accessibilityFrame.width < 60, "\(selected) Selected")
            }

            window.traitOverrides.preferredContentSizeCategory = .large
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
            #expect(try title(of: choice, in: window, language: "en").form == .words)
        }
    }
}
