import SwiftUI

extension EnvironmentValues {
    /// Whether a slideshow card's information block is one VoiceOver element. The app leaves it on. The layout tests
    /// turn it off to read where each drawn label lands in the card's real layout.
    @Entry var groupsSlideshowInformation = true
}

extension View {
    /// Makes a slideshow card's information block one VoiceOver element.
    func homeSlideshowInformationElement() -> some View {
        modifier(HomeSlideshowInformationElement())
    }

    /// What the block's one element reads in place of this view, each value after its label. The drawn views would not
    /// read so: a grid reads all of its labels before its values, and the stars' value comes after the whole block.
    func homeSlideshowSpokenStats<Stats: View>(@ViewBuilder _ stats: () -> Stats) -> some View {
        modifier(HomeSlideshowSpokenStats(stats: stats()))
    }
}

private struct HomeSlideshowInformationElement: ViewModifier {
    @Environment(\.groupsSlideshowInformation) private var groups

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: groups ? .combine : .contain)
            .accessibilityIdentifier("home_slideshow_information")
    }
}

private struct HomeSlideshowSpokenStats<Stats: View>: ViewModifier {
    @Environment(\.groupsSlideshowInformation) private var groups
    let stats: Stats

    func body(content: Content) -> some View {
        if groups {
            content.accessibilityRepresentation { stats }
        } else {
            content
        }
    }
}
