@testable import AppFeature
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import FavoritesFeature
import Foundation
@testable import GalleryListComponents
import Resources
import SFSafeSymbols
import SwiftUI
import Testing
import UIKit

/// The two bars of select mode: the selection bar in the navigation bar, and the action row at the bottom.
@MainActor
@Suite(.accessibilityRuntime)
struct SelectionToolbarTests {
    /// The narrowest window the app supports.
    private static let narrowSize = CGSize(width: 375, height: 700)
    private static let phoneSize = CGSize(width: 402, height: 700)

    nonisolated private static let typeSizes: [DynamicTypeSize] = [
        .large, .xLarge, .xxLarge, .xxxLarge,
        .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5
    ]

    nonisolated private static let german = Locale(identifier: "de")

    private func withIsolatedStorage<Result>(_ body: () throws -> Result) throws -> Result {
        try withIsolatedAppStorage(named: "SelectionToolbarTests") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .previewLoggedIn
            } operation: {
                try body()
            }
        }
    }

    // MARK: Selection bar

    private func barHost(
        selectedCount: Int = 2, areAllSelected: Bool = false, layout: GalleryListDisplayMode = .row,
        locale: Locale = Locale(identifier: "en_US"), pageWidth: CGFloat = phoneSize.width
    ) -> some View {
        NavigationStack {
            Color.clear
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    SelectionBarContent(
                        selectedCount: selectedCount,
                        loadedCount: 24,
                        pageWidth: pageWidth,
                        areAllSelected: areAllSelected,
                        layout: .constant(layout),
                        toggleSelectAll: {},
                        confirm: {}
                    )
                }
        }
        .environment(\.locale, locale)
    }

    private static func text(_ resource: LocalizedStringResource, in locale: Locale = Locale(identifier: "en_US"))
        -> String {
        var resource = resource
        resource.locale = locale
        return String(localized: resource)
    }

    private static func element(_ identifier: String, in window: UIWindow) throws -> NSObject {
        try #require(
            AccessibilityElements.elements(under: window)
                .first(where: { AccessibilityElements.identifier(of: $0) == identifier }),
            "No element is identified \(identifier)."
        )
    }

    private static func frame(of element: NSObject, in window: UIWindow) -> CGRect {
        window.convert(element.accessibilityFrame, from: window.screen.coordinateSpace)
    }

    private static func views(under view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap(views(under:))
    }

    /// D-02: the confirm button is the system's checkmark, with a spoken name and no text to see.
    @Test
    func theConfirmButtonShowsAnImageAndNoText() throws {
        try withIsolatedStorage {
            try HostedView.withRoot(of: barHost(), size: Self.phoneSize) { root in
                let window = try #require(root.window)
                let element = try Self.element(AccessibilityIdentifiers.gallerySelectionConfirm, in: window)
                #expect(element.accessibilityLabel == Self.text(.RLocalizable.accessibilityDoneSelecting))
                // A text label would make it wider than the other control that is an icon alone.
                let layoutSwitch = try Self.element(
                    AccessibilityIdentifiers.gallerySelectionLayoutSwitch, in: window
                )
                let widths = [element, layoutSwitch].map({ Self.frame(of: $0, in: window).width })
                #expect(widths[0] <= widths[1] + 12, "The confirm button and the layout switch are \(widths) wide.")

                // Every view that lies within the button, however the bar builds it.
                let button = Self.frame(of: element, in: window).insetBy(dx: -2, dy: -2)
                let drawn = Self.views(under: window).filter({
                    Self.isOnScreen($0, in: window) && button.contains($0.convert($0.bounds, to: window))
                })
                #expect(drawn.contains(where: { ($0 as? UIImageView)?.image != nil }))
                let texts = drawn.compactMap({ ($0 as? UILabel)?.text }).filter({ !$0.isEmpty })
                #expect(texts.isEmpty, "The confirm button shows \(texts).")
            }
        }
    }

    @Test(arguments: [false, true])
    func theLeadingControlSaysWhatItWillDo(areAllSelected: Bool) throws {
        try withIsolatedStorage {
            try HostedView.withRoot(of: barHost(areAllSelected: areAllSelected), size: Self.phoneSize) { root in
                let window = try #require(root.window)
                let element = try Self.element(AccessibilityIdentifiers.gallerySelectionSelectAll, in: window)
                let expected: LocalizedStringResource = areAllSelected
                    ? .RLocalizable.myTagsDeselectAll : .RLocalizable.menuSelectAll
                #expect(element.accessibilityLabel == Self.text(expected))
            }
        }
    }

    /// The bar may leave the count out, so the leading control speaks it; with nothing selected there is none.
    @Test(arguments: [0, 2])
    func theLeadingControlSpeaksTheCount(selectedCount: Int) throws {
        try withIsolatedStorage {
            try HostedView.withRoot(of: barHost(selectedCount: selectedCount), size: Self.phoneSize) { root in
                let window = try #require(root.window)
                let element = try Self.element(AccessibilityIdentifiers.gallerySelectionSelectAll, in: window)
                let count = Self.text(.RLocalizable.selectionCount(count: selectedCount))
                #expect((element.accessibilityValue ?? "") == (selectedCount == 0 ? "" : count))
            }
        }
    }

    /// The confirm button must never move into an overflow menu, so it is the one item in the bar's pinned group.
    @Test
    func theConfirmButtonAloneIsPinned() throws {
        try withIsolatedStorage {
            try HostedView.withRoot(of: barHost(), size: Self.phoneSize) { root in
                let window = try #require(root.window)
                let bar = try #require(Self.views(under: window).compactMap({ $0 as? UINavigationBar }).first)
                let pinned = bar.topItem?.pinnedTrailingGroup?.barButtonItems ?? []
                #expect(pinned.count == 1, "\(Self.items(of: bar))")

                // The pinned end is the trailing one: the confirm button stands there, not the layout switch.
                let layoutSwitch = try Self.element(
                    AccessibilityIdentifiers.gallerySelectionLayoutSwitch, in: window
                )
                let confirm = try Self.element(AccessibilityIdentifiers.gallerySelectionConfirm, in: window)
                #expect(Self.frame(of: confirm, in: window).minX >= Self.frame(of: layoutSwitch, in: window).maxX)
            }
        }
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func theLayoutSwitchNamesTheLayoutItSwitchesTo(layout: GalleryListDisplayMode) throws {
        try withIsolatedStorage {
            try HostedView.withRoot(of: barHost(layout: layout), size: Self.phoneSize) { root in
                let window = try #require(root.window)
                let element = try Self.element(AccessibilityIdentifiers.gallerySelectionLayoutSwitch, in: window)
                let expected: LocalizedStringResource = layout == .row
                    ? .RLocalizable.accessibilitySwitchToGrid : .RLocalizable.accessibilitySwitchToList
                #expect(element.accessibilityLabel == Self.text(expected))
            }
        }
    }

    /// At the default text size the narrowest window holds all three controls, with the longest leading text.
    @Test(arguments: ["de", "ja"])
    func theTrailingControlsStayInANarrowBar(language: String) throws {
        let locale = Locale(identifier: language)
        try withIsolatedStorage {
            let host = barHost(areAllSelected: true, locale: locale, pageWidth: Self.narrowSize.width)
            try HostedView.withRoot(of: host, size: Self.narrowSize) { root in
                let window = try #require(root.window)
                let leading = try Self.element(AccessibilityIdentifiers.gallerySelectionSelectAll, in: window)
                #expect(leading.accessibilityLabel == Self.text(.RLocalizable.myTagsDeselectAll, in: locale))

                let identifiers = [
                    AccessibilityIdentifiers.gallerySelectionSelectAll,
                    AccessibilityIdentifiers.gallerySelectionLayoutSwitch,
                    AccessibilityIdentifiers.gallerySelectionConfirm
                ]
                var previousEnd: CGFloat = 0
                for identifier in identifiers {
                    let frame = Self.frame(of: try Self.element(identifier, in: window), in: window)
                    #expect(frame.width > 0 && frame.minX >= previousEnd, "\(identifier) is at \(frame).")
                    #expect(frame.maxX <= Self.narrowSize.width, "\(identifier) ends at \(frame.maxX).")
                    previousEnd = frame.maxX
                }
            }
        }
    }

    /// With nothing chosen the middle says what to do. The narrowest window holds all of it, whole and at the default
    /// text size, between `Select All` and the two buttons.
    @Test(arguments: ["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"])
    func theEmptyTitleStaysWholeInTheNarrowestBar(language: String) throws {
        let locale = Locale(identifier: language)
        let title = Self.text(.RLocalizable.selectionSelectItems, in: locale)
        let whole = UIHostingController(rootView: Text(verbatim: title).font(.headline))
            .sizeThatFits(in: CGSize(width: 1_000, height: 100)).width
        try withIsolatedStorage {
            let host = barHost(selectedCount: 0, locale: locale, pageWidth: Self.narrowSize.width)
            try HostedView.withRoot(of: host, size: Self.narrowSize) { root in
                let window = try #require(root.window)
                try #require(root.traitCollection.preferredContentSizeCategory == .large)
                let leading = try Self.element(AccessibilityIdentifiers.gallerySelectionSelectAll, in: window)
                #expect(leading.accessibilityLabel == Self.text(.RLocalizable.menuSelectAll, in: locale))
                let layoutSwitch = try Self.element(
                    AccessibilityIdentifiers.gallerySelectionLayoutSwitch, in: window
                )
                let confirm = try Self.element(AccessibilityIdentifiers.gallerySelectionConfirm, in: window)
                let controls = [leading, layoutSwitch, confirm].map({ Self.frame(of: $0, in: window) })
                #expect(controls[0].minX >= 0 && controls[0].maxX <= controls[1].minX, "\(controls)")
                #expect(controls[1].maxX <= controls[2].minX, "\(controls)")
                #expect(controls[2].maxX <= Self.narrowSize.width, "\(controls)")

                let element = try #require(
                    AccessibilityElements.elements(under: window).first(where: { $0.accessibilityLabel == title }),
                    "The bar shows no \(title)."
                )
                let middle = Self.frame(of: element, in: window)
                #expect(middle.width >= whole - 0.5, "\(title) has \(middle.width) of \(whole) pt.")
                #expect(controls[0].maxX <= middle.minX + 0.5 && middle.maxX <= controls[1].minX + 0.5)
            }
        }
    }

    /// The largest text size, set on the window: the bar reads UIKit's traits, not the SwiftUI environment.
    private static func useLargestTextSize(in window: UIWindow, root: UIView) throws {
        let largest = UIContentSizeCategory.accessibilityExtraExtraExtraLarge
        window.traitOverrides.preferredContentSizeCategory = largest
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
        try #require(root.traitCollection.preferredContentSizeCategory == largest)
    }

    /// Hosts the German bar at the largest text size in a window `width` points wide.
    private func withLargeTextBar<Result>(
        width: CGFloat, areAllSelected: Bool, _ body: (UIWindow) throws -> Result
    ) throws -> Result {
        let locale = Self.german
        // With nothing selected the middle holds its longest text.
        let selectedCount = areAllSelected ? 24 : 0
        return try withIsolatedStorage {
            let host = barHost(
                selectedCount: selectedCount, areAllSelected: areAllSelected, locale: locale, pageWidth: width
            )
            return try HostedView.withRoot(of: host, size: CGSize(width: width, height: 700)) { root in
                let window = try #require(root.window)
                try Self.useLargestTextSize(in: window, root: root)
                return try body(window)
            }
        }
    }

    /// D-06: the system sizes the bar's text. In the narrowest window, in German at the largest text size, the count is
    /// what gives way: the leading text stays whole and the confirm button stays in the bar.
    @Test(arguments: [false, true])
    func theLeadingTextStaysWholeAtTheLargestTextSize(areAllSelected: Bool) throws {
        // A window with room to spare shows how much the leading text takes. Only that is read there: in a 700 pt
        // (regular width) window the element walk finds the leading control alone, although both trailing buttons are
        // drawn and in the navigation item (observed on iOS 27.3).
        let room = try withLargeTextBar(width: 700, areAllSelected: areAllSelected) { window in
            let leading = try Self.element(AccessibilityIdentifiers.gallerySelectionSelectAll, in: window)
            return Self.frame(of: leading, in: window).width
        }
        let middle = Self.text(
            areAllSelected ? .RLocalizable.selectionCount(count: 24) : .RLocalizable.selectionSelectItems,
            in: Self.german
        )

        try withLargeTextBar(width: Self.narrowSize.width, areAllSelected: areAllSelected) { window in
            let leadingElement = try Self.element(AccessibilityIdentifiers.gallerySelectionSelectAll, in: window)
            let leading = Self.frame(of: leadingElement, in: window)
            let confirmElement = try Self.element(AccessibilityIdentifiers.gallerySelectionConfirm, in: window)
            let confirm = Self.frame(of: confirmElement, in: window)
            #expect(leading.width >= room - 0.5, "The leading text has \(leading.width) of \(room) pt.")
            #expect(leading.minX >= 0 && leading.maxX <= confirm.minX, "\(leading) and \(confirm)")
            #expect(confirm.maxX <= Self.narrowSize.width, "The confirm button is at \(confirm).")
            // The count is left out here, so the leading control has to speak it.
            #expect((leadingElement.accessibilityValue ?? "") == (areAllSelected ? middle : ""))

            // The layout switch may give way to the overflow menu; where it is shown, it lies between the two.
            let elements = AccessibilityElements.elements(under: window)
            let layoutSwitch = elements
                .first(where: {
                    AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.gallerySelectionLayoutSwitch
                })
                .map({ Self.frame(of: $0, in: window) })
            if let layoutSwitch {
                #expect(layoutSwitch.minX >= leading.maxX && layoutSwitch.maxX <= confirm.minX)
            }
            // Where the bar still shows the middle text, it covers no control.
            if let element = elements.first(where: { $0.accessibilityLabel == middle }) {
                let frame = Self.frame(of: element, in: window)
                let end = layoutSwitch?.minX ?? confirm.minX
                #expect(
                    frame.minX >= leading.maxX - 0.5 && frame.maxX <= end + 0.5,
                    "The middle text is at \(frame), between \(leading.maxX) and \(end)."
                )
            }
        }
    }

    // MARK: Pictures

    struct BarPicture: Sendable {
        let name: String
        let width: CGFloat
        let language: String
        let isLargestText: Bool
        let selectedCount: Int
        let areAllSelected: Bool
    }

    /// Records the hosted window as it is drawn, as a PNG attached to the test.
    private static func record(_ window: UIWindow, named name: String) {
        var isDrawn = false
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            isDrawn = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        #expect(isDrawn, "The window of \(name) was not drawn.")
        Attachment.record(image, named: "\(name).png", as: .png)
    }

    /// The identified elements a test can find in the window, with their frames.
    private static func elementList(in window: UIWindow) -> String {
        AccessibilityElements.elements(under: window)
            .compactMap({ element in
                guard let identifier = AccessibilityElements.identifier(of: element), !identifier.isEmpty else {
                    return nil
                }
                return "element id=\(identifier) frame=\(frame(of: element, in: window))"
            })
            .joined(separator: "\n")
    }

    /// What the navigation item holds, group by group: an item missing from the bar is missing or misplaced here.
    private static func items(of bar: UINavigationBar) -> String {
        guard let navigationItem = bar.topItem else { return "no navigation item" }
        let places: [(String, [UIBarButtonItemGroup])] = [
            ("leading", navigationItem.leadingItemGroups),
            ("trailing", navigationItem.trailingItemGroups),
            ("pinned", [navigationItem.pinnedTrailingGroup].compactMap({ $0 }))
        ]
        return places.flatMap({ place, groups in
            groups.enumerated().flatMap({ index, group in
                group.barButtonItems.map({ button in
                    let custom = button.customView.map({ String(describing: type(of: $0)) }) ?? "-"
                    return "\(place)[\(index)] title=\(button.title ?? "-") image=\(button.image != nil) "
                        + "custom=\(custom) id=\(button.accessibilityIdentifier ?? "-") hidden=\(button.isHidden)"
                })
            })
        })
        .joined(separator: "\n")
    }

    /// Pictures of the real bar to look at, with the list of its items.
    @Test(arguments: [
        BarPicture(
            name: "bar-402-en-2-selected", width: 402, language: "en_US", isLargestText: false,
            selectedCount: 2, areAllSelected: false
        ),
        BarPicture(
            name: "bar-375-en-none-selected", width: 375, language: "en_US", isLargestText: false,
            selectedCount: 0, areAllSelected: false
        ),
        BarPicture(
            name: "bar-375-en-all-selected", width: 375, language: "en_US", isLargestText: false,
            selectedCount: 24, areAllSelected: true
        ),
        BarPicture(
            name: "bar-375-de-none-selected", width: 375, language: "de", isLargestText: false,
            selectedCount: 0, areAllSelected: false
        ),
        BarPicture(
            name: "bar-375-de-all-selected", width: 375, language: "de", isLargestText: false,
            selectedCount: 24, areAllSelected: true
        ),
        BarPicture(
            name: "bar-375-ja-none-selected", width: 375, language: "ja", isLargestText: false,
            selectedCount: 0, areAllSelected: false
        ),
        BarPicture(
            name: "bar-375-ja-all-selected", width: 375, language: "ja", isLargestText: false,
            selectedCount: 24, areAllSelected: true
        ),
        BarPicture(
            name: "bar-375-de-ax5-none-selected", width: 375, language: "de", isLargestText: true,
            selectedCount: 0, areAllSelected: false
        ),
        BarPicture(
            name: "bar-375-de-ax5-all-selected", width: 375, language: "de", isLargestText: true,
            selectedCount: 24, areAllSelected: true
        ),
        BarPicture(
            name: "bar-700-de-ax5-all-selected", width: 700, language: "de", isLargestText: true,
            selectedCount: 24, areAllSelected: true
        )
    ])
    func theBarIsRecorded(picture: BarPicture) throws {
        try withIsolatedStorage {
            let host = barHost(
                selectedCount: picture.selectedCount, areAllSelected: picture.areAllSelected,
                locale: Locale(identifier: picture.language), pageWidth: picture.width
            )
            try HostedView.withRoot(of: host, size: CGSize(width: picture.width, height: 700)) { root in
                let window = try #require(root.window)
                if picture.isLargestText {
                    try Self.useLargestTextSize(in: window, root: root)
                }
                Self.record(window, named: picture.name)
                let bar = try #require(Self.views(under: window).compactMap({ $0 as? UINavigationBar }).first)
                let list = [
                    "horizontal size class=\(window.traitCollection.horizontalSizeClass.rawValue)",
                    Self.items(of: bar),
                    Self.elementList(in: window)
                ].joined(separator: "\n")
                Attachment.record(list, named: "\(picture.name).txt")
            }
        }
    }

    /// The row with the two controls of Favorites, over an empty page.
    @Test(arguments: [false, true])
    func theActionRowIsRecorded(isLargestText: Bool) throws {
        let name = isLargestText ? "row-375-de-ax5" : "row-402-en"
        let width = isLargestText ? Self.narrowSize.width : Self.phoneSize.width
        try withIsolatedStorage {
            let host = Color(uiColor: .systemBackground)
                .safeAreaBar(edge: .bottom) {
                    SelectionToolbar {
                        SelectionToolbarButton(.RLocalizable.myTagsMove, systemSymbol: .folder) {}
                            .disabled(true)
                        SelectionToolbarButton(
                            .RLocalizable.myTagsRemove, systemSymbol: .heartSlash, colorRole: .destructive
                        ) {}
                            .disabled(true)
                    }
                }
                .environment(\.locale, Locale(identifier: isLargestText ? "de" : "en_US"))
            try HostedView.withRoot(of: host, size: CGSize(width: width, height: 240)) { root in
                let window = try #require(root.window)
                if isLargestText {
                    try Self.useLargestTextSize(in: window, root: root)
                }
                Self.record(window, named: name)
            }
        }
    }

    // MARK: Action row

    /// A catalog entry would not be long enough to wrap, so the text is given as it is.
    private static func resource(_ text: String) -> LocalizedStringResource {
        LocalizedStringResource("\(text)")
    }

    /// The two actions of Favorites, or three as on Downloads.
    private static func row(titles: [String], areEnabled: Bool = true) -> some View {
        let identifiers = [
            AccessibilityIdentifiers.gallerySelectionPause,
            AccessibilityIdentifiers.gallerySelectionResume,
            AccessibilityIdentifiers.gallerySelectionDelete
        ]
        return SelectionToolbar {
            ForEach(Array(zip(titles, identifiers)), id: \.1) { title, identifier in
                SelectionToolbarButton(resource(title), systemSymbol: .trash) {}
                    .disabled(!areEnabled)
                    .accessibilityIdentifier(identifier)
            }
        }
    }

    private static func height(of view: some View, typeSize: DynamicTypeSize) -> CGFloat {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, typeSize))
            .sizeThatFits(in: CGSize(width: narrowSize.width, height: .greatestFiniteMagnitude))
            .height
    }

    /// D-04: the row grows no further than at Extra Large.
    @Test(arguments: [["Verschieben", "Entfernen"], ["Anhalten", "Fortsetzen", "Löschen"]])
    func theRowIsAsHighAtAX5AsAtExtraLarge(titles: [String]) {
        let row = Self.row(titles: titles)

        #expect(Self.height(of: row, typeSize: .accessibility5) == Self.height(of: row, typeSize: .xLarge))
    }

    /// A title far too long for its control takes no second line, so the row stays as high as with short titles.
    @Test(arguments: typeSizes)
    func everyTitleKeepsToOneLine(typeSize: DynamicTypeSize) {
        let long = "Move every selected gallery to another favorites category"
        for count in [2, 3] {
            let short = Self.height(of: Self.row(titles: Array(repeating: "A", count: count)), typeSize: typeSize)
            let wrapping = Self.height(of: Self.row(titles: Array(repeating: long, count: count)), typeSize: typeSize)
            #expect(wrapping == short, "\(count) controls are \(wrapping) pt high, not \(short) pt.")
        }
    }

    @Test
    func theRowsControlsStayInsideANarrowWindowInGerman() throws {
        let titles = ["Anhalten", "Fortsetzen", "Löschen"]
        try withIsolatedStorage {
            let host = Self.row(titles: titles).environment(\.locale, Self.german)
            try HostedView.withRoot(of: host, size: Self.narrowSize) { root in
                let window = try #require(root.window)
                var previousEnd: CGFloat = 0
                for identifier in [
                    AccessibilityIdentifiers.gallerySelectionPause,
                    AccessibilityIdentifiers.gallerySelectionResume,
                    AccessibilityIdentifiers.gallerySelectionDelete
                ] {
                    let frame = Self.frame(of: try Self.element(identifier, in: window), in: window)
                    #expect(frame.width > 0 && frame.minX >= previousEnd, "\(identifier) is at \(frame).")
                    #expect(frame.maxX <= Self.narrowSize.width, "\(identifier) ends at \(frame.maxX).")
                    previousEnd = frame.maxX
                }
            }
        }
    }

    @Test(arguments: [false, true])
    func theRowSaysWhichControlsAreOff(areEnabled: Bool) throws {
        try withIsolatedStorage {
            let host = Self.row(titles: ["Anhalten", "Fortsetzen"], areEnabled: areEnabled)
            try HostedView.withRoot(of: host, size: Self.phoneSize) { root in
                let window = try #require(root.window)
                let element = try Self.element(AccessibilityIdentifiers.gallerySelectionPause, in: window)
                #expect(element.accessibilityTraits.contains(.notEnabled) == !areEnabled)
            }
        }
    }

    // MARK: Fold

    /// G-16. The bar is 951 points wide, as the open iPhone Duo's window is in landscape.
    @Test
    func aRowThatWouldCrossTheFoldMovesToTheWiderSide() {
        let barWidth: CGFloat = 951
        let centred = SelectionToolbarPlacement.span(in: barWidth, fold: nil)
        #expect(centred.minX == 285.5 && centred.width == 380)

        // A fold clear of the centred row leaves it where it is.
        let clear = CGRect(x: 100, y: 0, width: 40, height: 80)
        let unmoved = SelectionToolbarPlacement.span(in: barWidth, fold: clear)
        #expect(unmoved.minX == centred.minX && unmoved.width == centred.width)

        // More of the page after the fold, then more before it, then as much on each side.
        for (fold, side) in [
            (CGRect(x: 380, y: 0, width: 40, height: 80), CGFloat(420)...CGFloat(951)),
            (CGRect(x: 520, y: 0, width: 40, height: 80), CGFloat(0)...CGFloat(520)),
            (CGRect(x: 455.5, y: 0, width: 40, height: 80), CGFloat(0)...CGFloat(455.5))
        ] {
            let span = SelectionToolbarPlacement.span(in: barWidth, fold: fold)
            #expect(side.contains(span.minX) && side.contains(span.minX + span.width), "\(span) with \(fold)")
        }
    }

    @Test
    func theHostedRowKeepsClearOfTheFold() throws {
        let fold = CGRect(x: 181, y: 0, width: 40, height: 80)
        try withIsolatedStorage {
            let host = SelectionToolbarRow(fold: fold) {
                SelectionToolbarButton(.RLocalizable.myTagsMove, systemSymbol: .folder) {}
                    .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionMove)
                SelectionToolbarButton(.RLocalizable.myTagsRemove, systemSymbol: .heartSlash) {}
                    .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionRemove)
            }
            try HostedView.withRoot(of: host, size: Self.phoneSize) { root in
                let window = try #require(root.window)
                for identifier in [
                    AccessibilityIdentifiers.gallerySelectionMove, AccessibilityIdentifiers.gallerySelectionRemove
                ] {
                    let frame = Self.frame(of: try Self.element(identifier, in: window), in: window)
                    #expect(frame.width > 0 && frame.maxX <= fold.minX, "\(identifier) is at \(frame).")
                }
            }
        }
    }

    // MARK: Tabs

    private static func isOnScreen(_ view: UIView, in window: UIWindow) -> Bool {
        var shown = view.convert(view.bounds, to: window).intersection(window.bounds)
        var current: UIView? = view
        while let ancestor = current {
            if ancestor.isHidden || ancestor.alpha < 0.01 {
                return false
            }
            if ancestor.clipsToBounds {
                shown = shown.intersection(ancestor.convert(ancestor.bounds, to: window))
            }
            current = ancestor.superview
        }
        return shown.width > 1 && shown.height > 1
    }

    struct TabCase: Sendable {
        let isCompactWidth: Bool
        let usesSidebar: Bool
        let hidesTabs: Bool
    }

    /// Selecting hides the tabs in a compact width and keeps them in a regular one; without the sidebar, on iPhone, it
    /// hides them in either.
    @Test(arguments: [
        TabCase(isCompactWidth: true, usesSidebar: true, hidesTabs: true),
        TabCase(isCompactWidth: false, usesSidebar: true, hidesTabs: false),
        TabCase(isCompactWidth: true, usesSidebar: false, hidesTabs: true),
        TabCase(isCompactWidth: false, usesSidebar: false, hidesTabs: true)
    ])
    func selectingHidesTheTabsByWidth(tabCase: TabCase) async throws {
        let hides = LibraryReducer.State.hidesTabBarWhileSelecting(
            isCompactWidth: tabCase.isCompactWidth, usesSidebar: tabCase.usesSidebar
        )
        #expect(hides == tabCase.hidesTabs)

        try await withIsolatedAppStorage(named: "SelectionToolbarTests") { defaults in
            try await withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .previewLoggedIn
            } operation: {
                try await expectTabs(hidden: tabCase.hidesTabs, under: hides)
            }
        }
    }

    // MARK: Back button

    /// A collapsed split view shows Favorites with a way back to the categories. Selecting takes it away, so the page
    /// cannot be left with its selection open, and confirming brings it back.
    @Test
    func selectingTakesTheWayBackAway() async throws {
        try await withIsolatedAppStorage(named: "SelectionToolbarTests") { defaults in
            try await withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .previewLoggedIn
            } operation: {
                let store = Store(initialState: FavoritesReducer.State(), reducer: FavoritesReducer.init)
                let host = NavigationSplitView(preferredCompactColumn: .constant(.detail)) {
                    Color.clear
                } detail: {
                    FavoritesView(store: store)
                }
                .environment(\.horizontalSizeClass, .compact)

                try await HostedView.withRoot(of: host, size: Self.phoneSize) { root in
                    let window = try #require(root.window)
                    @MainActor func showsBackButton() -> Bool {
                        AccessibilityElements.elements(under: window).contains(where: {
                            AccessibilityElements.identifier(of: $0) == "BackButton"
                                && ($0 as? UIView).map({ Self.isOnScreen($0, in: window) }) != false
                        })
                    }
                    try await Task.sleep(for: .seconds(1))
                    try #require(showsBackButton(), "There is no way back before selecting.")

                    store.send(.binding(.set(\.selection, GallerySelection(isActive: true))))
                    try await Task.sleep(for: .seconds(1))
                    _ = try Self.element(AccessibilityIdentifiers.gallerySelectionConfirm, in: window)
                    #expect(!showsBackButton())

                    store.send(.endSelection)
                    try await Task.sleep(for: .seconds(1))
                    #expect(showsBackButton())
                }
            }
        }
    }

    /// Hosts Favorites in a tab view, starts selecting and looks for the tabs.
    private func expectTabs(hidden: Bool, under hidesTabBarWhileSelecting: Bool) async throws {
        let store = Store(initialState: FavoritesReducer.State(), reducer: FavoritesReducer.init)
        let host = TabView {
            Tab {
                FavoritesView(store: store, hidesTabBarWhileSelecting: hidesTabBarWhileSelecting)
            } label: {
                Text(verbatim: "Library")
            }
            Tab {
                Color.clear
            } label: {
                Text(verbatim: "Setting")
            }
        }

        try await HostedView.withRoot(of: host, size: Self.phoneSize) { root in
            let window = try #require(root.window)
            @MainActor func showsTabs() -> Bool {
                Self.views(under: window).contains(where: { $0 is UITabBar && Self.isOnScreen($0, in: window) })
            }
            try #require(showsTabs(), "The tabs are not there before selecting.")

            store.send(.binding(.set(\.selection, GallerySelection(isActive: true))))
            try await Task.sleep(for: .seconds(1))
            #expect(showsTabs() == !hidden)
            _ = try Self.element(AccessibilityIdentifiers.gallerySelectionMove, in: window)
            // The way out of select mode, on the real page.
            _ = try Self.element(AccessibilityIdentifiers.gallerySelectionConfirm, in: window)
        }
    }
}
