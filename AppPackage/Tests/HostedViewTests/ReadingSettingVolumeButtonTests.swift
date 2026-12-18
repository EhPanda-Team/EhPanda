import AppModels
import ComposableArchitecture
import Foundation
import ReadingSettingFeature
import Sharing
import SwiftUI
import Testing
import UIKit
import VolumeButtonClient

@MainActor
@Suite(.accessibilityRuntime)
struct ReadingSettingVolumeButtonTests {
    private struct Element {
        let label: String
        let traits: UIAccessibilityTraits
        let value: String?
        let frame: CGRect
    }

    private static let englishLocale = Locale(identifier: "en_US")
    private static let appearanceTitle = "Appearance"
    private static let toggleTitle = "Turn Pages with Volume Buttons"
    private static let footerText =
        "Applies only in the reader: press volume down for the next page "
        + "and volume up for the previous page."

    private static func read(
        setting: Setting = Setting(),
        isAvailable: Bool,
        showsVolumeButtonPaging: Bool? = nil,
        dynamicTypeSize: DynamicTypeSize = .large,
        size: CGSize = CGSize(width: 393, height: 2_800)
    ) throws -> [Element] {
        let suiteName = "ehpanda.test.reading-setting-volume-button.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let client = VolumeButtonClient(
            isAvailable: { isAvailable },
            events: {
                AsyncStream { continuation in
                    continuation.finish()
                }
            }
        )

        return try withDependencies {
            $0.defaultAppStorage = defaults
            $0.volumeButtonClient = client
        } operation: {
            let state = ReadingSettingReducer.State(showsVolumeButtonPaging: showsVolumeButtonPaging)
            state.$setting.withLock({ $0 = setting })
            let store = Store(initialState: state, reducer: ReadingSettingReducer.init)
            let screen = NavigationStack {
                ReadingSettingView(store: store)
            }
            .environment(\.dynamicTypeSize, dynamicTypeSize)
            .environment(\.locale, englishLocale)

            return try AccessibilityElements.read(of: screen, size: size) { elements, root in
                let space = try #require(root.window?.screen.coordinateSpace)
                return elements.compactMap { element -> Element? in
                    guard let label = element.accessibilityLabel, !label.isEmpty else { return nil }
                    return Element(
                        label: label,
                        traits: element.accessibilityTraits,
                        value: element.accessibilityValue,
                        frame: space.convert(element.accessibilityFrame, to: root)
                    )
                }
            }
        }
    }

    @Test
    func availableClientShowsToggleOffByDefaultAndFooterBelowAppearance() throws {
        let elements = try Self.read(isAvailable: true)
        let appearance = try #require(elements.first(where: { $0.label == Self.appearanceTitle }))
        let toggle = try #require(elements.first(where: {
            $0.traits.contains(.toggleButton) && $0.label == Self.toggleTitle
        }))
        let footer = try #require(elements.first(where: { $0.label == Self.footerText }))

        #expect(toggle.value == "0")
        #expect(toggle.frame.minY > appearance.frame.minY)
        #expect(footer.frame.minY >= toggle.frame.maxY - 1)
    }

    @Test
    func unavailableClientHidesToggleAndFooter() throws {
        let elements = try Self.read(isAvailable: false)
        #expect(!elements.contains(where: { $0.label == Self.toggleTitle }))
        #expect(!elements.contains(where: { $0.label == Self.footerText }))
    }

    @Test
    func explicitFalseOverrideHidesSectionEvenWhenClientReportsAvailable() throws {
        let elements = try Self.read(isAvailable: true, showsVolumeButtonPaging: false)
        #expect(!elements.contains(where: { $0.label == Self.toggleTitle }))
        #expect(!elements.contains(where: { $0.label == Self.footerText }))
    }

    @Test
    func accessibility5RendersToggleAndFooterWithNonZeroFrames() throws {
        let elements = try Self.read(
            isAvailable: true,
            dynamicTypeSize: .accessibility5,
            size: CGSize(width: 393, height: 6_400)
        )
        let toggle = try #require(elements.first(where: {
            $0.traits.contains(.toggleButton) && $0.label == Self.toggleTitle
        }))
        let footer = try #require(elements.first(where: { $0.label == Self.footerText }))

        #expect(toggle.frame.width > 0 && toggle.frame.height > 0)
        #expect(footer.frame.width > 0 && footer.frame.height > 0)
        #expect(toggle.frame.maxX <= 394)
        #expect(footer.frame.maxX <= 394)
        #expect(footer.frame.minY >= toggle.frame.maxY - 1)
    }
}
