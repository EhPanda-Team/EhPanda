import AppComponents
import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import Resources
import Sharing
import SwiftUI

struct DownloadSettingView: View {
    #if os(macOS)
    @Dependency(\.applicationClient) private var applicationClient
    #endif
    @Shared(.setting) private var setting: Setting

    var body: some View {
        Form {
            Section {
                #if os(macOS)
                LabeledContent(.simultaneousDownloads) {
                    HStack(spacing: 12) {
                        Text(setting.downloadThreadLimit, format: .number)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .contentTransition(.numericText(value: Double(setting.downloadThreadLimit)))
                            .animation(.default, value: setting.downloadThreadLimit)
                        Slider(value: Binding($setting.downloadThreadLimitSliderValue), in: 1...5, step: 1)
                            .labelsHidden()
                            .frame(minWidth: 140, idealWidth: 180, maxWidth: 200)
                            .accessibilityLabel(.simultaneousDownloads)
                            .interactiveHover(.highlight, in: SliderHoverShape())
                    }
                }
                #else
                VStack(alignment: .leading) {
                    LabeledContent(.simultaneousDownloads) {
                        Text(setting.downloadThreadLimit, format: .number)
                            .monospacedDigit()
                            .contentTransition(.numericText(value: Double(setting.downloadThreadLimit)))
                            .animation(.default, value: setting.downloadThreadLimit)
                    }
                    Slider(value: Binding($setting.downloadThreadLimitSliderValue), in: 1...5, step: 1)
                        .interactiveHover(.highlight, in: SliderHoverShape())
                }
                #endif
                AppToggle(
                    .autoRetryFailedPages,
                    isOn: Binding($setting.downloadAutoRetryFailedPages)
                )
            }

            #if os(macOS)
            Section {
                Button {
                    applicationClient.openDownloadsDirectory()
                } label: {
                    Text(.showDownloadsFolderInFinder)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .cellRowHover()
            }
            #else
            Section {
                AppToggle(
                    .allowCellularDownloads,
                    isOn: Binding($setting.downloadAllowCellular)
                )
            } header: {
                Text(.network)
            } footer: {
                Text(.networkDescription)
            }
            #endif
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(.title)
    }
}

extension Setting {
    /// The concurrent download limit as the slider's value, which steps through whole numbers.
    var downloadThreadLimitSliderValue: Double {
        get { Double(downloadThreadLimit) }
        set { downloadThreadLimit = Int(newValue.rounded()) }
    }
}

#Preview("Initial") {
    NavigationStack {
        DownloadSettingView()
    }
}
