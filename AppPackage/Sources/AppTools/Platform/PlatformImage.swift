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

    /// The size in pixels, not points: the size of the bitmap the image draws, else its size.
    ///
    /// Read off the bitmap itself, never off a representation: an image made from a bitmap has one
    /// `NSCGImageSnapshotRep`, whose pixel size is the point size times the backing scale of the display, not the
    /// width of the bitmap, so it changes with the screen the process runs on.
    public var pixelSize: CGSize {
        guard let bitmap = cgImageValue else { return size }
        return CGSize(width: bitmap.width, height: bitmap.height)
    }

    /// Points to pixels, the `scale` a UIKit image carries: the bitmap's width over the image's width in points.
    private var pixelsPerPoint: CGFloat {
        guard size.width > 0, let bitmap = cgImageValue else { return 1 }
        return CGFloat(bitmap.width) / size.width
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

    /// The image with its corners cut by `radius` points, drawn into a bitmap of the source bitmap's own pixel size
    /// (a lazily drawn `NSImage` would render at the backing scale of the display instead).
    public func withRoundedCorners(radius: CGFloat) -> PlatformImage? {
        guard let bitmap = cgImageValue, size.width > 0 else { return nil }
        let scale = CGFloat(bitmap.width) / size.width
        let maxRadius = min(size.width, size.height) / 2

        let cornerRadius: CGFloat
        if radius > 0 && radius <= maxRadius {
            cornerRadius = radius * scale
        } else {
            cornerRadius = maxRadius * scale
        }

        let space = bitmap.colorSpace.flatMap({ $0.model == .rgb ? $0 : nil })
            ?? CGColorSpace(name: CGColorSpace.sRGB)
        guard let space,
              let context = CGContext(
                data: nil, width: bitmap.width, height: bitmap.height, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return nil }
        let rect = CGRect(x: 0, y: 0, width: bitmap.width, height: bitmap.height)
        let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
        context.addPath(path)
        context.clip()
        context.draw(bitmap, in: rect)
        return context.makeImage().map({ PlatformImage(cgImage: $0, size: size) })
    }
}

extension Image {
    public init(platformImage: PlatformImage) {
        self.init(nsImage: platformImage)
    }
}
#endif
