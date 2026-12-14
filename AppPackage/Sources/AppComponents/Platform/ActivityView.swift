#if canImport(UIKit)
public import SwiftUI

public struct ActivityView: View {
    private var activityItems: [Any]

    public init(activityItems: [Any]) {
        self.activityItems = activityItems
    }

    public var body: some View {
        ActivityViewRepresentable(activityItems: activityItems)
    }
}

private struct ActivityViewRepresentable: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Self.Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Self.Context) {}
}
#else
import Foundation
public import SwiftUI

/// Phase 26 designs macOS sharing (D-16, D-22). Until then the view offers a plain share link over the URL items it is
/// given, and nothing when any item is not a URL, because a share link can only carry what it can transfer.
public struct ActivityView: View {
    private var activityItems: [Any]

    public init(activityItems: [Any]) {
        self.activityItems = activityItems
    }

    public var body: some View {
        let urls = activityItems.compactMap({ $0 as? URL })
        if !urls.isEmpty, urls.count == activityItems.count {
            ShareLink(items: urls)
        } else {
            EmptyView()
        }
    }
}
#endif
