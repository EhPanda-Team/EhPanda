import AppComponents
import AppModels
import AppTools
import Resources
import SFSafeSymbols
import SwiftUI

// MARK: MiscGridSection
struct MiscGridSection: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let showsRichInformation: Bool
    private let navigateAction: (HomeMiscGridType) -> Void

    init(showsRichInformation: Bool = false, navigateAction: @escaping (HomeMiscGridType) -> Void) {
        self.showsRichInformation = showsRichInformation
        self.navigateAction = navigateAction
    }

    var body: some View {
        SubSection(title: .more, showAll: false) {
            ScrollView(.horizontal) {
                if showsRichInformation {
                    HStack(spacing: 0) {
                        ForEach(HomeMiscGridType.allCases) { type in
                            Button {
                                navigateAction(type)
                            } label: {
                                HomeDestinationCard(type: type)
                            }
                            .interactiveHover(.lift, in: .rect(cornerRadius: 15))
                            // The card is sized against the scroll view's container, which a content
                            // margin would shrink, so its 20pt inset is padding that belongs to the
                            // snap target: a snapped card rests at the inset the first one does.
                            .padding(.leading, 20)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
                    .scrollTargetLayout()
                    .padding(.trailing, 20)
                } else {
                    HStack {
                        let types = HomeMiscGridType.allCases
                        ForEach(types) { type in
                            Button {
                                navigateAction(type)
                            } label: {
                                MiscGridItem(title: type.title, symbol: type.symbol).tint(.primary)
                            }
                            .interactiveHover(.lift, in: .rect(cornerRadius: 15))
                            .padding(.trailing, type == types.last ? 0 : 10)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
                    .scrollTargetLayout()
                }
            }
            // Many small items, so a hard flick may carry on past several before it settles.
            .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
            // The compact row's 16pt edge inset: the 8pt spacers it used to have plus the stack's 8pt
            // spacing beside them.
            .contentMargins(.horizontal, showsRichInformation ? 0 : 16, for: .scrollContent)
            .scrollIndicators(.hidden)
            // A hovered tile lifts past the row's edges, which the scroll view would otherwise cut off.
            .scrollClipDisabled()
        }
    }
}

struct MiscGridItem: View {
    private let title: LocalizedStringResource
    private let subTitle: LocalizedStringResource?
    private let symbol: SFSymbol

    init(title: LocalizedStringResource, subTitle: LocalizedStringResource? = nil, symbol: SFSymbol) {
        self.title = title
        self.subTitle = subTitle
        self.symbol = symbol
    }

    // 50pt at default (.large); scales with Dynamic Type relative to the nearest text style (.largeTitle, 34pt).
    @ScaledMetric(relativeTo: .largeTitle) private var symbolSize: CGFloat = 50

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title).font(.title2.bold()).frame(minWidth: 100)
                if let subTitle = subTitle {
                    Text(subTitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            Image(systemSymbol: symbol)
                .font(.system(size: symbolSize, weight: .light, design: .default))
                .foregroundStyle(.secondary)
                .imageScale(.large)
                .offset(x: 20, y: 20)
        }
        .padding(30)
        .platformGlassEffect(.clear.tint(Color(system: .gray6)), in: .rect(cornerRadius: 15))
    }
}
