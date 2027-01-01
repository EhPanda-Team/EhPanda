import AppComponents
import AppTools
import AutomationIdentifiers
import Resources
import SwiftUI

/// Dead-end screen shown whenever a regulated region requires Apple's Declared Age Range signal and the OS
/// returns under 18 or declined sharing.
///
/// Built on the grouped First Launch ground and centered 560-pt column without any bottom bar, action button,
/// link, or age-change prompt. Standard text sizes center optically in the window; accessibility sizes scroll
/// vertically from the top with soft scroll edge effects.
struct AgeRestrictedView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @AccessibilityFocusState private var isTitleFocused: Bool
    @State private var containerHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                appIcon
                FirstLaunchTitle(.RLocalizable.ageRangeRestrictedTitle)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
                    .accessibilityIdentifier(AccessibilityIdentifiers.ageRestrictedTitle)
                    .padding(.top, 24)
                Text(.RLocalizable.ageRangeRestrictedBody)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier(AccessibilityIdentifiers.ageRestrictedBody)
                    .padding(.top, 8)
                Text(Self.footnoteResource)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier(AccessibilityIdentifiers.ageRestrictedFootnote)
                    .padding(.top, 16)
            }
            .padding(.top, dynamicTypeSize.isAccessibilitySize ? 32 : 24)
            .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 48 : 24)
            .padding(.horizontal, Self.horizontalMargin)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, minHeight: containerHeight)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.ageRestrictedView)
        .scrollBounceBehavior(.basedOnSize)
        .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
            containerHeight = height
        }
        #if !os(visionOS)
        .background(Color(system: .groupedBackground))
        #endif
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            if newPhase == .active {
                isTitleFocused = true
            }
        }
    }

    /// The app's own icon, decorative: 80 pt at standard sizes, 120 pt at accessibility sizes.
    @ViewBuilder private var appIcon: some View {
        if let icon = PlatformImage(named: "AppIcon_Default", in: .main) {
            let side: CGFloat = dynamicTypeSize.isAccessibilitySize ? 120 : 80
            let radius: CGFloat = dynamicTypeSize.isAccessibilitySize ? 27 : 18
            Image(platformImage: icon)
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
                .clipShape(.rect(cornerRadius: radius, style: .continuous))
                .accessibilityHidden(true)
                .accessibilityIgnoresInvertColors()
        }
    }

    static var visionFootnoteResource: LocalizedStringResource {
        .RLocalizable.ageRangeRestrictedFootnoteVisionOS
    }

    #if os(macOS)
    private static let horizontalMargin: CGFloat = 64
    static var footnoteResource: LocalizedStringResource {
        .RLocalizable.ageRangeRestrictedFootnoteMacOS
    }
    #elseif os(visionOS)
    private static let horizontalMargin: CGFloat = 64
    static var footnoteResource: LocalizedStringResource {
        visionFootnoteResource
    }
    #else
    private static let horizontalMargin: CGFloat = 24
    static var footnoteResource: LocalizedStringResource {
        .RLocalizable.ageRangeRestrictedFootnoteIOS
    }
    #endif
}

#Preview("Light") {
    AgeRestrictedView()
}

#Preview("Dark") {
    AgeRestrictedView()
        .preferredColorScheme(.dark)
}

#Preview("AX5") {
    AgeRestrictedView()
        .environment(\.dynamicTypeSize, .accessibility5)
}
