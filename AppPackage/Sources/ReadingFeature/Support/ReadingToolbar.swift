import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

struct ReadingToolbar: ToolbarContent {
    @Binding var setting: Setting
    #if !os(visionOS)
    @Binding var enablesLiveText: Bool
    let autoPlayHandler: AutoPlayHandler
    #endif
    let galleryTitle: String
    let title: String
    let isLandscape: Bool
    /// Whether the open gallery is a webtoon read vertically (D-02), which leaves the two-page controls nothing to
    /// change: the menu is disabled, as the reading settings lock their direction picker (D-03).
    let forcesVerticalReading: Bool
    let dismissAction: () -> Void
    let navigateSettingAction: () -> Void
    #if !os(visionOS)
    let reloadAllImagesAction: () -> Void
    let retryAllFailedImagesAction: () -> Void
    #endif

    #if os(visionOS)
    init(
        setting: Binding<Setting>,
        galleryTitle: String,
        title: String,
        isLandscape: Bool,
        forcesVerticalReading: Bool,
        dismissAction: @escaping () -> Void,
        navigateSettingAction: @escaping () -> Void
    ) {
        _setting = setting
        self.galleryTitle = galleryTitle
        self.title = title
        self.isLandscape = isLandscape
        self.forcesVerticalReading = forcesVerticalReading
        self.dismissAction = dismissAction
        self.navigateSettingAction = navigateSettingAction
    }
    #else
    init(
        setting: Binding<Setting>,
        enablesLiveText: Binding<Bool>,
        autoPlayHandler: AutoPlayHandler,
        galleryTitle: String = "",
        title: String,
        isLandscape: Bool,
        forcesVerticalReading: Bool,
        dismissAction: @escaping () -> Void,
        navigateSettingAction: @escaping () -> Void,
        reloadAllImagesAction: @escaping () -> Void,
        retryAllFailedImagesAction: @escaping () -> Void
    ) {
        _setting = setting
        _enablesLiveText = enablesLiveText
        self.autoPlayHandler = autoPlayHandler
        self.galleryTitle = galleryTitle
        self.title = title
        self.isLandscape = isLandscape
        self.forcesVerticalReading = forcesVerticalReading
        self.dismissAction = dismissAction
        self.navigateSettingAction = navigateSettingAction
        self.reloadAllImagesAction = reloadAllImagesAction
        self.retryAllFailedImagesAction = retryAllFailedImagesAction
    }
    #endif

    var body: some ToolbarContent {
        #if os(visionOS)
        visionBody
        #else
        iosBody
        #endif
    }

