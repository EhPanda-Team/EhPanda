import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import GalleryListComponents
import Resources
import Sharing
import SwiftUI
import Testing
import UIKit

/// The bar's one menu for the layout and a page's second choice: its spoken name and value say both.
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryLayoutPickerTests {
    private static let size = CGSize(width: 402, height: 700)

    private static func joined(_ parts: [LocalizedStringResource]) -> String {
        parts.map({ String(localized: $0) }).formatted(.list(type: .and, width: .narrow))
    }

    private func withIsolatedStorage<Result>(_ body: () throws -> Result) throws -> Result {
        try withIsolatedAppStorage(named: "GalleryLayoutPickerTests") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
            } operation: {
                try body()
            }
        }
    }

    private func button(showing picker: some View) throws -> (label: String?, value: String?) {
        let host = NavigationStack {
            Color.clear
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        picker
                    }
                }
        }
        return try HostedView.withRoot(of: host, size: Self.size) { root in
            let window = try #require(root.window)
            let identifier = AccessibilityIdentifiers.galleryLayout(scope: "favorites")
            let element = try #require(
                AccessibilityElements.elements(under: window)
                    .first(where: { AccessibilityElements.identifier(of: $0) == identifier })
            )
            return (element.accessibilityLabel, element.accessibilityValue)
        }
    }

    @Test
    func theButtonSaysTheLayoutAndTheSecondChoice() throws {
        try withIsolatedStorage {
            let chosen = try button(showing: GalleryLayoutPicker(
                scope: .favorites,
                additionalTitle: .RLocalizable.favorites,
                additionalValue: .RLocalizable.read
            ) {
                EmptyView()
            })
            #expect(chosen.label == Self.joined([.RLocalizable.layout, .RLocalizable.favorites]))
            #expect(chosen.value == Self.joined([.RLocalizable.list, .RLocalizable.read]))

            // Nothing is chosen there yet: the value says the layout alone.
            let unchosen = try button(showing: GalleryLayoutPicker(
                scope: .favorites,
                additionalTitle: .RLocalizable.favorites,
                additionalValue: nil
            ) {
                EmptyView()
            })
            #expect(unchosen.value == Self.joined([.RLocalizable.list]))
        }
    }
}
