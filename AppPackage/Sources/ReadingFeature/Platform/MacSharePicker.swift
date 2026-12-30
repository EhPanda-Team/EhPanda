#if os(macOS)
import AppKit
import AppTools
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Presents `NSSharingServicePicker` directly at the current pointer position on macOS
/// without wrapping it in a modal sheet.
struct MacSharingServicePickerBridge: NSViewRepresentable {
    @Binding var item: IdentifiableBox<ReadingReducer.ShareItem>?

    func makeCoordinator() -> Coordinator {
        Coordinator(item: $item)
    }

    func makeNSView(context: Context) -> PickerAnchorNSView {
        PickerAnchorNSView()
    }

    func updateNSView(_ nsView: PickerAnchorNSView, context: Context) {
        context.coordinator.item = $item
        context.coordinator.presentIfNeeded(item: item, in: nsView)
    }

    @MainActor
    final class Coordinator: NSObject, NSSharingServicePickerDelegate {
        var item: Binding<IdentifiableBox<ReadingReducer.ShareItem>?>
        private var presentedID: UUID?

        init(item: Binding<IdentifiableBox<ReadingReducer.ShareItem>?>) {
            self.item = item
        }

        func presentIfNeeded(item box: IdentifiableBox<ReadingReducer.ShareItem>?, in view: NSView) {
            guard let box else {
                presentedID = nil
                return
            }
            guard presentedID != box.id, view.window != nil else { return }
            presentedID = box.id

            let shareItems = Self.prepareShareItems(from: box.wrappedValue)
            guard !shareItems.isEmpty else {
                self.item.wrappedValue = nil
                presentedID = nil
                return
            }

            let anchorRect = Self.pointerAnchorRect(in: view)
            let picker = NSSharingServicePicker(items: shareItems)
            picker.delegate = self
            Task { @MainActor [weak self, weak view] in
                await Task.yield()
                guard let self, let view, view.window != nil, self.presentedID == box.id else { return }
                picker.show(relativeTo: anchorRect, of: view, preferredEdge: .minY)
            }
        }

        func sharingServicePicker(
            _ sharingServicePicker: NSSharingServicePicker,
            didChoose service: NSSharingService?
        ) {
            if item.wrappedValue?.id == presentedID {
                item.wrappedValue = nil
            }
            presentedID = nil
        }

        private static func pointerAnchorRect(in view: NSView) -> CGRect {
            guard let window = view.window else {
                return CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            }
            let screenPoint = NSEvent.mouseLocation
            let windowPoint = window.convertPoint(fromScreen: screenPoint)
            let viewPoint = view.convert(windowPoint, from: nil)
            let bounds = view.bounds
            let clampedX = min(max(viewPoint.x, bounds.minX + 1), max(bounds.maxX - 1, bounds.minX + 1))
            let clampedY = min(max(viewPoint.y, bounds.minY + 1), max(bounds.maxY - 1, bounds.minY + 1))
            return CGRect(x: clampedX, y: clampedY, width: 1, height: 1)
        }

        private static func prepareShareItems(from shareItem: ReadingReducer.ShareItem) -> [Any] {
            switch shareItem {
            case .image(let platformImage):
                return [platformImage.native]
            case .data(let data):
                if let url = writeTemporaryFile(data: data, pathExtension: detectedExtension(for: data)) {
                    return [url]
                }
                return [data]
            }
        }

        private static func detectedExtension(for data: Data) -> String {
            guard !data.isEmpty,
                  let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let identifier = CGImageSourceGetType(source) as String?,
                  let type = UTType(identifier)
            else {
                return "bin"
            }
            if type == .jpeg {
                return "jpg"
            }
            return type.preferredFilenameExtension ?? "png"
        }

        private static func writeTemporaryFile(data: Data, pathExtension: String) -> URL? {
            let directory = FileManager.default.temporaryDirectory
                .appending(path: "EhPandaShare", directoryHint: .isDirectory)
            let fileURL = directory.appending(path: "\(UUID().uuidString).\(pathExtension)")
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try data.write(to: fileURL, options: .atomic)
                return fileURL
            } catch {
                return nil
            }
        }
    }
}

final class PickerAnchorNSView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}
#endif
