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
#elseif DEBUG
import Foundation

extension UITestStubURLProtocol {
    /// The stub pages serve only the iOS UI tests (D-24), so off iOS a page has no bytes.
    static func pageImage(number: Int) -> Data {
        Data()
    }
}
#endif