    #if os(visionOS)
    @ToolbarContentBuilder
    private var visionBody: some ToolbarContent {
        ToolbarItem(placement: .platformTopBarLeading) {
            Button(action: dismissAction) {
                Label(.close, systemSymbol: .xmark)
            }
        }
        ToolbarItem(placement: .principal) {
            VStack(spacing: 1) {
                Text(galleryTitle)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .environment(\.layoutDirection, .leftToRight)
                    .accessibilityIdentifier(AccessibilityIdentifiers.readingPageIndicator)
            }
            .frame(maxWidth: 420)
            .animation(.default, value: title)
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            Menu {
                Toggle(isOn: $setting.usesHorizontalDualPages) {
                    Text(.dualPageMode)
                }
                Toggle(isOn: $setting.exceptCover) {
                    Text(.showCoverAlone)
                }
                .disabled(!setting.usesHorizontalDualPages)
            } label: {
                Label(.dualPageMode, systemSymbol: .rectangleSplit2x1)
                    .symbolVariant(
                        setting.usesHorizontalDualPages && !forcesVerticalReading && isLandscape ? .fill : .none
                    )
            }
            .disabled(forcesVerticalReading || !isLandscape)
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            Button(action: navigateSettingAction) {
                Label(.readingSettings, systemSymbol: .gearshape)
            }
        }
    }
    #else
    @ToolbarContentBuilder
    private var iosBody: some ToolbarContent {
        ToolbarItem(placement: .platformTopBarLeading) {
            Button(action: dismissAction) {
                Label(.close, systemSymbol: .xmark)
            }
        }
        .platformHighVisibilityPriority()
        // Leading in every size class, never `.title`: the bar leaves a `.title` item out of its visibility-priority
        // overflow and drops it outright when it does not fit, as in a narrow iPad window whose window controls take
        // the leading edge. Here, at high priority, it stays and the automatic-priority actions overflow instead.
        // The toolbar is handed the title rather than a view of its own reading the page: in a toolbar item, such a
        // view was measured (2026-11-03, iOS 27) to keep showing a page after the reader had left it.
        ToolbarItem(placement: .platformTopBarLeading) {
            Text(title)
                .font(.headline)
                // The leading slot proposes less width than the text needs, which would wrap the digits.
                .fixedSize(horizontal: true, vertical: false)
                .monospacedDigit()
                .contentTransition(.numericText())
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier(AccessibilityIdentifiers.readingPageIndicator)
                .animation(.default, value: title)
                .padding(.horizontal, 12)
                // Match the native toolbar glass height while allowing taller content to grow.
                .frame(minHeight: 44)
                .platformGlassEffect(.regular)
        }
        .platformSharedBackgroundHidden()
        .platformHighVisibilityPriority()
        ToolbarItem(placement: .platformTopBarTrailing) {
            Button {
                enablesLiveText.toggle()
            } label: {
                Label {
                    Text(.liveText)
                } icon: {
                    Image(systemSymbol: .translate)
                        .symbolRenderingMode(enablesLiveText ? .palette : .monochrome)
                        .foregroundStyle(.primary, Color.accentColor)
                        .symbolEffect(.pulse, options: .repeating, isActive: enablesLiveText)
                }
                .frame(minWidth: 44, minHeight: 44)
            }
            // The automatic toolbar button style renders the symbol without its pulse.
            .buttonStyle(.plain)
            .interactiveIconHover()
            .accessibilityAddTraits(enablesLiveText ? .isSelected : [])
        }
        if isLandscape {
            ToolbarItem(placement: .platformTopBarTrailing) {
                Menu {
                    Toggle(isOn: $setting.usesHorizontalDualPages) {
                        Text(.dualPageMode)
                    }
                    Toggle(isOn: $setting.exceptCover) {
                        Text(.showCoverAlone)
                    }
                    .disabled(!setting.usesHorizontalDualPages)
                } label: {
                    Label(.dualPageMode, systemSymbol: .rectangleSplit2x1)
                        .symbolVariant(setting.usesHorizontalDualPages && !forcesVerticalReading ? .fill : .none)
                }
                .disabled(forcesVerticalReading)
            }
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            AutoPlayMenu(handler: autoPlayHandler)
        }
        PlatformToolbarOverflowMenu {
            Button(action: retryAllFailedImagesAction) {
                Label(.retryAllFailedImages, systemSymbol: .exclamationmarkArrowTrianglehead2ClockwiseRotate90)
            }
            Button(action: reloadAllImagesAction) {
                Label(.reloadAllImages, systemSymbol: .arrowCounterclockwise)
            }
            Button(action: navigateSettingAction) {
                Label(.readingSettings, systemSymbol: .gear)
            }
        }
    }
    #endif
}

#if !os(visionOS)
/// The Auto-Play menu. Every page turn re-evaluates the toolbar, as it is handed the page's title.
/// The menu's one input is the handler, so those evaluations leave it as it is and it is redrawn only
/// when the policy changes: an open menu is not rebuilt under a reader's finger, which could lose a
/// tap on Off made during auto-play.
private struct AutoPlayMenu: View {
    let handler: AutoPlayHandler

    var body: some View {
        @Bindable var handler = handler
        Menu {
            Picker(selection: $handler.policy) {
                ForEach(AutoPlayPolicy.allCases) { policy in
                    Text(policy.value).tag(policy)
                }
            } label: {
                Text(.autoPlay)
            }
            .pickerStyle(.inline)
        } label: {
            Label(.autoPlay, systemSymbol: .timer)
        }
    }
}
#endif
