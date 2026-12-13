public import CoreGraphics
public import Foundation
public import SwiftUI
#if canImport(UIKit)
public import UIKit

/// The platform's bitmap image: `UIImage` on iOS and visionOS, `NSImage` on macOS. Shared code names this alias and
/// reaches the image through the members below, which do not reuse a UIKit name: `cgImage`, `size`, `scale` and
/// `init(data:)` mean something else (or nothing) on the other platform's type.
public typealias PlatformImage = UIImage

extension PlatformImage {
    /// The image a file's bytes decode to, nil when they are not an image.
    public convenience init?(imageData: Data) {
        self.init(data: imageData)
    }

    /// The image of a bitmap, at the bitmap's own pixel size.
    public convenience init(platformCGImage: CGImage) {
        self.init(cgImage: platformCGImage)
    }

    /// The image named in a bundle's asset catalog.
    public convenience init?(named name: String, in bundle: Bundle) {
        self.init(named: name, in: bundle, with: nil)
    }

    /// The bitmap behind the image, nil for an image that has none (a vector or symbol image).
    public var cgImageValue: CGImage? { cgImage }

    /// The size in pixels, not points.
    public var pixelSize: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }

    public func cropping(to rect: CGRect) -> PlatformImage? {
        let scaledRect = CGRect(
            x: rect.origin.x * scale,
            y: rect.origin.y * scale,
            width: rect.size.width * scale,
            height: rect.size.height * scale
        )

        guard let cgImage = cgImage?.cropping(to: scaledRect) else { return nil }
        return PlatformImage(cgImage: cgImage, scale: scale, orientation: imageOrientation)
    }

    public func cropping(size: CGSize, offset: CGSize) -> PlatformImage? {
        let origin = CGPoint(x: offset.width, y: offset.height)
        let rect = CGRect(origin: origin, size: size)
        return cropping(to: rect)
    }

    public func withRoundedCorners(radius: CGFloat) -> PlatformImage? {
        let maxRadius = min(size.width, size.height) / 2

        let cornerRadius: CGFloat
        if radius > 0 && radius <= maxRadius {
            cornerRadius = radius
        } else {
            cornerRadius = maxRadius
        }

        UIGraphicsBeginImageContextWithOptions(size, false, scale)

        let rect = CGRect(origin: .zero, size: size)
        UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).addClip()
        draw(in: rect)

        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
    }
}

extension Image {
    public init(platformImage: PlatformImage) {
        self.init(uiImage: platformImage)
    }
}
#elseif canImport(AppKit)
public import AppKit

public typealias PlatformImage = NSImage

extension PlatformImage {
    public convenience init?(imageData: Data) {
        self.init(data: imageData)
    }

    /// The image of a bitmap, one point per pixel (AppKit takes the size from the caller).
    public convenience init(platformCGImage: CGImage) {
        self.init(cgImage: platformCGImage, size: NSSize(width: platformCGImage.width, height: platformCGImage.height))
    }

    /// The image named in a bundle's asset catalog, as its best bitmap at the catalog's point size.
    public convenience init?(named name: String, in bundle: Bundle) {
        guard let found = bundle.image(forResource: NSImage.Name(name)),
              let bitmap = found.cgImageValue else { return nil }
        self.init(cgImage: bitmap, size: found.size)
    }

    public var cgImageValue: CGImage? {
        cgImage(forProposedRect: nil, context: nil, hints: nil)
    }

    /// The size in pixels, not points: the largest bitmap the image holds, else its size.
    public var pixelSize: CGSize {
        let bitmaps = representations.filter({ $0.pixelsWide > 0 && $0.pixelsHigh > 0 })
        guard let largest = bitmaps.max(by: { $0.pixelsWide * $0.pixelsHigh < $1.pixelsWide * $1.pixelsHigh }) else {
            return size
        }
        return CGSize(width: largest.pixelsWide, height: largest.pixelsHigh)
    }

    /// Points to pixels, the `scale` a UIKit image carries.
    private var pixelsPerPoint: CGFloat {
        size.width > 0 ? pixelSize.width / size.width : 1
    }

    public func cropping(to rect: CGRect) -> PlatformImage? {
        let scale = pixelsPerPoint
        let scaledRect = CGRect(
            x: rect.origin.x * scale,
            y: rect.origin.y * scale,
            width: rect.size.width * scale,
            height: rect.size.height * scale
        )

        guard let cropped = cgImageValue?.cropping(to: scaledRect) else { return nil }
        let pointSize = NSSize(width: CGFloat(cropped.width) / scale, height: CGFloat(cropped.height) / scale)
        return PlatformImage(cgImage: cropped, size: pointSize)
    }

    public func cropping(size: CGSize, offset: CGSize) -> PlatformImage? {
        let origin = CGPoint(x: offset.width, y: offset.height)
        let rect = CGRect(origin: origin, size: size)
        return cropping(to: rect)
    }

    public func withRoundedCorners(radius: CGFloat) -> PlatformImage? {
        guard let bitmap = cgImageValue else { return nil }
        let size = self.size
        let maxRadius = min(size.width, size.height) / 2

        let cornerRadius: CGFloat
        if radius > 0 && radius <= maxRadius {
            cornerRadius = radius
        } else {
            cornerRadius = maxRadius
        }

        return PlatformImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
            context.addPath(path)
            context.clip()
            context.draw(bitmap, in: rect)
            return true
        }
    }
}

extension Image {
    public init(platformImage: PlatformImage) {
        self.init(nsImage: platformImage)
    }
}
#endif
