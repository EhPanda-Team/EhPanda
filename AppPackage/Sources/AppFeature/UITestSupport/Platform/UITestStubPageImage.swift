#if DEBUG && os(iOS)
import Foundation
import UIKit

extension UITestStubURLProtocol {
    /// A numbered page for the reader: a soft colour with the page number large on it, so a loaded page can be told
    /// from a loading one and from any other page.
    static func pageImage(number: Int) -> Data {
        let size = CGSize(width: 600, height: 900)
        let hue = CGFloat((number * 37) % 100) / 100
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 320, weight: .bold),
            .foregroundColor: UIColor.black.withAlphaComponent(0.55)
        ]
        return UIGraphicsImageRenderer(size: size).pngData { context in
            UIColor(hue: hue, saturation: 0.25, brightness: 0.95, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let text = "\(number)" as NSString
            let textSize = text.size(withAttributes: attributes)
            text.draw(
                at: CGPoint(x: (size.width - textSize.width) / 2, y: (size.height - textSize.height) / 2),
                withAttributes: attributes
            )
        }
    }
}
#elseif DEBUG && canImport(AppKit)
import AppKit
import Foundation

extension UITestStubURLProtocol {
    /// A numbered page for macOS UI tests and automation: matches the iOS stub page geometry and numbering.
    static func pageImage(number: Int) -> Data {
        let width = 600
        let height = 900
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ),
            let context = NSGraphicsContext(bitmapImageRep: rep)
        else {
            return Data()
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        defer { NSGraphicsContext.restoreGraphicsState() }

        let size = NSSize(width: width, height: height)
        let hue = CGFloat((number * 37) % 100) / 100
        NSColor(calibratedHue: hue, saturation: 0.25, brightness: 0.95, alpha: 1).setFill()
        NSRect(origin: .zero, size: size).fill()

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 320, weight: .bold),
            .foregroundColor: NSColor.black.withAlphaComponent(0.55)
        ]
        let text = "\(number)" as NSString
        let textSize = text.size(withAttributes: attributes)
        text.draw(
            at: NSPoint(x: (size.width - textSize.width) / 2, y: (size.height - textSize.height) / 2),
            withAttributes: attributes
        )
        return rep.representation(using: .png, properties: [:]) ?? Data()
    }
}
#elseif DEBUG
import Foundation

extension UITestStubURLProtocol {
    /// Off UIKit and AppKit, a stub page has no bytes.
    static func pageImage(number: Int) -> Data {
        Data()
    }
}
#endif
