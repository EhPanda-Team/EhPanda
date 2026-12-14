public import CoreGraphics
public import Foundation
public import SwiftUI
#if canImport(UIKit)
import UIKit

/// The platform's bitmap image: a value that holds a `UIImage` on iOS and visionOS and an `NSImage` on macOS. Shared
/// code names this type and reaches the image through the members below, which do not reuse a UIKit name: `cgImage`,
/// `size`, `scale` and `init(data:)` mean something else (or nothing) on the other platform's type. The platform image
/// itself is reachable inside the package only (`init(native:)`, `native`), so no public declaration names it.
public struct PlatformImage: Sendable, Equatable {
    package typealias Native = UIImage

    package let native: Native

    package init(native: Native) {
        self.native = native
    }

    public static func == (lhs: PlatformImage, rhs: PlatformImage) -> Bool {
        lhs.native == rhs.native
    }

    /// The size in points.
    package var size: CGSize { native.size }

    /// The image a file's bytes decode to, nil when they are not an image.
    public init?(imageData: Data) {
        guard let image = Native(data: imageData) else { return nil }
        self.init(native: image)
    }

    /// The image a decoder made from bytes a server sent, nil when it is not a bitmap. Every `UIImage` a decoder makes
    /// from file bytes is one, so this is `init(native:)` here; the macOS twin refuses a vector image.
    package init?(decoded native: Native) {
        self.init(native: native)
    }

    /// The image of a bitmap, at the bitmap's own pixel size.
    public init(platformCGImage: CGImage) {
        self.init(native: Native(cgImage: platformCGImage))
    }

    /// The image named in a bundle's asset catalog.
    public init?(named name: String, in bundle: Bundle) {
        guard let image = Native(named: name, in: bundle, with: nil) else { return nil }
        self.init(native: image)
    }

    /// The bitmap behind the image, nil for an image that has none (a vector or symbol image).
    public var cgImageValue: CGImage? { native.cgImage }

    /// The size in pixels, not points.
    public var pixelSize: CGSize {
        CGSize(width: native.size.width * native.scale, height: native.size.height * native.scale)
    }

    public func cropping(to rect: CGRect) -> PlatformImage? {
        let scale = native.scale
        let scaledRect = CGRect(
            x: rect.origin.x * scale,
            y: rect.origin.y * scale,
            width: rect.size.width * scale,
            height: rect.size.height * scale
        )

        guard let cgImage = native.cgImage?.cropping(to: scaledRect) else { return nil }
        return PlatformImage(native: Native(cgImage: cgImage, scale: scale, orientation: native.imageOrientation))
    }

    public func cropping(size: CGSize, offset: CGSize) -> PlatformImage? {
        let origin = CGPoint(x: offset.width, y: offset.height)
        let rect = CGRect(origin: origin, size: size)
        return cropping(to: rect)
    }

    public func withRoundedCorners(radius: CGFloat) -> PlatformImage? {
        let size = native.size
        let maxRadius = min(size.width, size.height) / 2

        let cornerRadius: CGFloat
        if radius > 0 && radius <= maxRadius {
            cornerRadius = radius
        } else {
            cornerRadius = maxRadius
        }

        UIGraphicsBeginImageContextWithOptions(size, false, native.scale)

        let rect = CGRect(origin: .zero, size: size)
        UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).addClip()
        native.draw(in: rect)

        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image.map({ PlatformImage(native: $0) })
    }
}

extension Image {
    public init(platformImage: PlatformImage) {
        self.init(uiImage: platformImage.native)
    }
}
#elseif canImport(AppKit)
import AppKit

/// The platform's bitmap image: a value that holds an `NSImage` on macOS (a `UIImage` on iOS and visionOS). The
/// platform image itself is reachable inside the package only (`init(native:)`, `native`).
public struct PlatformImage: Sendable, Equatable {
    package typealias Native = NSImage

    package let native: Native

    package init(native: Native) {
        self.native = native
    }

    public static func == (lhs: PlatformImage, rhs: PlatformImage) -> Bool {
        lhs.native == rhs.native
    }

    /// The size in points.
    package var size: CGSize { native.size }

    /// The image a file's bytes decode to, nil when they are not a bitmap image. `NSImage(data:)` also decodes SVG, PDF
    /// and other vector formats, which `UIImage(data:)` refuses: such an image has no pixels, it draws at any size its
    /// file declares, so it is no image here either.
    public init?(imageData: Data) {
        guard let image = Native(data: imageData) else { return nil }
        self.init(decoded: image)
    }

    /// The image a decoder made from bytes a server sent, nil unless every representation is a bitmap (see
    /// `init(imageData:)`). An image library that decodes with `NSImage(data:)` hands over vector images too, and a
    /// vector image has no pixel size: its size is declared by the file, and reading its bitmap draws it at that size.
    package init?(decoded native: Native) {
        guard native.holdsOnlyBitmaps else { return nil }
        self.init(native: native)
    }

    /// The image of a bitmap, one point per pixel (AppKit takes the size from the caller).
    public init(platformCGImage: CGImage) {
        self.init(native: Native(
            cgImage: platformCGImage, size: NSSize(width: platformCGImage.width, height: platformCGImage.height)
        ))
    }

    /// The image named in a bundle's asset catalog, as its best bitmap at the catalog's point size.
    public init?(named name: String, in bundle: Bundle) {
        guard let found = bundle.image(forResource: NSImage.Name(name)),
              let bitmap = PlatformImage(native: found).cgImageValue else { return nil }
        self.init(native: Native(cgImage: bitmap, size: found.size))
    }

    public var cgImageValue: CGImage? {
        native.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }

    /// The size in pixels, not points: the size of the bitmap the image draws, else its size.
    ///
    /// Read off the bitmap itself, never off a representation: an image made from a bitmap has one
    /// `NSCGImageSnapshotRep`, whose pixel size is the point size times the backing scale of the display, not the
    /// width of the bitmap, so it changes with the screen the process runs on.
    public var pixelSize: CGSize {
        guard let bitmap = cgImageValue else { return native.size }
        return CGSize(width: bitmap.width, height: bitmap.height)
    }

    /// Points to pixels, the `scale` a UIKit image carries: the bitmap's width over the image's width in points.
    private var pixelsPerPoint: CGFloat {
        guard native.size.width > 0, let bitmap = cgImageValue else { return 1 }
        return CGFloat(bitmap.width) / native.size.width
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
        return PlatformImage(native: Native(cgImage: cropped, size: pointSize))
    }

    public func cropping(size: CGSize, offset: CGSize) -> PlatformImage? {
        let origin = CGPoint(x: offset.width, y: offset.height)
        let rect = CGRect(origin: origin, size: size)
        return cropping(to: rect)
    }

    /// The image with its corners cut by `radius` points, drawn into a bitmap of the source bitmap's own pixel size
    /// (a lazily drawn `NSImage` would render at the backing scale of the display instead).
    public func withRoundedCorners(radius: CGFloat) -> PlatformImage? {
        let size = native.size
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
        return context.makeImage().map({ PlatformImage(native: Native(cgImage: $0, size: size)) })
    }
}

private extension NSImage {
    /// Whether the image has a representation and every one is a bitmap.
    var holdsOnlyBitmaps: Bool {
        !representations.isEmpty && representations.allSatisfy({ $0 is NSBitmapImageRep })
    }
}

extension Image {
    public init(platformImage: PlatformImage) {
        self.init(nsImage: platformImage.native)
    }
}
#endif
