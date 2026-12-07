import CoreGraphics
import Foundation
@testable import GalleryFeature
import SwiftUI
import Testing
import TestingSupport

/// The track of a download waiting its turn is twelve dashes, each 60 % of its 30-degree segment from 12 o'clock
/// clockwise, with the rest of every segment left open: the design's queued track. A path that joins the dashes closes
/// the gaps, and the track draws as one ring with a single opening just before 12 o'clock.
@Suite(.isolatedAppStorage)
struct DownloadRingDashesTests {
    /// The ring's path at the default text size: the 48-pt button less the 4-pt inset and half the 2.5-pt stroke on
    /// each side.
    private static let rect = CGRect(x: 0, y: 0, width: 37.5, height: 37.5)
    private static let lineWidth: CGFloat = 2.5

    /// The track as it is drawn: the shape stroked with butt caps.
    private static var track: Path {
        DownloadRingDashes()
            .path(in: rect)
            .strokedPath(StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
    }

    /// The point on the ring's circle `degrees` clockwise from 12 o'clock.
    private static func point(at degrees: Double) -> CGPoint {
        let angle = Angle.degrees(degrees - 90).radians
        let radius = rect.width / 2
        return CGPoint(x: rect.midX + radius * cos(angle), y: rect.midY + radius * sin(angle))
    }

    @Test(arguments: 0..<12)
    func everyDashIsDrawn(_ index: Int) {
        // The middle of the dash: 9 of its 18 degrees.
        #expect(Self.track.contains(Self.point(at: 30 * Double(index) + 9)))
    }

    @Test(arguments: 0..<12)
    func everyGapIsOpen(_ index: Int) {
        // The middle of the gap after the dash: 18 degrees on, then 6 of the gap's 12.
        #expect(!Self.track.contains(Self.point(at: 30 * Double(index) + 24)))
    }

    @Test
    func eachDashIsASubpathOfItsOwn() {
        var subpaths = 0
        var lines = 0
        DownloadRingDashes()
            .path(in: Self.rect)
            .forEach { element in
                switch element {
                case .move: subpaths += 1
                case .line: lines += 1
                case .quadCurve, .curve, .closeSubpath: break
                }
            }
        #expect(subpaths == 12)
        #expect(lines == 0)
    }
}
