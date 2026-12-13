#if DEBUG
import CoreGraphics
import Foundation
#if canImport(UIKit)
import UIKit

/// The preview page: the art and every lettering drawn at `size` with scale 1, as a bitmap, nil when the renderer
/// produced none.
func drawLiveTextPreviewPage(size: CGSize, letterings: [LiveTextPreviewLettering]) -> CGImage? {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let rendered = UIGraphicsImageRenderer(size: size, format: format).image { context in
        drawArt(size: size, in: context.cgContext)
        for lettering in letterings {
            draw(lettering, in: context.cgContext)
        }
    }
    return rendered.cgImage
}

/// The width of one line of preview lettering, in points.
func liveTextPreviewLineWidth(_ line: String, lineHeight: Double) -> Double {
    NSAttributedString(string: line, attributes: [.font: letteringFont(lineHeight: lineHeight)]).size().width
}

private func letteringFont(lineHeight: Double) -> UIFont {
    UIFont.systemFont(ofSize: lineHeight * 0.8, weight: .bold)
}

private func drawArt(size: CGSize, in context: CGContext) {
    context.setFillColor(UIColor(white: 0.93, alpha: 1).cgColor)
    context.fill(CGRect(origin: .zero, size: size))
    for stripe in 0..<40 {
        let hue = Double(stripe % 7) / 7
        context.setFillColor(UIColor(hue: hue, saturation: 0.5, brightness: 0.8, alpha: 1).cgColor)
        context.fill(CGRect(x: Double(stripe) * 25, y: 1050, width: 25, height: 350))
    }
    context.setFillColor(UIColor.white.cgColor)
    context.setStrokeColor(UIColor.black.cgColor)
    context.setLineWidth(5)
    let balloons = [CGRect(x: 80, y: 80, width: 520, height: 300), CGRect(x: 520, y: 430, width: 420, height: 330)]
    for balloon in balloons {
        context.fillEllipse(in: balloon)
        context.strokeEllipse(in: balloon)
    }
    context.setFillColor(UIColor(red: 1, green: 0.93, blue: 0.6, alpha: 1).cgColor)
    context.fill(CGRect(x: 60, y: 820, width: 560, height: 150))
}

private func draw(_ lettering: LiveTextPreviewLettering, in context: CGContext) {
    let font = letteringFont(lineHeight: lettering.lineHeight)
    context.saveGState()
    context.translateBy(x: lettering.origin.x, y: lettering.origin.y)
    context.rotate(by: lettering.degrees * .pi / 180)
    for (number, line) in lettering.lines.enumerated() {
        NSAttributedString(string: line, attributes: [.font: font, .foregroundColor: UIColor.black])
            .draw(at: CGPoint(x: 0, y: Double(number) * lettering.lineHeight))
    }
    context.restoreGState()
}
#else
// The Mac reader previews come with Phase 26 (D-13): until then the preview page has no drawing here, so the failable
// preview initializer fails and the previews show nothing on the Mac.
func drawLiveTextPreviewPage(size: CGSize, letterings: [LiveTextPreviewLettering]) -> CGImage? {
    nil
}

func liveTextPreviewLineWidth(_ line: String, lineHeight: Double) -> Double {
    0
}
#endif
#endif
