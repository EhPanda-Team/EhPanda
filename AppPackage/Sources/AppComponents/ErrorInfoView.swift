public import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import DeviceClient
import Resources
public import SwiftUI

private struct PresentMacErrorInfoKey: EnvironmentKey {
    static let defaultValue: (@MainActor @Sendable (ErrorInfo) -> Void)? = nil
}

extension EnvironmentValues {
    /// Routes error info presentations to the standalone Error Info window on macOS.
    public var presentMacErrorInfo: (@MainActor @Sendable (ErrorInfo) -> Void)? {
        get { self[PresentMacErrorInfoKey.self] }
        set { self[PresentMacErrorInfoKey.self] = newValue }
    }
}

public struct ErrorInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @Dependency(\.deviceClient) private var deviceClient
    private let errorInfo: ErrorInfo

    public init(errorInfo: ErrorInfo) {
        self.errorInfo = errorInfo
    }

    /// Product names, which no language translates, so the row never shows a raw case name such as `phone`.
    private var deviceName: String {
        switch deviceClient.deviceType() {
        case .phone: "iPhone"
        case .pad: "iPad"
        case .mac: "Mac"
        case .vision: "Apple Vision"
        case .tv: "Apple TV"
        case .carPlay: "CarPlay"
        case .watch: "Apple Watch"
        case .unspecified: "-"
        }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(.errorInfoDescription) {
                    Text(errorInfo.error.localizedDescription)
                    // The detail, which this view previously dropped: `localizedDescription` is only
                    // the short title, so everything that distinguishes one occurrence of an error
                    // from another — the forum's refusal wording, the expunge reason, the failed
                    // file operation, the ban's remaining interval — reached the toast and then
                    // vanished on the way to the surface built to explain it.
                    //
                    // Skipped when empty (`.noUpdates`, `.webImageFailed`) and when it merely repeats
                    // the title, so no error gains a duplicated row.
                    if !errorInfo.error.alertText.isEmpty,
                       errorInfo.error.alertText != errorInfo.error.localizedDescription {
                        Text(errorInfo.error.alertText)
                            .foregroundStyle(.secondary)
                    }
                }
                if let solution = errorInfo.error.solution {
                    Section(.errorInfoSolution) {
                        Text(solution)
                    }
                }
                if let context = errorInfo.context, !context.isEmpty {
                    Section(.errorInfoContext) {
                        ForEach(
                            context.sorted(by: { $0.key.rawValue < $1.key.rawValue }),
                            id: \.key
                        ) { key, value in
                            LabeledContent(key.label, value: value.displayValue)
                        }
                    }
                }
                Section(.errorInfoEnvironment) {
                    LabeledContent(
                        .errorInfoAppVersion,
                        value: "\(AppInfo.version) (\(AppInfo.build))"
                    )
                    LabeledContent(
                        .errorInfoDevice,
                        value: deviceName
                    )
                    LabeledContent(
                        .errorInfoOS,
                        value: ProcessInfo.processInfo.operatingSystemVersionString
                    )
                }
            }
            .accessibilityIdentifier(AccessibilityIdentifiers.errorInfoView)
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationTitle(.error)
            #if os(macOS)
            .formStyle(.grouped)
            .background {
                Button(.error, action: dismiss.callAsFunction)
                    .keyboardShortcut(.cancelAction)
                    .frame(width: 0, height: 0)
                    .opacity(0.01)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            #else
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: dismiss.callAsFunction)
                }
            }
            #endif
        }
    }
}
