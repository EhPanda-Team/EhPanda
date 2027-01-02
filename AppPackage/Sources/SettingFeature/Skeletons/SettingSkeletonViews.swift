import AppComponents
import AppTools
import SwiftUI

struct MyTagsSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            #if os(macOS)
            Form {
                sections
            }
            .formStyle(.grouped)
            .platformScrollEdgeEffect(.soft, for: .top)
            #else
            List {
                sections
            }
            .platformInsetGroupedListStyle()
            .platformScrollEdgeEffect(.soft, for: .top)
            #endif
        }
    }

    @ContentBuilder private var sections: some View {
        Section {
            HStack(spacing: 12) {
                SkeletonTextLine(.callout, widthFraction: 0.34)
                Spacer(minLength: 12)
                SkeletonPill(width: 76, height: 22, relativeTo: .callout, usesSecondaryFill: true)
            }
            HStack(spacing: 12) {
                SkeletonTextLine(.callout, widthFraction: 0.28)
                Spacer(minLength: 12)
                SkeletonPill(width: 50, height: 28, relativeTo: .callout, usesSecondaryFill: true)
            }
            HStack(spacing: 10) {
                SkeletonTextLine(.callout, widthFraction: 0.38)
                Spacer(minLength: 12)
                SkeletonPill(width: 68, height: 22, relativeTo: .callout, usesSecondaryFill: true)
                SkeletonCircle(size: 22, usesSecondaryFill: true)
            }
        }
        Section {
            ForEach(0..<6, id: \.self) { index in
                myTagRow(index: index)
            }
        } header: {
            SkeletonTextLine(.footnote, width: 48)
        }
    }

    private func myTagRow(index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                SkeletonCircle(size: 14, usesSecondaryFill: true)
                SkeletonTextLine(.headline, widthFraction: tagNameWidthFraction(for: index))
                Spacer(minLength: 8)
                SkeletonPill(width: 38, height: 20, relativeTo: .footnote, usesSecondaryFill: true)
                SkeletonCircle(size: 12, usesSecondaryFill: true)
            }
            SkeletonTextLine(.subheadline, widthFraction: 0.38, usesSecondaryFill: true)
        }
        #if os(macOS)
        .padding(.vertical, 2)
        #endif
    }

    private func tagNameWidthFraction(for index: Int) -> CGFloat {
        switch index {
        case 0: 0.52
        case 1: 0.40
        case 2: 0.58
        case 3: 0.46
        case 4: 0.54
        default: 0.42
        }
    }
}

struct EhSettingSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            Form {
                ForEach(0..<3, id: \.self) { sectionIndex in
                    Section {
                        ForEach(0..<4, id: \.self) { rowIndex in
                            settingRow(sectionIndex: sectionIndex, rowIndex: rowIndex)
                        }
                    } header: {
                        SkeletonTextLine(.footnote, width: sectionHeaderWidth(for: sectionIndex))
                    }
                }
            }
            #if os(macOS) || os(visionOS)
            .formStyle(.grouped)
            #endif
            .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    private func settingRow(sectionIndex: Int, rowIndex: Int) -> some View {
        HStack(spacing: 12) {
            SkeletonTextLine(
                .callout,
                widthFraction: labelWidthFraction(sectionIndex: sectionIndex, rowIndex: rowIndex)
            )
            Spacer(minLength: 12)
            if rowIndex.isMultiple(of: 2) {
                SkeletonPill(width: 50, height: 28, relativeTo: .callout, usesSecondaryFill: true)
            } else {
                SkeletonPill(width: 84, height: 22, relativeTo: .callout, usesSecondaryFill: true)
            }
        }
    }

    private func sectionHeaderWidth(for sectionIndex: Int) -> CGFloat {
        switch sectionIndex {
        case 0: 112
        case 1: 140
        default: 96
        }
    }

    private func labelWidthFraction(sectionIndex: Int, rowIndex: Int) -> CGFloat {
        switch (sectionIndex + rowIndex) % 4 {
        case 0: 0.48
        case 1: 0.56
        case 2: 0.40
        default: 0.52
        }
    }
}

struct AppActivityLogsSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            #if os(macOS)
            Form {
                Section {
                    ForEach(0..<8, id: \.self) { index in
                        logRow(index: index)
                    }
                }
            }
            .formStyle(.grouped)
            .platformScrollEdgeEffect(.soft, for: .top)
            #else
            List(0..<8, id: \.self) { index in
                logRow(index: index)
            }
            .listStyle(.plain)
            .platformScrollEdgeEffect(.soft, for: .top)
            #endif
        }
    }

    private func logRow(index: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                SkeletonPill(width: 56, height: 18, cornerRadius: 4, relativeTo: .caption, usesSecondaryFill: true)
                SkeletonTextLine(.caption, width: 132)
            }
            SkeletonTextLine(.caption, widthFraction: messagePrimaryWidthFraction(for: index))
            SkeletonTextLine(
                .caption,
                widthFraction: messageSecondaryWidthFraction(for: index),
                usesSecondaryFill: true
            )
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func messagePrimaryWidthFraction(for index: Int) -> CGFloat {
        switch index % 4 {
        case 0: 0.92
        case 1: 0.84
        case 2: 0.96
        default: 0.88
        }
    }

    private func messageSecondaryWidthFraction(for index: Int) -> CGFloat {
        switch index % 4 {
        case 0: 0.58
        case 1: 0.44
        case 2: 0.66
        default: 0.50
        }
    }
}
